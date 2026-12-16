extends SceneTree

var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var scenic = OS.get_cmdline_user_args().has("--all-chests")
	var basic = OS.get_cmdline_user_args().has("--basic")
	var hz = 60. if OS.get_cmdline_user_args().has("--60hz") else 30.
	seed(198 if basic else 781)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var w = a.world
	a.area = w.RILL
	a.reset()
	a.remember_journey()
	check(a.gear.equipped==[0,0,0,0,0] and a.hp==120 and a.gear.kills==0,"start in basic gear")
	var from = w.START
	var length = 0.
	for point in w.milestones():
		var route = w.path(from,point)
		check(route.size()>1,"reachable chapter location "+str(point))
		for j in range(1,route.size()): length += route[j].distance_to(route[j-1])
		from = point
	check(length>9500. and w.data.names.size()==24,"full route across three rivers")
	for p in w.data.caches:
		var q = w.chart_point(p)
		check(w.choose_route(q,a.hero) and w.destination==p and w.choose_route(q,a.hero) and w.pinned==Vector2.INF,"detour toggles on chart "+str(q))
	var walked = 0.
	var seen = {}
	var steps = {}
	var retry = false
	var low = a.hp
	var resumed = false
	# Mark a side road between encounters.
	var detours = {1:0,2:1,6:2,9:3,11:4} if scenic else {1:0}
	for tick in int(280*hz):
		if a.area!=w.RILL or a.screen!="": break
		if w.lesson==3 and not retry:
			a.invul = 0.
			a.hurt(999)
			check(a.screen=="lost","defeat on the cider road")
			a.reset()
			retry = true
			check(w.lesson==3 and w.opened.size()==(2 if scenic else 1) and w.lit.size()==1 and a.hero==w.checkpoint,"shrine, first chest and progress survive retry")
		if w.lesson==6 and not resumed:
			var profile = a.Gear.new()
			profile.restore()
			check(profile.ranks[0][12]==2 and profile.journey.lesson==6 and not a.drops.is_empty(),"boss drop secure even before it lands")
			a.gear = profile
			a.resume_journey()
			check(w.lesson==6 and w.opened.size()==(2 if scenic else 1) and not w.unlocked and w.lit.size()==1 and w.walkable(a.hero),"resume beyond the Graftkeeper")
			resumed = true
		if not steps.has(w.lesson):
			print("Stop ",w.lesson," at ",tick/hz,"s HP ",a.hp," kills ",a.gear.kills," here ",w.location)
			steps[w.lesson] = true
			if w.lesson in w.CiderRoad.RESTS:
				check(a.mobs.is_empty(),"a quiet stop at "+w.CiderRoad.OBJECTIVES[w.lesson])
			if w.lesson==1:
				var profile = a.Gear.new()
				profile.restore()
				check(profile.journey.lesson==1 and profile.coins==a.Gear.new().coins+3 and profile.ranks[1][0]==2,
					"the Bramble Lane gift and gold save with the checkpoint")
			if detours.has(w.lesson):
				var cache = w.data.caches[detours[w.lesson]]
				check(w.choose_route(w.chart_point(cache),a.hero),"select treasure at "+str(cache))
		var prev = a.hero
		var nearest = INF
		var foe
		for m in a.mobs:
			seen[m.species] = true
			var d = m.p.distance_to(a.hero)
			if d<nearest and d<227 and w.clear_line(a.hero,m.p):
				nearest = d
				foe = m
		a.started = true
		if nearest<227:
			a.stick = a.hero.direction_to(foe.p) if nearest>56 else Vector2.ZERO
			if not basic and nearest<145: a.cast(1)
			if not basic and nearest<130: a.cast(2)
			if nearest<92: a.cast(0)
		else:
			a.stick = a.hero.direction_to(w.waypoint(a.hero,w.route,8))
		a._process(1./hz)
		low = mini(low,a.hp)
		if a.area==w.RILL: walked += prev.distance_to(a.hero)
		if not w.walkable(a.hero): break
	print("Distance ",walked," lowest HP ",low," kills ",a.gear.kills," result ",a.screen," at ",a.hero," goal ",w.destination)
	check(seen.size()==5 and steps.size()==14 and walked>9000.,"complete every chapter objective with starter equipment")
	check(a.area==0 and a.gear.journey.area==0 and a.screen=="","Dawnwild handoff saved")
	check(a.gear.ranks[0][12]==2 and a.gear.ranks[0][13]==2 and a.gear.ranks[1][5]==(2 if scenic else 1) and a.gear.ranks[3][4]==(2 if scenic else 1),"four guaranteed new items with no duplicate awards")
	check(a.gear.ranks[0][5]==1 and a.gear.kills==20,"optional Windbow and all scheduled kills")
	check(a.gear.ranks[2][1]==(2 if scenic else 1),"Tide Cloak from Orchard Cross and optional Belfry upgrade")
	if scenic:
		check(a.gear.ranks[1][1]==1,"Moon Plate reaches the next chapter")
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(1 if failures else 0)
