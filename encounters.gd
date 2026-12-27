extends RefCounted

# Every intention is expressed in floor coordinates. The renderer reads the
# locked footprint directly. It never advances an attack or chooses a target.
const HUNT=preload("res://hunt.gd")
const JAW:=0
const CASTER:=1
const CHIEF:=2
const SPINDLE:=3
const LANCER:=4
const BITE:=0
const VOLLEY:=1
const SLAM:=2
const THORNS:=3
const LANCE:=4
const DIVE:=5
const CONTACT:=.62
const THORN_RADIUS:=74.
const FLAT:=Vector2(1.,.695)
const DIRECT:=Vector2(1.,1./.695)
const CHIEF_HEALTH=[2760,9650,11200,15200,44680,0,0,23200]
const CHIEF_DMG=[79.,112.,126.,137.,159.,0.,0.,132.]
const CHIEF_SEQUENCES=[
	[BITE,THORNS,BITE,VOLLEY],
	[THORNS,VOLLEY,DIVE,VOLLEY],
	[SLAM,VOLLEY,BITE,SLAM],
	[DIVE,VOLLEY,THORNS,BITE],
	[THORNS,BITE,VOLLEY,SLAM,BITE],
]
const FRACTURE=[2260.,3980.,4380.,5560.,8250.,0.,0.,4930.]
const WALK=[164.,91.,89.,179.,129.]
const BODY=[49.,34.,64.,33.,36.]
const DUEL=[105.,96.,112.,132.,108.,.0,.0,127.]
const COLOR=[3,3,0,4,0,0,0,1]
var a
var serial:=0
var pacing=RandomNumberGenerator.new()
var next_windup:=0.

func new_run(game):
	a=game
	serial=0
	# Spark counts and loot variations must not change enemy timing.
	pacing.seed=randi()
	next_windup=.0

func create(i:int,kind:int,delta:Vector2,chief:bool):
	var h=CHIEF_HEALTH[i] if chief else [545.,704.,0.,496.,1020.][kind]*(1.+[.0,.29,.31,.49,.73,.0][i])
	h*=1.+a.ascension*.55
	var p:Vector2=a.centers[i]+delta
	var dir=p.direction_to(a.centers[i]) if delta!=Vector2.ZERO else Vector2.LEFT
	var m={"room":i,"kind":kind,"p":p,"home":p,"hp":h,"max":h,"boss":chief,"dir":dir,
		"waypoint":p,"buckler":kind==LANCER,"routing":.0,"glance":.0,
		"flank_goal":Vector2.ZERO,"bypass":.0,"drill":.0,"flank":1. if serial%2 else -1.,
		"id":serial,"phase":-1.,"target":p,"wait":.52+fposmod(serial*.31,.86),
		"hit":0.,"speed":0.,"seed":serial*1.732,"push":Vector2.ZERO,"cycle":0,
		"stun":0.,"pattern":0,"stride":fposmod(serial*.367,1.),"motion":.0,
		"enraged":false,"crack":.0,"vow":false,"vowed":0,"broken":.0,"recovery":.0,"entered":false,
		"speed_vec":Vector2.ZERO,"arrival":.0,"trails":[],"connected":false}
	serial+=1
	a.enemies.append(m)
	return m

func populate():
	# One clear line of approach per bridge. Leave a path to the throne
	# between the guard lances, and room around the Choir's pipe furnace.
	if not a.cleared[0]:
		a.active[0]=true
		create(0,CHIEF,Vector2(165,-24),true)
		# Two distinct approaches leave the first parry and the bite
		# readable. The caster can draw a line down the open north aisle.
		create(0,JAW,Vector2(235,96),false)
		create(0,CASTER,Vector2(23,-168),false)
		a.drop(a.snap_floor(Vector2(332,116)),0,false)
	if not a.cleared[1]:
		create(1,CHIEF,Vector2(9,-57),true)
		create(1,SPINDLE,Vector2(-223,1),false)
		create(1,SPINDLE,Vector2(219,7),false)
		create(1,JAW,Vector2(46,111),false)
	if not a.cleared[2]:
		create(2,CHIEF,Vector2(22,-66),true)
		create(2,CASTER,Vector2(-211,-19),false)
		create(2,CASTER,Vector2(201,30),false)
		create(2,LANCER,Vector2(-59,119),false)
	if not a.cleared[3]:
		create(3,CHIEF,Vector2(-22,-81),true)
		create(3,LANCER,Vector2(31,130),false)
		create(3,JAW,Vector2(-188,18),false)
		create(3,SPINDLE,Vector2(205,19),false)
	if not a.cleared[4]:
		create(4,CHIEF,Vector2(0,-82),true)
		create(4,LANCER,Vector2(-182,60),false)
		create(4,LANCER,Vector2(182,60),false)

	# A route can visit several courts before completing any one of
	# them. Restore living rosters alongside rewards to avoid duplicate loot.
	for room in a.survivors:
		if a.cleared[room] or room==a.WRECK:continue
		for i in range(a.enemies.size()-1,-1,-1):
			if a.enemies[i].room==room:a.enemies.remove_at(i)
		for state in a.survivors[room]:
			var m=create(room,state[0],state[1],state[0]==CHIEF)
			m.hp=clampf(state[2],1.,m.max)
			m.enraged=state[3]
			m.vowed=int(state[4]) if state.size()>4 else 0
			if m.kind==LANCER and state.size()>5:m.buckler=state[5]
			if m.boss and state.size()>6:m.inscribed=state[6]
			if m.enraged and m.room==4:
				m.mantle=1.5
				m.cycle=1

func footing(room:int,q:Vector2)->Vector2:
	var r=a.floors[room]
	var foot=a.plane(a.grid(q).clamp(r.position,r.end))
	var clear=a.clear_bases(foot)
	if clear==foot:return foot
	var stop=a.plane(a.grid(clear).clamp(r.position,r.end))
	if stop.distance_squared_to(a.clear_bases(stop))<.000021:return stop
	# A pedestal crossed the edge of this court. Take the nearest clear
	# patch on the way in, without passing a creature through a column.
	var home:Vector2=a.centers[room]
	var inbound=stop.direction_to(home)
	var bad=stop
	for j in 18:
		var step=stop+inbound*(j+1)*9.
		if step.distance_squared_to(a.clear_bases(step))>.000021:
			bad=step
			continue
		for i in 7:
			var mid=(bad+step)*.5
			if mid.distance_squared_to(a.clear_bases(mid))<.000021:step=mid
			else:bad=mid
		return step
	return home

