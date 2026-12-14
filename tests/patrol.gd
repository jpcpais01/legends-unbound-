extends SceneTree
# Simulate every camp before input. No camera movement or combat can
# contribute to the observed displacement, gaze or alternating footsteps.
var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(635)
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	for area in 2:
		a.area = area
		a.reset()
		var w = a.world
		var safe = true
		var bounded = true
		var active = true
		var observed = [false,false,false,false]
		var rested = observed.duplicate()
		var glanced = observed.duplicate()
		var count = 0
		for center in w.data.packs+[w.data.boss]:
			a.hero = center
			a.mobs.clear()
			w.visited.clear()
			if center==w.data.boss:
				a.mobs.append(a.dict_mob(center,3,200))
			else:
				a.populate()
				a.mobs = a.mobs.filter(func(m): return m.home.distance_to(center)<80.)
			var moved = {}
			for tick in 360:
				for m in a.mobs:
					var was = m.p
					a.enemy_turn(m,1./30.)
					if m.awake or m.wind>0 or not w.walkable(m.p): safe = false
					if m.p.distance_to(m.home)>a.Patrol.RANGE[m.k]+2.1 or was.distance_to(m.p)>2.1: bounded = false
					if m.stride>.35 and m.running: observed[m.k] = true
					if m.stride>.35 and m.patrol.remaining>0 and not m.running: rested[m.k] = true
					if absf(m.patrol.look)>.26 and not m.running: glanced[m.k] = true
					if m.p.distance_to(m.home)>14.: moved[m.home] = true
			if moved.is_empty(): active = false
			count+=moved.size()
		print("Region ",area," patrolling individuals ",count)
		check(safe,"patrol stays on navigable terrain without attacking before input in region %d"%area)
		check(bounded,"continuous movement inside camp bounds in region %d"%area)
		check(active,"all camps show movement in region %d"%area)
		check(not false in observed and not false in rested and not false in glanced,"all four types move, settle and look around in region %d"%area)
	a.area = 0
	a.reset()
	var hp = a.hp
	for i in 240: a._process(1./30.)
	check(not a.started and hp==a.hp and a.mobs.any(func(m): return m.stride>0.),"mobs patrol before the first input")
	var before = a.mobs.map(func(m):return [m.p,m.dir,m.patrol.remaining])
	a.change_screen("pause")
	for i in 45: a._process(1./30.)
	check(before==a.mobs.map(func(m):return [m.p,m.dir,m.patrol.remaining]),"pause freezes patrol schedules")
	a.change_screen("")
	var p = a.hero+Vector2.RIGHT*110.
	for fps in [20,30,60,120]:
		var modest = true
		for k in 4:
			var m = a.dict_mob(p,k,40)
			a.mobs = [m]
			a.started = false
			for i in 5*fps:
				var prior = m.dir
				a.enemy_turn(m,1./fps)
				if absf(angle_difference(prior,m.dir))>a.Patrol.TURN[k]/fps+.001: modest = false
			if m.awake or m.stride==0: modest = false
			a.started = true
			a.enemy_turn(m,1./fps)
			if not m.awake: modest = false
		check(modest,"limited turns and immediate alert after input at %d FPS"%fps)
	var far = a.dict_mob(a.hero+Vector2.RIGHT*360.,0,500)
	a.mobs=[far]
	a.hit(far,1)
	a.enemy_turn(far,.03)
	check(far.awake and far.patrol.attention<1.,"a distant hit interrupts the routine")
	a.queue_free()
	await create_timer(.35).timeout
	quit(1 if failures else 0)
