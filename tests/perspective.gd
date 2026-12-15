extends SceneTree
# Hold each ground anchor fixed while moving the eye across the view.
# The same projected geometry and atlas are used during normal play.
class Gallery extends "res://arena.gd":
	var offset_x = 0.
	var subject = "pillar0_2"
	const FOOT = Vector2(480,399)

	func _draw():
		material.set_shader_parameter("origin",Vector2.ZERO)
		material.set_shader_parameter("time_of_day",clock)
		material.set_shader_parameter("eye",Vector2(480.+offset_x,270.))
		draw_rect(Rect2(0,0,960,540),Color.BLACK)
		draw_set_transform_matrix(grove.masonry({"p":FOOT,"scale":1.}))
		draw_mesh(scenery[subject],RELIEF)
		draw_set_transform(Vector2.ZERO)

var gallery
var errors = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		errors += 1

func capture(offset,at):
	gallery.offset_x = offset
	gallery.clock = at
	gallery.queue_redraw()
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run_width(img):
	var l = 960
	var r = 0
	for x in range(384,576):
		var c = img.get_pixel(x,338)
		if c.r+c.g+c.b>.035:
			l = mini(x,l)
			r = maxi(x,r)
	return r-l+1

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		quit(2)
		return
	gallery = Gallery.new()
	gallery.exploring = false
	root.add_child(gallery)
	gallery.set_process(false)
	gallery.position = Vector2.ZERO
	gallery.ground.hide()
	gallery.sound.music.stop()
	gallery.sound.suspend(true)
	check(gallery.scenery.size()==44+2*(gallery.world.regions[0].bridges.size()+gallery.world.regions[1].bridges.size()),"all scenery meshes loaded")
	var world = gallery.world
	check(world.atlas.mill[3]>600 and world.atlas.sail[2]>210,"mill, gallery and sails at actor scale")
	var frame = gallery.grove.masonry({"p":Vector2.ZERO,"scale":1.})
	check(frame.x==world.EAST and frame.y==Vector2.DOWN,"gate courses align with steps and walls rise vertically")
	for area in 2:
		var region = gallery.world.regions[area]
		for subject in ["watchman","altar","chest","fire"]:
			var key = subject+str(area)
			var arrays = gallery.scenery[key].surface_get_arrays(0)
			var depth = {}
			for color in arrays[Mesh.ARRAY_COLOR]:
				depth[color.r8] = true
			check(depth.size()>=(32 if subject=="watchman" else 8),"modeled depth on "+key)
		var complete = true
		for e in region.props:
			if not e[0].begins_with("grass") and not gallery.scenery.has(e[0]): complete = false
		check(complete,"all solid props have geometry in region %d"%area)
		for index in region.bridges.size():
			var bridge = region.bridges[index]
			var key = "span%d_%d"%[area,index]
			var box = gallery.scenery[key].get_aabb().merge(gallery.scenery["far"+key].get_aabb()).merge(gallery.scenery["near"+key].get_aabb())
			var end = world.EAST*(bridge[1]-bridge[0])
			var edge = world.SOUTH*72
			check(box.position.x<=-edge.x and box.end.x>=end.x+edge.x and box.position.y<=end.y-edge.y and box.end.y>edge.y+95,"diagonal deck and piers span the channel "+key)
		gallery.subject = "pillar%d_2"%area
		var center = await capture(0.,2.)
		var left = await capture(525.,2.)
		var right = await capture(-525.,2.)
		var mid = run_width(center)
		var lhs = run_width(left)
		var rhs = run_width(right)
		print("Shaft widths ",[lhs,mid,rhs])
		check(mid>=77 and abs(lhs-mid)<2 and abs(rhs-mid)<2,"square shaft keeps both faces through a pan in region %d"%area)
		var mast = Rect2i(422,100,116,303)
		var repeat = await capture(525.,2.)
		check(repeat.get_region(mast).get_data()==left.get_region(mast).get_data(),"no drift after changing view in region %d"%area)
		var breeze = await capture(525.,3.2)
		var silk = Rect2i(430,256,84,59)
		var base = Rect2i(420,352,120,54)
		# Compare the silhouette independently of the changing skylight.
		var shifted = 0
		for y in range(base.position.y,base.end.y):
			for x in range(base.position.x,base.end.x):
				if (left.get_pixel(x,y)==Color.BLACK)!=(breeze.get_pixel(x,y)==Color.BLACK): shifted+=1
		# Ignore small brightness changes from the passing sunlight.
		var moving = 0
		for y in range(silk.position.y,silk.end.y):
			for x in range(silk.position.x,silk.end.x):
				var d = left.get_pixel(x,y)-breeze.get_pixel(x,y)
				if absf(d.r)+absf(d.g)+absf(d.b)>.38: moving+=1
		check(shifted==0 and moving>40,"wind moves the pennant and keeps the base fixed in region %d"%area)
	gallery.queue_free()
	await create_timer(.25).timeout
	quit(1 if errors else 0)
