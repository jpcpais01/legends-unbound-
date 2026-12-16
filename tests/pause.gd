extends SceneTree
# Drive the actual UI, bus layout and save file. Run with a fresh XDG_DATA_HOME.
var a
var menu
var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		failures += 1
		printerr("FAIL: ",what)

func finger(point,down,index=2):
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = point+a.extra
	event.pressed = down
	root.push_input(event,true)

func tap(point):
	finger(point,true)
	finger(point,false)

func drag(point,index=2):
	var event = InputEventScreenDrag.new()
	event.index = index
	event.position = point+a.extra
	root.push_input(event,true)

func key(code):
	var event = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	root.push_input(event,true)

func selected(row,index):
	var box = menu.choices(row)
	return Vector2(box.position.x+(index+.5)*box.size.x/menu.CHOICES[row].size(),box.get_center().y)

func rail(row,fraction):
	return Vector2(lerpf(menu.RAIL.x,menu.RAIL.y,fraction),menu.row_box(row).position.y+39.)

func shot(file):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+file+".png")

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var legacy = ConfigFile.new()
	legacy.set_value("hero","kills",38)
	legacy.set_value("hero","reduced_motion",true)
	legacy.save("user://relics.cfg")
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.home_requested.connect(func(): pass)
	menu = a.pause_menu
	var g = a.gear
	check(g.volumes==[100,100,100,100] and g.motion_mode()==1 and g.detail and g.kills==38,"legacy save retains motion, mix and progress")
	a.started = true
	g.set_motion(0)
	a.remember_journey()
	var saved = g.journey.duplicate(true)
	tap(Vector2(921,45)+a.top_right)
	var before = [a.clock,a.hero,a.hp,a.cooldown.duplicate()]
	check(a.screen=="pause" and menu.tab==0,"pause opens directly on the audio bars")
	var s = a.sound
	check(s.beds.all(func(v):return v.bus==&"Ambience") and s.music.bus==&"Score" and s.outgoing.bus==&"Score","ambience and both crossfade players routed")
	check(s.voices[0].bus==&"Footsteps" and s.voices[1].bus==&"Footsteps" and s.voices[2].bus==&"Effects","movement and effects use separate channels")
	finger(rail(0,.22),true)
	drag(rail(0,.7))
	check(g.volumes[0]==70 and is_equal_approx(AudioServer.get_bus_volume_linear(2),.49),"drag changes score gain before release")
	drag(rail(0,.11),4)
	finger(menu.RESUME.get_center(),true,4)
	finger(menu.RESUME.get_center(),false,4)
	check(g.volumes[0]==70 and a.screen=="pause","second finger cannot steal slider or resume")
	drag(rail(0,-.8))
	check(g.volumes[0]==0 and AudioServer.is_bus_mute(2),"drag past left edge mutes score completely")
	drag(rail(0,1.3))
	check(g.volumes[0]==100 and not AudioServer.is_bus_mute(2),"right edge restores original mix")
	drag(rail(0,.65))
	finger(rail(0,.65),false)
	tap(rail(1,0.))
	check(AudioServer.is_bus_mute(3) and AudioServer.is_bus_mute(4) and not AudioServer.is_bus_mute(5),"zero effects silences interface and effects independently")
	tap(rail(1,.84))
	tap(rail(2,.76))
	tap(rail(3,.32))
	await shot("mix")
	check(g.volumes==[65,84,76,32] and menu.dragging<0,"four independent levels and clean release")
	tap(menu.MUTE.get_center())
	check(g.muted and AudioServer.is_bus_mute(0),"master mute")
	tap(menu.MUTE.get_center())
	check(not s.muted and g.volumes==[65,84,76,32] and not AudioServer.is_bus_mute(0),"unmute preserves levels")
	tap(menu.tab_box(1).get_center())
	await shot("graphics")
	check(menu.tab==1,"graphics tab")
	tap(selected(0,0))
	tap(selected(1,2))
	var native_settings = a.Gear.new()
	native_settings.restore()
	check(Engine.max_fps==0 and native_settings.frame_cap==0,"native refresh removes the software cap and persists")
	tap(selected(1,0))
	tap(selected(2,1))
	tap(selected(3,2))
	await shot("light")
	check(not g.detail and not a.ground.material.get_shader_parameter("full_detail"),"light preset switches rendered water path")
	check(g.frame_cap==30 and Engine.max_fps==30 and g.camera_shake==1 and g.still_title,"frame limit, camera and motion change immediately")
	var loaded = a.Gear.new()
	loaded.restore()
	check(loaded.journey==saved and loaded.volumes==g.volumes and loaded.camera_shake==1 and loaded.still_title and not loaded.detail and loaded.frame_cap==30,"settings and journey survive reload")
	tap(menu.MAP.get_center())
	check(a.screen=="map","map shortcut")
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(a.screen=="pause" and menu.tab==1,"Android Back from nested map stays paused")
	tap(menu.GEAR.get_center())
	check(a.screen=="bag","gear shortcut")
	tap(Vector2(801,91)+a.BAG_OFFSET)
	check(a.screen=="pause" and before==[a.clock,a.hero,a.hp,a.cooldown],"gear returns to the frozen encounter")
	key(KEY_TAB)
	key(KEY_LEFT)
	check(menu.tab==0 and g.volumes[0]==60,"keyboard tab and adjustment")
	finger(rail(2,.47),true)
	a._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	loaded.restore()
	check(loaded.volumes[2]==47 and menu.dragging<0,"losing focus finishes and saves a pending drag")
	var test = g.practice_copy()
	test.kills = 333
	test.journey.clear()
	a.gear = test
	tap(menu.RESET.get_center())
	loaded.restore()
	check(loaded.kills==38 and loaded.journey==saved and loaded.volumes==[100,100,100,100],"test map shares only the preferences")
	tap(menu.tab_box(1).get_center())
	tap(selected(0,1))
	tap(selected(1,1))
	tap(selected(2,0))
	tap(selected(3,0))
	check(g.detail and g.camera_shake==0 and Engine.max_fps==60 and g.motion_mode()==0,"test map changes sync to the live profile")
	tap(menu.RESUME.get_center())
	check(a.screen=="" and a.stick==Vector2.ZERO and a.touches.is_empty(),"clean touch resume")
	key(KEY_M)
	key(KEY_ESCAPE)
	check(a.screen=="","direct map still returns straight to play")
	key(KEY_P)
	key(KEY_ENTER)
	check(a.screen=="","keyboard resume")
	key(KEY_P)
	a.shake = 5.
	a.clock = 0.
	a.follow(0.)
	var steady = a.camera
	tap(selected(2,1))
	a.follow(0.)
	var low = a.camera.distance_to(steady)
	tap(selected(2,2))
	a.follow(0.)
	check(low>0. and low<a.camera.distance_to(steady),"low shake moves the camera less than full")
	tap(menu.tab_box(0).get_center())
	for size in [Vector2i(960,720),Vector2i(960,540),Vector2i(1170,540),Vector2i(1320,540)]:
		root.size = size
		await process_frame
		await process_frame
		tap(rail(1,.33))
		check(test.volumes[1]==33 and a.screen=="pause","slider centered at "+str(size))
		await shot("audio-"+str(size.x)+"x"+str(size.y))
		tap(rail(1,.88))
		tap(menu.tab_box(1).get_center())
		tap(selected(0,0))
		check(menu.tab==1 and not test.detail,"graphics aligned at "+str(size))
		tap(menu.tab_box(0).get_center())
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = rail(0,.15)+a.extra
	click.pressed = true
	root.push_input(click,true)
	var motion = InputEventMouseMotion.new()
	motion.position = rail(0,.55)+a.extra
	root.push_input(motion,true)
	click.pressed = false
	click.position = motion.position
	root.push_input(click,true)
	check(test.volumes[0]==55 and menu.dragging<0,"mouse drag commits on release")
	a.queue_free()
	await create_timer(.25).timeout
	quit(failures)
