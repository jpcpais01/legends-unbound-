extends RefCounted

# Reserve the first leg of every label's flight when it appears. A label
# follows its original hit even when another enemy or the camera moves.
const WARN=preload("res://tells.gd")
const AI=preload("res://encounters.gd")
const BODY=preload("res://fonts/barlowcondensed.ttf")
const OFFSETS=[
	Vector2(0,0), Vector2(0,-38), Vector2(0,38),
	Vector2(1,0), Vector2(-1,0), Vector2(0,-76), Vector2(0,76),
	Vector2(.88,-38), Vector2(-.88,-38), Vector2(.88,38), Vector2(-.88,38),
	Vector2(1.63,0), Vector2(-1.63,0), Vector2(0,114),
	Vector2(1.63,-39),Vector2(-1.63,-39),Vector2(1.63,39),Vector2(-1.63,39),
	Vector2(1.,76),Vector2(-1.,76),Vector2(2.2,0),Vector2(-2.2,0)]
var a
var lanes:Array[Rect2]=[]
var faces:Array[Rect2]=[]
var masks:Array[Rect2]=[]
var portraits:Array[Rect2]=[]
var signals:Array[Vector4]=[]
var alerts:Array[Vector4]=[]

func _init(world):
	a=world

# These zones are in world pixels. A drifting moth can pass behind
# the windup, then the live missile, without hiding either silhouette.
func clear_sky(at:Vector2):
	portraits.clear()
	signals.clear()
	alerts.clear()
	portraits.append(Rect2(at-Vector2(23.,26.),Vector2(46.,52.)))
	for s in a.shots:
		if s.get("spent",false) or not s.foe:continue
		var point=a.shot_tip(s)
		var r=32. if s.has("falcon") else 17.
		signals.append(Vector4(point.x,point.y,r,smoothstep(.0,.091,s.len)))
	# Preserve the visible sweep itself, including the last stretch of
	# ribbon after impact. A health bar shouldn't cover the strike spark.
	var phase:float=a.parry.shown(a.swing)
	if phase<.18 or phase>.73 or a.blade_path.is_empty():return
	var gain=smoothstep(.18,.304,phase)*(1.-smoothstep(.493,.73,phase))
	var last=a.blade_path[-1]
	var hand:Vector2=last[1]
	var point:Vector2=last[0]
	var edge=hand.lerp(point,.57)
	signals.append(Vector4(edge.x,edge.y,16.,gain))
	signals.append(Vector4(point.x,point.y,23.,gain))
	var previous=point
	for i in range(a.blade_path.size()-2,-1,-1):
		var sample=a.blade_path[i]
		var behind=phase-sample[2]
		if behind>.223:break
		if previous.distance_squared_to(sample[0])<27.*27.:continue
		previous=sample[0]
		signals.append(Vector4(previous.x,previous.y,17.,gain*(1.-smoothstep(.085,.223,behind))))

func reserve(m):
	var head:Rect2=m.get("head_box",Rect2())
	if head.has_area():
		head.position+=m.p
		portraits.append(head)
	if m.phase<.0:return
	if m.room!=a.WRECK and not m.vow:mark(m)
	if not m.has("muzzle") or m.pattern!=a.TACTICS.VOLLEY:return
	var hand:Vector2=m.p+m.muzzle
	var gather=smoothstep(.04,.31,m.phase)*(1.-smoothstep(.59,.78,m.phase))
	var r=31. if m.get("falcon",false) else 19.
	signals.append(Vector4(hand.x,hand.y,r,gather))

# Cover the advancing edge of a windup, not the entire attack area.
# A number may cross a quiet part of a large ring without jumping.
func mark(m):
	var u=WARN.windup(m)
	if u>=1.:return
	var gain=smoothstep(.03,.46,u)*(1.-smoothstep(.97,1.,u))
	if m.kind==AI.JAW:
		flag(m.target,AI.HUNT.RADIUS,gain)
	elif AI.is_sweep(m):
		var face=(m.aim*AI.DIRECT).angle()
		flag(m.p+Vector2.from_angle(face+1.68-3.36*u)*218.*AI.FLAT,38.,gain)
	elif m.pattern==AI.THORNS:
		for q in m.thorns:flag(q,AI.THORN_RADIUS*.68,gain)
	elif m.pattern==AI.DIVE or m.pattern==AI.LANCE:
		flag(m.start.lerp(m.target,pow(u,1.31)),AI.radius(m),gain)
		flag(m.target,AI.radius(m),gain)
	elif m.pattern==AI.VOLLEY:
		for j in m.rays.size():
			if m.spans[j]>8.:flag(m.socket+m.rays[j]*m.spans[j]*smoothstep(.0,1.,u),13.,gain)
	else:flag(m.target,AI.radius(m)*.65,gain)

