extends SceneTree

const AI=preload("res://encounters.gd")
const BIRD=preload("res://firebird.gd")
var a
enum {STILL, STEP, RETURN}
var catches=0
var avoided=0
var strikes=0
var tested=0
var overhead=0
var error=.0
var air_time=.0
const STUDY=preload("res://poses.gd")
const WING=preload("res://emberwing.gd")
var joints:=0
var continuity:=.0
var wren=WING.new(WING.EMBER)

func departure(m,s,when:float,hold:Vector2):
	# Examine the last instant before release. Both coordinate systems
	# must resolve to the same beak, fan, wrists and feather roots.
	var before=m.duplicate(false)
	before.erase("harness")
	before.phase=AI.CONTACT-.0000001
	a.bestiary.pose(before,when)
	var actor=before.harness
	wren.free_flight(s,s.wings)
	var floor_point=s.p+Vector2(s.offset.x,s.floor_y)
	var flare=hold+Vector2.DOWN*WING.REST.z
	var shadow=floor_point+BIRD.SUN*(before.perch_height-WING.REST.z)
	assert(wren.look.distance_to(actor.look)<.00001)
	assert(before.top<a.BAR_HEIGHT[AI.CASTER]-7.)
	for k in WING.PINS:
		var j=(k+29)*3
		var pivot=STUDY.position(actor.frames,j)
		var pin=STUDY.position(wren.frames,k*3)
		var wrist=STUDY.rotation(actor.frames,j)
		var wing=STUDY.rotation(wren.frames,k*3)
		var pos=actor.xy(pivot)+m.p
		var flight=wren.xy(pin)+flare
		var span=actor.xy(pivot)+(BIRD.SUN+Vector2.DOWN)*pivot.z+m.p
		var cast=wren.xy(pin)+(BIRD.SUN+Vector2.DOWN)*pin.z+shadow
		continuity=maxf(continuity,maxf(pos.distance_to(flight),span.distance_to(cast)))
		assert(continuity<.002)
		for axis in 3:assert(wrist[axis].distance_to(wing[axis])<.0001)
		joints+=1

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func set_cast(i):
	a.reset_input()
	a.enemies.clear()
	a.effects.clear()
	a.shots.clear()
	a.cooldown.fill(.0)
	a.swing=-1.
	a.chain=.0
	a.combo=0
	a.stop=.0
	a.carry=.0
	a.settle=.0
	a.empowered=false
	a.counter=.0
	a.dash=.0
	a.walk=Vector2.ZERO
	a.velocity=Vector2.ZERO
	a.recoil=Vector2.ZERO
	a.hurt=.0
	a.hero_hp=999.
	a.invul=.0
	a.time=.37*i+.13
	var dir=Vector2.from_angle(PI*i/8.)*AI.FLAT
	a.hero=a.centers[2]-dir*159.5
	a.face=dir.normalized()
	var m=a.spawn(2,AI.CASTER,dir*159.5)
	m.id=2
	m.seed=2.753
	a.arena.commit(m)
	assert(m.falcon and m.pattern==AI.VOLLEY)
	return m

