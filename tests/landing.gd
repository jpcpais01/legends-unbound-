extends "res://tests/home.gd"

# Run with a fresh XDG_DATA_HOME and a real 960 × 540 display. Isolate
# the boat from parallax, animated water and other moving foregrounds.
func boat_pixels(t):
	home.clock = t
	home.animate_scene()
	var frames = []
	for visible in [false,true]:
		home.skiff.visible = visible
		await process_frame
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image().get_region(Rect2i(430,380,270,112)))
	var center = Vector2.ZERO
	var count = 0
	for y in frames[0].get_height():
		for x in frames[0].get_width():
			if frames[0].get_pixel(x,y)!=frames[1].get_pixel(x,y):
				center += Vector2(x,y)
				count += 1
	return {"count":count,"center":center/maxi(1,count)}

func touch(id,down,i,canceled=false):
	var e = InputEventScreenTouch.new()
	e.position = home.to_global(home.title+home.buttons()[i].get_center())
	e.index = id
	e.pressed = down
	e.canceled = canceled
	root.push_input(e,true)

func run():
	if FileAccess.file_exists("user://relics.cfg") or not OS.has_environment("XDG_DATA_HOME"):
		quit(2)
		return
	root.size = Vector2i(960,540)
	home = load("res://Home.tscn").instantiate()
	home.updates.free()
	home.updates = ManualUpdates.new()
	home.skip = true
	root.add_child(home)
	await wait_view(home.View.HOME)
	home.set_process(false)
	var early = await boat_pixels(0.)
	var late = await boat_pixels(5.)
	check(early.count>300 and late.count>300,"lamp, hull and reflections visible on the lake")
	var delta = late.center-early.center
	check(delta.x>45 and absf(delta.y)<12,"ferryman advances along the waterline")
	home.gear.set_motion(1)
	check((await boat_pixels(0.)).count==0,"Reduced removes the crossing")
	home.gear.set_motion(0)
	home.set_process(true)
	touch(1,true,2)
	touch(2,true,0)
	touch(2,false,0)
	check(home.view==home.View.HOME and home.pressed==2,"second finger cannot steal a held button")
	touch(1,false,2,true)
	check(home.view==home.View.HOME and home.pressed==-1,"a canceled touch does not open a menu")
	touch(1,true,4)
	press_key(KEY_ENTER)
	touch(1,false,4)
	check(home.view==home.View.MAPS and not home.fading_out,"holding a touch while opening the picker cannot start a map")
	root.size = Vector2i(900,800)
	await process_frame
	await process_frame
	check_picker_geometry()
	var tab = InputEventKey.new()
	tab.pressed = true
	tab.keycode = KEY_TAB
	tab.shift_pressed = true
	root.push_input(tab,true)
	check(home.map_choices()[home.focus]==home.BACK,"Shift+Tab moves backwards through the picker")
	press_key(KEY_ESCAPE)
	choose(2)
	choose(2)
	touch(1,true,0)
	home.updates.respond(200)
	touch(1,false,0)
	check(home.updates.state==home.updates.State.CURRENT,"a held Cancel does not trigger a new update check")
	home.queue_free()
	await create_timer(.3).timeout
	quit(failures)