static func ray(heading:Vector2)->Vector2:
	return (heading*DIRECT).normalized()*FLAT

static func facing(heading:Vector2)->Vector2:
	return Vector2.from_angle(roundf((heading*DIRECT).angle()*8./PI)*PI/8.)*FLAT

static func along(p:Vector2,q:Vector2,t:float)->Vector2:
	return p+((q-p)*DIRECT).limit_length(t)*FLAT

static func kind_of(m)->int:
	if m.boss:
		var list=CHIEF_SEQUENCES[m.room]
		if m.enraged and m.room==4:list=[SLAM,DIVE,BITE,VOLLEY,THORNS,BITE]
		return list[m.cycle%list.size()]
	if m.kind==CASTER:return VOLLEY
	if m.kind==LANCER:return LANCE
	if m.kind==SPINDLE:return DIVE
	return BITE

static func reach(m,pattern:int)->float:
	if m.kind==JAW:return HUNT.reach(m)
	match pattern:
		THORNS:return 427.
		VOLLEY:return 472. if m.boss else 345.
		SLAM:return 243.
		LANCE:return 192.
		DIVE:return 365. if m.boss else 246.
		_:return 218. if m.room==4 and m.boss else 173. if m.boss else 139.

static func radius(m)->float:
	if m.kind==JAW:return HUNT.RADIUS
	match m.pattern:
		THORNS:return THORN_RADIUS
		SLAM:return 143. if m.room==4 else 163.
		LANCE:return 29.
		DIVE:return 62. if m.boss else 36.
		_:return 92. if m.boss else 64.

static func is_sweep(m)->bool:
	return m.boss and m.room==4 and m.pattern==BITE

static func uses_blade(m)->bool:
	return is_sweep(m) or m.pattern==LANCE or (m.room==4 and m.pattern==SLAM)

static func fan(m):
	var count=[2,2,2,3,3][m.room] if m.boss else 0
	var arc=.293 if m.room==3 else .232
	var dir=(m.aim*DIRECT).normalized()
	var paths=[]
	for i in range(-count,count+1):paths.append(dir.rotated(i*arc)*FLAT)
	return paths

func aim_at(m):
	var aim=a.hero+a.velocity.limit_length(182.)*(.142 if m.boss else .087)
	var dir=m.p.direction_to(aim)
	if dir!=Vector2.ZERO:m.dir=dir
	var axis=ray(m.dir)
	var start=m.p+axis*a.prop_distance(m.p,axis,minf(43. if m.boss else 37.,a.ground_distance(aim,m.p)*.55))
	if m.get("falcon",false):m.perch=a.ground_distance(aim,start)
	if m.has("spans") and m.socket.is_equal_approx(start) and m.aim.is_equal_approx(axis) and m.pattern==VOLLEY and m.phase>0.:return
	m.aim=axis
	m.socket=start
	m.rays=fan(m)
	m.spans=[]
	# The warning stops at the same piece of masonry that will catch
	# this projectile. Avoid recomputing a stationary fan every tick.
	var flight=(356. if m.boss else a.firebird.SPEED if m.get("falcon",false) else 391.)*1.83
	for course in m.rays:
		m.spans.append(a.prop_distance(m.socket,course,flight))

# A blocked approach is a reason to take a step around the pedestal.
# Search for one visible waypoint with a second clear line to the player.
# Recheck only during pursuit, never after showing an attack warning.
func route(m,dt:float,distance:float,pattern:int)->bool:
	m.glance-=dt
	if m.routing>.0:
		m.routing-=dt
		if m.p.distance_squared_to(m.waypoint)<144.:m.routing=.0
		if m.routing<=.0:m.glance=.0
	if m.glance>.0 and m.wait>.0:return m.routing>.0
	m.glance=.139
	var heading=(a.hero-m.p)
	if heading.length_squared()<1.:return false
	if pattern==THORNS or a.prop_distance(m.p,heading,1.)>=.9999:
		m.routing=.0
		return false
	if m.routing>0.:
		m.wait=maxf(.082,m.wait)
		return true
	var direction=(heading*DIRECT).normalized()
	var best=-INF
	var point:Vector2=m.p
	var side=1. if m.id%2 else -1.
	var width=clampf(distance*.65,106.,224.)
	for i in [3,-3,1,-1,2,-2,4,-4,5,-5,6,-6,7,-7,8]:
		var aim=direction.rotated(i*side*PI/8.)
		var mark=a.vows.fence(m.room,m.p,aim*FLAT,width)
		var walk=a.ground_distance(mark,m.p)
		if walk<27.:continue
		var second=a.ground_distance(a.hero,mark)
		var clear=a.prop_distance(mark,a.hero-mark,1.)>.999
		var score=-second-walk*.43+(.0 if clear else -462.)
		if score>best:
			point=mark
			best=score
	if best==-INF:
		m.glance=.22
		m.wait=maxf(.21,m.wait)
		return false
	m.waypoint=point
	m.routing=minf(.93,.14+m.p.distance_to(point)/118.)
	return true

# The spear's point and a caster's muzzle must both have room. Check
# on the ground plane, before telegraphing, never retarget a locked blow.
func screened_by(m,p:Vector2):
	var to=(a.hero-p)*DIRECT
	var span=to.length()
	if span<52.:return null
	var axis=to/span
	var best=span-21.
	var front=null
	for other in a.enemies:
		if other.room!=m.room or other.hp<=.0 or other.arrival>a.GATE.FORMED or is_same(m,other):continue
		if other.phase>.43 and other.phase<.65 and other.pattern==DIVE:continue
		var b=(other.p-p)*DIRECT
		var reach=b.dot(axis)
		if reach<=12. or reach>=best:continue
		var width=BODY[other.kind]+(6. if m.kind==CASTER else 13.)
		if absf(b.cross(axis))>=width:continue
		front=other
		best=reach
	return front

