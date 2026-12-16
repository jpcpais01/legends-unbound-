extends RefCounted

# CPU timings follow the existing painter order. Never regroup draw calls to
# measure them. The 3D atlas and main viewport have separate renderer queries.
enum { SIM, GROUND, FIGURES, GRASS, PROPS, LIFE, FX, ORDER, HUD, COUNT }
const LABELS = ["Simulation","Ground & lights","Characters","Grass","Scenery","Wildlife","FX & loot","Depth order","HUD"]
const CREAM = Color("fff1d2")
const COOL = Color("91ded1")
const WARM = Color("f6b066")
const SOFT = Color("b4c6d9")
const WINDOW = 120
var mode = 0
var frame_start = 0
var stamp = 0
var next_report = 0
var calls = 0
var samples = 0
var grass = 0
var timings = PackedInt64Array()
var rows = PackedFloat32Array()
var history = PackedFloat32Array()
var cursor = 0
var native_hz := 60.
var fps = 0.
var frame_ms = 0.
var p95 = 0.
var peak_ms := 0.
var late_frames := 0
var trace := PackedVector2Array()
var gpu_world = 0.
var gpu_cast = 0.
var viewports = []

func _init():
	timings.resize(COUNT)
	rows.resize(COUNT)

func disable():
	for rid in viewports: RenderingServer.viewport_set_measure_render_time(rid,false)
	viewports.clear()
	mode = 0
	frame_start = 0

func configure(a,level):
	if mode==level: return
	disable()
	mode = level
	if level and a.gear.frame_cap==0 and DisplayServer.get_name()!="headless":
		var hz := DisplayServer.screen_get_refresh_rate()
		native_hz = hz if hz>0. else 60.
	if level==2 and DisplayServer.get_name()!="headless":
		viewports = [a.get_viewport().get_viewport_rid(),a.stage3d.get_viewport_rid()]
		for rid in viewports: RenderingServer.viewport_set_measure_render_time(rid,true)
	history.clear()
	rows.fill(0.)
	timings.fill(0)
	samples = 0
	cursor = 0
	next_report = 0
	fps = 0.
	p95 = 0.
	peak_ms = 0.
	late_frames = 0
	frame_ms = 0.
	gpu_world = 0.
	gpu_cast = 0.
	calls = 0

func start():
	var now = Time.get_ticks_usec()
	if frame_start>0:
		var ms = (now-frame_start)*.001
		if history.size()<WINDOW: history.append(ms)
		else: history[cursor] = ms
		cursor = (cursor+1)%WINDOW
	frame_start = now
	stamp = now
	grass = 0

func mark(section):
	var now = Time.get_ticks_usec()
	timings[section] += now-stamp
	stamp = now

func report(budget: float):
	samples+=1
	if frame_start<next_report or history.is_empty(): return
	next_report = frame_start+350000
	var sorted = history.duplicate()
	sorted.sort()
	p95 = sorted[ceili(.95*sorted.size())-1]
	# An isolated hitch can disappear even from P95. Count frames
	# longer than one and a half presentation intervals separately.
	peak_ms = sorted[-1]
	late_frames = sorted.size()-sorted.bsearch(budget*1.5,false)
	var n = mini(30,history.size())
	var total = 0.
	for i in n: total+=history[posmod(cursor-i-1,history.size())]
	frame_ms = total/n
	fps = 1000./maxf(.001,frame_ms)
	if mode==2:
		for i in COUNT: rows[i]=timings[i]*.001/samples
		calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		# GLES devices can return zero when no timer query is available.
		# These are renderer measurements, never inferred from frame time.
		if viewports:
			gpu_world = RenderingServer.viewport_get_measured_render_time_gpu(viewports[0])
			gpu_cast = RenderingServer.viewport_get_measured_render_time_gpu(viewports[1])
	timings.fill(0)
	samples=0

func gpu_label(ms):
	return "%.2f"%ms if ms>0. else "—"

func draw(a):
	var budget = 1000./(a.gear.frame_cap if a.gear.frame_cap else native_hz)
	report(budget)
	var p = a.top_left+Vector2(32,77)
	var box = Rect2(p,Vector2(227,265 if mode==2 else 53))
	a.draw_at(Vector2.ZERO)
	a.draw_rect(box,Color("08121ee8"))
	a.draw_rect(box,Color("8da5bc64"),false,1.)
	var ui = a.pause_menu
	var x = p.x+9
	var y = p.y+14
	var color = COOL if frame_ms<budget*1.1 else WARM
	ui.left(a,x,y,"%d FPS"%roundi(fps) if fps else "FPS …",14,color)
	ui.left(a,x+68,y,"%.1f ms"%frame_ms,13,CREAM)
	ui.left(a,x+136,y,"P95  %.1f"%p95,13,WARM if p95>budget*1.2 else SOFT)
	# One point per presented frame. Keep the plot on a stable scale for
	# comparison when switching detail modes or passing a dense thicket.
	var floor_y = y+33.
	a.draw_line(Vector2(x,floor_y-9),Vector2(x+209,floor_y-9),Color("ad9370"),1.)
	if trace.size()!=history.size(): trace.resize(history.size())
	for i in history.size():
		var ms = history[posmod(cursor-history.size()+i,history.size())]
		trace[i] = Vector2(x+209.-(history.size()-1-i)*1.75,floor_y-clampf(ms*9./budget,1.,21.))
	if trace.size()>1: a.draw_polyline(trace,color,1.4)
	if mode==1: return
	y+=52
	ui.left(a,x,y,"Peak  %.1f ms"%peak_ms,13,WARM if late_frames else SOFT)
	ui.left(a,x+110,y,"Late  %d"%late_frames,13,WARM if late_frames else SOFT)
	y+=18
	ui.left(a,x,y,"CPU  ·  ms",13,SOFT)
	ui.left(a,x+110,y,"%d draws"%calls,13,SOFT)
	for i in COUNT:
		y+=16
		var text = LABELS[i]
		if i==GRASS: text+="  %d"%grass
		var tone = WARM if rows[i]>.25*budget else COOL
		ui.left(a,x,y,text,13,CREAM)
		var bar = Rect2(x+107,y-2,55,4)
		a.draw_rect(bar,Color("334657"))
		bar.size.x*=clampf(rows[i]/budget,0.,1.)
		a.draw_rect(bar,tone)
		ui.left(a,x+168,y,"%.2f"%rows[i],13,tone)
	a.draw_line(Vector2(x,y+11),Vector2(x+209,y+11),Color("354251"))
	ui.left(a,x,y+24,"GPU ms    Main %s    Cast %s"%[gpu_label(gpu_world),gpu_label(gpu_cast)],13,SOFT,false,211)
