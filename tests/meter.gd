extends SceneTree
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures+=1

func capture(name,frames):
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	if "--frames" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+name+".png")

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.area = a.world.RILL
	a.reset()
	a.started = true
	a.arrival = 0.
	a.change_screen("pause")
	var ui = a.pause_menu
	var meter = a.meter
	ui.press(a,ui.tab_box(1).get_center())
	check(a.gear.meter_mode==0 and meter.viewports.is_empty(),"no renderer timers by default")
	ui.press(a,ui.choices(4).end-Vector2(12,12))
	await capture("meter-options",2)
	var saved = a.Gear.new()
	saved.restore()
	check(saved.meter_mode==2 and saved.practice_copy(false).meter_mode==2,"detail setting survives reload and practice maps")
	ui.press(a,ui.RESUME.get_center())
	await capture("meter-detail",14)
	print("Average ms ",meter.frame_ms,"  Rows ",meter.rows,"  Main ",meter.gpu_world,"  Cast ",meter.gpu_cast)
	check(meter.mode==2 and meter.history.size()>5 and meter.frame_ms>0. and meter.p95>0.,"live frame intervals and percentiles")
	check(meter.peak_ms>=meter.p95 and meter.late_frames<=meter.history.size(),"isolated frame spikes remain visible above P95")
	check(meter.rows[meter.SIM]>0. and meter.rows[meter.FIGURES]>0. and meter.rows[meter.HUD]>0. and meter.rows[meter.GRASS]>0.,"CPU time in simulation, character, HUD and grass passes")
	check(meter.gpu_label(0.)=="—" and meter.gpu_label(-1.)=="—","no fabricated GPU times when queries unavailable")
	a.change_screen("pause")
	await capture("suspended",2)
	check(meter.mode==0 and meter.viewports.is_empty(),"pause releases renderer queries")
	ui.press(a,ui.choices(4).get_center())
	ui.press(a,ui.RESUME.get_center())
	await capture("meter-compact",6)
	check(meter.mode==1 and meter.viewports.is_empty() and meter.frame_ms>0.,"compact FPS mode needs no renderer queries")
	a.change_screen("pause")
	ui.press(a,ui.choices(4).position+Vector2(12,12))
	ui.press(a,ui.RESUME.get_center())
	await capture("meter-off",3)
	check(meter.mode==0 and meter.frame_start==0,"turning off stops sampling")
	a.sound.suspend(true)
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.3).timeout
	quit(1 if failures else 0)
