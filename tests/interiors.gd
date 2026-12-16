extends SceneTree
# 960x540, fresh XDG_DATA_HOME. Compare only the rendered room and actors.
var failed := 0

func _initialize():
	run.call_deferred()

func frame(a,steps):
	for i in steps: a._process(.05)
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(Rect2i(0,0,960,311))

func check(ok,label):
	if not ok:
		failed += 1
		push_error(label)
	else: print("PASS: ",label)

func changed(first: Image,last: Image,rect: Rect2i):
	return first.get_region(rect).get_data()!=last.get_region(rect).get_data()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	var d = a.doors
	var npc = d.people
	var rooms = [npc.house(0,"cider0",0),npc.house(5,"cider0",3),npc.house(2,"mill",1),npc.house(4,"priory",0)]
	for place in rooms:
		d.inside = place
		a.screen = "inside"
		for mode in 3:
			d.room_time = 0.
			a.gear.set_motion(mode)
			npc.enter(a,place)
			if place.shop: npc.activate(a,1)
			var first = await frame(a,4)
			var last = await frame(a,18)
			var label = "%s, motion %d"%[place.name,mode]
			if mode==2:
				check(first.get_data()==last.get_data(),label+" stays still")
				continue
			check(changed(first,last,Rect2i(527,208,88,102)),label+" resident")
			check(changed(first,last,Rect2i(340,207,80,103)),label+" traveler")
			var scene = Rect2i(208,6,98,148) if place.room==3 else Rect2i(421,45,118,166)
			check(changed(first,last,scene),label+" furnishings")
			check(changed(first,last,Rect2i(50,91,53,92)),label+" cloth")
	a.queue_free()
	await create_timer(.3).timeout
	quit(failed)
