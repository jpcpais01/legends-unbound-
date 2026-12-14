extends SceneTree

func _initialize():
	run.call_deferred()

func shot(path):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/"+path+".png")

func run():
	var arena = load("res://Arena.tscn").instantiate()
	root.add_child(arena)
	await shot("start")
	arena.change_screen("bag")
	await shot("bag")
	arena.area = 1
	arena.reset()
	arena.mobs.clear()
	arena.wave = 3
	arena.spawn()
	arena.cast(2)
	arena.started = true
	arena.set_process(false)
	for j in 17: arena._process(1./60.)
	await shot("boss")
	for i in 16:
		arena.reset()
		arena.face = i*PI/8
		await shot("face"+str(i))
	arena.sound.music.stop()
	for voice in arena.sound.voices: voice.stop()
	await create_timer(.3).timeout
	arena.queue_free()
	await create_timer(.2).timeout
	quit()
