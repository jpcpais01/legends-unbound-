extends SceneTree
# Use a fresh XDG_DATA_HOME and a graphical display. Exercise the real
# loader once per motion setting, then replay just the ready-to-home path.
var failures = 0
var home

func _initialize():
	run.call_deferred()

func check(ok,message):
	if ok: print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures += 1

func capture(name):
	await process_frame
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	if "--frames" in OS.get_cmdline_user_args():
		frame.save_png(OS.get_environment("XDG_DATA_HOME")+"/"+name+".png")
	return frame

func tap():
	var e = InputEventScreenTouch.new()
	e.position = home.to_global(home.title+home.buttons()[0].get_center())
	e.pressed = true
	home._input(e)
	e.pressed = false
	home._input(e)

func replay(mode,fps,shorten):
	home.view = home.View.LOADING
	home.progress = 1.
	home.reveal = 0.
	home.skip = false
	home.clock = 0.
	home.age = 2.
	var dt = 1./fps
	if shorten: tap()
	var frames = 0
	var last = 0.
	var continuous = true
	while home.view==home.View.LOADING and frames<2*fps:
		home._process(dt)
		frames+=1
		if home.reveal<=last or home.reveal-last>.082: continuous = false
		last = home.reveal
	var duration = .62 if shorten else (.92 if mode!=0 else 1.48)
	var valid = continuous and home.view==home.View.HOME and home.reveal==1. and absf(dt*frames-duration)<=dt+.0001
	check(valid,"mode %d at %d FPS, shortened %s, %d frames" % [mode,fps,shorten,frames])
	if shorten: return
	var t = home.clock
	var phase = home.sky.material.get_shader_parameter("time")
	for i in fps: home._process(dt)
	var delta = home.sky.material.get_shader_parameter("time")-phase
	check(absf(delta-[1.45,.82,0.][mode])<.001 and absf(home.clock-t-(0. if mode==2 else 1.))<.001,
		"one second of background motion in mode %d at %d FPS" % [mode,fps])

func startup(mode):
	var cfg = ConfigFile.new()
	cfg.set_value("hero","reduced_motion",mode!=0)
	if mode==2: cfg.set_value("hero","still_title",true)
	cfg.set_value("graphics","fps",30 if mode==1 else 60)
	if cfg.save("user://relics.cfg")!=OK:
		quit(2)
		return
	home = load("res://Home.tscn").instantiate()
	root.add_child(home)
	home.set_process(false)
	var prefix = "intro-%d-" % mode
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_VOLUMEUP
	home._input(key)
	check(not home.skip,"volume keys leave the opening intact")
	var initial = home.sky.transform
	var ready = false
	for i in 900:
		home._process(.05)
		if home.progress==1.:
			ready = home.arena!=null and home.arena.is_inside_tree() and home.reveal==0.
			break
		await process_frame
	check(ready and home.gear.motion_mode()==mode,"loaded world and saved motion mode before the first reveal frame")
	if not ready:
		quit(1)
		return
	var before = await capture(prefix+"0")
	home._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var t = home.clock
	home._process(2.)
	check(home.reveal==0. and home.clock==t,"suspended app cannot consume the transition")
	home._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	home._process(2.)
	check(home.reveal>0. and home.reveal<.15,"a long resume frame cannot skip the opening")
	while home.reveal<.57: home._process(1./60.)
	var mid = await capture(prefix+"1")
	check(home.view==home.View.LOADING and home.lettering.visible and home.lettering.modulate.a>0. and home.lettering.modulate.a<1. and home.cross>0. and home.cross<1.,
		"title and score blend while the world is suspended")
	tap()
	home._process(1./20.)
	check(home.view==home.View.LOADING and home.skip and home.reveal<.7,"a tap during the reveal shortens it without a cut or menu action")
	while home.reveal<1.: home._process(1./60.)
	var after = await capture(prefix+"2")
	check(home.view==home.View.HOME and home.pressed==-1 and home.cross==1. and not home.prologue.playing and not home.arena.visible,
		"home is ready without a leaked tap or choir")
	check((home.sky.transform==initial)==(mode!=0),"only Full moves the camera")
	var zone = Rect2i(0,0,before.get_width()/2,before.get_height())
	check(before.get_region(zone).get_data()!=mid.get_region(zone).get_data() and mid.get_region(zone).get_data()!=after.get_region(zone).get_data(),
		"rendered opening, blend and home frames differ")
	for fps in [20,30,60,120]:
		for shorten in [false,true]: replay(mode,fps,shorten)
	home.music.stop()
	home.arena.sound.music.stop()
	home.arena.sound.outgoing.stop()
	home.queue_free()
	await create_timer(.3).timeout

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	for mode in 3: await startup(mode)
	quit(failures)
