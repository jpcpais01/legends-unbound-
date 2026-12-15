extends SceneTree

# Use the game's coverage pass at full scale, including the live helmet
# and cape. Run with a fresh save and a graphical 960x540 display.
var failures = 0
const LANDMARKS = [[6],[],[2,3,5,6,11],[3,7,9],[4,5],[1,4,14]]

func _initialize():
	run.call_deferred()

func inspect(a,point,caption,obscured=false):
	a.hero = point
	a.feet.reset(point,a.face)
	a.follow(0.)
	# Don't trigger a region transfer when sampling the pass itself.
	a.world.guide(point)
	for i in 2:
		a.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	# A frame without a blocker leaves the previous reduction untouched.
	var hidden = a.cover.result.get_texture().get_image().get_pixel(0,0).g if a.cover.active else 0.
	var message = "%s in region %d hides %.1f%% of the knight"%[caption,a.area,100.*hidden]
	if (hidden>.40)!=obscured:
		printerr("FAIL: ",message)
		failures += 1
	else: print("PASS: ",message)

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	for region in a.world.regions.size():
		a.area = region
		a.reset()
		a.clock = 11.
		a.arrival = 0.
		await inspect(a,a.world.START,"Arrival")
		for index in LANDMARKS[region]:
			await inspect(a,a.world.data.nodes[index],a.world.data.names[index])
		if region==a.world.RILL:
			# A broken coverage pass would report clear at every landmark.
			var oak = a.world.PLANE*Vector2(505,1521)
			await inspect(a,oak-Vector2(0,109),"Behind the Rain oak",true)
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
