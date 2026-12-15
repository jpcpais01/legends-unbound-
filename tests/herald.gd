extends SceneTree

var failures = 0

func check(passed,message):
	if passed:
		print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures += 1

func _initialize():
	var world = preload("res://exploration.gd").new()
	world.begin(world.PROLOGUE,false)
	var a = {"hero":world.START, "world":world, "gear":{"reduced_motion":false}, "mobs":[]}
	var s = preload("res://strand.gd").new()
	var h = s.herald
	h.power = 1.
	h.beat = 0.
	var up = h._spars(Vector2.RIGHT,Vector2.DOWN,0.)
	h.beat = PI
	var down = h._spars(Vector2.RIGHT,Vector2.DOWN,0.)
	check(up[2].x<down[2].x and up[3].x<down[3].x,"wrist and primaries sweep back on recovery")
	check(up[2].y>down[2].y and up[3].y>down[3].y,"outer feathers trail the elbow on both strokes")

	for hz in [30,60]:
		s.reset()
		var dt = 1./hz
		var forward = a.hero.direction_to(world.waypoint(a.hero,world.route,10))
		var low = INF
		var high = -INF
		var worst = 0.
		var turn = 0.
		var bank = 0.
		var glide = false
		for i in 4*hz:
			if i==hz or i==3*hz:
				world.choose_route(world.chart_point(world.data.caches[1]),a.hero)
			var before = s.heading
			s.fly(a,dt)
			if i>0: turn = maxf(turn,absf(before.angle_to(s.heading)))
			bank = maxf(bank,absf(s.herald.bank))
			if i<hz:
				worst = maxf(worst,s.bird.distance_to(a.hero+forward*129.))
				low = minf(low,s.herald.altitude())
				high = maxf(high,s.herald.altitude())
			if i==3*hz-1:
				var waypoint = world.waypoint(a.hero,world.route,10)
				check(world.pinned.is_finite() and s.heading.dot(a.hero.direction_to(waypoint))>.98,
					"guide faces the optional route at %d Hz"%hz)
		check(high-low>4. and worst<21.,"hover stays near the route at %d Hz"%hz)
		check(bank>.12 and turn<9.*dt and s.heading.dot(forward)>.98,"banks and returns to the main route at %d Hz"%hz)
		for i in 3*hz:
			s.herald.advance(dt,185.,0.,false,s.bird,s.heading)
			if s.herald.power<.01: glide = true
		check(glide and s.herald.wake.size()==s.herald.MAX_GLINTS,"fast flight includes a glide and bounded wake at %d Hz"%hz)
	a.mobs = [{"hp":1,"p":a.hero}]
	for i in 18: s.fly(a,1./60.)
	check(s.herald.retreat==1. and s.herald.wake.is_empty(),"combat clears the bird and its trail")
	a.mobs.clear()
	a.gear.reduced_motion = true
	for i in 60: s.fly(a,1./60.)
	var at = s.bird
	for i in 60: s.fly(a,1./60.)
	check(s.bird.distance_to(at)<.1 and s.herald.altitude()==55. and s.herald.power==0. and s.herald.wake.is_empty(),
		"Reduced holds an open glide without drift or sparks")
	a.gear.reduced_motion = false
	for i in 30: s.fly(a,1./60.)
	check(s.herald.power>.5 and not s.herald.wake.is_empty(),"Full resumes after Reduced")
	quit(1 if failures else 0)