func outflank(m,dt:float,distance:float,pattern:int)->bool:
	m.drill=maxf(.0,m.drill-dt)
	m.bypass=maxf(.0,m.bypass-dt)
	if distance>reach(m,pattern)+177. or m.routing>.0:
		m.bypass=.0
		return false
	if m.bypass>.0 and m.p.distance_squared_to(m.flank_goal)>13.*13.:return true
	m.bypass=.0
	# Outside striking distance we can reuse the previous free lane briefly.
	if m.drill>.0 and (m.wait>.0 or distance>reach(m,pattern)):return false
	m.drill=.137
	var b=screened_by(m,m.p)
	if b==null:return false
	var offset=(b.p-m.p)*DIRECT
	var length=offset.length()
	var axis=offset/length
	var room=BODY[b.kind]+BODY[m.kind]+14.
	var lean=asin(clampf(room/length,.0,.986))
	var stride=clampf(sqrt(maxf(.0,length*length-room*room))+44.,99.,211.)
	var best=-INF
	var bearing=m.flank
	var target=m.p
	# Work round the tangent of the foremost ally. Prefer the same side
	# over several steps, but allow a switch at a balustrade or pillar.
	for signum in [m.flank,-m.flank]:
		for more in [.0,.49,1.08]:
			var course=axis.rotated(signum*(lean+more))
			var candidate=a.vows.fence(m.room,m.p,course*FLAT,stride)
			var travel=a.ground_distance(m.p,candidate)
			if travel<33.:continue
			var reach_hero=a.ground_distance(candidate,a.hero)
			var clear=screened_by(m,candidate)==null and a.visible_line(candidate,a.hero)
			var score=(124. if clear else .0)-reach_hero*.63+travel*.41-more*29.
			if signum==m.flank:score+=31.
			if reach_hero<space(m):score-=77.
			if score>best:
				best=score
				target=candidate
				bearing=signum
			if clear and travel>=stride*.91:break
	if best==-INF:
		# A completely boxed-in attacker yields and tries the other side.
		m.wait=maxf(.16,m.wait)
		m.flank=-m.flank
		return true
	m.flank_goal=target
	m.flank=bearing
	m.bypass=minf(.521,.079+a.ground_distance(m.p,target)/192.)
	return true

func lock_lane(m):
	var d=a.ground_distance(m.p,a.hero)
	m.start=m.p
	m.aim=facing(m.dir) if m.pattern==LANCE else ray(m.dir)
	var lunge:float
	if m.pattern==LANCE:
		lunge=clampf(d-110.,.0,66.)
		m.landing=a.vows.fence(m.room,m.p,m.aim,lunge)
		m.target=m.landing+m.aim*a.prop_distance(m.landing,m.aim,140.)
	else:
		lunge=minf(d+(162. if m.boss else 105.),475. if m.boss else 287.)
		# A glancing line can carry the wingtip past a pier where a
		# direct dive would stop on top of the player. Keep the player's
		# position inside the marked lane for any change of bearing.
		var head=m.aim*DIRECT
		var allowance=asin(clampf((radius(m)-2.)/maxf(d,1.),.0,.62))
		var best=-INF
		for fraction in [.0,.41,-.41,.84,-.84]:
			var course=head.rotated(allowance*fraction)*FLAT
			var goal=a.vows.fence(m.room,m.p,course,lunge)
			var travel=a.ground_distance(m.p,goal)
			var room=a.ground_distance(goal,a.hero)
			var near=Geometry2D.get_closest_point_to_segment(a.hero*DIRECT,m.start*DIRECT,goal*DIRECT)
			var contact=near.distance_to(a.hero*DIRECT)<radius(m)
			var weight=travel+(.0 if contact else -183.)+(.0 if room>=space(m) else -69.)-absf(fraction)*7.
			if weight>best:
				best=weight
				m.aim=course
				m.landing=goal
			if contact and room>=space(m) and travel>=d:break
		m.dir=m.aim.normalized()
		m.target=m.landing
		m.retrace=a.ground_distance(m.target,a.hero)<space(m) and d>space(m)*.65

func roots(m):
	# A gap the width of the duelist is always kept between outer thorns.
	m.target=footing(m.room,a.hero+a.velocity.limit_length(182.)*.19)
	m.thorns=[m.target]
	var rim=[2,4,3,4,5][m.room]
	var radius_ring=196. if m.room==4 else 179.
	for n in rim:
		var phi=m.seed*.3+m.cycle*.76+n*TAU/rim
		var point=m.target+Vector2.from_angle(phi)*radius_ring*FLAT
		if point.distance_to(footing(m.room,point))<5.:m.thorns.append(point)

static func cadence(m)->float:
	# The exhibit and the fight use one set of time signatures.
	var seconds=[.89,1.12,1.36,.96,1.05][m.kind]
	match m.pattern:
		THORNS:seconds=1.48 if m.room!=0 else 1.59
		VOLLEY:seconds=1.13 if m.boss else 1.31 if m.get("falcon",false) else 1.08
		LANCE,DIVE:
			if m.boss:seconds=1.24
			elif m.kind==SPINDLE and m.get("skein",false):seconds=1.13
		SLAM:seconds=1.54
		BITE:
			if m.kind==JAW:seconds=.89+.267*m.pounce
			elif is_sweep(m):seconds=1.33
	return seconds*.873 if m.enraged else seconds

func commit(m):
	m.pattern=kind_of(m)
	m.bypass=.0
	m.routing=.0
	m.glance=.0
	m.retrace=false
	m.cycle+=1
	m.phase=.0
	m.connected=false
	m.trails.clear()
	m.start=m.p
	m.landing=m.p
	if a.hero!=m.p:m.dir=m.p.direction_to(a.hero)
	m.aim=facing(m.dir)
	m.target=m.p+m.aim*94.
	match m.pattern:
		THORNS:
			roots(m)
		VOLLEY:
			if m.kind==CASTER:m.falcon=a.firebird.chosen(m,a.ground_distance(m.p,a.hero))
			aim_at(m)
		LANCE,DIVE:
			lock_lane(m)
			if m.kind==SPINDLE:a.silk.spool(m)
		SLAM:
			m.target=m.p+m.aim*184. if m.room==4 else footing(m.room,m.p+m.aim*108.)
		BITE:
			if m.kind==JAW:HUNT.aim(a,m)
			elif is_sweep(m):
				m.target=m.p
			elif m.boss and m.room==2:m.target=footing(m.room,m.p+m.aim*108.)
			else:
				m.target=along(m.p,a.hero,156. if m.boss else 138.)
				var length=a.ground_distance(m.p,m.target)
				var axis=ray(m.target-m.p)
				m.landing=a.vows.fence(m.room,m.p,axis,maxf(.0,length-(72. if m.boss else 56.)))
				m.target=m.p+axis*a.prop_distance(m.p,axis,length)
	m.duration=cadence(m)
	m.speed_vec=Vector2.ZERO
	m.push=Vector2.ZERO
	next_windup=.347 if m.boss else .263
	a.mix.warning(m)

