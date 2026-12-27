extends RefCounted

# Intervals come from the wall clock, never from the simulation's clamped
# step. Keep the samples local. Only ask the viewport for timestamps when
# the meter is visible and the renderer can supply them.
const REFRESH=23
const TIMINGS=24
const CAP=144
const HISTORY=144
const PERIOD=250000
const PLAY=0
const STAGE=1
const PAINT=2
const LIGHT=3
const FX=4
const HUD=5
const LABELS=["Play","Rig","Scene","Light","Effects","HUD"]
const TRACE=Vector2(250,148)
const RIGHT=235
var running:=false
var surface:=RID()
var previous:=0
var cursor:=0
var count:=0
var wait:=0
var durations:=PackedFloat32Array()
var totals:=PackedInt64Array()
var words:=PackedStringArray()
var path:=PackedVector2Array()
var peak:=.0
var p95:=.0
var fps:=.0
var frames:=0
var gpu:=.0
var tested:=0

func _init():
	durations.resize(HISTORY)
	totals.resize(LABELS.size())

func start(viewport:Viewport):
	if running:return
	if DisplayServer.get_name()!="headless":
		surface=viewport.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(surface,true)
	previous=0
	frames=0
	count=0
	cursor=0
	wait=0
	tested=0
	gpu=.0
	totals.fill(0)
	path.clear()
	words.clear()
	running=true

func stop():
	if surface.is_valid():
		RenderingServer.viewport_set_measure_render_time(surface,false)
		surface=RID()
	running=false

func mark(index:int,from:int)->int:
	var now:=Time.get_ticks_usec()
	totals[index]+=now-from
	return now

func begin()->int:
	var now:=Time.get_ticks_usec()
	if previous>0 and now>previous:
		if surface.is_valid():
			var hardware:=RenderingServer.viewport_get_measured_render_time_gpu(surface)
			if hardware>.0 and is_finite(hardware):
				gpu+=hardware
				tested+=1
		record(now-previous)
	previous=now
	return Time.get_ticks_usec()

func record(elapsed:int):
	durations[cursor]=elapsed*.001
	cursor=(cursor+1)%HISTORY
	count=mini(count+1,HISTORY)
	frames+=1
	wait+=elapsed
	if wait<PERIOD or count<2:return
	var data:=durations.slice(0,count)
	data.sort()
	p95=data[ceili(.95*count)-1]
	peak=data[count-1]
	fps=1000000.*frames/wait
	words=PackedStringArray(["%d FPS"%roundi(fps),"P95 %.1f ms"%p95,
		"%.1f ms"%(gpu/tested) if tested>0 else "—","%.1f ms"%peak])
	var scale:=33.334
	while scale<peak:scale*=2.
	path.resize(count)
	for j in count:
		var step:=durations[posmod(cursor-count+j,HISTORY)]
		path[j]=Vector2(15.+220.*(j+HISTORY-count)/(HISTORY-1.),58.-step/scale*22.)
	for n in totals:
		words.append("%.2f"%(n*.001/frames))
	wait=0
	frames=0
	totals.fill(0)
	gpu=.0
	tested=0

func paint(ui):
	if words.is_empty():return
	var a=ui.a
	var pos=Vector2(a.bounds.x*(.032 if a.touch else .021),a.bounds.y*.022+(124 if a.touch else 6)).round()
	var box=Rect2(pos,TRACE)
	# Keep the instrument behind a moving thumb, including left-handed play.
	var alpha=1.
	if a.touch:
		if a.stick_id>=0 and box.grow(104.).has_point(a.finger):alpha=.29
		if a.left_hand:
			for k in 5:
				if box.grow(ui.radius(k)+8).has_point(ui.button_center(k)):alpha=.39
	ui.draw_rect(box,Color(.037,.029,.088,.88*alpha))
	ui.draw_rect(box,Color(ui.GOLD,.47*alpha),false)
	var note=Color(ui.PALE,alpha)
	var ink=Color(ui.PEARL,alpha)
	var good=Color(ui.TEAL,alpha)
	var amber=Color(ui.GOLD,alpha)
	ui.centered(pos+Vector2(15,18),words[0],21,good,-1)
	ui.centered(pos+Vector2(RIGHT,18),words[1],19,ink,1)
	var tint=amber if peak>maxf(25.,1830./maxf(1.,fps)) else good
	ui.draw_line(pos+Vector2(15,58),pos+Vector2(RIGHT,58),Color(ui.STEEL,.43*alpha))
	ui.draw_set_transform(pos)
	ui.draw_polyline(path,tint,1.35,true)
	ui.draw_set_transform(Vector2.ZERO)
	ui.centered(pos+Vector2(15,72),"Peak",16,note,-1)
	ui.centered(pos+Vector2(115,72),words[3],16,tint,1)
	ui.centered(pos+Vector2(135,72),"GPU",16,note,-1)
	ui.centered(pos+Vector2(RIGHT,72),words[2],16,ink,1)
	for i in LABELS.size():
		var p=pos+Vector2(15+120*(i%2),92+20*(i/2))
		ui.centered(p,LABELS[i],17,note,-1)
		ui.centered(p+Vector2(100,0),words[i+4],17,ink,1)
