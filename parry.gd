extends RefCounted

# A moving blade has two useful surfaces. A clash anywhere along the
# sweep can break a missile. Meeting the point on the downbeat also
# sends it back. There is no separate parry button or random roll.
const OPEN=.312
const CLOSE=.452
const TOUCH=23.
const THRUST=.246
const OUTSIDE=32.
const RETURN_SPEED=776.
const PALE=Color("69f7ff")
const DUST=Color("ffc181")
const PLANE=Vector2(1.,.695)
const OFFSET=Vector2(0,42)
var a

func _init(world):
	a=world

static func pin(p:Vector2,h:float)->Vector3:
	return Vector3(p.x,p.y/PLANE.y,h)

static func screen(p:Vector3)->Vector2:
	return Vector2(p.x,p.y*PLANE.y-p.z)

static func nearest(tip:Vector3,grip:Vector3,edge:Vector3,old:Vector3)->Vector3:
	var d=Geometry3D.get_closest_point_to_segment(tip,grip,edge)
	# At the midpoint of a fast sweep, even a short section of the
	# blade can travel farther than the width of the dart in a tick.
	if edge.distance_squared_to(old)<.01:return d
	var e=Geometry3D.get_closest_point_to_segment(tip,old,edge)
	return d if d.distance_squared_to(tip)<e.distance_squared_to(tip) else e

func meet(hand:Vector3,edge:Vector3,old:Vector3,phase:float,lead=.0):
	for shot in a.shots:
		if not shot.foe or shot.get("spent",false):continue
		if shot.p.distance_squared_to(a.hero)>225.*225. or shot.len<=lead:continue
		if shot.v.dot(shot.p-a.hero)>.0:continue
		var ground=shot.p+shot.v*lead
		var point=a.shot_tip(shot,lead)
		var tip=pin(Vector2(point.x,ground.y),ground.y-point.y)
		var c=nearest(tip,hand,edge,old)
		var miss=tip.distance_squared_to(c)
		if miss>TOUCH*TOUCH:continue
		if not a.visible_line(a.hero,ground):continue
		if lead>.0 and a.prop_distance(shot.p,shot.v,lead)<lead-.00001:continue
		# Save the bright return for a centred contact. A cut that
		# fails this timing test still protects the Courier.
		var thrust=a.painter.weapon==a.CUT.GLASS and (a.stroke()==0 or a.empowered)
		var clean=phase>=(THRUST if thrust else OPEN) and phase<=CLOSE
		if clean and not a.empowered:
			var face=Vector2(c.x-a.hero.x,c.y-a.hero.y/PLANE.y)
			clean=face.length_squared()>OUTSIDE*OUTSIDE and face.normalized().dot((a.face/PLANE).normalized())>.49
		var p=point.lerp(screen(c),.56)
		var dir=shot.v.normalized()
		if clean:
			shot.p=ground
			shot.launch_at=lead
			turn(shot,p)
		else:
			shot.spent=true
			if shot.has("falcon"):a.firebird.break_up(shot)
			a.energy=minf(100.,a.energy+2.)
			a.sound("spark",-8.7,1.34,p)
		var color=PALE if clean else DUST
		a.effects.append({"type":"ricochet","p":p,"axis":dir,"t":.0,"len":.317 if clean else .235,"full":clean,"c":color})
		a.sparks(p,color,7 if clean else 4,.71 if clean else .54,-dir)

func turn(shot,p:Vector2):
	var dir=shot.p.direction_to(shot.source+OFFSET)
	if dir==Vector2.ZERO:dir=-shot.v.normalized()
	var target=shot.get("caster",shot.get("glass"))
	if not target or not a.can_hit(target) or not a.visible_line(shot.p,target.p):
		target=a.nearest(476.,shot.p)
	if target!=null:dir=shot.p.direction_to(target.p)
	if dir==Vector2.ZERO:dir=-shot.v.normalized()
	shot.foe=false
	shot.returned=true
	a.feats.returns+=1
	shot.v=dir*RETURN_SPEED
	shot.ink=1
	shot.damage=455. if shot.has("glass") else 412. if shot.has("falcon") else 354.
	shot.len=.79
	shot.erase("from")
	# Retain the exact screen-space meeting point for the first frame.
	shot.offset=p-shot.p+OFFSET
	shot.age=.0
	a.energy=minf(100.,a.energy+10.)
	a.sound("parry",-5.1,1.04,p)

func glint(f):
	var u=f.t/f.len
	var v=1.-u
	var at=1.-v*v
	var side=f.axis.orthogonal()
	var wide=1. if f.full else .66
	var gain=.55 if a.soft_light else 1.
	a.halo(f.p,f.c,wide*(86.-38.*u),gain*v*v)
	a.flare(f.p,a.IVORY,wide*(88.-52.*u),f.axis.angle()+.24+u*.44,v*gain)
	# A brief pair of curved slivers flies clear of the returning bolt.
	# Fragments from a glance lose their speed and fall under gravity.
	for i in [-1,1]:
		var radius=wide*(12.+at*49.)
		var d=side*i*radius
		var pos=f.p+d+f.axis*(9.-19.*u)
		if not f.full:pos+=Vector2(0,42.*u*u)
		var axis=(-f.axis*.36+d.normalized()).angle()
		var tint=Color(f.c,v)
		a.rune("glass",pos,Vector2(12.,29.-u*14.)*wide,axis+1.57,tint)
		var p=pos-side*i*radius*.31
		a.draw_line(p,pos,Color(a.IVORY,v*v),1.7)
		if f.full:
			a.rune("glass",pos+f.axis*(11.+u*22.),Vector2(5.,17.-u*8.),axis+1.57-u,tint)
			a.flare(pos,f.c,23.,axis,v*gain)