func power(m):
	var points=CHIEF_DMG[m.room] if m.boss else ([52.,50.,.0,42.,66.][m.kind]+m.room*6.)
	return roundf(points*(1.+a.ascension*.235))

func trailing()->bool:
	# A well-timed escape still counts if the blow would have landed on
	# the place the player just left. Ignore early rolls and nearby misses.
	return a.dash>0. and not a.dodged and a.takeoff.is_finite()

func test_circle(m,at:Vector2,r:float):
	if a.ground_distance(a.hero,at)<r:
		impact(m)
	elif trailing() and a.ground_distance(a.takeoff,at)<r:
		a.perfect_step(a.takeoff)

func crosses(p:Vector2,q:Vector2,r:float,target:Vector2=a.hero)->bool:
	var first=p*DIRECT
	var last=q*DIRECT
	var foot=target*DIRECT
	var nearest=Geometry2D.get_closest_point_to_segment(foot,first,last)
	if foot.distance_squared_to(nearest)<r*r and a.visible_line(nearest*FLAT,target):return true
	if trailing():
		var echo=a.takeoff*DIRECT
		var point=Geometry2D.get_closest_point_to_segment(echo,first,last)
		if echo.distance_squared_to(point)<r*r and a.visible_line(point*FLAT,a.takeoff):a.perfect_step(a.takeoff)
	return false

func impact(m):
	if m.connected:return
	m.connected=true
	a.damage(power(m),m.p.direction_to(a.hero),m)

func bolt(m,origin:Vector2,release:Vector2,d:Vector2,speed:float,lifetime:float):
	var color_id=COLOR[m.room] if m.boss else 0
	var damage=roundf(power(m)*(.74 if m.boss else 1.))
	a.shots.append({"p":origin,"v":d*speed,"len":lifetime,"age":.0,"foe":true,
		"id":m.room,"ink":color_id,"damage":damage,"source":release,"caster":m,
		"offset":release-origin+Vector2(0,42),"from":origin})
	var h:=origin.y-release.y
	var s=a.shots[-1]
	# Looking up the deck, the downward arc foreshortens a shaft. Spread
	# that drop over enough time that the point never moves backwards.
	if m.room==a.WRECK:
		s.glide=maxf(.206,1.98*s.v.dot(s.offset)/maxf(1.,s.v.length_squared()))
	if h>a.firebird.REACH:
		# Invert the smoothstep in shot_tip once at launch. An overhead
		# shot can only meet a body after it reaches the top of the hood.
		var fall:float=(h-a.firebird.REACH)/(h-42.)
		s.overhead=s.get("glide",.206)*(.5-sin(asin(1.-2.*fall)/3.))

func fire(m):
	# An offscreen enemy has no painted pose. Evaluate the release joint at
	# the contact mark even if the last rendered frame was in anticipation.
	var pose=m.duplicate(false)
	pose.phase=CONTACT
	a.bestiary.pose(pose,a.time-(m.phase-CONTACT)*m.duration)
	var release=m.p+pose.muzzle
	if m.get("falcon",false):
		bolt(m,m.socket,release,m.rays[0],a.firebird.SPEED,1.83)
		a.firebird.loose(m,a.shots[-1])
		return
	for dir in m.rays:
		bolt(m,m.socket,release,dir,356. if m.boss else 391.,1.83)
	a.sparks(release,a.HUES[m.room] if m.boss else a.RED,7,.55,m.aim)
	a.sound("spit",-9.,.91 if m.boss else 1.08,m.p)

func release(m):
	if m.kind==JAW:return # Contact and landing have separate marks in HUNT.
	if m.pattern==VOLLEY:
		fire(m)
		return
	if m.pattern==THORNS:
		for index in m.thorns.size():
			var q:Vector2=m.thorns[index]
			var key="spine%d_%d"%[m.room,(m.cycle+index)%3]
			test_circle(m,q,THORN_RADIUS)
			a.effects.append({"type":"thorn","p":q,"t":.0,"len":.657,"key":key,"c":a.HUES[m.room]})
			a.ring_fx(q,a.RED,THORN_RADIUS,.33)
			a.sparks(q-Vector2(0,30),a.HUES[m.room],7)
		a.sound("roots",-8.,.9+.047*m.room,m.p)
		return
	if m.pattern in [DIVE,LANCE] or is_sweep(m):
		if m.pattern==DIVE:
			a.drift.sweep(m.landing,m.aim,137.,1.3)
			a.ring_fx(m.landing,a.HUES[m.room],radius(m)*1.57,.33)
			a.sparks(m.landing,a.HUES[m.room],12,.74,m.aim)
		return
	var size=radius(m)
	test_circle(m,m.target,size)
	a.ring_fx(m.target,a.RED,size,.32)
	a.sparks(m.target,a.GOLD if m.room==2 else a.RED,14)
	if m.pattern==SLAM:
		a.drift.sweep(m.target,Vector2.ZERO,1.29*size,1.72,.0,true)
		# The force comes from the struck flag, leaving space between spokes.
		var count=10 if m.room==4 else 8
		for i in count:
			var dir=Vector2.from_angle((i+.5)*TAU/count+(m.cycle%3)*.255)*FLAT
			bolt(m,m.target,m.target-Vector2(0,8),dir,249.,1.73)
		a.effects.append({"type":"rift","p":m.target,"t":.0,"len":1.55,"c":a.GOLD,"val":size,"angle":m.aim.angle()})
		a.effects.append({"type":"flash","p":m.target,"t":.0,"len":.241,"c":a.GOLD,"val":1.36})
		if a.ground_distance(a.hero,m.target)<280.:a.shake=maxf(a.shake,3.8)
	a.sound("hammer" if m.pattern==SLAM else "hit",-7. if m.pattern==SLAM else -10.,.91,m.target)

