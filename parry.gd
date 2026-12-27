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
const METAL=[9.,6.,13.]
var slice=.0
var locked=-1.
var delay=.0
var prior=.0
var root_from=Vector2.ZERO
var carried=Vector2.ZERO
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

# Store only the time interval actually spent swinging this tick. Enemies
# resolve afterwards, at sub-frame samples of the same interval.
func track(phase:float,foot:Vector2,dt:float):
	prior=phase
	root_from=foot
	slice=dt
	carried=a.swords.travel(prior,a.swing,a.stroke())

func footstep(phase:float,t:float)->Vector2:
	# Reconstruct the eased step, even between two simulation ticks.
	# Account for a wall clipping the lunge and independent strafing.
	var delta=a.hero-root_from
	var point=root_from+delta*t
	if carried.length_squared()<=.001:return point
	var step=a.swords.travel(prior,phase,a.stroke())
	var applied=clampf(delta.dot(carried)/carried.length_squared(),.0,1.)
	return point+(step-carried*t)*applied

static func joint(cel:PackedInt32Array,k:int)->Vector3:
	# Two independent projections of each joint give its true elevation.
	return pin(Vector2(cel[6+2*k],cel[7+2*k]),cel[7+2*k]-cel[3-2*k])

# A fast tip can advance a whole drawing between the exact contact
# and the end of the simulation tick. Hold the matching drawing, then
# ease the remaining frames back into the follow-through. The input
# buffer, foot plants and hit tests keep their original clock.
func shown(phase:float)->float:
	if locked<.0 or phase<locked or phase>=.59:return phase
	return phase-delay*(1.-smoothstep(locked,.59,phase))

static func near_contact(p:Vector2,h:Vector2,e:Vector2)->Rect2:
	var span=h.distance_to(e)
	var axis=h.direction_to(e)
	var x=clampf((p-h).dot(axis),.0,span)
	var lo=maxf(.0,x-23.)
	return Rect2(h+axis*lo,axis*(minf(span,x+23.)-lo))

func latch(phase:float,point:Vector2,hilt:Vector2,tip:Vector2)->Vector2:
	var foe=near_contact(point,hilt,tip)
	# At the midpoint of two drawings, the nearest in time can
	# be farther from the steel. Measure both projected edges locally.
	var frame=a.painter._hit(phase,a.stroke())
	var result=point
	var best=INF
	var first=a.painter._hit(prior,a.stroke())
	var last=a.painter._hit(a.swing,a.stroke())
	if locked>=.0:
		first=a.painter._hit(shown(a.swing),a.stroke())
		last=first
	for k in range(first,last+1):
		var cel:PackedInt32Array=a.painter.frames[a.painter._row(a.face)+k]
		var blade=near_contact(point,a.hero+Vector2(cel[2],cel[3]),a.hero+Vector2(cel[0],cel[1]))
		var ends=Geometry2D.get_closest_points_between_segments(blade.position,blade.end,foe.position,foe.end)
		var at=ends[0].lerp(ends[1],.5)
		var error=ends[0].distance_to(ends[1])+.43*point.distance_to(at)
		if error<best:
			best=error
			frame=k
			result=at
	if locked<.0:
		locked=a.swing
		var cell=frame-a.painter.FIGHT-a.painter.STRIKE*a.stroke()
		var moment=a.painter.CONTACT+(cell-10)*.042
		delay=locked-clampf(moment,prior,locked)
		while a.blade_path and a.blade_path[-1][3]>frame:a.blade_path.pop_back()
		a.record_edge(locked,a.hero)
	return result

