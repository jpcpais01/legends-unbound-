extends SceneTree

var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func dry(fps):
	var water = preload("res://wading.gd").new()
	var dt = 1./fps
	for i in fps: water.advance(.8,Vector2.RIGHT*dt*144.,0,dt)
	var mark = water.soak
	check(is_equal_approx(mark,water.MAX_DEPTH*.8) and water.flow.x>.78,"depth and wake at %d FPS"%fps)
	for i in fps: water.advance(.25,Vector2.ZERO,0,dt)
	check(water.depth==water.MAX_DEPTH*.25 and water.flow.length()<.001 and is_equal_approx(water.soak,mark-water.DRY_RATE),
		"shallows retain the high-water mark as it dries at %d FPS"%fps)
	for i in fps: water.advance(0.,Vector2.ZERO,1,dt)
	check(water.soak==0. and is_equal_approx(water.damp[0],mark-water.DRY_RATE*2.),
		"changing capes on shore keeps moisture on the right fabric at %d FPS"%fps)
	for i in fps*11: water.advance(0.,Vector2.ZERO,0,dt)
	check(water.soak==0. and water.damp.is_empty(),"dry hem at %d FPS"%fps)

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	for fps in [20,30,60,120]: dry(fps)
	var a = preload("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.muted = true
	var g = a.gear
	g.equipped[3] = 1
	var drag = g.movement_speed(0.)-g.movement_speed(1.)
	g.equipped[3] = g.MILLRACE
	check(is_equal_approx(g.movement_speed(0.)-g.movement_speed(1.),drag*.5),
		"Millrace Boots halve the slowdown compared to Silver Greaves")
	g.equipped[3] = 0
	var w = a.world
	for region in w.regions.size():
		w.begin(region,false)
		var clear = w.water_depth(w.START)==0.
		for bridge in w.data.bridges:
			var center = w.PLANE*Vector2((bridge[0]+bridge[1])*.5,bridge[2])
			clear = clear and w.water_depth(center)==0.
		check(clear,"dry entrance and decks in region %d"%region)
	a.area = w.MEADOW
	for reduced in [false,true]:
		a.reset()
		a.started = true
		a.gear.reduced_motion = reduced
		check(a.wading.depth==0. and a.wading.soak==0.,"fresh entry")
		a.hero = w.PLANE*Vector2(942,656)
		a.face = w.EAST.angle()
		a.feet.reset(a.hero,a.face)
		var peak = 0.
		var rings = false
		for i in 200:
			a.advance_hero(w.EAST.normalized(),1./60.)
			peak = maxf(peak,a.wading.depth)
			for effect in a.effects:
				if effect.kind=="ripple": rings = true
		check(peak>=18. and peak<=a.wading.MAX_DEPTH and a.wading.depth==0. and a.wading.soak>10.,
			"wade across the river and emerge with a wet hem")
		check(rings!=reduced,"reduced motion suppresses the traveling rings")
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.25).timeout
	quit(1 if failures else 0)
