extends SceneTree
# Run with a fresh XDG_DATA_HOME. With --write-movie, capture the real startup path.
var home
var failures = 0
const SCREENS = [Vector2i(960,720),Vector2i(960,540),Vector2i(1200,540),Vector2i(1620,540),Vector2i(1350,540)]

# Keep automated menu tests offline. Deliver a response only after the
# checking state has drawn and received normal input.
class ManualUpdates extends "res://updates.gd":
	func _start(_url,_download):
		request = HTTPRequest.new()
		add_child(request)

	func respond(code):
		_complete(HTTPRequest.RESULT_SUCCESS,code,[],JSON.stringify({
			"draft":false,"prerelease":false,"tag_name":"v"+installed
		}).to_utf8_buffer(),request)


func _initialize():
	run.call_deferred()

func check(ok, description):
	if ok: print("PASS: ",description)
	else:
		printerr("FAIL: ",description)
		failures += 1

func tap(at):
	for down in [true,false]:
		var event = InputEventScreenTouch.new()
		event.index = 1
		event.position = at
		event.pressed = down
		root.push_input(event,true)

func press_key(code):
	var e = InputEventKey.new()
	e.pressed = true
	e.keycode = code
	root.push_input(e,true)

func choose(i):
	tap(home.to_global(home.title+home.buttons()[i].get_center()))

func wait_opening():
	var animated = 0
	var last_time = 0.
	var last_progress = 0.
	var uninterrupted = true
	var reveal_frames = 0
	var reveal_start = 0.
	var blended = false
	for i in 900:
		await process_frame
		if home.view!=home.View.LOADING: break
		if home.worker.is_started() and home.clock>last_time: animated += 1
		if home.progress<last_progress or home.clock-last_time>.125001: uninterrupted = false
		if home.reveal==0.: reveal_start = home.clock
		last_time = home.clock
		last_progress = home.progress
		if home.reveal>0.:
			reveal_frames += 1
			if not home.prepared or home.worker.is_started() or home.progress!=1.: uninterrupted = false
			if home.prologue.playing and home.music.playing and home.cross>0. and home.cross<1.: blended = true
	check(home.view==home.View.HOME and home.reveal==1.,"opening completes")
	check(animated>0 and uninterrupted,"animation advances during background work and reveal waits for all resources")
	var span = home.clock-reveal_start
	check(reveal_frames>=11 and blended and span>=1.479 and span<1.606,"timed camera pullback overlaps both scores")
	check(home.cross==1. and not home.prologue.playing,"choir ends before the menu accepts input")

func wait_view(target):
	for i in 600:
		await process_frame
		if home.view==target and not home.fading_out and home.fade==0.: return
	printerr("FAIL: view timed out ",target," from ",home.view)
	quit(1)

func shot(file):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/"+file+".png")

func check_picker_geometry():
	var bounds = home.get_viewport_rect()
	var safe = Rect2(bounds.size*.03,bounds.size*.94)
	var rects = home.buttons()
	var valid = true
	for i in rects.size():
		var rect = rects[i]
		var origin = home.to_global(home.title+rect.position)
		var end = home.to_global(home.title+rect.end)
		valid = valid and safe.has_point(origin) and safe.has_point(end)
		valid = valid and home.hit(origin.lerp(end,.5))==i
		for j in i: valid = valid and not rect.intersects(rects[j])
	check(valid,"all map touch targets fit the safe area at "+str(bounds.size))

func check_postcards():
	# Sample the paintings themselves, excluding the moving landscape
	# around the panel, focus sparkle and text.
	home.set_process(false)
	var saved = home.clock
	var frames = []
	for t in [0.,.83]:
		home.clock = t
		home.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	var rows = home.buttons()
	for region in home.MAP_NAMES.size():
		var p = home.title+rows[home.map_choices().find(region)].position+Vector2(193,3)
		var crop = Rect2i(Vector2i(p),Vector2i(130,40))
		var changed = 0
		for x in range(crop.position.x,crop.end.x):
			for y in range(crop.position.y,crop.end.y):
				var color = frames[0].get_pixel(x,y)-frames[1].get_pixel(x,y)
				if absf(color.r)+absf(color.g)+absf(color.b)>.09: changed+=1
		check(changed>25,"independent motion in map miniature for "+home.MAP_NAMES[region])
	home.clock = saved
	home.set_process(true)

func check_landscape(landscape):
	var source = Image.new()
	var valid = source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/reach.png"))==OK
	var y = 0
	for i in landscape.textures.size():
		var tile = landscape.textures[i].get_image()
		var rect = Rect2i(landscape.regions[i])
		var pixels = source.get_region(Rect2i(0,y-rect.position.y,tile.get_width(),tile.get_height()))
		if pixels.get_data()!=tile.get_data() or rect.size.x!=source.get_width(): valid = false
		y += rect.size.y
	check(valid and y==source.get_height(),"streamed landscape retains every pixel and the water shader gutters")

