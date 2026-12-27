extends "res://rainmaker.gd"

# A raid on the ship's yoke. The ray is rescued, never counted as a kill.
# Exactly three breakpoints, shared between health, armor and the chains.
const SCHEDULE=[SWOOP,SQUALL,SALVO,SQUALL,SWOOP,SALVO]
const REEL_TIME=.687
const HOME=Vector2(4.,-44.)
const MOORINGS=["foredeck","stern","mainsail"]
const LIMIT=[185.,222.,271.]
const SPEED=[.95,1.,1.156]
var origin:Vector2
var fade_from:Vector2
var sendoff:Vector2
var ending:=-1.
var wake:=.0

func _init(world):
	a=world

func reset():
	m=null
	origin=a.centers[a.WRECK]
	ending=-1.
	wake=.0
	shocks.clear()
	dropped.clear()
	ink.last=null

func attach(s):
	var id=MOORINGS.find(s.key)
	if id>=0:
		pins[id]=s.lamps[0][0]
		rig.heights[id]=s.p.y-pins[id].y

func lock_point()->Vector2:
	return ink.displaced(m)-Vector2(0,(m.altitude+48.)*m.scale)

func watch(dt:float):
	if ending>=0.:
		if m:release(dt)
	elif not m and not a.cleared[a.WRECK] and a.hero.distance_squared_to(origin)<791.*791.:
		m=a.spawn(a.WRECK,a.arena.CHIEF,HOME,true)
		var saved=a.survivors.get(a.WRECK,[])
		if saved and saved[0].size()>=3:
			m.hp=clampf(saved[0][2],1.,m.max)
		m.merge({"loose":missing(),"reel":.0,"clock":.0,"stroke":1.1,"scale":1.,"altitude":58.,
			"stroke_power":.72,"opacity":1.,"reward_glow":.0,"bank":.0,"pitch":.0,
			"charge":.0,"verb":-1,"which":0,"delay":.0,"span":.0,"launched":false,
			"clockwise":1.,"action_time":.0,"motion_time":.0,"rays":[],"marks":[]})
		m.enraged=m.loose>0
		m.cycle=m.loose
		m.dir=Vector2.DOWN
		m.p=a.arena.footing(a.WRECK,m.p)
	if m:
		for i in range(shocks.size()-1,-1,-1):
			shocks[i].age+=dt
			if shocks[i].age>=.54:shocks.remove_at(i)
		for i in range(dropped.size()-1,-1,-1):
			dropped[i].age+=dt
			if dropped[i].age>=.812:dropped.remove_at(i)

func missing()->int:
	if m.hp<=.0:return 3
	return 2 if m.hp*3.<=m.max else 1 if m.hp*3.<=2.*m.max else 0

func crack():
	var now=missing()
	while m.loose<now:
		var j:int=m.loose
		var point:=lock_point()
		var from:Vector2=pins[j]
		m.loose+=1
		m.verb=-1
		m.phase=-1.
		m.enraged=true
		m.wait=.77
		m.broken=maxf(m.broken,.39)
		m.charge=.0
		m.crack=.0
		dropped.append({"id":j,"start":from,"end":point,"age":.0,"height":m.altitude+48.,"time":m.clock})
		a.effects.append({"type":"shatter","p":point,"c":BLUE,"t":.0,"len":.67})
		a.sound("unfasten",-5.7,.89+.073*j,point)
		a.sparks(from,BLUE,14,.86)
		a.sparks(point,a.GOLD,14,.96)
		a.shake=maxf(a.shake,4.7)
		if j<2:
			a.pop(m.p-Vector2(0,164.),a.AQUA,"Chain broken")
			m.cycle=1+j
			if m.loose==now:pull_clear()

# The remaining mooring hauls Oryn sideways as the lock gives way.
# Choose one uninterrupted line across the deck ahead of time. A player
# can pursue, keep firing, or wait for the next clearly marked attack.
func pull_clear():
	var best=-INF
	var launch:Vector2=m.p
	var pin:Vector2=pins[m.loose]
	var axis=((launch-a.hero)*DIRECT).normalized()
	var goal=launch
	var anchor=((pin-launch)*DIRECT).normalized()
	for i in 16:
		var course=Vector2.from_angle(i*PI/8.)
		var target=leash(launch+course*FLAT*282.)
		var move=(target-launch)*DIRECT
		if move.length_squared()<64.:continue
		var point=a.vows.fence(a.WRECK,launch,move.normalized()*FLAT,move.length())
		var travel=a.ground_distance(launch,point)
		var gap=a.ground_distance(point,a.hero)
		var space=point-a.hero
		var score=minf(travel,263.)+.94*minf(gap,286.)+minf(125.,absf(space.x))
		score+=56.*course.dot(anchor)+34.*course.dot(axis)-.29*absf(gap-310.)
		if score>best:
			best=score
			goal=point
	m.rise_from=launch
	m.rise_to=goal
	m.rise_height=m.altitude
	m.reel=REEL_TIME
	m.wait=REEL_TIME+.043
	m.broken=maxf(m.broken,REEL_TIME)
	m.push=Vector2.ZERO

