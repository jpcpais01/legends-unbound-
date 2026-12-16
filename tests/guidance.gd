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

func starter_prompts():
	var w = a.world
	a.area = w.RILL
	a.reset()
	a.keyboard_hints = true
	check("WASD" in a.route_caption(),"the first chapter teaches keyboard movement")
	a.keyboard_hints = false
	check(w.CiderRoad.hint(a)[0]==3 and "stick" in a.route_caption(),"touch starts on the stick")
	var tap = w.chart_point(w.data.caches.front())
	w.choose_route(tap,a.hero)
	check("Redapple Row" in w.CiderRoad.hint(a)[1],"detour guidance identifies the selected spur")
	w.choose_route(tap,a.hero)
	a.started = true
	check("lit door" in w.CiderRoad.hint(a)[1],"a quiet opening points to the villagers")
	for step in [1,3]:
		w.seek_lesson(step,a.hero)
		a.mobs = [a.dict_mob(w.milestones()[step],0,30)]
		a.hero = w.checkpoint
		check(w.CiderRoad.hint(a)[0]==-1,"no early cast on the way to "+w.CiderRoad.OBJECTIVES[step])
		a.hero = w.move(a.mobs[0].p,Vector2(0,81))
		var id = 1 if step==1 else 2
		a.keyboard_hints = true
		check(("Press K" if id==1 else "Press L") in a.route_caption(),"keyboard prompt for action %d"%id)
		a.keyboard_hints = false
		check(w.CiderRoad.hint(a)[0]==id,"touch highlights action %d"%id)
		a.cooldown[id] = 2.
		check(w.CiderRoad.hint(a)[0]==0 and "Attack" in a.route_caption(),"switch to attack during recharge")

func detour():
	var w = a.world
	a.area = w.PROLOGUE
	a.reset()
	var bottle = a.potions.bottles.front()
	var closest = INF
	for tick in 60:
		a.stick = a.hero.direction_to(w.waypoint(a.hero,w.route,8))
		a._process(1./30.)
		if w.lesson>0: break
		if bottle.pull==0.:
			var swallow = a.strand.bird-Vector2(0,a.strand.herald.altitude())
			closest = minf(closest,swallow.distance_to(bottle.p-Vector2(0,13)))
	check(closest>32. and bottle.id in a.gear.taken_potions,"the guided path picks up Heartblood without covering it")
	a.stick = Vector2.ZERO
	a.reset()
	var chest = w.data.caches[1]
	var tap = w.chart_point(chest)
	w.choose_route(tap,a.hero)
	a.hero = w.milestones()[0]
	a.travel()
	check(w.lesson==1 and w.destination==chest and "Shell Cove" in a.strand.cue(a)[1],
		"an incidental lesson keeps the selected treasure")
	a.hero = w.milestones()[1]
	a.travel()
	check(a.mobs.size()==1 and a.strand.cue(a)[0]==0,"the first attack prompt survives a detour")
	var survivor = a.mobs.front()
	a.hero = w.START
	survivor.p = w.move(survivor.p,Vector2(48,85))
	a.travel()
	check(w.destination==chest and w.hunt==survivor.p,"track displaced enemies without losing the marked route")
	a.hero = chest
	a.travel()
	check(w.opened==[chest] and w.pinned==Vector2.INF and w.destination==survivor.p,
		"opening the chest brings the swallow back to the remaining enemy")
	a.mobs.clear()
	a.travel()
	check(w.lesson==2 and not w.hunt.is_finite() and w.destination==w.data.shrines[0],
		"the swallow resumes the pilgrimage after the last foe falls")
	a.gear = a.Gear.new()
	a.gear.restore()
	a.resume_journey()
	check(w.lesson==2 and w.opened==[chest] and a.hero==w.milestones()[1] and w.destination==w.data.shrines[0],
		"cold resume uses the lesson checkpoint and preserves detour loot")
	for index in w.SHORE_FINDS:
		var place = w.data.nodes[index]
		var before = a.gear.coins
		a.change_screen("map")
		a.menu_click(w.chart_point(place))
		check(w.destination==place and not w.route.is_empty(),"mark "+w.place_name(place))
		a.hero = place
		a.travel()
		check(a.gear.coins==before+3 and not w.pinned.is_finite() and w.destination==w.data.shrines[0],
			"collect the find and resume the pilgrimage")
		a.gear = a.Gear.new()
		a.gear.restore()
		a.resume_journey()
		a.hero = place
		a.travel()
		check(a.gear.coins==before+3 and not w.choose_route(w.chart_point(place),a.hero,a.gear.discoveries),
			"claimed coins cannot pay out or be marked again after a reload")

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(781)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	starter_prompts()
	detour()
	a.sound.suspend(true)
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.4).timeout
	quit(1 if failures else 0)
