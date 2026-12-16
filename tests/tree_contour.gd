extends SceneTree

# The coverage ratio alone cannot tell us whether the final frame actually
# shows the knight. Look for the bright rim in the phone-sized framebuffer.
var failures = 0

func check(ok,message):
	if ok: print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures += 1

func _initialize():
	run.call_deferred()

func sample(a,point,combat):
	a.hero = point
	a.combat_view = combat
	a.feet.reset(point,a.face)
	a.follow(0.)
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var coverage = 0.
	if a.cover.active: coverage = a.cover.result.get_texture().get_image().get_pixel(0,0).g
	var frame = root.get_texture().get_image()
	var pixels = root.get_screen_transform().get_scale()
	var foot = Vector2i((point+a.position)*pixels)
	var extent = Vector2i(Vector2(82,132)*pixels)
	var rim = 0
	for y in range(foot.y-extent.y,foot.y+12):
		for x in range(foot.x-extent.x,foot.x+extent.x):
			var c = frame.get_pixel(x,y)
			if c.r>.98 and absf(c.g-.91)<.025 and absf(c.b-.56)<.025: rim += 1
	return [coverage,rim/pixels.x/pixels.y]

func run():
	var a = preload("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	for region in [a.world.RILL,a.world.PROLOGUE]:
		var oak = region==a.world.RILL
		var place = "Shrine of Rain" if oak else "Shell Cove"
		var point = Vector2(1681,1500) if oak else Vector2(1504,1064)
		a.area = region
		a.reset()
		a.started = true
		a.clock = 11.
		a.arrival = 0.
		a.world.seek_lesson(3 if oak else 2,point)
		var behind = await sample(a,point,0.)
		var fight = await sample(a,point,1.)
		var back = await sample(a,point,0.)
		var clear = await sample(a,a.world.START,0.)
		print(place," [coverage, rim pixels] ",behind," ",fight," ",back," ",clear)
		check(behind[0]>(.6 if oak else .95) and behind[1]>75.,place+" shows the covered pose in the final frame")
		check(fight[1]<behind[1]*.25 and back[1]>75.,place+" restores the outline after combat")
		check(clear[0]<=.4 and clear[1]<10.,place+" leaves no outline after stepping clear")
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