func blade_segment(m,probe:Array,p:Vector2,u:float,offset:float,paint:bool):
	var grip:Vector3=probe[0]
	var edge:Vector3=probe[1]
	var hilt=p+Vector2(grip.x,grip.y)
	var tip=p+Vector2(edge.x,edge.y)
	if paint:
		m.trails.append([tip-Vector2(0,edge.z),hilt-Vector2(0,grip.z),u])
		if m.trails.size()>19:m.trails.pop_front()
	if m.connected:return
	var body=a.hero
	if a.parry.slice>.0 and (m.pattern==LANCE or is_sweep(m)):
		var dt=clampf(a.parry.slice-offset,.0,a.parry.slice)
		var phase=a.swords.progress(a.parry.prior,dt)
		body=a.parry.footstep(phase,dt/a.parry.slice)
		if a.parry.bind_blades(m,hilt,grip.z,tip,edge.z,p,u,phase,body):return
	if u<.48:return
	# A raised weapon can pass above a head. Clip to the player's height
	# before sweeping its horizontal segment against the body capsule.
	var h=107.
	if minf(grip.z,edge.z)>h:return
	var high=inverse_lerp(grip.z,edge.z,h) if absf(grip.z-edge.z)>.001 else .0
	var left=hilt
	var right=tip
	if grip.z>h:left=hilt.lerp(tip,high)
	if edge.z>h:right=hilt.lerp(tip,high)
	var width=radius(m) if m.pattern==LANCE else 28. if is_sweep(m) else 36.
	if crosses(left,right,width,body):
		impact(m)
		a.sparks(a.hero-Vector2(0,61),a.RED,8,.78,(tip-hilt).normalized())

func test_blade(m,before:float,old:Vector2):
	# Sample the same instants on every display. The outer edge moves
	# several pixels per sample, so use a second probe between drawings
	# only while two blades are actually approaching each other.
	var meeting=a.parry.slice>.0 and (m.pattern==LANCE or is_sweep(m)) and not m.connected
	var first=maxi(floori(before*500.+.000001)+1,195 if m.pattern==LANCE and meeting else 240)
	var last=mini(379,floori(m.phase*500.+.000001))
	for i in range(first,last+1):
		var paint=i>=240 and i%2==0
		if not paint and not meeting:continue
		var u=i*.002
		var offset=(m.phase-u)*m.duration
		var point=old.lerp(m.p,inverse_lerp(before,m.phase,u))
		blade_segment(m,a.bestiary.royal_probe(m,u,a.time-offset),point,u,offset,paint)
		if m.phase<.0:return

static func approach_phase(kind:int,pattern:int,phase:float)->float:
	if kind==JAW:return HUNT.travel(phase)
	if pattern==DIVE:return smoothstep(.445,.647,phase)
	return smoothstep(.465 if pattern==LANCE else .362,.615,phase)

func attack(m,dt:float):
	var old:Vector2=m.p
	var before=m.phase
	m.phase+=dt/m.duration
	if m.pattern==VOLLEY and before<.35:aim_at(m)
	if m.start!=m.landing and before<.667:
		var progress=approach_phase(m.kind,m.pattern,m.phase)
		var next=m.start.lerp(m.landing,progress)
		if m.pattern==DIVE:
			m.p=next
		else:
			# A bite carries the jaw forward, never the animal's
			# whole ribcage through a player who stepped in early.
			var shift=(next-m.p)*DIRECT
			var to=(a.hero-m.p)*DIRECT
			var axis=to.normalized()
			var excess=shift.dot(axis)-maxf(.0,to.length()-space(m)*(.94 if m.boss else .82))
			if excess>.0 and a.dash<=.0:
				next=m.p+(shift-excess*axis)*FLAT
			m.p=footing(m.room,next)
	if m.pattern==DIVE and m.get("retrace",false) and m.phase>=.667:
		# An edge too narrow to fly through leaves a brief opening as
		# the attacker banks back over the already cleared approach.
		m.p=m.landing.lerp(m.start,smoothstep(.668,.977,m.phase))
	if m.kind==JAW:HUNT.attack(a,m,before,old)
	if uses_blade(m):
		test_blade(m,before,old)
		if m.phase<.0:return
	if m.pattern==DIVE and not m.connected and m.phase>=.445 and before<=.65:
		if crosses(old,m.p,radius(m)):impact(m)
	if m.get("falcon",false) and before<.411 and m.phase>=.411:
		a.sound("flight",-6.8,.96+.038*cos(m.seed),m.p,2)
	if before<.455 and m.phase>=.455:
		if m.pattern==DIVE:a.sound("dash",-12.,1.4 if m.kind==SPINDLE else .75,m.p)
		if uses_blade(m):a.sound("slash",-9.,.64 if m.boss else 1.22,m.p)
	if before<CONTACT and m.phase>=CONTACT:
		var first=a.shots.size()
		release(m)
		# Only travel during the part of this frame after release.
		# Otherwise the fast bolt is already clear of the wrist
		# when the first contact pose is presented.
		for i in range(first,a.shots.size()):
			a.shots[i].launch_at=clampf((CONTACT-before)*m.duration,.0,dt)
	if m.phase>=1.:
		m.phase=-1.
		m.wait=(.33 if m.boss else .72)+pacing.randf()*.271
		m.recovery=.173
		m.trails.clear()
		if m.kind==SPINDLE:m.wait+=.48

func turn(m,dir:Vector2,dt:float,rate:float):
	if dir==Vector2.ZERO:return
	if m.dir==Vector2.ZERO:m.dir=dir.normalized()
	else:m.dir=m.dir.rotated(clampf(m.dir.angle_to(dir),-dt*rate,dt*rate)).normalized()

