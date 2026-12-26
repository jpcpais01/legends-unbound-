extends SceneTree

var a
var trials=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func step_at(room:int,kind:int,d:Vector2,hz:float):
	a.region=room
	a.enemies.clear()
	a.cleared.fill(true)
	a.cleared[room]=false
	a.dash=.0
	a.started=true
	var m=a.spawn(room,kind,Vector2.ZERO,kind==a.TACTICS.CHIEF)
	var gap=a.arena.space(m)
	var axis=d*a.TACTICS.FLAT
	var side=d.orthogonal()*a.TACTICS.FLAT
	a.hero=m.p-axis*(gap+42.)
	var stride=288./hz
	for j in ceili(hz*.28):
		var v=a.arena.approach(a.hero,axis*stride)
		a.hero+=v
		assert(a.ground_distance(a.hero,m.p)>gap-.0005)
	assert(absf(a.ground_distance(a.hero,m.p)-gap)<.001)
	# Tangential motion and withdrawal retain their full speed.
	assert(a.arena.approach(a.hero,side*stride).distance_to(side*stride)<.001)
	assert(a.arena.approach(a.hero,-axis*stride).distance_to(-axis*stride)<.001)
	# A dive may cross the player, then leave room for a new duel.
	a.hero=m.p-axis*15.
	var here=a.hero
	for j in ceili(hz*.62):a.arena.give_room(m,1./hz)
	assert(a.hero==here and a.ground_distance(m.p,a.hero)>gap)
	assert(a.supported(m.p))
	trials+=1

func jump(d:Vector2):
	a.restart()
	a.enemies.clear()
	a.cleared.fill(true)
	a.cleared[0]=false
	a.started=true
	a.hero=Vector2.ZERO
	a.face=d
	a.stick_id=-1
	a.walk=Vector2.ZERO
	var m=a.spawn(0,a.TACTICS.CHIEF,d*81.,true)
	assert(a.action(1))
	for i in 11:a.update_hero(1./60.)
	assert(d.dot(a.hero-m.p)>86.)
	assert(a.hero.distance_to(d*183.38)<.1)

func summons():
	for room in range(1,5):
		a.region=room
		a.cleared.fill(true)
		a.cleared[room]=false
		for i in 16:
			a.enemies.clear()
			var d=Vector2.from_angle(PI*i/8.)*a.TACTICS.FLAT*166.
			a.hero=a.centers[room]+d
			var chief=a.spawn(room,a.TACTICS.CHIEF,d,true)
			chief.phase=.32
			chief.landing=chief.p+d.orthogonal()*.43
			var loc=a.arena.choose_landing(room,0,d)
			assert(a.arena.landing_space(room,0,loc)>=.0)
			assert(a.supported(loc))
			a.spawn(room,0,loc-a.centers[room])
			var later=a.arena.choose_landing(room,3,d)
			assert(a.arena.landing_space(room,3,later)>=.0)
			assert(a.supported(later))

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	for i in 16:
		var d=Vector2.from_angle(PI*i/8.)
		for hz in [24.,60.,120.,144.]:
			for room in 5:step_at(room,a.TACTICS.CHIEF,d,hz)
			for kind in [0,1,3,4]:step_at(0,kind,d,hz)
		jump(d)
	summons()
	print(trials," approaches and landings retained strafe speed. 16 free dodges and 128 clear summons.")
	a.queue_free()
	await create_timer(.3).timeout
	quit()
