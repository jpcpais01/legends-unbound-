extends SceneTree
# XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/cleave.gd
var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func stage(item,angle,beat):
	a.gear.equipped[0] = item
	a.hero = a.CENTER
	a.face = angle
	a.feet.reset(a.hero,angle)
	a.stick = Vector2.ZERO
	a.velocity = Vector2.ZERO
	a.mobs.clear()
	a.effects.clear()
	a.cut_path.clear()
	a.cooldown.fill(0.)
	a.swing = -1.
	a.chain_left = 1.
	a.combo = beat
	a.target = null

func foe(offset):
	var m = a.dict_mob(a.hero+offset,0,5000)
	m.awake = true
	m.wait = 10.
	m.recover = 1.
	a.mobs.append(m)
	return m

func swing(fps):
	a.cast(0)
	var hits = 0
	var early = false
	while a.progress()<.56:
		var before = a.clock
		a._process(1./fps)
		if not is_equal_approx(a.clock-before,1./fps): return false
		if a.pending and a.touched: early = true
	for f in a.effects:
		if f.kind=="text": hits += 1
	return not early and hits==a.touched.size()

func clusters(fps):
	var clean = true
	var missed = 0
	for item in a.sword_forms:
		for beat in 3:
			var form = a.sword_forms[item][beat]
			if form.clip in ["hew","drive"]: continue
			for i in 16:
				var angle = TAU*i/16.
				var dir = Vector2.from_angle(angle)
				stage(item,angle,beat)
				var rear = foe(-dir*53.)
				var far = foe(dir*171.)
				for off in [-.46,0.,.46]: foe(dir.rotated(off)*67.)
				if not swing(fps) or rear.hp!=5000 or far.hp!=5000: clean = false
				if a.touched.size()!=3:
					if missed<5: printerr("miss ",item," ",form.clip," ",i," ",fps)
					missed += 1
	check(clean,"one hit per body, none during windup, behind or out of reach at %d Hz"%fps)
	check(missed==0,"all crossing sword strokes cleave the three front targets in sixteen bearings at %d Hz"%fps)

func lanes(fps):
	stage(0,0.,0)
	var left = foe(Vector2(68,-22))
	var right = foe(Vector2(68,22))
	a.stick = Vector2.DOWN*.48
	var clean = swing(fps)
	check(clean and a.hero.y>a.CENTER.y and a.attack_dir<0. and left.hp<5000 and right.hp<5000,
		"the crossing cut follows both shoulders while strafing at %d Hz"%fps)
	stage(0,0.,0)
	var first = foe(Vector2(51,0))
	var flank = foe(Vector2(62,29))
	var rear = foe(Vector2(-47,0))
	a.cast(0)
	first.hp = 0
	while a.pending: a._process(1./fps)
	check(a.target==flank and flank.hp<5000 and rear.hp==5000,
		"windup transfers to the surviving flank without turning back at %d Hz"%fps)
	stage(0,0.,0)
	var front = foe(Vector2(63,-18))
	var blocked = foe(Vector2(66,24))
	var cell = a.world.cell(a.hero+Vector2(45,16))
	a.world.nav.set_point_solid(cell,true)
	var valid = a.world.clear_line(a.hero,front.p) and not a.world.clear_line(a.hero,blocked.p)
	clean = swing(fps)
	a.world.nav.set_point_solid(cell,false)
	check(valid and clean and front.hp<5000 and blocked.hp==5000 and a.target==front,
		"solid terrain excludes a flank from aim and damage at %d Hz"%fps)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(27)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	a.started = true
	a.exploring = false
	a.gear.detail = false
	for fps in [20,60]:
		clusters(fps)
		lanes(fps)
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await create_timer(.25).timeout
	quit(1 if failures else 0)
