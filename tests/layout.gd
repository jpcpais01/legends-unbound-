extends SceneTree
# Run with a fresh XDG_DATA_HOME and a graphical Godot display.
var arena
var failures = 0

func check(ok, description):
	if not ok:
		printerr("FAIL: ",description)
		failures += 1
	else:
		print("PASS: ",description)

func tap(point):
	for down in [true,false]:
		var touch = InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = down
		root.push_input(touch,true)

func snapshot():
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	arena = load("res://Arena.tscn").instantiate()
	root.add_child(arena)
	for ranks in arena.gear.ranks:
		ranks.fill(1)
	await snapshot()
	tap(Vector2(860,45)+arena.top_right)
	var before = await snapshot()
	check(arena.screen=="bag","open inventory")
	var pos = Vector2(130,262)+arena.extra+arena.BAG_OFFSET
	var initial_yaw = arena.inspect_yaw
	var old_gear = arena.gear.equipped.duplicate()
	for down in [true,false]:
		var press = InputEventScreenTouch.new()
		press.pressed = down
		press.position = pos
		root.push_input(press,true)
		if down:
			var drag = InputEventScreenDrag.new()
			drag.position = pos+Vector2(45,0)
			drag.relative = Vector2(45,0)
			root.push_input(drag,true)
	var rotated = await snapshot()
	var portrait = Rect2i(164,225,164,258)
	check(arena.inspect_touch==-10 and absf(arena.inspect_yaw-initial_yaw)>.5 and arena.gear.equipped==old_gear and before.get_region(portrait).get_data()!=rotated.get_region(portrait).get_data(),"drag rotates the live model without changing equipment")
	before = rotated
	tap(Vector2(650,222)+arena.BAG_OFFSET)
	var after = await snapshot()
	var preview = Rect2i(164,225,164,258)
	check(arena.gear.equipped[0]==1,"weapon selection stored")
	check(before.get_region(preview).get_data()!=after.get_region(preview).get_data(),"equipped weapon visibly updates without closing")
	tap(Vector2(620,132)+arena.BAG_OFFSET)
	arena.gear.ranks[0][8] = 0
	tap(Vector2(638,274)+arena.BAG_OFFSET)
	var relics = await snapshot()
	check(arena.inspected==8 and arena.gear.equipped[0]==1,"inspect a locked skill without changing equipment")
	arena.gear.ranks[0][8] = 1
	relics.save_png(OS.get_environment("XDG_DATA_HOME")+"/relics.png")
	check(arena.page==1,"second weapon page opens")
	var all_items = true
	for s in 5:
		tap(Vector2(326,197+52*s)+arena.BAG_OFFSET)
		for i in arena.gear.ranks[s].size():
			if s==0 and i==6: tap(Vector2(620,132)+arena.BAG_OFFSET)
			if s==0 and i==12: tap(Vector2(738,132)+arena.BAG_OFFSET)
			tap(Vector2(638,176+49*(i%6))+arena.BAG_OFFSET)
			await snapshot()
			if arena.gear.equipped[s]!=i: all_items=false
			if s==0 and i==13:
				var abbey = await snapshot()
				abbey.save_png(OS.get_environment("XDG_DATA_HOME")+"/abbey.png")
	check(all_items,"all 34 items can be equipped by touch")
	tap(Vector2(326,197)+arena.BAG_OFFSET)
	tap(Vector2(521,132)+arena.BAG_OFFSET)
	tap(Vector2(650,222)+arena.BAG_OFFSET)
	for s in range(1,5):
		tap(Vector2(326,197+52*s)+arena.BAG_OFFSET)
		tap(Vector2(638,176)+arena.BAG_OFFSET)
	tap(Vector2(326,249)+arena.BAG_OFFSET)
	var slots = await snapshot()
	var list = Rect2i(653,209,458,380)
	check(arena.slot==1 and after.get_region(list).get_data()!=slots.get_region(list).get_data(),"armor list visibly updates")
	tap(Vector2(801,91)+arena.BAG_OFFSET)
	check(arena.screen=="","inventory closes")
	for width in [960,1080,1170,1200,1260,1320]:
		root.size = Vector2i(width,540)
		await process_frame
		await process_frame
		var frame = await snapshot()
		var center = Vector2((width-960)*.5,0)
		var margin = (Vector2(width,540)*.03).round()
		check(arena.top_left+center==margin and arena.bottom_right-center==-margin,"symmetric 3%% HUD margin at width %d"%width)
		var filled = frame.get_size()==root.size and arena.position.is_equal_approx(center)
		for x in [0,width-1]:
			var sample = frame.get_pixel(x,90)
			filled = filled and frame.get_pixel(x,269)!=sample and frame.get_pixel(x,460)!=sample
		check(filled,"arena fills %dx540" % width)
		frame.save_png(OS.get_environment("XDG_DATA_HOME")+"/view-%d.png" % width)
		tap(Vector2(width-100-margin.x,45+margin.y))
		var responsive = arena.screen=="bag"
		for s in 5:
			tap(center+arena.BAG_OFFSET+Vector2(314,196+s*52))
			var idx = 1-arena.gear.equipped[s]
			tap(center+arena.BAG_OFFSET+Vector2(648,176+idx*49))
			await snapshot()
			responsive = responsive and arena.slot==s and arena.gear.equipped[s]==idx
		tap(center+arena.BAG_OFFSET+Vector2(801,91))
		check(responsive and arena.screen=="","all five equipment slots work at width %d" % width)
		tap(Vector2(width-39-margin.x,45+margin.y))
		check(arena.screen=="pause","pause button at right edge")
		tap(center+arena.pause_menu.RESUME.get_center())
		var stick = InputEventScreenTouch.new()
		stick.index = 1
		# Capture the neutral point, then drag to the right.
		stick.position = Vector2(188+margin.x,418-margin.y)
		stick.pressed = true
		root.push_input(stick,true)
		var drag = InputEventScreenDrag.new()
		drag.index = stick.index
		drag.position = stick.position+Vector2.RIGHT*arena.STICK_TRAVEL
		root.push_input(drag,true)
		tap(Vector2(width-97,446)-margin)
		check(arena.stick.x>.9 and arena.swing>0,"joystick and attack at opposite edges")
		arena.reset()
	# Check the rendered props, including their response after contact ends.
	arena.exploring = false
	arena.reset()
	arena.set_process(false)
	# Freeze wind and lighting, then pan by a fractional number of world
	# units at 4/3 scale. Aligned scenery should retain the same texels.
	root.size = Vector2i(1280,720)
	await process_frame
	await process_frame
	arena.started = true
	arena.hero = arena.CENTER
	arena.follow(0.)
	arena.queue_redraw()
	var still = await snapshot()
	arena.hero += Vector2(5.43,2.21)
	arena.follow(0.)
	arena.queue_redraw()
	var shifted = await snapshot()
	var delta = arena.camera*root.get_screen_transform().get_scale()
	var changed = 0
	var samples = 0
	# The solid crown now fills the old sample. Check the road and grass
	# beyond it, clear of the HUD and the raised branches with parallax.
	for x in range(944,1164,2):
		for y in range(108,395,2):
			var c = still.get_pixel(x,y)
			var d = shifted.get_pixel(x-roundi(delta.x),y-roundi(delta.y))
			if absf(c.r-d.r)+absf(c.g-d.g)+absf(c.b-d.b)>.09: changed+=1
			samples+=1
	check(delta.is_equal_approx(delta.round()) and changed<samples*.01,"aligned scenery stays stable during fractional camera movement")
	arena.hero = arena.CENTER
	arena.follow(0.)
	arena.queue_redraw()
	var returned = await snapshot()
	var crown = Rect2i(744,138,241,335)
	check(still.get_region(crown).get_data()==returned.get_region(crown).get_data(),"solid crown returns to the same texels after a fractional pan")
	root.size = Vector2i(1320,540)
	await process_frame
	await process_frame
	arena.reset()
	var clumps = []
	arena.grove.gather(arena.world,clumps,Rect2(560,210,165,204))
	var grass
	for plant in clumps:
		if plant.name=="grass" and arena.world.walkable(plant.p):
			grass = plant
			break
	check(grass!=null,"walkable grass near the entrance")
	if grass!=null:
		arena.hero = grass.p
		arena.started = true
		arena.feet.reset(arena.hero,0.)
		arena.follow(0.)
		for tick in 9: arena._process(.03)
		await snapshot()
		check(grass.squash>.75,"blades fold underfoot")
		arena.stick = Vector2.LEFT
		for tick in 22: arena._process(.03)
		await snapshot()
		check(grass.squash<.15,"grass recovers along the trail")
	arena.hero = arena.world.PLANE*Vector2(1060,325)
	arena.stick = Vector2.ZERO
	arena.velocity = Vector2.ZERO
	arena.follow(0.)
	var corner = arena.extra+arena.top_right
	tap(corner+Vector2(798,45))
	await snapshot()
	check(arena.screen=="map" and arena.camera.x>500,"map follows its screen anchor after travel")
	tap(Vector2(660,240))
	tap(corner+Vector2(860,45))
	await snapshot()
	check(arena.screen=="bag","inventory remains anchored after travel")
	arena.change_screen("")
	for area in 2:
		arena.area = area
		arena.reset()
		var gate = arena.world.data.exit
		arena.hero = gate+Vector2(0,62)
		arena.feet.reset(arena.hero,0.)
		arena.follow(0.)
		arena.queue_redraw()
		var closed = await snapshot()
		var top = gate.y-arena.camera.y+arena.world.atlas["gate%d"%area][5]
		check(top>=0 and arena.hero.y-arena.camera.y<480,"approach frames spire and hero in region %d"%area)
		arena.world.unlocked = true
		arena.queue_redraw()
		var opened = await snapshot()
		var aperture = Rect2i(Vector2i(gate-arena.camera+arena.extra)-Vector2i(44,170),Vector2i(88,70))
		check(closed.get_region(aperture).get_data()!=opened.get_region(aperture).get_data(),"opening replaces iron gate in region %d"%area)
		var m = arena.dict_mob(gate+Vector2(85,65),0,100)
		m.awake = true
		arena.mobs = [m]
		arena.follow(0.)
		check(arena.gate_view==0. and absf(arena.hero.y-arena.camera.y-arena.CENTER.y)*root.get_screen_transform().get_scale().y<=.501,"active combat keeps the hero centered in region %d"%area)
	# Saffron Pass is open countryside. It should never reveal a spire
	# or throw the gate's light over the road, even after a region change.
	arena.area = arena.world.MEADOW
	arena.reset()
	arena.hero = arena.world.trailhead
	arena.follow(0.)
	arena.queue_redraw()
	await snapshot()
	check(arena.world.unlocked and arena.gate_view==0. and (arena.hero-arena.camera).distance_to(arena.CENTER)<1.,"the camera stays with the knight at Saffron Pass")
	check(arena.ground.material.get_shader_parameter("gate").z==0.,"the open pass has no gate light")
	check(arena.ground.material.get_shader_parameter("span_count")==0,"the meadow has no bridge reflections from the previous region")
	arena.sound.music.stop()
	await create_timer(.3).timeout
	arena.queue_free()
	await create_timer(.2).timeout
	quit(failures)