func flight(i,hz,action):
	var m=set_cast(i)
	var dt=1./hz
	var origin=m.socket
	var flight_at=AI.CONTACT*m.duration
	var when=a.time+flight_at
	var start=m.duplicate(false)
	start.phase=AI.CONTACT
	a.bestiary.pose(start,when)
	var hold=m.p+start.muzzle
	var signs=a.figures
	signs.clear_sky(a.hero+a.painter.hood(a.hero_key()))
	signs.reserve(start)
	assert(signs.flutter(start.p+start.head_box.get_center())<.01)
	assert(signs.flutter(hold)<.1)
	assert(signs.space(hold+Vector2(45,0),Vector2(33.,7.))<.1)
	assert(signs.flutter(hold+Vector2(999.,0.))>.999)
	# Launch just before, just after or directly on the contact tick.
	var f=[.0,.141,.493,.79][i%4]
	m.phase=AI.CONTACT-dt*(1.-f)/m.duration
	a.time=when+dt*f
	a.arena.attack(m,dt+.00000001)
	assert(a.shots.size()==1)
	var s=a.shots[0]
	assert(s.has("falcon") and s.foe)
	departure(m,s,when,hold)
	var e=a.shot_tip(s).distance_to(hold)
	error=maxf(error,e)
	assert(e<.002 and s.p==origin)
	a.arena.missiles(dt)
	assert(absf(s.age-dt*f)<.00001)
	assert(s.p.distance_to(origin+s.v*(dt*f))<.003)
	var expected=s.v
	var at=a.feats.returns
	if action==STEP:a.hero+=Vector2(-a.face.y,a.face.x)*102.
	var done=false
	var peak=.0
	for k in ceili(1.95*hz):
		if not a.shots:break
		if action==RETURN and not done and s.age+dt*.49>=.316:
			a.trigger(0)
			done=true
		a.time+=dt
		a.update_hero(dt)
		var pin=BIRD.point(s,s.age)
		assert(pin.distance_to(a.shot_tip(s))<.001)
		if s.foe:
			assert(s.v==expected)
			if s.len>.1:
				signs.clear_sky(a.hero+a.painter.hood(a.hero_key()))
				assert(signs.flutter(pin)<.01)
				assert(signs.space(pin+Vector2(47.,6.),Vector2(33.,7.))<.01)
				# The projectile's mask must end here. A parrying sword can
				# still occupy the same space, so compare to the blade alone.
				var probe=pin+Vector2(110.,6.)
				var clear=signs.space(probe,Vector2(33.,7.))
				if action==RETURN and done:
					s.foe=false
					signs.clear_sky(a.hero+a.painter.hood(a.hero_key()))
					s.foe=true
					assert(absf(clear-signs.space(probe,Vector2(33.,7.)))<.001)
				else:assert(clear>.999)
			var h=BIRD.height(s,s.age)
			peak=maxf(peak,h)
			assert(absf(s.p.y-h-pin.y)<.01)
			if h>105.:
				var p=a.hero
				a.hero=s.p
				assert(not a.firebird.crosses(s,s.p,.0))
				a.hero=p
				overhead+=1
		else:
			assert(s.returned and s.v.dot(expected)<.0)
		var before=s.p
		a.arena.missiles(dt)
		air_time=maxf(air_time,s.age)
		assert(s.p.distance_to(before)<=a.PARRY.RETURN_SPEED*dt+.005)
		tested+=1
	assert(peak>110. and not a.shots)
	match action:
		STILL:
			assert(a.hero_hp==999.-a.arena.power(m) and a.feats.returns==at)
			strikes+=1
		STEP:
			assert(a.hero_hp==999. and a.feats.returns==at)
			avoided+=1
		RETURN:
			assert(a.hero_hp==999. and a.feats.returns==at+1 and m.hp<m.max,str([i,hz,done,m.max-m.hp,a.hero_hp,s.get("spent",false)]))
			catches+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.region=2
	a.cleared.fill(false)
	a.active.fill(true)
	assert("flight" in a.mix.sounds and "ashfall" in a.mix.sounds)
	var still=set_cast(1)
	assert(not BIRD.chosen(still,139.))
	a.arena.commit(still)
	assert(not still.falcon)
	still.room=0
	still.cycle=1
	assert(not BIRD.chosen(still,295.))
	for i in 16:
		for hz in [24.,30.,48.,60.,90.,120.,144.]:
			for action in 3:flight(i,hz,action)
		await process_frame
	print(joints," feather sockets. Largest release or cast shadow error ",continuity)
	print(strikes," dives, ",avoided," sidesteps and ",catches," returns. ",overhead," overhead frames in ",tested," flight ticks. Wrist error ",error)
	assert(strikes==112 and avoided==112 and catches==112)
	a.queue_free()
	await create_timer(.39).timeout
	quit()
