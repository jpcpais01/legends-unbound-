extends SceneTree
# Render the complete lifetime of each skill, including the last fading pixels.
# Run at 960 x 540 with an isolated XDG_DATA_HOME and a graphical display.
func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		printerr("Use an empty XDG_DATA_HOME and --resolution 960x540")
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var failures = 0
	for k in 9:
		a.area = k%2
		a.gear.equipped[0] = k%6
		a.gear.equipped[2] = k%3
		a.reset()
		a.started = true
		var victim = a.dict_mob(a.hero+Vector2.RIGHT*148,0,500)
		a.mobs = [victim]
		a.face = 0.
		a.cast(1 if k<6 else 2)
		for j in 28:
			a._process(1./30.)
			await process_frame
			await RenderingServer.frame_post_draw
			if j==(6 if k<6 else 9):
				var frame = root.get_texture().get_image().get_region(Rect2i(283,65,476,410))
				frame.save_png(OS.get_environment("XDG_DATA_HOME")+"/skill-%02d.png"%k)
		var title = a.Gear.SKILLS[k] if k<6 else a.Gear.SUPERS[k-6]
		if victim.hp>=500:
			printerr("No damage from ",title)
			failures += 1
		else:
			print("PASS: ",title)
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.4).timeout
	quit(failures)
