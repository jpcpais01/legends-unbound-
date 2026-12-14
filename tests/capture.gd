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
	arena.set_process(false)
	arena.reset()
	arena.change_screen("map")
	await shot("map")
	arena.change_screen("")
	for info in [["ford",1066,324],["meadow",512,900],["shrine",1648,371],["bank",1739,589],["woods",675,1490]]:
		arena.hero = Vector2(info[1],info[2])
		arena.feet.reset(arena.hero,0.)
		arena.follow(0.)
		arena.travel()
		arena.queue_redraw()
		await shot(info[0])
	# Frame the entire arch with space for its spire and the approach.
	arena.hero = arena.world.data.exit+Vector2(0,62)
	arena.feet.reset(arena.hero,0.)
	arena.follow(0.)
	arena.travel()
	arena.queue_redraw()
	await shot("sealed")
	arena.world.unlocked = true
	arena.queue_redraw()
	await shot("open")
	arena.area = 1
	arena.reset()
	await shot("night")
	arena.hero = arena.world.data.boss + Vector2(0,86)
	arena.feet.reset(arena.hero,0.)
	arena.follow(0.)
	arena.world.lit = arena.world.data.shrines.duplicate()
	arena.travel()
	arena.queue_redraw()
	await shot("king")
	arena.cast(2)
	arena.started = true
	for j in 17: arena._process(1./60.)
	await shot("boss")
	arena.reset()
	arena.hero = arena.world.data.exit+Vector2(0,62)
	arena.feet.reset(arena.hero,0.)
	arena.follow(0.)
	arena.travel()
	arena.queue_redraw()
	await shot("spire")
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