func rise(dt:float):
	var old:Vector2=m.p
	var t0=m.reel
	m.reel=maxf(.0,m.reel-dt)
	var u=1.-m.reel/REEL_TIME
	var turn=smoothstep(.03,.83,u)
	var lift=sin(PI*smoothstep(.0,.97,u))
	m.p=m.rise_from.lerp(m.rise_to,turn)
	m.altitude=lerpf(m.rise_height,56.,u)+lift*61.
	m.pitch=.23*sin(TAU*u)
	m.charge=.0
	m.broken=maxf(.0,m.broken-dt)
	m.stroke_power=1.05
	m.stroke+=dt*(2.47+3.46*lift)
	m.push=Vector2.ZERO
	if t0>=REEL_TIME*.69 and m.reel<REEL_TIME*.69:
		a.sound("unfurl",-7.7,.896+.06*m.loose,m.p)
		a.ring_fx(m.p,BLUE,116.,.49)
	var direction:Vector2=m.rise_from.direction_to(m.rise_to)
	steer(direction.lerp(m.p.direction_to(a.hero),smoothstep(.07,.62,u)),dt,7.88)
	a.arena.motion(m,old,dt)

func free_ray():
	if ending>=.0:return
	m.hp=.0
	crack()
	ending=.0
	fade_from=m.p
	sendoff=origin+(a.hero-origin).limit_length(237.)
	m.verb=-1
	a.cleared[a.WRECK]=true
	a.seen[a.WRECK]=true
	var obtained=not a.records.get("wreck",false)
	a.records["wreck"]=true
	a.rites.light(a.WRECK)
	a.checkpoint=a.WRECK
	a.roost=-1
	a.hero_hp=a.maximum()
	a.energy=100.
	# Spare missiles from another island and the Courier's own fan.
	# A returned harpoon can deliver the final blow from inside the
	# missile loop. Let that loop retire its own slots, in order.
	for shot in a.shots:
		if shot.get("harpoon",false):
			shot.len=.0
			shot.spent=true
	a.finds.place(a.finds.site(m.p,Vector2(33.,37.)),0,true,lock_point(),4,m.p)
	a.ring_fx(m.p,BLUE,346.,.91)
	a.sound("skycall",-6.,1.,m.p)
	a.note("Stormkeel and Stormwake unlocked" if obtained else "Oryn is free   ·   Checkpoint")
	a.save()

func release(dt:float):
	var past=ending
	ending+=dt
	m.clock+=dt
	# A last sweep past the deck before Oryn joins the shoal.
	var lift=smoothstep(.16,1.37,ending)
	var turn=smoothstep(.12,1.88,ending)
	var fly=smoothstep(1.69,4.27,ending)
	var reach=Vector2(897.*fly,-128.*fly)
	var dock=sendoff+Vector2(-164.,-24.)
	var circle=Vector2(98.*sin(TAU*turn),76.*sin(PI*turn))
	var old:Vector2=m.p
	m.p=fade_from.lerp(dock,turn)+circle+reach
	var wing=old.direction_to(m.p)
	var direction=wing if turn<.66 else Vector2.RIGHT.lerp(Vector2(1.,-.3),fly)
	var greeting=direction.lerp(m.p.direction_to(sendoff),.78*sin(turn*PI))
	steer(greeting,dt,4.78)
	m.bank=-.192*sin(turn*TAU)-.157*sin(fly*PI)
	m.pitch=.024+.228*sin(lift*PI)
	m.scale=1.-.44*fly
	m.hit=maxf(.0,m.hit-dt)
	m.altitude=lerpf(42.,116.,lift)+29.*sin(fly*TAU)+119.*fly
	m.reward_glow=.76*sin(lift*PI)+.37*fly
	m.opacity=1.-smoothstep(3.21,4.01,ending)
	m.stroke_power=1.02-.57*fly
	m.stroke+=dt*(2.84+3.01*sin(lift*PI))
	if past<1.28 and ending>=1.28:
		a.sound("unfurl",-8.,.91,m.p)
		a.ring_fx(m.p,BLUE,171.,.39)
	if ending>4.04:
		m=null
		ink.last=null

