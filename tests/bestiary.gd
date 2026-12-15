extends SceneTree
# Exercise the shared pursuit / warning loop without relying on chapter
# progress or the particular location of the current encounter.
var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func windup(id,p,hp,dt):
	a.hero = p
	a.invul = 0.
	a.hp = 120
	a.shots.clear()
	a.effects.clear()
	var m = a.dict_mob(p-Vector2(50,0),mini(id,3),100)
	a.Bestiary.configure(m,id==4)
	m.hp = hp
	m.awake = true
	m.wait = 0.
	a.mobs = [m]
	a.advance_mobs(dt)
	return m

func finish(m,dt):
	for i in ceili(1.2/dt):
		if m.wind<=0.: break
		a.advance_mobs(dt)

func patterns(p,fps):
	var dt = 1./fps
	for id in 5:
		var m = windup(id,p,100,dt)
		check(m.wind>=.55 and a.hp==120 and a.shots.is_empty(),m.title+" gives advance warning at %d Hz"%fps)
		a.hero += Vector2(0,81)
		finish(m,dt)
		check(a.hp==120 and m.aim==p,m.title+" locks its mark before release")
		m = windup(id,p,100,dt)
		finish(m,dt)
		if id<4:
			check(a.hp==120-a.Bestiary.DAMAGE[id],m.title+" deals one hit on the mark")
		if id==1: check(m.push.x>300.,"moth dives through the mark")
		if id==3: check(m.marks.size()==3,"first Graftkeeper row has three roots")
		if id==4:
			check(a.shots.size()==3 and m.turn<0,"first fan leaves space for a close attack")
			a.shots.clear()
			m.recover = 0.
			m.wait = 0.
			a.advance_mobs(dt)
			finish(m,dt)
			check(a.shots.is_empty() and m.turn>0 and a.hp==107,"the Abbess alternates fan and pool")
	var keeper = windup(3,p,50,dt)
	check(keeper.marks.size()==5,"the second root row crosses the first at half life")
	a.hero += Vector2(55,55)
	finish(keeper,dt)
	check(a.hp==120,"diagonal escape avoids both rows")
	var abbess = windup(4,p,50,dt)
	a.hero += Vector2(0,81)
	finish(abbess,dt)
	var locked = a.shots.size()==5
	for i in a.shots.size():
		if not a.shots[i].v.normalized().is_equal_approx(a.Bestiary.direction(abbess,i)): locked = false
	check(locked,"all five late jets follow the warning angles")

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	a.area = a.world.RILL
	a.reset()
	a.started = true
	var p = a.world.data.boss
	for fps in [30,60]: patterns(p,fps)
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