func check_panorama():
	# Lock the camera so the test cannot pass on parallax alone.
	root.size = Vector2i(960,540)
	await process_frame
	await process_frame
	home.set_process(false)
	var saved = home.clock
	var frames = []
	var layers = [home.sky,home.pennants,home.woods,home.ridge,home.boughs,home.flowers,home.knight,home.silk]
	var poses = []
	for t in [0.,.78]:
		home.clock = t
		home.animate_scene()
		if poses.is_empty():
			for node in layers: poses.append(node.transform)
		for i in layers.size(): layers[i].transform = poses[i]
		await process_frame
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	var zones = {
		"clouds": Rect2(752,18,168,75), "pennant": Rect2(642,79,34,19),
		"branches": Rect2(4,4,91,67), "plume": Rect2(811,211,60,47),
		"cape": Rect2(854,272,99,102), "flowers": Rect2(851,387,102,50),
		"lake": Rect2(524,378,113,80)
	}
	for part in zones:
		var region = Rect2i(home.get_global_transform_with_canvas()*zones[part])
		var changed = 0
		for x in range(region.position.x,region.end.x):
			for y in range(region.position.y,region.end.y):
				var diff = frames[0].get_pixel(x,y)-frames[1].get_pixel(x,y)
				if absf(diff.r)+absf(diff.g)+absf(diff.b)>.09: changed += 1
		check(changed>region.get_area()*.035,"independent motion in "+part)
	home.clock = saved
	home.animate_scene()
	home.set_process(true)

