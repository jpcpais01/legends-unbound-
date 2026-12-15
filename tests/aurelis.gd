extends SceneTree
# Test the old end-of-journey save, city unlocks, combat and profile isolation.
var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func visit(p):
	a.hero = p
	a.travel()

func reload_profile():
	a.gear.restore()
	a.resume_journey()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(794)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var w = a.world
	a.area = w.MEADOW
	a.reset()
	check(w.data.shrines.is_empty() and w.data.caches.is_empty() and w.data.packs.is_empty(),"the Sunmeads have no encounters or collectible objectives")
	var retired = ["belfry","bell","chest","gate","bars","shrine","watchman"]
	check(not w.data.props.any(func(prop): return prop[0].rstrip("0123456789_") in retired),"no bell towers, chests or gate structures remain in the meadow")
	check(w.unlocked and w.clear_line(w.pass_at+w.SOUTH*90.,w.trailhead) and w.clear_line(w.trailhead,w.data.exit),"the pass is open on first arrival")
	visit(w.pass_at+w.SOUTH*24.)
	check(w.checkpoint==w.START,"the checkpoint stays at the entrance until the crossing")
	visit(w.pass_at-w.SOUTH*24.)
	var snapshot = a.gear.journey
	visit(w.pass_at+w.SOUTH*24.)
	visit(w.pass_at-w.SOUTH*24.)
	check(w.checkpoint==w.trailhead and snapshot.get("summit",false) and is_same(snapshot,a.gear.journey),"recrossing the pass does not repeat the checkpoint")
	reload_profile()
	check(a.hero==w.trailhead and w.unlocked and w.walkable(a.hero),"the new trailhead checkpoint survives a restart")

	# Pre-0.19.1 saves store bell and chest positions in plan coordinates.
	# Keep the latest resting place, even if the bells were rung out of order.
	var bells = [Vector2(2640,990),Vector2(805,515),Vector2(1680,1380)]
	var old_chest = Vector2(320,1250)
	a.gear.journey = {"area":w.MEADOW,"lit":[],"opened":[old_chest],"unlocked":false}
	a.gear.save()
	reload_profile()
	check(a.hero==w.START and w.unlocked and not w.route.is_empty(),"a chest-only legacy save resumes at the entrance with the road open")
	var loadout = a.gear.ranks.duplicate(true)
	visit(w.PLANE*old_chest)
	check(a.gear.ranks==loadout and w.opened.is_empty(),"a retired chest cannot repeat an old reward")
	for count in range(1,4):
		a.gear.journey = {"area":w.MEADOW,"lit":bells.slice(0,count),"opened":[old_chest],"unlocked":count==3}
		a.gear.save()
		reload_profile()
		var expected = w.PLANE*bells[count-1]+Vector2(0,39)
		check(a.hero==expected and w.walkable(a.hero) and w.unlocked and not w.route.is_empty() and w.lit.is_empty() and w.opened.is_empty(),"legacy save resumes at resting place %d in activation order"%count)
	# The original end-of-journey save has summit=true and no first_light.
	a.gear.journey.summit = true
	a.gear.save()
	reload_profile()
	check(a.hero==w.trailhead and w.threshold(a.hero)>.9 and w.walkable(a.hero) and w.unlocked,"the former summit checkpoint takes precedence over old bell coordinates")
	visit(w.data.exit)
	check(a.area==w.CITY and a.arrival==3.8 and w.task()=="MIRRORS  0 / 3" and w.threshold(a.hero)==0.,"walk into Aurelis without ending the cycle")
	var cells = []
	for region in w.regions:
		var count = 0
		# Compare streets and gardens on land. "2" is wading water.
		for row in region.grid: count += row.count("1")
		cells.append(count)
	check(cells[w.CITY]>cells.slice(0,w.CITY).max() and cells[w.CITY]>cells.slice(w.CITY+1).max(),"Aurelis has the most reachable street and garden area")
	a._process(.05)
	check(a.overlooking and a.camera.distance_to(a.hero)>800.,"the establishing shot frames the minster")
	var press = InputEventScreenTouch.new()
	press.position = a.extra+Vector2(470.,305.)
	press.pressed = true
	a._input(press)
	a._process(.04)
	check(not a.overlooking and a.arrival==0. and (a.hero-a.camera).distance_to(a.CENTER)<1.,"a tap returns to the knight without carrying the pan into play")
	a.gear.reduced_motion = true
	a.arrival = 3.8
	a._process(.04)
	check(not a.overlooking and (a.hero-a.camera).distance_to(a.CENTER)<1.,"reduced motion retains the objective without the camera move")
	a.gear.reduced_motion = false
	a.arrival = 0.
	check(w.data.shrines.size()==3 and w.data.packs.size()==14 and w.data.caches.size()==5,"the city has three mirrors, fourteen camps and five treasures")
	var connected = true
	for p in w.data.shrines+w.data.packs+w.data.caches+[w.data.boss,w.data.exit]:
		if w.path(a.hero,p).is_empty(): connected = false
	for p in w.data.shrines:
		if not w.walkable(p+Vector2(0,39)): connected = false
	check(connected,"all landmarks and retry points are reachable")
	visit(w.data.exit)
	check(a.screen=="" and a.guardian==null and not w.unlocked,"the sealed gateway cannot skip the mirrors")
	var chest = w.data.caches[2]
	w.choose_route(w.chart_point(chest),a.hero)
	check(w.destination==chest and w.route.size()>1,"map routing to an optional reliquary")
	visit(chest)
	check(w.pinned==Vector2.INF and w.opened==[chest],"opening a chest returns guidance to the mirrors")

	var first = w.data.shrines[2]
	a.hp = 1
	a.clock += .1
	a.projectile(first,Vector2.RIGHT,200.,10,a.RED,true)
	a.projectile(first+Vector2.DOWN*300.,Vector2.RIGHT,200.,10,a.RED,true)
	a.projectile(first,Vector2.RIGHT,200.,10,a.GOLD,false)
	visit(first)
	check(w.lit==[first] and a.ring_times[first]==a.clock and a.hp==a.gear.max_hp() and a.ward_time==a.invul and a.invul>=1.,"a mirror heals and grants a brief ward")
	check(a.shots.size()==2 and a.shots[0].enemy and not a.shots[1].enemy,"the flash clears only nearby enemy shots")
	a.hp -= 1
	visit(first)
	check(a.hp<a.gear.max_hp() and w.task()=="MIRRORS  1 / 3","the flash cannot be farmed")
	a.invul = 0.
	a.hurt(999)
	a.menu_click(Vector2(480,335))
	check(a.hero==first+Vector2(0,39) and w.opened==[chest] and w.lit==[first],"retry keeps mirror and treasure progress")
	visit(w.data.shrines[0])
	check(a.guardian==null and w.task()=="MIRRORS  2 / 3","two mirrors cannot summon the Regent")
	visit(w.data.shrines[1])
	reload_profile()
	var king = a.guardian
	check(king!=null and w.task()=="SLAY REGENT" and w.destination==w.data.boss and not w.unlocked,"restoring three mirrors summons the Regent")

	# Change phases and dodge during the first warning. Only the next fan
	# should widen, and its open flank should alternate.
	a.mobs = [king]
	a.started = true
	a.hero = w.move(king.p,Vector2.LEFT*126.)
	a.enemy_turn(king,.02)
	var lanes = a.surge_angles(king)
	check(king.surge==.9 and lanes.size()==5 and a.shots.is_empty(),"the first five rays are signaled for 900 ms")
	a.hero = w.move(a.hero,Vector2.DOWN*40.)
	king.hp = king.max*.49
	for i in 44: a.enemy_turn(king,.02)
	check(a.shots.is_empty() and lanes==a.surge_angles(king) and absf(angle_difference(king.dir,king.surge_angle))<.01,"neither dodging nor a phase change redirects a warning")
	a.enemy_turn(king,.02)
	var aligned = a.shots.size()==5
	for i in a.shots.size():
		if absf(angle_difference(lanes[i],a.shots[i].v.angle()))>.001: aligned = false
	check(aligned and king.rest_until>a.clock+.5,"each warned lane fires once, followed by a recovery window")
	a.clock += 5.
	a.shots.clear()
	a.enemy_turn(king,.02)
	check(king.rays==7 and king.surge_angle<king.p.angle_to_point(a.hero),"at half health the fan widens on the opposite flank")
	a.hit(king,5000)
	a.travel()
	check(w.unlocked and w.task()=="ENTER GATE" and w.destination==w.data.exit,"beating the Regent reveals the final gate")
	check(a.drops.size()==1 and a.drops[0].slot==0 and a.drops[0].tier==3,"the Regent always awards a legendary weapon")
	var reward = a.drops[0].item
	var original = a.gear.ranks[0][reward]
	a.collect_all()
	check(a.gear.ranks[0][reward]==original+2 and a.gear.regent_drop([])!=reward,"a double rank is granted and missing legendary designs are prioritized")
	reload_profile()
	check(w.unlocked and a.guardian==null,"the Regent stays defeated after claiming his reward")
	visit(w.data.exit)
	check(a.screen=="won" and a.gear.journey.first_light,"the journey ends at First Light")
	a.menu_click(Vector2(480,398))
	a.travel()
	check(a.screen=="" and a.gear.cycle==0,"keep exploring cannot immediately reopen the ending")
	reload_profile()
	check(a.hero==w.forecourt() and w.walkable(a.hero) and a.hero.distance_to(w.data.exit)>56.,"the final checkpoint is outside the ending trigger")

	var campaign = a.gear
	var before = FileAccess.get_file_as_bytes(campaign.PATH)
	a.gear = campaign.practice_copy()
	a.reset()
	visit(first)
	a.remember_journey()
	check(w.lit==[first] and FileAccess.get_file_as_bytes(campaign.PATH)==before,"a practice visit leaves the campaign untouched")
	a.queue_free()
	await create_timer(.3).timeout
	quit(1 if failures else 0)
