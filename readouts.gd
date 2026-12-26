extends RefCounted

# Reserve the first leg of every label's flight when it appears. A label
# follows its original hit even when another enemy or the camera moves.
const BODY=preload("res://fonts/barlowcondensed.ttf")
const OFFSETS=[
	Vector2(0,0), Vector2(0,-38), Vector2(0,38),
	Vector2(1,0), Vector2(-1,0), Vector2(0,-76), Vector2(0,76),
	Vector2(.88,-38), Vector2(-.88,-38), Vector2(.88,38), Vector2(-.88,38),
	Vector2(1.63,0), Vector2(-1.63,0), Vector2(0,114)]
var a
var lanes:Array[Rect2]=[]
var faces:Array[Rect2]=[]

func _init(world):
	a=world

func safe(p:Vector2,w:float)->Vector2:
	var dim:Vector2=a.bounds
	p.x=clampf(p.x,w+18.,dim.x-w-18.)
	var bottom=dim.y-(68. if a.touch else 154.)
	var top=41.
	var ui=a.overlay
	if ui.chief:
		var tall=128. if ui.chief.broken>0. else 106.
		top=lerpf(tall,top,smoothstep(211.,263.,absf(p.x-a.center.x)-w))
	var chart=ui.map_box
	if chart.has_area():
		var extent=chart.end.y+36.
		if not ui.chief or a.navigator.pin>=0:extent+=58.
		var gap=chart.position.x-p.x-w
		top=maxf(top,lerpf(extent,41.,smoothstep(8.,71.,gap)))
		top=maxf(top,lerpf(ui.pause_box.end.y+36.,41.,smoothstep(78.,111.,gap)))
	if a.touch:
		var cutoff=dim.x*.032+339.
		top=maxf(top,lerpf(148.,41.,smoothstep(cutoff,cutoff+49.,p.x-w)))
		# The cluster has a stepped upper edge. Keep space around the
		# cap of each button without reserving the entire right side.
		for k in 5:
			var pad=ui.button_center(k)
			var r=ui.radius(k)
			bottom=minf(bottom,lerpf(pad.y-r-15.,dim.y,smoothstep(r+6.,r+79.,absf(p.x-pad.x)-w)))
	p.y=clampf(p.y,top,bottom)
	return p

func seat(origin:Vector2,half:float,sign_x:float)->Vector2:
	var best=INF
	var choice=origin
	var span=Vector2(maxf(half+45.,78.)*sign_x,1.)
	for step in OFFSETS:
		var p=safe(origin+step*span,half)
		var d=p-origin
		var cost=absf(d.y)*1.24+absf(d.x)
		if cost>=best:continue
		var box=Rect2(p-Vector2(half,29),Vector2(2.*half,36.))
		for q in lanes:
			if box.intersects(q):
				cost+=383.+box.intersection(q).get_area()*.19
		for q in faces:
			if box.intersects(q):
				cost+=76.+box.intersection(q).get_area()*.18
		if cost<best:
			best=cost
			choice=p
			if cost<.1:break
	return choice

func prepare():
	lanes.clear()
	faces.clear()
	faces.append(Rect2(a.position+a.hero-Vector2(34.,122.),Vector2(68.,108.)))
	for m in a.enemies:
		if m.hp<=0 or not a.active[m.room]:continue
		var h=a.CROWN_HEIGHT[m.room]-31. if m.boss else a.BAR_HEIGHT[m.kind]+5.
		var w=54. if m.boss else 33.
		faces.append(Rect2(m.p+a.position-Vector2(w,h),Vector2(2.*w,h*.75)))

func paint(f):
	var u=f.t/f.len
	var base=27 if f.val.begins_with("CRIT") else 23
	var size=base+roundi(5.*(1.-smoothstep(.0,.215,u)))
	var raw=f.p+a.position-Vector2(0,11.*sin(u*2.41))
	if not f.has("lift") or f.get("last")!=f.val:
		f.last=f.val
		f.width=BODY.get_string_size(f.val,HORIZONTAL_ALIGNMENT_LEFT,-1,base+5).x*.5+7.
		var where=seat(raw,f.width,signf(f.v.x))
		f.lift=where-raw
	var pos=safe(raw+f.lift,f.width)
	# If the original target is now outside the picture, let the
	# number disappear with it instead of sticking to the edge.
	var fade=1.-smoothstep(18.,142.,raw.distance_to(raw.clamp(Vector2.ZERO,a.bounds)))
	var alpha=minf(1.,(1.-u)*3.1)*fade
	if alpha<=.01:return
	if alpha>.34:
		lanes.append(Rect2(pos-Vector2(f.width,29),Vector2(f.width*2.,36.)))
	a.txt(pos-a.position,f.val,size,Color(f.c,alpha))
