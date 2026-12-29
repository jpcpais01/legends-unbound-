extends SceneTree

# Check pixels in the final window, with the entire world canvas suppressed.
# Neither a good offscreen texture nor a passing geometry test is enough.
var a

func _initialize():
	if DisplayServer.get_name()=="headless" or OS.get_environment("STARFALL_TEST")!="1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(1)
		return
	run.call_deferred()

func read():
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(Rect2i(502,148,276,260)).get_data().to_int32_array()

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1280,720)
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.started=true
	a.muted=true
	a._process(.016)
	a.self_modulate=Color.TRANSPARENT
	for mode in [false,true]:
		a.set_panel("settings")
		if mode!=a.safe_sprites:a.choose(a.COURIER_SPRITES)
		a.set_panel("")
		a._process(.016)
		var layer=a.courier_layer
		if not layer or not layer.visible or layer.material or layer.use_parent_material or a.safe_sprites!=mode:
			print("Independent sprite layer missing")
			quit(1)
			return
		var shown=await read()
		layer.hide()
		var absent=await read()
		var count=0
		for i in shown.size():
			if shown[i]!=absent[i]:count+=1
		print("Final-screen character pixels, Safe sprites ",mode,": ",count)
		if count<2200:
			quit(1)
			return
		layer.show()
	a.queue_free()
	await create_timer(.75).timeout
	quit()