func steer(goal:Vector2,dt:float,rate:float):
	if goal.length_squared()<.001:return
	var axis=(m.dir*DIRECT).normalized()
	var target=(goal*DIRECT).normalized()
	var d=axis.angle_to(target)
	var turn=clampf(d*minf(1.,dt*7.),-rate*dt,rate*dt)
	m.dir=(axis.rotated(turn)*FLAT).normalized()
	m.bank=lerpf(m.bank,clampf(d*.44,-.307,.307),minf(1.,dt*6.))

func leash(point:Vector2)->Vector2:
	var target=origin+((point-origin)*DIRECT).limit_length(LIMIT[mini(m.loose,2)])*FLAT
	return a.arena.footing(a.WRECK,target)

static func cadence(body,verb:int):
	var pace:float=SPEED[body.loose]
	body.delay=[.85,.915,.9][verb]/pace
	body.span=[.355,.248,.91][verb]/pace
	body.duration=body.delay+body.span+.465

func prepare_attack(verb:int):
	var heading=((a.hero-m.p)*DIRECT).normalized()
	if heading==Vector2.ZERO:heading=(m.dir*DIRECT).normalized()
	var distance=a.ground_distance(a.hero,m.p)
	m.start=m.p
	m.aim=heading*FLAT
	m.target=m.p
	m.landing=m.p
	m.phase=.0
	m.action_time=.0
	m.connected=false
	m.launched=false
	m.rays.clear()
	m.marks.clear()
	m.which=0
	if verb==SWOOP:
		# A tethered dive can stretch the chains, but never stops right
		# on the player's sandals when they stand against a parapet.
		var reach=minf(547.,distance+174.)
		var target=a.vows.fence(a.WRECK,m.p,m.aim,reach)
		if a.ground_distance(target,a.hero)<112. or a.ground_distance(m.p,target)<distance+112.:
			verb=SALVO if m.cycle%3==0 else SQUALL
		else:m.landing=target
	m.verb=verb
	m.pattern=[a.arena.DIVE,a.arena.VOLLEY,a.arena.THORNS][verb]
	m.clockwise=-1.*m.clockwise
	m.cycle+=1
	cadence(m,verb)
	match verb:
		SWOOP:
			m.target=m.landing
			a.sound("unfurl",-7.4,1.05,m.p)
		SALVO:
			# Forked, then a short crossing salvo. The bolts belong to
			# the lock and can be turned back on it by the sword.
			var count=3 if m.loose==0 else 5
			for i in count:
				var k=i-(count-1)*.5
				var axis=heading.rotated(k*.306)
				var d=axis*FLAT
				var end=a.vows.fence(a.WRECK,m.p,d,551.)
				var length=a.ground_distance(m.p,end)
				if length>25.:m.rays.append([d,length])
			a.sound("strained",-7.8,1.07,m.p)
		SQUALL:
			var at=a.arena.footing(a.WRECK,a.hero+a.velocity.limit_length(193.)*.11)
			var left=Vector2(-heading.y,heading.x)*m.clockwise
			create_mark(at,.0)
			for side in [-1,1]:
				create_mark(at+left*side*146.*FLAT,.246)
			if m.loose==2:
				create_mark(at-heading*FLAT*159.,.423)
				create_mark(at+heading*FLAT*159.,.423)
			create_mark(at,.763)
			a.sound("static",-7.,.94,m.p)

func create_mark(p:Vector2,delay:float):
	var at=a.arena.footing(a.WRECK,p)
	if at.distance_to(p)>34.:return
	for ring in m.marks:
		if absf(ring.eta-delay-m.delay)<.48 and a.ground_distance(ring.p,at)<109.:return
	var cell=posmod(3*m.cycle+m.marks.size(),4)
	m.marks.append({"p":at,"eta":m.delay+delay,"spent":false,"cell":cell})

func impact():
	if m.connected:return
	m.connected=true
	a.damage(a.arena.power(m),m.p.direction_to(a.hero),m)

static func dive(body,u:float,age:float):
	var glide=smoothstep(.0,body.span,age-body.delay)
	body.pitch=.167*sin(u*PI)-.18*sin(glide*PI)
	body.altitude=53.+41.*sin(u*PI)+23.*sin(glide*PI)
	body.p=body.start.lerp(body.landing,glide)

