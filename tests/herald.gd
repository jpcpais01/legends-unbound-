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

	var f = Vector2(.35,.73)
	var span = Vector2(-.9,.3)
	var tips = Rect2()
	var widths = Rect2()
	for i in 48:
		h.beat = TAU*i/48.
		var pose = h._spars(f,span,0.)
		var tip = pose[2]+pose[3]*17.-f*1.4
		tips = Rect2(tip,Vector2.ZERO) if i==0 else tips.expand(tip)
		var far = h._spars(f,-span,0.)
		var width = (far[2]+far[3]*17.-f*1.4)-tip
		widths = Rect2(width,Vector2.ZERO) if i==0 else widths.expand(width)
	check(tips.size.y>32. and widths.size.x>27.,"the wingtip visibly rises and folds on the beach approach")

	for hz in [20,30,60,120]:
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
		for i in 2*hz: s.fly(a,dt)
		check(s.flight==s.Flight.REST and s.herald.tuck==1. and s.herald.wake.is_empty()
				and world.walkable(s.bird) and not world.wet(s.bird) and s.bird.distance_to(a.hero)>74.,
				"lands clear of the player on dry sand at %d Hz"%hz)
		var feet = s.bird
		var stretched = false
		for i in 6*hz:
			s.fly(a,dt)
			if s.herald.tuck<.44: stretched = true
		check(stretched and s.herald.tuck==1. and s.bird==feet,"a perched stretch keeps the feet planted at %d Hz"%hz)
		world.choose_route(world.chart_point(world.data.caches[1]),a.hero)
		for i in hz: s.fly(a,dt)
		check(s.flight==s.Flight.LEAD and s.herald.settle==0. and s.herald.tuck==0.,"a new map pin launches the guide at %d Hz"%hz)
		world.choose_route(world.chart_point(world.data.caches[1]),a.hero)
	a.mobs = [{"hp":1,"p":a.hero}]
	for i in 18: s.fly(a,1./60.)
	check(s.herald.retreat==1. and s.herald.wake.is_empty(),"combat clears the bird and its trail")
	a.mobs.clear()
	a.gear.reduced_motion = true
	for i in 40: s.fly(a,1./60.)
	var at = s.bird
	var phase = s.herald.beat
	for i in 20: s.fly(a,1./60.)
	check(s.bird.distance_to(at)<.1 and s.herald.altitude()==55. and s.herald.power>0.
			and s.herald.power<.6 and s.herald.beat>phase+TAU and s.herald.wake.is_empty(),
			"Reduced keeps a gentle wingbeat without drift or sparks")
	for i in 100: s.fly(a,1./60.)
	check(s.herald.tuck==1. and s.herald.altitude()==8.,"Reduced also lands")
	a.gear.reduced_motion = false
	a.hero += Vector2(6,7)
	for i in 30: s.fly(a,1./60.)
	check(s.herald.power>.5 and not s.herald.wake.is_empty(),"Full resumes on takeoff after Reduced")
	for i in 65: s.fly(a,1./60.)
	check(s.flight==s.Flight.LAND,"the swallow is braking")
	a.hero = world.START
	s.fly(a,1./60.)
	check(s.flight==s.Flight.LAUNCH and s.herald.thrust>0.,"movement interrupts a landing immediately")

	a.grove = preload("res://grove.gd").new()
	a.grove.load_region(world)
	a.roosts = preload("res://roosts.gd").new()
	a.clock = 0.
	for lesson in [4,8]:
		s.reset()
		a.hero = world.milestones()[3] if lesson==4 else Vector2(3319.438,-1135.75)
		world.seek_lesson(lesson,a.hero)
		for i in 180:
			a.clock += 1./60.
			s.fly(a,1./60.)
		check(s.flight==s.Flight.REST and s.herald.support>60. and not s.branch.is_empty(),
				"the main route offers a branch at lesson %d"%lesson)
		if s.branch.is_empty(): continue
		var slip = 0.
		for i in 120:
			a.clock += 1./60.
			s.fly(a,1./60.)
			slip = maxf(slip,s.bird.distance_to(s.branch.home+a.roosts.sway(a,s.branch)))
		var perch = s.bird-Vector2(0,s.herald.altitude())
		check(slip<.01 and perch.y-a.hero.y<117. and perch.distance_to(a.hero)<241.,
				"feet follow the swaying branch clear of the ribbon at lesson %d"%lesson)
		a.hero += a.hero.direction_to(world.destination)*7.
		for i in 32: s.fly(a,1./60.)
		check(s.herald.support==0. and s.branch.is_empty() and not s.herald.wake.is_empty(),
				"the guide leaves the tree to lead again at lesson %d"%lesson)
	quit(1 if failures else 0)
