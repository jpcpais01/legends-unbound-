extends SceneTree

# Exercise the same GPU reduction as the game with known numbers of
# covered pixels. Check equality, one extra pixel, depth and stale frames.
var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	var system = preload("res://occlusion.gd").new()
	system.result = system.target(root,2)
	system.blocks = system.target(system.result,20)
	var count = system.screen(system.blocks,preload("res://art/coverage_blocks.gdshader"))
	var total = system.screen(system.result,preload("res://art/coverage_total.gdshader"))
	total.set_shader_parameter("blocks",system.blocks.get_texture())
	var pose = Image.create(300,300,false,Image.FORMAT_RGBA8)
	pose.fill_rect(Rect2i(70,50,100,100),Color(1,1,.95,1))
	count.set_shader_parameter("hero_pose",ImageTexture.create_from_image(pose))
	var mask = Image.create(300,300,false,Image.FORMAT_RGBA8)
	for n in [0,3999,4000,4001,10000,3000,0]:
		mask.fill(Color.BLACK)
		mask.fill_rect(Rect2i(70,50,100,n/100),Color.WHITE)
		mask.fill_rect(Rect2i(70,50+n/100,n%100,1),Color.WHITE)
		count.set_shader_parameter("blockers",ImageTexture.create_from_image(mask))
		for view in [system.result,system.blocks]: view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var value = system.result.get_texture().get_image().get_pixel(0,0)
		check((value.r>.5)==(n>4000) and absf(value.g-n*.0001)<.003,"strict threshold at %d/10000 pixels"%n)
	mask.fill(Color(.6,0,0))
	count.set_shader_parameter("blockers",ImageTexture.create_from_image(mask))
	for view in [system.result,system.blocks]: view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	check(system.result.get_texture().get_image().get_pixel(0,0).g==0.,"hero slices painted after a blocker stay visible")
	system.result.queue_free()
	quit(1 if failures else 0)
