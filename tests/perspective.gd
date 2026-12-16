extends SceneTree
# Hold each ground anchor fixed while moving the eye across the view.
# The same projected geometry and atlas are used during normal play.
class Gallery extends "res://arena.gd":
	var offset_x = 0.
	var subject = "pillar0_2"
	var tree = false
	var tree_size = Vector2.ONE
	const FOOT = Vector2(480,399)

	func _draw():
		material.set_shader_parameter("origin",Vector2.ZERO)
		material.set_shader_parameter("time_of_day",clock)
		material.set_shader_parameter("eye",Vector2(480.+offset_x,270.))
		draw_rect(Rect2(0,0,960,540),Color.BLACK)
		if tree: draw_set_transform(FOOT,0.,tree_size)
		else: draw_set_transform_matrix(grove.masonry({"p":FOOT,"scale":1.}))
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

func forest(world):
	var seen = {}
	for region in world.regions:
		for entry in region.props:
			var key = entry[0]
			if key.rstrip("0123456789") in ["oak","fir","cypress"]: seen[key]=true
	for key in seen:
		var low = 255
		var high = 0
		var wood = false
		var foliage = false
		var surface = gallery.scenery[key].surface_get_arrays(0)
		for c in surface[Mesh.ARRAY_COLOR]:
			if c.b8>>5==5: wood = true
			if c.b8>>5!=3: continue
			foliage = true
			low = mini(low,c.r8)
			high = maxi(high,c.r8)
		check(wood and foliage and low<124 and high>132,"boughs extend in front of and behind the trunk on "+key)
	gallery.tree = true
	for key in ["oak0","oak7","fir0","cypress","cypress2"]:
		gallery.subject = key
		var left = await capture(510.,1.4)
		var right = await capture(-510.,1.4)
		var breeze = await capture(510.,2.8)
		var repeat = await capture(510.,1.4)
		var roots = Rect2i(444,398,72,16)
		var crown = Rect2i(286,10,388,336)
		var shift = 0
		var wind = 0
		for y in range(crown.position.y,crown.end.y,2):
			for x in range(crown.position.x,crown.end.x,2):
				var solid = left.get_pixel(x,y)!=Color.BLACK
				if solid!=(right.get_pixel(x,y)!=Color.BLACK): shift+=1
				if solid!=(breeze.get_pixel(x,y)!=Color.BLACK): wind+=1
		check(shift>55 and wind>6,"view and wind change the silhouette of "+key)
		var slip = 0
		for y in range(roots.position.y,roots.end.y):
			for x in range(roots.position.x,roots.end.x):
				if (left.get_pixel(x,y)!=Color.BLACK)!=(right.get_pixel(x,y)!=Color.BLACK): slip+=1
		print(key, " root silhouette movement ",slip)
		check(slip<12 and left.get_data()==repeat.get_data(),"planted roots and stable return on "+key)
	# Proximity alone must not thin the trunk or the overhanging canopy.
	# The foreground fade itself is checked in lighting.gd.
	for key in ["oak0","fir0","cypress"]:
		gallery.subject = key
		gallery.tree_size = world.tree_size(key,1.)
		gallery.material.set_shader_parameter("hero_window",Vector4(-900,-900,1./66.,1./89.))
		var plain = await capture(0.,2.)
		for offset in [83,305]:
			gallery.material.set_shader_parameter("hero_window",Vector4(gallery.FOOT.x,gallery.FOOT.y-offset,1./66.,1./89.))
			var near_tree = await capture(0.,2.)
			check(plain.get_data()==near_tree.get_data(),"%s stays solid at distance %d"%[key,offset])
	gallery.tree = false

func gate(area):
	# A return face on the right once hid half of the lock. Look at
	# both halves of the seal and both jambs across a full camera pan.
	for offset in [-480.,0.,480.]:
		gallery.subject = "gate%d"%area
		var open = await capture(offset,2.)
		gallery.subject = "sealed%d"%area
		var shut = await capture(offset,2.)
		var left = 0
		var right = 0
		var spill = 0
		for x in range(-95,96):
			for h in range(24,163):
				var at = Vector2i(gallery.FOOT+gallery.world.EAST*x-Vector2(0,h))
				if open.get_pixelv(at)==shut.get_pixelv(at): continue
				if abs(x)>66: spill += 1
				if x*x+(h-101)*(h-101)<21*21:
					if x<0: left += 1
					else: right += 1
		check(left>620 and right>620 and spill==0,
				"complete lock and untouched jambs on gate %d at offset %d"%[area,offset])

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
	check(gallery.scenery.size()==68+2*(gallery.world.regions[0].bridges.size()+gallery.world.regions[1].bridges.size()),"all scenery meshes loaded")
	var world = gallery.world
	await forest(world)
	check(world.atlas.mill[3]>600 and world.atlas.sail[2]>210,"mill, gallery and sails at actor scale")
	var frame = gallery.grove.masonry({"p":Vector2.ZERO,"scale":1.})
	check(frame.x==world.EAST and frame.y==Vector2.DOWN,"gate courses align with steps and walls rise vertically")
	for area in 2:
		await gate(area)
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
			check(box.position.x<=-edge.x and box.end.x>=end.x+edge.x and box.position.y<=end.y-edge.y,"diagonal deck spans the channel "+key)
			# The west bank masks the near end. A tall panel hanging over
			# dry paving used to be the lowest point of this bounding box.
			var arrays = gallery.scenery[key].surface_get_arrays(0)
			var vertices = arrays[Mesh.ARRAY_VERTEX]
			var clear_bank = true
			var piers = []
			for j in vertices.size():
				var kind = arrays[Mesh.ARRAY_COLOR][j].b8>>5
				if kind not in [6,7]: continue # inner vault or face
				var v = Vector2(vertices[j].x,vertices[j].y)
				if world.inverse.basis_xform(v).x<-.01: clear_bank = false
				if kind==7: piers.append(v)
			check(clear_bank,"no masonry projecting through the west bank "+key)
			var count = roundi(end.x/150.)
			for j in range(1,count+1):
				var toe = world.EAST*roundf(end.x*j/count)+world.SOUTH*77.+Vector2.DOWN*115.
				var touches = piers.filter(func(p): return absf((p-toe).cross(world.EAST))<.1 and absf(p.x-toe.x)<22.)
				check(touches.any(func(p): return p.x<toe.x-10.) and touches.any(func(p): return p.x>toe.x+6.),
					"pier %d reaches the reflected waterline on "%j+key)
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