func footwork(m,distance:float,pattern:int,dt:float):
	var heading=((a.hero-m.p)*DIRECT).normalized()
	var zone=reach(m,pattern)
	var side=1. if m.id%2 else -1.
	var flow=heading
	var speed=WALK[m.kind]
	if m.boss:
		speed=[89.,141.,84.,133.,113.][m.room]*(1.18 if m.enraged else 1.)
	var angle=sin(a.time*2.7+m.seed)
	if m.kind==CASTER or (m.boss and m.room==1):
		if distance<149.:flow=-heading*.78
		elif distance<zone*.82:flow=heading.orthogonal()*(.51+.16*angle)*side
		else:flow=heading.rotated(angle*.21)
	elif m.kind==SPINDLE:
		if distance<115. and m.wait>.12:flow=(-heading*.7+heading.orthogonal()*.71*side)
		else:flow=heading.rotated(side*.63+angle*.36)
	elif m.kind==JAW:
		# Hunt the flanks of the duelist. Close the angle for the lunge.
		var wrap=clampf((distance-98.)/142.,.0,.62)
		flow=heading.rotated(side*wrap)
		if distance<71.:flow=heading.orthogonal()*.38*side-heading*.27
	elif distance<minf(120.,zone*.58):
		flow=heading.orthogonal()*side*(.35+.15*angle)
		if distance<63.:flow-=heading*.32
	if m.routing>0. or m.bypass>.0:
		var passing=m.routing<=.0
		var mark=m.flank_goal if passing else m.waypoint
		flow=((mark-m.p)*DIRECT).normalized()
		speed=maxf(speed,162. if passing else 158.)
		heading=flow.lerp(heading,.44 if passing else .29).normalized()
	# Keep the middle of the duel legible. The court gathers around the
	# marked cut and looks for an open flank until the letter is answered.
	var call=a.vows.active
	if not m.boss and call.has("mirror") and call.room==m.room and not call.dealt:
		var frame=a.vows.unsent.perimeter(m,call)
		if frame!=Vector2.ZERO:
			flow=frame
			heading=((a.hero-m.p)*DIRECT).normalized()
			speed=WALK[m.kind]
	if m.stun>.0 or m.recovery>.0:flow=Vector2.ZERO
	turn(m,heading*FLAT,dt,7.36 if m.boss else 10.1)
	m.speed_vec=m.speed_vec.move_toward(flow.limit_length(1.)*speed,dt*719.)
	var step=dt*m.speed_vec*FLAT
	m.p+=a.glide(m.p,step,a.solids(m.p))

func patrol(m,dt):
	# A court seen from a bridge should already be inhabited. The opening
	# encounter still waits for the first input in a readable composition.
	if m.room==0 and not m.entered:return
	if m.p.distance_squared_to(a.hero)>1260.*1260.:return
	var u=a.time*(.68 if m.boss else .91)+m.seed
	var aim=Vector2(78.*sin(u*.73),43.*cos(u))
	aim*=.26 if m.boss else 1.
	var toward=footing(m.room,m.home+aim)
	var v=m.p.direction_to(toward)*minf(m.p.distance_to(toward)*1.44,42.)
	if m.p.distance_to(a.hero)<582. or m.boss:
		turn(m,m.p.direction_to(a.hero),dt,3.8)
	else:turn(m,v,dt,3.)
	m.p+=v*dt

static func space(m)->float:
	return DUEL[m.room] if m.boss else 27.+BODY[m.kind]

func approach(p:Vector2,v:Vector2)->Vector2:
	# Leave room between the fighter's shoulder and the enemy's body.
	# Suppress only the inward component of a step. Backing out and
	# strafing remain immediate even while pressed against two enemies.
	if v==Vector2.ZERO:return v
	if a.cleared[a.region]:return a.post.avoid(p,v)
	var shift=v*DIRECT
	for m in a.enemies:
		if m.room!=a.region or m.hp<=0. or m.arrival>a.GATE.FORMED:continue
		if m.pattern==DIVE:
			if m.room==a.WRECK:
				if m.verb==a.storm.SWOOP and m.action_time>=m.delay and m.action_time<m.delay+m.span:continue
			elif m.phase>=.41 and m.phase<.667:continue
		var to=(m.p-p)*DIRECT
		var gap=space(m)
		if to.length_squared()>(gap+34.)*(gap+34.):continue
		var d=to.length()
		if d<.01:continue
		var axis=to/d
		var advance=axis.dot(shift)
		var room=maxf(.0,d-gap)
		if advance>room:shift-=(advance-room)*axis
	return shift*FLAT

func give_room(m,dt):
	if a.dash>.0:return
	var away=(m.p-a.hero)*DIRECT
	var room=space(m)
	# The approach solver has already left the required space. A larger
	# second clearance here would push a stationary opponent backward
	# every frame while the player simply held the stick towards them.
	var edge=room+.63 if m.get("resolving",false) else room-.47
	if away.length_squared()>=edge*edge:
		m.resolving=false
		return
	m.resolving=true
	var gap=room+4.3
	var dir=away.normalized() if away!=Vector2.ZERO else -ray(m.dir)*DIRECT
	# A landing, knockback or guard break can leave the feet crossed.
	# Absorb the overlap over a few steps without pushing the player.
	var squeeze=gap-away.length()
	var amount=minf(273.*dt,squeeze*(1.-exp(-dt*12.7)))
	var next=footing(m.room,m.p+dir*FLAT*amount)
	if a.ground_distance(next,a.hero)<gap-squeeze+.37*amount:
		for side in [-1,1]:
			var around=footing(m.room,m.p+dir.rotated(side*.98)*FLAT*amount)
			if a.ground_distance(around,a.hero)>a.ground_distance(next,a.hero):next=around
	m.p=next
	if a.ground_distance(next,a.hero)>room+.04:m.resolving=false

func avoid(m,dt):
	for b in a.enemies:
		if b.room!=m.room or b.hp<=0 or b.arrival>a.GATE.FORMED or is_same(b,m):continue
		var offset=(m.p-b.p)*DIRECT
		var space=9.+BODY[m.kind]+BODY[b.kind]
		if offset.length_squared()>space*space:continue
		var dir=offset.normalized() if offset!=Vector2.ZERO else Vector2.from_angle(m.seed)
		var rate=5.1 if m.boss else 9.6
		m.p+=dir*FLAT*minf(188.,(space-offset.length())*rate)*dt

func enter(m):
	m.entered=true
	m.wait=.22+fposmod(m.seed,.63)
	if m.boss and m.room!=0:m.wait=.59
	# Give the first sword chain room to finish before the first volley.
	if m.kind==CASTER and m.room==0 and a.ascension==0:m.wait=2.24