func run():
	if FileAccess.file_exists("user://relics.cfg") or not OS.has_environment("XDG_DATA_HOME"):
		quit(2)
		return
	home = load("res://Home.tscn").instantiate()
	home.updates.free()
	home.updates = ManualUpdates.new()
	root.add_child(home)
	check(home.view==home.View.LOADING and home.arena==null,"panorama starts before the arena")
	await wait_opening()
	if not home.arena:
		quit(1)
		return
	var a = home.arena
	check(home.progress==1. and not a.visible and not a.can_process(),"world loaded behind title")
	if OS.get_cmdline_user_args().has("--film"):
		await create_timer(9.8).timeout
		choose(0)
		check(home.view==home.View.MAPS,"Begin Journey opens map picker")
		choose(0)
		await wait_view(home.View.PLAY)
		await create_timer(1.7).timeout
	else:
		check_landscape(a.landscape)
		await shot("home")
		choose(0)
		await shot("maps")
		press_key(KEY_UP)
		check(home.focus==6,"keyboard wraps to Back")
		press_key(KEY_ESCAPE)
		check(home.view==home.View.HOME,"Escape returns to the title")
		await check_panorama()
		for dimensions in SCREENS:
			root.size = dimensions
			await process_frame
			await process_frame
			choose(0)
			check(home.view==home.View.MAPS and home.map_choices()==[5,4,0,1,2,3,home.BACK],"all maps available at "+str(dimensions))
			check_picker_geometry()
			if dimensions==Vector2i(960,540): await check_postcards()
			home._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			check(home.view==home.View.HOME,"Android back closes picker")
			choose(2)
			check(home.view==home.View.OPTIONS,"options at "+str(dimensions))
			choose(2)
			await process_frame
			check(home.view==home.View.UPDATES and home.updates.busy(),"tap to check updates at "+str(dimensions))
			home._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			check(home.view==home.View.OPTIONS and not home.updates.busy() and home.focus==2,"Android Back cancels a check")
			choose(2)
			home.updates.respond(503)
			await process_frame
			choose(0)
			check(home.updates.busy(),"retry after connection failure")
			home.updates.respond(200)
			await process_frame
			check(home.updates.state==home.updates.State.CURRENT,"current version has no install prompt")
			choose(1)
			check(home.view==home.View.OPTIONS,"back from Updates at "+str(dimensions))
			choose(3)
			check(home.view==home.View.HOME,"back at "+str(dimensions))
		choose(2)
		choose(0)
		choose(1)
		var loaded = load("res://gear.gd").new()
		loaded.restore()
		check(loaded.muted and loaded.reduced_motion and home.music.stream_paused,"sound and motion persist")
		var t = home.clock
		await process_frame
		await process_frame
		check(home.clock>t,"reduced motion keeps the backdrop alive")
		choose(1)
		loaded.restore()
		check(loaded.still_title and loaded.reduced_motion,"Still is a separate, persistent choice")
		t = home.clock
		await process_frame
		await process_frame
		check(t==home.clock,"Still stops title motion")
		choose(1)
		choose(0)
		choose(3)
		a.gear.ranks[0][1] = 2
		choose(1)
		await wait_view(home.View.VAULT)
		check(a.screen=="bag" and a.clock==0. and not a.is_processing(),"vault is interactive without simulation")
		tap(Vector2(650,222)+a.extra+a.BAG_OFFSET)
		tap(Vector2(801,91)+a.extra+a.BAG_OFFSET)
		await wait_view(home.View.HOME)
		check(a.gear.equipped[0]==1 and not home.returning and a.clock==0.,"vault equips and returns to title")
		choose(0)
		check(home.view==home.View.MAPS,"Begin Journey opens map picker")
		choose(home.map_choices().find(0))
		await wait_view(home.View.PLAY)
		check(a.area==0 and a.gear.campaign==null and a.gear.journey.area==0,"skipping the tutorial starts a saved campaign")
		check(a.screen=="" and a.visible and a.is_processing() and home.music.stream_paused,"journey begins")
		a.started=true
		a.hp=68
		await process_frame
		tap(Vector2(860+70,45)+a.extra+a.top_right)
		check(a.screen=="pause","pause input reached arena")
		tap(Vector2(696,157)+a.extra)
		var score = AudioServer.get_bus_index(&"Score")
		check(a.gear.volumes[0]==50,"music slider at half travel")
		await shot("pause")
		check(a.to_global(a.camera+a.pause_menu.HOME.get_center()).is_equal_approx(a.extra+a.pause_menu.HOME.get_center()), "drawn Home control aligns with its touch target")
		var before = [a.clock,a.hero,a.hp,a.mobs.size()]
		tap(a.pause_menu.HOME.get_center()+a.extra)
		await wait_view(home.View.HOME)
		check(is_equal_approx(AudioServer.get_bus_volume_linear(score),.25),"title crossfade retains the music slider")
		check(home.returning and not a.can_process() and not home.music.stream_paused,"home suspends run and restores title score")
		choose(1)
		await wait_view(home.View.VAULT)
		tap(Vector2(801,91)+a.extra+a.BAG_OFFSET)
		await wait_view(home.View.HOME)
		choose(0)
		check(home.view==home.View.MAPS,"Begin Journey opens map picker")
		choose(0)
		await wait_view(home.View.PLAY)
		check(before==[a.clock,a.hero,a.hp,a.mobs.size()] and a.screen=="","resume preserves encounter, health, time and position")
		check(is_equal_approx(AudioServer.get_bus_volume_linear(score),.25),"resume retains the music slider")
		check(a.gear.equipped[0]==1 and not a.sound.music.stream_paused,"equipment and game score restored")
		# Cross the pass, destroy the whole scene, then resume from a cold start.
		a.area = a.world.MEADOW
		a.reset()
		a.hero = a.world.pass_at-a.world.SOUTH*24.
		a.travel()
		var saved_at = a.world.trailhead
		check(a.world.checkpoint==saved_at and a.gear.journey.summit,"the open road saves the trailhead")
		a.sound.suspend(true)
		home.queue_free()
		await create_timer(.3).timeout
		home = load("res://Home.tscn").instantiate()
		root.add_child(home)
		home.skip = true
		await wait_view(home.View.HOME)
		choose(0)
		check(home.view==home.View.MAPS,"Begin Journey opens map picker")
		choose(0)
		await wait_view(home.View.PLAY)
		a = home.arena
		check(is_equal_approx(AudioServer.get_bus_volume_linear(score),.25),"music volume restored on cold launch")
		check(a.hero==saved_at and a.area==a.world.MEADOW and a.loaded_area==a.area,"cold launch resumes on the road to Aurelis")
		check(a.mobs.is_empty() and a.sound.track==4 and a.world.unlocked and a.world.lit.is_empty() and a.world.opened.is_empty(),"quiet meadow and open road after resume")
		# A veteran profile should still get the intended first fight on a Rillhaven test.
		a.gear.kills = 120
		a.gear.cycle = 2
		a.gear.save()
		var saved = FileAccess.get_file_as_bytes("user://relics.cfg")
		for region in [1,2,3,0,4,5]:
			home.back_home()
			await wait_view(home.View.HOME)
			choose(0)
			if region==1: await shot("resume")
			if region==2:
				await shot("testing")
				for dimensions in SCREENS:
					root.size = dimensions
					await process_frame
					await process_frame
					check_picker_geometry()
				press_key(KEY_UP)
				check(home.focus==8,"keyboard includes both resume options and Back")
				press_key(KEY_DOWN)
				press_key(KEY_ENTER)
				await wait_view(home.View.PLAY)
				check(a.area==1 and a.world.lit.size()==1,"resume active test keeps temporary progress")
				home.back_home()
				await wait_view(home.View.HOME)
				choose(0)
			choose(home.map_choices().find(region))
			await wait_view(home.View.PLAY)
			check(a.area==region and a.loaded_area==region and a.hero==a.world.checkpoint and a.world.lit.is_empty() and a.world.unlocked==(region==a.world.MEADOW),"fresh entrance to "+home.MAP_NAMES[region])
			var weapon = 0 if region==a.world.RILL else 1
			check(a.gear.campaign!=null and a.gear.equipped[0]==weapon and a.sound.track==[0,1,4,5,7,4][region] and (region in [a.world.PROLOGUE,a.world.RILL] or a.mobs.is_empty()==(region==a.world.MEADOW)),"loadout, music and encounters match selected region")
			if region==a.world.CITY:
				check(a.arrival>0. and a.world.data.shrines.size()==3,"Aurelis starts with its arrival banner and three mirrors")
			if region==a.world.RILL:
				var starter = a.Gear.new()
				check(a.gear.ranks==starter.ranks and a.gear.equipped==starter.equipped and a.gear.cycle==0 and a.gear.kills==0,"Rillhaven test starts with basic equipment at cycle zero")
				check(a.gear.campaign.equipped[0]==1 and a.gear.volumes[0]==50,"starter test retains settings and the saved loadout")
				a.world.seek_lesson(1,a.hero)
				a.remember_journey()
				check(a.gear.journey.lesson==1,"Rillhaven practice tracks its own milestone")
			elif region==a.world.PROLOGUE:
				check(a.arrival>0.,"Starfall Strand begins with its introduction")
			elif region==a.world.MEADOW:
				check(a.hero==a.world.START and a.world.destination==a.world.data.exit,"a meadow test starts at the entrance with an open route")
				a.hero = a.world.pass_at-a.world.SOUTH*24.
				a.travel()
				check(a.world.checkpoint==saved_at,"the practice run can save its own trailhead")
			else:
				a.hero = a.world.data.shrines[0]
				a.travel()
			a.gear.drop(0,0,false)
			check(FileAccess.get_file_as_bytes("user://relics.cfg")==saved,"test loot and landmarks leave campaign intact")
		home.back_home()
		await wait_view(home.View.HOME)
		choose(0)
		choose(home.map_choices().find(home.RETURN_TO_SAVE))
		await wait_view(home.View.PLAY)
		check(a.gear.campaign==null and a.area==a.world.MEADOW and a.hero==saved_at and a.world.unlocked,"load the original checkpoint after map testing")
		check(a.gear.equipped[0]==1 and a.gear.kills==120 and a.gear.cycle==2,"returning restores gear, kills and cycle")
		# Exercise both the default campaign and the optional tutorial on disk.
		for region in [a.world.RILL,a.world.PROLOGUE]:
			home.back_home()
			await wait_view(home.View.HOME)
			home.returning = false
			home.gear = a.Gear.new()
			home.gear.save()
			choose(0)
			check(home.map_choices().front()==a.world.RILL and home.focus==0,"Rillhaven is the first campaign choice")
			if region==a.world.PROLOGUE: press_key(KEY_DOWN)
			press_key(KEY_ENTER)
			await wait_view(home.View.PLAY)
			var place = home.MAP_NAMES[region]
			check(a.area==region and a.gear.campaign==null and a.gear.journey.area==region and a.arrival>0.,place+" starts a saved campaign with an arrival banner")
			if region==a.world.RILL:
				press_key(KEY_P)
				await shot("rillpause")
				press_key(KEY_P)
				a.world.seek_lesson(1,a.hero)
				a.remember_journey()
				saved_at = a.world.checkpoint
			a.sound.suspend(true)
			home.queue_free()
			await create_timer(.3).timeout
			home = load("res://Home.tscn").instantiate()
			root.add_child(home)
			home.skip = true
			await wait_view(home.View.HOME)
			choose(0)
			check(home.map_choices().front()==home.RESUME,"the title offers to resume "+place+" after a restart")
			choose(0)
			await wait_view(home.View.PLAY)
			a = home.arena
			var track = 7 if region==a.world.PROLOGUE else 4
			check(a.area==region and a.loaded_area==region and a.sound.track==track and a.gear.campaign==null,"cold launch resumes "+place+" with its music")
			if region==a.world.RILL:
				check(a.hero==saved_at and a.world.lesson==1,"Rillhaven restores the first milestone")
	home.music.stop()
	a.sound.music.stop()
	a.sound.outgoing.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.3).timeout
	home.queue_free()
	await create_timer(.25).timeout
	quit(1 if failures else 0)
