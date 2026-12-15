extends SceneTree
# XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/contact.gd
var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,label):
	if ok: print("PASS: ",label)
	else:
		printerr("FAIL: ",label)
		failures += 1

func stage():
	a.reset()
	a.hero = a.CENTER
	a.started = true
	a.face = 0.
	a.feet.reset(a.hero,a.face)

# A stationary Oracle is the highest narrow target. Start facing away,
# turn through the windup, then measure the actual rendered weapon on
# release, independently of the sweep's hit flag and later follow-through.
func measure_reach(fps):
	stage()
	var dt = 1./fps
	var misses = 0
	for item in a.Gear.SKILLS.size():
		var family = item%a.Gear.FAMILIES
		if family>=4: continue
		a.gear.equipped[0] = item
		for row in 16:
			var dir = Vector2.from_angle(row*TAU/16.)
			for beat in 3:
				a.hero = a.CENTER
				a.face = dir.angle()+PI
				a.feet.reset(a.hero,a.face)
				a.cooldown.fill(0.)
				a.frozen = 0.
				a.swing = -1.
				a.combo = beat
				a.chain_left = 1.
				a.effects.clear()
				a.cut_path.clear()
				var foe = a.dict_mob(a.hero+dir*a.REACH[family],2,5000)
				foe.wait = 10.
				a.mobs = [foe]
				a.cast(0)
				for frame in fps:
					a._process(dt)
					if not a.pending: break
				var held = a.current_pose(item)
				var pose = a.upper_pose(a.clip,a.progress())
				var hand = pose*a.Arms.xy(held.grip)
				var tip = pose*a.Arms.xy(held.tip)
				var pair = Geometry2D.get_closest_points_between_segments(hand,tip,
					foe.home-Vector2(0,72),foe.home-Vector2(0,38))
				var radius = 24. if family==3 or beat==2 else 20.
				if pair[0].distance_to(pair[1])>radius or foe.hp==5000:
					if misses<5: printerr("miss ",a.Gear.NAMES[0][item]," beat ",beat," row ",row)
					misses += 1
	check(misses==0,"all 30 melee strokes reach a high target on release, 16 directions at %d Hz"%fps)

func responses(fps):
	var dt = 1./fps
	stage()
	a.gear.equipped[0] = a.Gear.Weapon.PIKE
	a.mobs = [a.dict_mob(a.hero+Vector2.RIGHT*141.,2,500)]
	a.cast(0)
	a.stick = Vector2.LEFT
	a._process(dt)
	check(a.hero.x<a.CENTER.x and a.step==Vector2.ZERO,"retreat overrides auto-step immediately at %d Hz"%fps)

	stage()
	var foe = a.dict_mob(a.hero+Vector2.RIGHT*100.,1,500)
	foe.awake = true
	foe.wait = 4.
	foe.recover = .5
	foe.push = Vector2.RIGHT*431.
	a.mobs = [foe]
	for i in ceili(fps*.4): a.enemy_turn(foe,dt)
	var expected = 431.*431./2400.
	check(absf(foe.p.x-foe.home.x-expected)<.01,"moth dive brakes at the same point at %d Hz"%fps)

	stage()
	var mark = a.hero
	foe = a.dict_mob(mark+Vector2(42,64),2,500)
	foe.wait = 0.
	a.mobs = [foe]
	a.enemy_turn(foe,dt)
	a.hero += Vector2.RIGHT*70.
	for frame in ceili(.51*fps): a.enemy_turn(foe,dt)
	var locked = a.shots.size()==1 and a.shots[0].v.normalized().is_equal_approx(a.shots[0].p.direction_to(mark))
	check(locked,"close Oracle fires from its crystal through the original mark at %d Hz"%fps)

	stage()
	foe = a.dict_mob(a.hero+Vector2.RIGHT*176.,2,500)
	foe.wait = 4.
	a.mobs = [foe]
	a.projectile(foe.p-Vector2.RIGHT*25.,Vector2.RIGHT,575.,2,a.GOLD,false)
	a._process(dt)
	check(foe.hp<500 and foe.exposure>0. and a.combat_view==0.,"recoil opens local cover on the hit frame at %d Hz"%fps)
	var impact = a.effects.filter(func(f): return f.kind=="impact")
	check(impact.size()==1 and absf(impact[0].p.x-foe.p.x+20.)<.01,"shot sparks on the incoming edge at %d Hz"%fps)
	for i in ceili(fps*.55): a._process(dt)
	check(foe.exposure==0.,"cover returns as the enemy settles at %d Hz"%fps)
	a.projectile(a.hero+Vector2.RIGHT*81.,Vector2.LEFT,176.,2,a.RED,true)
	a._process(dt)
	check(a.combat_view>0.,"incoming shot opens cover without a frame of delay at %d Hz"%fps)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(27)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	a.exploring = false
	a.gear.detail = false
	for fps in [20,30,60,120]:
		responses(fps)
		measure_reach(fps)
	a.queue_free()
	await create_timer(.3).timeout
	quit(1 if failures else 0)