func flag(point:Vector2,radius:float,gain:float):
	if gain>.01:alerts.append(Vector4(point.x,point.y,radius,gain))

func warning_gap(at:Vector2,half:float)->float:
	var avoid=1.
	for zone in alerts:
		var dx=maxf(.0,absf(at.x-zone.x)-half)
		if dx>zone.z+32.:continue
		var dy=maxf(.0,absf(at.y-zone.y)-12.)*AI.DIRECT.y
		var clear=smoothstep(zone.z,zone.z+32.,sqrt(dx*dx+dy*dy))
		avoid=minf(avoid,1.-(1.-clear)*zone.w)
	return avoid

func space(at:Vector2,extent:=Vector2.ZERO)->float:
	var amount=1.
	for s in signals:
		var dx=maxf(.0,absf(at.x-s.x)-extent.x)
		if dx>s.z+38.:continue
		var dy=maxf(.0,absf(at.y-s.y)-extent.y)
		var clear=smoothstep(s.z,s.z+38.,sqrt(dx*dx+dy*dy))
		amount=minf(amount,1.-s.w*(1.-clear))
	return amount

func flutter(at:Vector2)->float:
	var margin=INF
	for rect in portraits:
		var point=at.clamp(rect.position,rect.end)
		margin=minf(margin,at.distance_squared_to(point))
	return minf(smoothstep(13.,51.,sqrt(margin)),space(at))

func safe(p:Vector2,w:float,ascent:=.0)->Vector2:
	var dim:Vector2=a.bounds
	p.x=clampf(p.x,w+18.,dim.x-w-18.)
	var bottom=dim.y-(68. if a.touch else 154.)
	var top=41.
	var ui=a.overlay
	if ui.chief:
		var tall=134. if ui.chief.broken>0. or ui.chief.get("vow",false) or ui.chief.get("room",-1)==a.WRECK else 106.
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
	p.y=clampf(p.y,minf(top+ascent,bottom),bottom)
	return p

func footprint(at:Vector2,w:float)->Rect2:
	return Rect2(at-Vector2(w,29.),Vector2(2.*w,36.))

func overlap(area:Rect2)->float:
	var cost=.0
	for q in masks:
		if area.intersects(q):cost+=950.+q.intersection(area).get_area()*.65
	for q in lanes:
		if area.intersects(q):cost+=383.+area.intersection(q).get_area()*.19
	return cost

func seat(origin:Vector2,half:float,sign_x:float)->Vector2:
	var best=INF
	var choice=origin
	var span=Vector2(maxf(half+45.,78.)*sign_x,1.)
	for step in OFFSETS:
		var p=safe(origin+step*span,half,41.)
		var d=p-origin
		var cost=absf(d.y)*1.24+absf(d.x)
		if cost>=best:continue
		var box=footprint(p,half)
		cost+=overlap(box)
		# Reserve a little breathing room for a nod, a side step or
		# the label climbing by a few pixels during the next cut.
		for mask in masks:
			if mask.grow(9.).intersects(box):cost+=54.
		if cost>=best:continue
		if alerts:
			cost+=163.*(1.-warning_gap(p-a.position-Vector2(0,8),half))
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
	masks.clear()
	if a.renown.age()<=a.renown.LIFE:masks.append(a.renown.box().grow(5.))
	masks.append(Rect2(a.position+a.hero-Vector2(29,125),Vector2(58,74)))
	faces.append(Rect2(a.position+a.hero-Vector2(34.,122.),Vector2(68.,108.)))
	for m in a.enemies:
		if not a.can_hit(m):continue
		var head:Rect2=m.get("head_box",Rect2())
		if head.has_area():
			head.position+=m.p+a.position
			masks.append(head.grow(11. if m.boss else 6.))
		var h=a.CROWN_HEIGHT[m.room]-16. if m.boss else a.BAR_HEIGHT[m.kind]+5.
		if not m.boss:masks.append(Rect2(m.p+a.position-Vector2(35.,h+4.),Vector2(70.,18.)))
		var w=54. if m.boss else 33.
		faces.append(Rect2(m.p+a.position-Vector2(w,h),Vector2(2.*w,h*.75)))

