extends SceneTree
# Compare identical camera paths, measuring real draw command preparation.
class GrassTimer extends "res://frame_meter.gd":
	func draw(_a):
		pass

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var capture = "--capture" in OS.get_cmdline_user_args()
	var frames = 10 if capture else 125
	if capture and DisplayServer.get_name()=="headless":
		quit(2)
		return
	if not capture:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = Vector2i(1176,540)
		await process_frame
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	a.started = true
	print("logical viewport ",a.get_viewport_rect().size)
	a.meter = GrassTimer.new()
	a.meter.mode = 2
	for area in ([0,1,2,3,4,5] if capture else [0,2,5,1]):
		seed(7811+area)
		a.area = area
		a.reset()
		a.gear.detail = true
		a.mobs.clear()
		a.clock = 7.
		# Match the path at Lion’s Rest, then the dense grain near Sail Hill.
		var at = a.world.data.nodes[6]+Vector2(12.,-115.) if area==0 else a.world.START
		if area==2: at = Vector2(1230.0625,1078.25)
		var grass = []
		var order = []
		var total = []
		var all_times = []
		var counts = []
		var near = {}
		for m in a.grove.ordered(a.world,[],Rect2(at-Vector2(470,270),Vector2(940,540))):
			if m.name=="grass" and (not near or at.distance_squared_to(m.p)<at.distance_squared_to(near.p)): near=m
		for i in frames:
			a.clock = 7.+i/60.
			var shift = clampf((i-24.)/80.,0.,1.)
			a.hero = at+Vector2(shift*189.,shift*63.)
			if capture and near and i>=2:
				a.hero=near.p+Vector2(11.,-2.)
				a.velocity=Vector2(160.,0.)
				if i==3: a.grove.affect(a,a.hero,122.,"ice")
				if i==4:
					a.clock+=5.
					a.grove.affect(a,a.hero,122.,"fire")
				if i>=5: a.clock+=5.5
				if i==7:
					a.gear.detail=true
					for k in 3: a.mobs.append(a.dict_mob(a.hero+Vector2(-150.+120.*k,68.),k,500))
				if i==8: a.mobs.clear()
				if i==6:
					a.gear.detail=false
					a.hero+=Vector2(170.,-11.)
			a.feet.reset(a.hero,a.face)
			a.follow(0.)
			a.meter.start()
			a.meter.timings.fill(0)
			a.queue_redraw()
			await process_frame
			if capture:
				await RenderingServer.frame_post_draw
				var h=HashingContext.new()
				h.start(HashingContext.HASH_SHA256)
				h.update(root.get_texture().get_image().save_png_to_buffer())
				print("hash area-%d-%d.png "%[area,i],h.finish().hex_encode())
			if i>=8 or capture:
				var combined := 0
				for value in a.meter.timings: combined+=value
				all_times.append(combined)
				grass.append(a.meter.timings[a.meter.GRASS])
				order.append(a.meter.timings[a.meter.ORDER])
				total.append(a.meter.timings[a.meter.GRASS]+a.meter.timings[a.meter.ORDER]+a.meter.timings[a.meter.PROPS])
				counts.append(a.meter.grass)
		grass.sort()
		order.sort()
		total.sort()
		all_times.sort()
		var mid = grass.size()>>1
		if counts.min()<=0 or grass[mid]<=0:
			printerr("FAIL: missing grass samples for area ",area)
			quit(1)
			return
		print("area ",area," at ",at," grass ",counts.min(),"-",counts.max()," us median ",grass[mid]," p95 ",grass[floori(.95*grass.size())]," sort ",order[mid]," combined ",total[mid]," all ",all_times[mid])
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.2).timeout
	quit()
