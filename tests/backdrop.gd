extends SceneTree
# Run with a fresh XDG_DATA_HOME and a real renderer at 1280 × 720.
var home
var failures = 0

func check(passed,message):
	if passed: print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures += 1

func _initialize():
	run.call_deferred()

func settle(view):
	for i in 600:
		await process_frame
		if home.view==view and not home.fading_out and home.fade==0.: return
	printerr("FAIL: timed out waiting for ",view)
	quit(1)

func changed(region,frames):
	await RenderingServer.frame_post_draw
	var first = root.get_texture().get_image().get_region(region)
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	var last = root.get_texture().get_image().get_region(region)
	var count = 0
	for y in first.get_height():
		for x in first.get_width():
			if first.get_pixel(x,y)!=last.get_pixel(x,y): count+=1
	return count

func cycle_motion():
	home.activate(2)
	home.activate(1)
	home.activate(3)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		printerr("Use a fresh save directory")
		quit(2)
		return
	var cfg = ConfigFile.new()
	cfg.set_value("hero","reduced_motion",true)
	if cfg.save("user://relics.cfg")!=OK:
		quit(2)
		return
	home = load("res://Home.tscn").instantiate()
	root.add_child(home)
	check(home.gear.reduced_motion and not home.gear.still_title,"legacy Reduced setting keeps gentle title motion")
	# Stay clear of progress text and moving menu controls.
	var sky = await changed(Rect2i(190,83,840,185),6)
	check(home.view==home.View.LOADING and sky>500,"sky moves while loading with a fixed camera")
	await settle(home.View.HOME)
	var lake = Rect2i(664,518,288,139)
	var origin = home.sky.position
	check(await changed(lake,16)>1000 and home.sky.position==origin,"reflections move with no camera motion in Reduced")
	cycle_motion()
	await process_frame
	check(home.gear.still_title and await changed(lake,12)==0,"Still freezes the reflected light")
	cycle_motion()
	check(not home.gear.reduced_motion and await changed(lake,12)>1000,"Full restarts the landscape")
	home.activate(0)
	home.activate(home.map_choices().find(2))
	await settle(home.View.PLAY)
	home.back_home()
	await settle(home.View.HOME)
	check(home.silk.visible and await changed(Rect2i(1110,345,164,119),16)>1000,"returning from play restores the moving cape")
	home.queue_free()
	await create_timer(.3).timeout
	quit(failures)
