extends SceneTree
# Render both environments at 960 x 540 with an isolated XDG_DATA_HOME.
func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		printerr("Use an empty XDG_DATA_HOME and --resolution 960x540")
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.exploring = false
	a.set_process(false)
	var failures = 0
	var bounds = Rect2(Vector2.ZERO,a.magic.SHEET.get_size())
	for clip in a.magic.frames:
		for rects in a.magic.frames[clip]:
			if not rects[0].has_area() or not bounds.encloses(rects[0]):
				printerr("Invalid effect frame in ",clip)
				failures+=1
	for area in 2:
		var weapons = a.Gear.SKILLS.size()
		for k in weapons+a.Gear.SUPERS.size():
			a.area = area
			a.gear.equipped[0] = k%weapons
			a.gear.equipped[2] = maxi(0,k-weapons)
			a.reset()
			a.started = true
			var victim = a.dict_mob(a.hero+Vector2.RIGHT*148,0,500)
			victim.wait = 10.
			a.mobs = [victim]
			a.face = 0.
			a.cast(1 if k<weapons else 2)
			var lit = false
			var wave = false
			var shaded = false
			var probe = a.hero+Vector2(42,0)
			var ambient = a.shadow_plane(probe).y
			for j in (114 if k==weapons+2 else 40):
				a._process(1./30.)
				await process_frame
				await RenderingServer.frame_post_draw
				lit = lit or a.magic.count>0
				shaded = shaded or a.shadow_plane(probe).y.distance_to(ambient)>.01
				wave = wave or a.magic.wave.w>0
				if j==[9,11,8,9,7,7,9,17,7,22,15,8,11,12,9,11,11][k]:
					var frame = root.get_texture().get_image().get_region(Rect2i(194,74,588,398))
					frame.save_png(OS.get_environment("XDG_DATA_HOME")+"/skill-%d-%02d.png"%[area,k])
			var title = a.Gear.SKILLS[k] if k<weapons else a.Gear.SUPERS[k-weapons]
			if victim.hp>=500 or not lit or not shaded or wave!=(k>=weapons) or a.magic.wave.w>0:
				printerr("Incorrect damage, light or floor wave for ",title)
				failures+=1
			else:
				print("PASS: ",title," area ",area)
			a.reset()
			await process_frame
			await RenderingServer.frame_post_draw
			if a.magic.count!=0 or a.magic.wave.w!=0 or not a.shadow_plane(probe).y.is_equal_approx(ambient):
				printerr("Effect persisted across reset")
				failures+=1
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.4).timeout
	quit(failures)