func position_of(f:Dictionary,base:int)->Vector2:
	var u=f.t/f.len
	var raw=f.p+(a.center-a.camera)-Vector2(0,11.*sin(u*2.41))
	if not f.has("lift") or f.get("last")!=f.val:
		f.last=f.val
		f.width=BODY.get_string_size(f.val,HORIZONTAL_ALIGNMENT_LEFT,-1,base+5).x*.5+7.
		var where=seat(raw,f.width,signf(f.v.x))
		f.lift=where-raw
	var pos=safe(raw+f.lift,f.width)
	# A small motion at a time. If a neighbour approaches, let the
	# number ride its nearest edge rather than swap lanes mid-flight.
	var start=pos
	for turn in 4:
		var here=footprint(pos,f.width)
		var total=overlap(here)
		if total==.0:break
		var prefer=pos
		for areas in [masks,lanes]:
			for block in areas:
				if not block.intersects(here):continue
				var margin=11. if is_same(areas,masks) else 2.
				var x0=block.position.x-f.width-margin
				var x1=block.end.x+f.width+margin
				var y0=block.position.y-7.-margin
				var y1=block.end.y+29.+margin
				for trial in [Vector2(pos.x,y0),Vector2(x0,pos.y),Vector2(x1,pos.y),Vector2(pos.x,y1),
					Vector2(x0,y0),Vector2(x1,y0),Vector2(x0,y1),Vector2(x1,y1)]:
					var d=trial.distance_squared_to(start)
					if d>64.*64. or d*.027>=total:continue
					var slot=safe(trial,f.width)
					var loss=d*.027+overlap(footprint(slot,f.width))
					if loss<total:
						prefer=slot
						total=loss
		if pos==prefer:break
		pos=prefer
	# A label can also get trapped between two opponents. Consider
	# both oblique exits before letting ink meet ink.
	if overlap(footprint(pos,f.width))>200.:
		var escape=seat(pos,f.width,signf(f.v.x))
		if escape.distance_squared_to(start)<102.*102.:pos=escape
	f.lift+=pos-start
	# A fresh level plaque or a flying enemy can move a *target* lane by
	# the width of a whole word. Interpolate the actual painted position
	# in screen space, independent of shake and the number of renders.
	if f.has("shown") and f.get("span")==a.bounds:
		var dt=clampf(f.t-f.previous_age,.0,.117)
		var prev:Vector2=f.shown
		var distance=prev.distance_to(pos)
		if distance>.0:
			var pace=clampf(distance*26.,113.,389.)
			pos=prev.move_toward(pos,pace*dt)
	f.span=a.bounds
	f.previous_age=f.t
	f.shown=pos
	return pos

func legibility(f,pos:Vector2)->float:
	var amount=1.
	if not signals.is_empty():
		# A fast projectile crosses a number in a fraction of a second.
		amount*=.26+.74*space(pos-a.position-Vector2(0,8),Vector2(f.width,13.))
	if alerts:amount*=.39+.61*warning_gap(pos-a.position-Vector2(0,8),f.width)
	var rect=footprint(pos,f.width)
	for targets in [masks,lanes]:
		for mask in targets:
			var intrusion=rect.end.min(mask.end)-rect.position.max(mask.position)
			var depth=minf(intrusion.x,intrusion.y)
			if depth>-.31:amount=minf(amount,1.-.96*smoothstep(-.31,5.97,depth))
	# Suppress one-frame flashes as two masks pass one another. A
	# warning or moving face fades the ink faster than it reappears.
	var diff=clampf(f.t-f.get("read_time",.0),.0,.126)
	# The contact spark lands on the strike frame. Bring the number
	# out of that spark over the next few frames as the face turns.
	var previous=f.get("read_gain",minf(.24,amount))
	f.read_gain=move_toward(previous,amount,diff*(21. if amount<previous else 10.))
	f.read_time=f.t
	return f.read_gain

func paint(f):
	var u=f.t/f.len
	var base=27 if f.val.begins_with("CRIT") else 23
	var size=base+roundi(5.*(1.-smoothstep(.0,.215,u)))
	var pos=position_of(f,base)
	var raw=f.p+a.position
	# If the original target is now outside the picture, let the
	# number disappear with it instead of sticking to the edge.
	var fade=1.-smoothstep(18.,142.,raw.distance_to(raw.clamp(Vector2.ZERO,a.bounds)))
	var alpha=minf(1.,(1.-u)*3.1)*fade
	alpha*=legibility(f,pos)
	if alpha<=.01:return
	if alpha>.34:
		lanes.append(footprint(pos,f.width))
	a.txt(pos-a.position,f.val,size,Color(f.c,alpha))
