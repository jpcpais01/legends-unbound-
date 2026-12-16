extends SceneTree

# Toggle only the five visible pose slices. Changed pixels measure the
# actual character that makes it through every overlapping canopy.
class Probe extends "res://arena.gd":
	var omit = false
	func cast_piece(rect,p,tint,z=1.,angle=0.):
		if omit and rect==knight_tile and tint.a>.79 and tint.a<.91: return
		super(rect,p,tint,z,angle)

var failures = 0

func check(ok,message):
	if ok: print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures += 1

func _initialize():
	run.call_deferred()

func frame(a,omit):
	a.omit = omit
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func sample(a,point,combat,tag):
	a.hero = point
	a.combat_view = combat
	a.feet.reset(point,a.face)
	a.follow(0.)
	var empty = await frame(a,true)
	var full = await frame(a,false)
	if OS.has_environment("XDG_DATA_HOME") and "--frames" in OS.get_cmdline_user_args():
		full.save_png(OS.get_environment("XDG_DATA_HOME")+"/"+tag+".png")
	var pixels = root.get_screen_transform().get_scale()
	var foot = Vector2i((point+a.position)*pixels)
	var extent = Vector2i(Vector2(62,115)*pixels)
	var visible = 0
	for y in range(foot.y-extent.y,foot.y+6):
		for x in range(foot.x-extent.x,foot.x+extent.x):
			var diff = full.get_pixel(x,y)-empty.get_pixel(x,y)
			if absf(diff.r)+absf(diff.g)+absf(diff.b)>.09: visible += 1
	return visible/pixels.x/pixels.y

func run():
	var a = Probe.new()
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
		await frame(a,false)
		var behind = await sample(a,point,0.,place)
		var fight = await sample(a,point,1.,place+"-fight")
		var back = await sample(a,point,0.,place+"-return")
		var clear = await sample(a,a.world.START,0.,place+"-open")
		print(place," visible pixels ",[behind,fight,back,clear])
		check(clear>600 and behind>clear*.65,place+" keeps the character visible under overlapping branches")
		check(fight>clear*.65 and absf(behind-back)<10.,place+" returns to the walking fade after combat")
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