# Distance between two landings of the same foot. The travel of the
# planted heel must equal the ground covered during the support phase.
static func stride_length(m)->float:
	match m.kind:
		JAW:return 35.5/.59
		CASTER:return 38./.59
		LANCER:return .72*47./.59
		SPINDLE:return 79.
		_:
			match m.room:
				0:return 43./.65
				2:return 42./.67
				3:return 47./.55
				4:return 1.09*47./.59
				_:return 88.

func motion(m,old:Vector2,dt:float):
	var travel:float=a.ground_distance(m.p,old)
	m.speed=clampf(travel/maxf(.004,dt)/108.,0.,1.)
	m.motion=move_toward(m.motion,m.speed,dt*7.)
	if travel<.0001:return
	var axis=(m.p-old)*DIRECT/travel
	if m.motion<.16 or not m.has("track"):m.track=axis
	else:m.track=m.track.lerp(axis,1.-exp(-dt*29.))
	if m.phase<.0:
		# Shorter, lower steps for a patrol. Changing the distance and
		# amplitude together avoids creeping through a planted contact.
		m.stride=fposmod(m.stride+travel/(stride_length(m)*maxf(.39,m.motion)),1.)

func landing_space(room:int,kind:int,p:Vector2):
	var gap=a.ground_distance(a.hero,p)-130.
	for m in a.enemies:
		if m.hp<=0. or m.room!=room:continue
		var safe=BODY[m.kind]+BODY[kind]+27.
		gap=minf(gap,a.ground_distance(m.p,p)-safe)
		if m.phase>=.0 and m.phase<.65:
			gap=minf(gap,a.ground_distance(m.landing,p)-safe)
	return gap

func choose_landing(room:int,kind:int,d:Vector2):
	# A summoning seal belongs on empty floor, clear of an enemy
	# already there and clear of the end of its committed lunge.
	var origin=footing(room,a.centers[room]+d)
	var best=origin
	var score=landing_space(room,kind,best)
	if score>=.0:return best
	for r in [82.,137.,195.,276.]:
		for i in 12:
			var p=origin+Vector2.from_angle(i*PI/6.+.38)*FLAT*r
			if not a.floors[room].has_point(a.grid(p)) or not a.supported(p):continue
			var weight=landing_space(room,kind,p)
			if weight>score:
				best=p
				score=weight
		if score>=.0:break
	return best

func summon(room:int,kind:int,d:Vector2):
	var point=choose_landing(room,kind,d)
	var m=create(room,kind,point-a.centers[room],false)
	m.arrival=a.GATE.DURATION
	enter(m)
	m.wait=1.38
	a.gates.chime(m)

func awaken(m):
	m.enraged=true
	if m.room==4:
		m.cycle=0
		m.wait=.0
		m.mantle=.0
		m.sun_window=1 if m.dir.y<=.0 else -1
		a.vows.crown.swivel(m,.0)
	match m.room:
		1:
			for side in [-1,1]:summon(1,SPINDLE,Vector2(213.*side,-32))
		2:summon(2,LANCER,Vector2(31,130))
		3:
			for side in [-1,1]:summon(3,JAW,Vector2(204.*side,-22))
		4:
			a.sound("hinge",-7.,.69,m.p,2)
		_:return
	a.ring_fx(m.p,a.HUES[m.room],232.,.64)
	a.sound("boss",-9.,.85,m.p)

# The hit box and warning end immediately. Hands have weight, so they
# still travel a short arc from that exact pose into the stagger.
func interrupt(m):
	m.released_pose=m.phase
	m.released_at=a.time
	m.connected=true
	m.phase=-1.
	m.trails.clear()
	m.speed_vec=Vector2.ZERO

# A single glass ward. Its angle follows the pose's left forearm.
# Losing it stops a thrust, even if the player came around the back.
func split_guard(m,from:Vector2,blade:bool,crit:bool):
	var toward=((from-m.p)*DIRECT).normalized()
	var body=facing(m.dir)*DIRECT
	var twist=a.bestiary.wrist_turn(m.phase)
	var blocked=blade and not crit and twist>-2 and body.rotated(twist*PI/8.).dot(toward)>.552
	# Sample this exact tick. The last visible pose may have been off
	# camera, or still carrying the shield on the side of the spear.
	a.bestiary.pose(m,a.time)
	var rim=m.p+m.rim
	m.buckler=false
	if m.broken<=.0:interrupt(m)
	m.broken=.433 if blocked else .59
	a.feats.breaks+=1
	a.sound("buckler",-6.,.94 if blocked else 1.08,rim,2)
	return [rim,.61 if blocked else (1.25 if blade else 1.)]

func stagger(m,amount:float,crit:bool,blade:bool,answer:bool):
	if not m.boss or m.hp<=0. or m.broken>0.:return
	# A returned blow carries through the guard. Rapid, shallow hits add
	# tension but can never chain-stun an enemy through a second opening.
	var threshold=FRACTURE[m.room]*(1.+a.ascension*.29)
	var weight=1.15 if crit and blade else .66 if blade else .41
	if blade and a.painter.weapon==a.CUT.KEEL:weight*=1.24
	m.crack=minf(1.,m.crack+amount*weight/threshold+(.57 if answer else .0))
	if m.crack<1.:return
	interrupt(m)
	m.broken=1.16
	a.feats.breaks+=1
	m.crack=.0
	a.pop(a.score_position(m,true)-Vector2(0,18),a.AQUA,"GUARD BREAK")
	a.effects.append({"type":"shatter","p":m.p-Vector2(0,71),"c":a.AQUA,"t":.0,"len":.67})
	a.sparks(m.p-Vector2(0,66),a.AQUA,20,1.05,Vector2.UP)
	a.sound("shatter",-5.,1.,m.p)