func bind_blades(m,hilt:Vector2,h0:float,tip:Vector2,h1:float,foot:Vector2,u:float,phase:float,origin:Vector2)->bool:
	if phase<THRUST or phase>.55:return false
	if origin.distance_squared_to(foot)>356.*356.:return false
	if ((foot-origin)/PLANE).normalized().dot((a.face/PLANE).normalized())<.2:return false
	var frame=a.painter.strike_frame(phase)
	var index=a.painter._row(a.face)+a.painter.FIGHT+a.painter.STRIKE*a.stroke()+floori(frame)
	var lo:PackedInt32Array=a.painter.frames[index]
	var hi:PackedInt32Array=a.painter.frames[index+1]
	var t=frame-floorf(frame)
	var hand=pin(origin,.0)+joint(lo,0).lerp(joint(hi,0),t)
	var edge=pin(origin,.0)+joint(lo,1).lerp(joint(hi,1),t)
	var grip=pin(hilt,h0)
	var point=pin(tip,h1)
	# Clip away both pommels. An overlapping screen pixel with several
	# feet of vertical clearance is a miss, even during a perfect cut.
	var pair=Geometry3D.get_closest_points_between_segments(hand.lerp(edge,.13),edge,grip.lerp(point,.08),point)
	var metal=METAL[a.painter.weapon] if m.get("mirror",false) else 14. if m.boss else 8.
	var tolerance=METAL[a.painter.weapon]+metal
	if pair[0].distance_squared_to(pair[1])>tolerance*tolerance:return false
	var contact=pair[0].lerp(pair[1],.5)
	var ground=Vector2(contact.x,contact.y*PLANE.y)
	if not a.visible_line(origin,ground) or not a.visible_line(ground,foot):return false
	var thrust=a.painter.weapon==a.CUT.GLASS and (a.stroke()==0 or a.empowered)
	var clean=phase>=(THRUST if thrust else OPEN) and phase<=CLOSE
	var p=latch(phase,screen(contact),screen(grip),screen(point))
	var axis=screen(grip).direction_to(screen(point))
	if m.get("mirror",false):
		# Two indexed actors can each move half a cel past the
		# exact time of contact. The foe can recoil from either side.
		p=a.vows.unsent.match_edge(p,foot,u)
		m.meeting=p
	m.p=foot
	m.phase=u
	a.arena.interrupt(m)
	m.broken=.43 if clean else .29
	m.push+=origin.direction_to(foot)*(42. if m.boss else 123.)
	a.recoil-=origin.direction_to(foot)*(133. if m.boss else 82.)
	a.feats.binds+=1
	a.energy=minf(100.,a.energy+(13. if clean else 4.))
	if clean and not a.empowered:a.counter=a.CUT.VIGIL
	var pause=.05 if clean else .029
	# Avoid two consecutive long freezes when the edge also found armour.
	if not a.cut_hits.is_empty():pause*=.6
	a.stop=maxf(a.stop,pause)
	a.shake=maxf(a.shake,3.8 if clean else 2.2)
	var color=PALE if clean else DUST
	a.effects.append({"type":"ricochet","p":p,"axis":axis,"t":.0,"len":.317 if clean else .235,"full":clean,"c":color,
		"root":ground,"steel":screen(hand).direction_to(screen(edge))})
	a.sparks(p,a.IVORY,4 if clean else 2,.72,-axis)
	a.touch_feedback.cue(a.touch_feedback.CLASH if clean else a.touch_feedback.SLICE)
	a.sound("bind",-4.3 if clean else -7.6,.89 if m.boss else 1.15,p,2)
	return true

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
	a.touch_feedback.cue(a.touch_feedback.CLASH)
	a.sound("parry",-5.1,1.04,p)

func glint(f):
	var u=f.t/f.len
	var v=1.-u
	var at=1.-v*v
	var side=f.axis.orthogonal()
	var wide=1. if f.full else .66
	var gain=.55 if a.soft_light else 1.
	var steel=f.has("steel")
	var radius_scale=.77 if steel else 1.
	a.halo(f.p,f.c,wide*(86.-38.*u)*radius_scale,gain*v*v*radius_scale)
	a.flare(f.p,a.IVORY,wide*(88.-52.*u),f.axis.angle()+.24+u*.44,v*gain)
	if steel:
		# Two short travelling glints run back along the edges. The
		# bright filings follow the shear and fall clear of the hands.
		var tail=(1.-smoothstep(.0,.63,u))*wide
		for dir in [f.axis,f.steel]:
			var end=f.p-dir*(5.+at*56.)*wide
			if tail>.0:
				a.flare(end,f.c,34.*tail,dir.angle(),tail*gain)
				a.draw_line(end,end+dir*(18.*tail),Color(a.IVORY,tail),2.1)
		var track=(f.axis-f.steel).normalized()
		if track.length_squared()<.01:track=side
		for i in 7:
			var dir=track.rotated((i-3)*.233+(.0 if i%2 else PI))
			var span=wide*(32.+21.*(i*5%4))
			var pos=f.p+dir*(span*at)+Vector2(0,68.*u*u-19.*u)
			var line=dir*(6.+.21*span)*v+Vector2(0,19.*u*v)
			a.draw_line(pos-line,pos,Color(DUST,v*.67),1.6)
			a.draw_line(pos-line*.31,pos,Color(a.IVORY,v),1.8)
		return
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
