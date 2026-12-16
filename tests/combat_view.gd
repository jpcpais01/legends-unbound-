extends SceneTree

var failures = 0

func check(passed,msg):
	if passed: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	run.call_deferred()

func frame(a):
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func tick(a,dt):
	a.clock += dt
	a.advance_mobs(dt)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		quit(2)
		return
	seed(78)
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	a.exploring = false
	a.area = a.world.RILL
	for fps in [20,60,120]:
		a.reset()
		a.started = true
		var m = a.dict_mob(a.hero+Vector2.RIGHT*68.,0,100)
		m.awake = true
		m.wait = 4.
		a.mobs = [m]
		tick(a,1./fps)
		check(m.exposure==0. and a.combat_view==0.,"chasing alone keeps scenery intact at %d FPS"%fps)
		m.wind = .43
		tick(a,1./fps)
		check(m.exposure>0. and m.exposure<1. and a.combat_view>0. and a.combat_view<1.,"warning eases in at %d FPS"%fps)
		for _i in ceili(.15*fps): tick(a,1./fps)
		check(m.exposure==1. and a.combat_view==1.,"both visible before contact at %d FPS"%fps)
		m.wind = 0.
		m.recover = .09
		for _i in ceili(.23*fps): tick(a,1./fps)
		check(m.exposure>0. and m.exposure<1. and a.combat_view>0.,"recovery fades gradually at %d FPS"%fps)
		a.mobs.clear()
		for _i in fps: tick(a,1./fps)
		check(a.combat_view==0.,"screen closes after the last attack at %d FPS"%fps)
		a.cast(0)
		tick(a,.1)
		check(a.combat_view==1.,"hero strike opens the view at %d FPS"%fps)
	a.reset()
	a.incoming(4,Vector2.LEFT)
	tick(a,.1)
	check(a.combat_view==1.,"a hit opens the view independently of outgoing swings")
	a.reset()
	check(a.combat_view==0. and a.reveal_until<a.clock,"travel clears the reveal")
	var origin = a.hero+Vector2.RIGHT*50.
	for dir in [Vector2.RIGHT,Vector2.LEFT]:
		a.projectile(origin,dir,128.,2,a.RED,true)
		a.advance_shot(a.shots.back(),.01)
		tick(a,.1)
		check((a.combat_view>0.)==(dir==Vector2.LEFT),"only an approaching shot opens the view "+str(dir))
	# Compare the same live scene with and without a reveal. Keep pose,
	# clock, wind and lighting unchanged across all three frames.
	for site in [Vector2(505,1521),Vector2(615,920)]:
		a.reset()
		a.started = true
		var tree = site.x==505
		var type = "oak" if tree else "roof"
		a.hero = a.world.PLANE*site+(Vector2(-240,-187) if tree else Vector2(-108,-97))
		a.face = 0.
		a.travel_face = a.face
		a.feet.reset(a.hero,a.face)
		a.follow(0.)
		var m = a.dict_mob(a.hero+Vector2(205 if tree else 72,-8),2 if tree else 0,100)
		m.wind = .35
		m.awake = true
		a.mobs = [m]
		await frame(a)
		var before = await frame(a)
		a.combat_view = 1.
		var hero = await frame(a)
		m.exposure = 1.
		var both = await frame(a)
		var center = a.hero-a.camera+Vector2(0,a.wading.depth-46)
		# Use the projected pose. The attack and hover move it away from m.p.
		var foe = m.draw_point-a.camera-Vector2(0,46 if tree else 42)
		var changed = 0
		var outside = 0
		var added = 0
		for y in range(0,540,2):
			for x in range(0,960,2):
				var point = Vector2(x,y)
				if hero.get_pixel(x,y)!=before.get_pixel(x,y):
					changed += 1
					if point.distance_to(center)>119.: outside += 1
				if hero.get_pixel(x,y)!=both.get_pixel(x,y):
					added += 1
					if point.distance_to(foe)>(100. if tree else 89.): outside += 1
		print(type," changed ",changed," additional ",added," outside ",outside)
		check(changed>600 and added>240 and outside==0,"only the two local areas fade through the "+type)
		a.combat_view = 0.
		m.exposure = 0.
		var after = await frame(a)
		check(after.get_data()==before.get_data(),"all pixels return to their resting state on the "+type)
	a.sound.suspend(true)
	a.sound.outgoing.stop()
	a.sound.music.stop()
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