func tick(dt:float):
	a.vows.tick(dt)
	var preparing=0
	next_windup=maxf(.0,next_windup-dt)
	for m in a.enemies:
		if m.room!=a.WRECK and m.hp>0. and m.phase>=.0 and m.phase<CONTACT:preparing+=1
	var reinforcements=[]
	var veiled=false
	for m in a.enemies:
		if m.hp<=0.:continue
		var old=m.p
		m.hit=maxf(.0,m.hit-dt)
		if m.has("previous") and m.hit<.113:
			m.previous=move_toward(m.previous,m.hp/m.max,dt*1.39)
			if m.previous<=m.hp/m.max:m.erase("previous")
		m.stun-=dt
		m.recovery-=dt
		m.wait-=dt
		if m.room==a.WRECK:
			a.storm.flight(dt)
			if a.panel!="":break
			continue
		if m.arrival>0.:
			m.arrival=maxf(.0,m.arrival-dt)
			if m.arrival>a.GATE.FORMED:continue
		var distance=a.ground_distance(m.p,a.hero)
		if m.has("mantle"):
			veiled=m.room==a.region
			m.mantle=minf(2.,m.mantle+dt)
			if not m.vow and m.get("aloft",.0)>.0:m.aloft=maxf(.0,m.aloft-dt*378.)
		if m.broken>0.:
			m.broken=maxf(.0,m.broken-dt)
			if m.broken==.0:m.wait=.24
		elif m.arrival>.0:
			# No attack until the petals have settled. A solid body
			# can still be hit, stagger, slide and collide right away.
			pass
		elif m.phase>=.0:
			if not m.vow:attack(m,dt)
		elif not a.active[m.room] or distance>675. or a.region!=m.room:
			patrol(m,dt)
		else:
			if not m.entered:enter(m)
			var pattern=kind_of(m)
			var ready=m.wait<=.0 and m.stun<=.0 and next_windup<=.0 and preparing<2
			var circling=route(m,dt,distance,pattern)
			if not circling and not m.boss:circling=outflank(m,dt,distance,pattern)
			if not circling and ready and distance<=338. and a.vows.unsent.offer(m):
				next_windup=m.duration-.231
				preparing+=1
			elif not circling and ready and distance<=375. and a.vows.eligible(m):
				a.vows.begin(m)
				next_windup=.624
				preparing+=1
			elif not circling and ready and m.wait<=.0 and distance<=reach(m,pattern):
				commit(m)
				preparing+=1
			else:
				footwork(m,distance,pattern,dt)
		if m.phase<.0:
			if a.active[m.room] and m.room==a.region:avoid(m,dt)
			m.p+=m.push*dt
			m.push*=exp(-dt*12.)
			if m.p!=old:m.p=footing(m.room,m.p)
		else:m.push=Vector2.ZERO
		var withdrawing=m.phase>=.69 and m.pattern==DIVE and m.get("retrace",false)
		if a.active[m.room] and m.room==a.region and (m.phase<.0 or m.phase>=.69) and not withdrawing:
			if m.phase>=.69:
				avoid(m,dt)
				m.p=footing(m.room,m.p)
			give_room(m,dt)
		motion(m,old,dt)
		if m.has("mantle"):a.vows.crown.swivel(m,dt)
		if m.boss and m.room!=0 and not m.enraged and not m.vow:
			if m.room==4:
				# Complete a committed strike and honour the full opening
				# earned by a guard break before raising the mantle.
				if m.hp<=m.max*.59 and m.phase<.0 and m.broken<=.0:reinforcements.append(m)
			elif m.hp<m.max*.51:reinforcements.append(m)
		if a.panel!="":break
	a.vows.crown.dusk=move_toward(a.vows.crown.dusk,float(veiled),dt*(1.9 if veiled else .91))
	for m in reinforcements:awaken(m)
	for n in range(a.enemies.size()-1,-1,-1):
		if a.enemies[n].hp<=0:a.enemies.remove_at(n)

func body_hit(s,before:Vector2,elapsed:float,travelled:float)->bool:
	if s.has("falcon"):return a.firebird.crosses(s,before,elapsed)
	if s.has("overhead"):
		var air:float=s.overhead-(s.age-elapsed)
		if air>=travelled:return false
		if air>0.:before=before.lerp(s.p,air/travelled)
	return crosses(before,s.p,29.)

func missiles(dt:float):
	for i in range(a.shots.size()-1,-1,-1):
		var s=a.shots[i]
		if s.get("spent",false):
			a.shots.remove_at(i)
			continue
		var before=s.get("from",s.p)
		s.erase("from")
		var elapsed=dt
		if s.has("launch_at"):
			elapsed=maxf(.0,dt-s.launch_at)
			s.erase("launch_at")
		s.age=s.get("age",.0)+elapsed
		var travel=minf(s.len,elapsed)
		var shift=s.p+s.v*travel-before
		var percent=1.
		if s.has("halt"):
			s.p=s.halt
			s.len=.0
		else:
			if shift.length_squared()>.000001:percent=a.prop_distance(before,shift,1.)
			s.p=before+shift*percent
			s.len-=elapsed
		if s.foe:
			var hit=body_hit(s,before,elapsed,travel*percent)
			if hit:
				a.damage(s.damage,s.v,s.get("caster",s.get("glass",s.get("sender"))),s)
				a.sparks(a.shot_tip(s),a.RED,6,.58)
				s.len=.0
		else:
			var best=null
			var distance=INF
			for m in a.enemies:
				if not a.can_hit(m):continue
				var q=Geometry2D.get_closest_point_to_segment(m.p,before,s.p)
				if m.p.distance_to(q)>=36.+14.*int(m.boss):continue
				if not a.visible_line(q,m.p):continue
				var along_segment=before.distance_squared_to(m.p)
				if along_segment<distance:
					distance=along_segment
					best=m
			if best!=null:
				var reflected=s.get("returned",false)
				a.sound("spark",-11.,1.1 if reflected else .89,best.p)
				if a.skills[1] and s.has("spell"):a.blessings.sip(best,s.spell)
				a.strike(best,s.get("damage",144.),s.v.normalized(),a.AQUA if reflected else a.MAUVE,.46,reflected)
				s.len=.0
		# Collision and the visible fragment both end at the foot of solid
		# masonry. A flying spell may cross empty sky between two bridges.
		if percent<.99999 and s.len>.0:
			a.sound("spark",-14.,.69,s.p)
			a.sparks(s.p-Vector2(0,40),a.GOLD,4,.48)
			s.len=.0
		if s.len<=.0:
			if s.has("falcon"):a.firebird.break_up(s)
			a.shots.remove_at(i)