func attack_tick(dt:float):
	var prev=m.action_time
	m.action_time+=dt
	var age=m.action_time
	m.phase=age/m.duration
	var u=clampf(age/m.delay,.0,1.)
	m.charge=smoothstep(.0,.83,u)*(1.-smoothstep(m.delay,m.delay+.271,age))
	steer(m.aim,dt,4.83)
	if m.verb==SWOOP:
		var was:Vector2=m.p
		dive(m,u,age)
		if age>=m.delay and prev<=m.delay+m.span:
			if not m.launched:
				m.launched=true
				a.sound("dive",-5.,1.,m.p)
			if not m.connected and a.arena.crosses(was,m.p,SWOOP_WIDTH):impact()
	elif m.verb==SALVO:
		if age>=m.delay and not m.launched:
			m.launched=true
			var socket=lock_point()
			for ray in m.rays:
				var speed=458.+m.loose*47.
				a.arena.bolt(m,m.p,socket,ray[0],speed,ray[1]/speed)
				a.shots[-1].harpoon=true
				a.shots[-1].ink=0
			a.sparks(socket,BLUE,13,.83,m.dir)
			a.sound("fling",-7.5,1.04,m.p)
	elif m.verb==SQUALL:
		for ring in m.marks:
			if ring.spent or age<ring.eta:continue
			ring.spent=true
			m.connected=false
			a.arena.test_circle(m,ring.p,RAIN_WIDTH)
			shocks.append({"p":ring.p,"from":lock_point(),"age":age-ring.eta,"cell":ring.cell})
			a.effects.append({"type":"scorch","p":ring.p,"cell":ring.cell,"t":.0,"len":2.452})
			a.sparks(ring.p,BLUE,14,.86)
			a.sound("strike",-8.,1.+.118*ring.eta,ring.p)
	if age>=m.duration:
		m.phase=-1.
		m.verb=-1
		m.wait=.32+.086*sin(m.clock)
		m.charge=.0
		m.pitch=.0

func flight(dt:float):
	if not m:return
	var here=a.region==a.WRECK and a.active[a.WRECK]
	if not here and a.hero.distance_squared_to(origin)>1319.*1319.:return
	var previous:Vector2=m.p
	m.clock+=dt
	var distance:float=a.ground_distance(a.hero,m.p)
	var engage=here and distance<572. and a.ground_distance(a.hero,origin)<598.
	if engage and not m.entered:a.arena.enter(m)
	if m.reel>.0:
		rise(dt)
		return
	if m.entered and wake==.0:
		a.note("Strike the yoke to free Oryn")
		a.sound("skycall",-7.,.76,m.p)
		wake=1.
		m.wait=maxf(.9,m.wait)
	if m.phase<.0 or not here:
		m.verb=-1
		m.phase=-1.
		m.charge=.0
		m.pitch=move_toward(m.pitch,.0,dt*1.04)
		var broken=m.broken>.0
		if broken:
			m.broken=maxf(.0,m.broken-dt)
			if m.broken<=.0:m.wait=.32
		var high=32. if broken else 56.+7.*sin(m.clock*2.71)
		m.altitude=move_toward(m.altitude,high,dt*121.)
		if engage and not broken and m.wait<=.0:
			prepare_attack(SCHEDULE[m.cycle%SCHEDULE.size()])
		else:
			var q:Vector2
			if not engage:
				q=origin+HOME+Vector2(41.*sin(m.clock*.71),21.*cos(m.clock*.89))
				steer(a.hero-m.p if distance<637. else Vector2(sin(m.clock*.71)*.73,1.),dt,2.07)
			else:
				var direction=((a.hero-m.p)*DIRECT).normalized()
				var flank=Vector2(-direction.y,direction.x)*m.clockwise
				var pitch=1.-smoothstep(.0,85.,absf(a.hero.x-m.p.x))
				# Sweep out of a vertical stack during the turn back in.
				q=leash(a.hero+(flank*(56.+pitch*91.)-direction*173.)*FLAT)
				steer(a.hero-m.p,dt,4.49)
			var shift=((q-m.p)*DIRECT).limit_length((22. if broken else 121. if engage else 76.)*dt)
			# Recover from an extended dive smoothly across the limit.
			# A hard length clamp here would teleport Oryn on landing.
			var drift:Vector2=m.p+shift*FLAT+m.push*dt
			m.p=a.arena.footing(a.WRECK,drift.move_toward(leash(drift),174.*dt))
	else:attack_tick(dt)
	m.push*=exp(-dt*12.)
	if here and (m.phase<.0 or m.action_time>=m.delay+m.span):
		a.arena.give_room(m,dt)
	var wingbeat=2.7+1.25*float(engage)+1.62*m.charge
	if m.broken>.0:wingbeat=1.74
	m.stroke+=dt*wingbeat
	m.stroke_power=lerpf(m.stroke_power,.33 if m.broken>.0 else .86+.35*m.charge,minf(1.,dt*6.1))
	a.arena.motion(m,previous,dt)
