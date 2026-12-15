extends SceneTree
# Contact checks use the live release pose and the same depth entries
# passed to Arena. Run headless with an isolated XDG_DATA_HOME.

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.exploring = false
	a.area = 1
	a.reset()
	a.gear.equipped[0] = a.Gear.Weapon.STORMSPIRE
	for i in 12:
		a.reset(true)
		a.started = true
		a.hero = a.world.data.boss
		a.face = i*TAU/12.
		a.feet.reset(a.hero,a.face)
		var axis = Vector2.from_angle(a.face)
		var foe = a.dict_mob(a.hero+axis*116.,0,500)
		foe.wait = 10.
		a.mobs = [foe]
		a.cast(1)
		for j in 18:
			a._process(1./60.)
			if not a.pending: break
		var arcs = a.effects.filter(func(e):return e.kind=="arc")
		var actors = []
		if arcs: a.magic.chain(a,actors,arcs[0],0.)
		var tip = a.blade_at(a.progress())[1]
		check(foe.hp<500 and actors and actors[-1].path[0].is_equal_approx(tip) and
			actors[-1].path[-1].is_equal_approx(arcs[0].extra+Vector2.UP*49.),
			"Stormspire discharge follows the blade at %d degrees"%(i*30))

	var actors = []
	var enemy = a.mobs[0]
	enemy.slow = 2.
	a.magic.affliction(actors,enemy)
	var shift = Vector2(26.,-4.)
	enemy.p += shift
	a.magic.affliction(actors,enemy)
	check(actors.size()==4 and actors[2].p-actors[0].p==shift and actors[3].p-actors[1].p==shift,
			"ice stays on both ankles through knockback")
	actors.clear()
	enemy.bound = true
	a.magic.affliction(actors,enemy)
	check(actors.size()==1 and actors[0].key=="briar","binding replaces frost")
	actors.clear()
	enemy.slow = 0.
	a.magic.affliction(actors,enemy)
	check(actors.is_empty(),"no lingering ankle effect after recovery")
	var drain = a.fx("drain",enemy.p,a.RED,.48,a.hero)
	a.hero += shift
	a.magic.siphon(a,actors,drain,.81)
	check(actors and actors[-1].key=="wound" and
			(actors[-1].p+Vector2.UP*actors[-1].raise).is_equal_approx(a.hero+Vector2.UP*(51.*a.feet.stature-a.wading.depth)),
			"Blood Moon returns to the moving hero's chest")
	a.queue_free()
	await create_timer(.2).timeout
	quit(failures)
