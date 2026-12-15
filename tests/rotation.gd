extends SceneTree
# Render the actual geometry through an entire turn, including bearings
# between the old sectors. Freeze cloth and phase so only yaw can vary.
class Gallery extends "res://arena.gd":
	var degree = 0
	var rill = OS.get_cmdline_user_args().has("--rill")
	var heroes = 2 if rill else 12
	var total = 7 if rill else 16
	var regions = []
	var placements = []
	const ENEMIES = ["Husk","Nightwing","Oracle","Hollow King"]

	func _draw():
		regions.clear()
		placements.clear()
		draw_rect(Rect2(0,0,1600,1080),Color("0c1421"))
		var yaw = PI*.5+deg_to_rad(degree)
		for index in total:
			var corner = Vector2(index%4*400,int(index/4)*270)
			var p = corner+Vector2(200,204)
			draw_rect(Rect2(corner+Vector2.ONE*3,Vector2(394,264)),Color("162333"))
			halo(corner+Vector2(200,120),Color("658299"),182.,.34)
			draw_at(p,0.,Vector2(1.,.22))
			ring(Vector2.ZERO,89.,Color("85683c"),1.8)
			ring(Vector2.ZERO,81.,Color("4e4b40"),1.3)
			draw_at(Vector2.ZERO)
			shadow(p,42)
			var text
			var rect
			var zoom = 1.48
			if index<heroes:
				var item = index+12 if rill else index
				gear.equipped = [item,5,index,4,index] if rill else [item,item%5,(item*2)%5,item%4,item%4]
				var held = Arms.pose(self,item,"idle",0.,yaw,true)
				rect = stage3d.knight(self,held,Transform2D.IDENTITY,yaw,true)
				text = Gear.NAMES[0][item]
				zoom = [1.43,1.26,1.27,1.23,1.23,1.48][index%6]
			else:
				var species = index-heroes
				var k = mini(3,species)
				rect = stage3d.creature(self,k,yaw,.24,"idle",.18,[.92,.77,.94,1.27][k],null,species if rill else -1)
				p.y -= [0.,34.,12.,0.][k]
				text = Bestiary.TITLES[species] if rill else ENEMIES[k]
				if k==3: zoom = 1.1 if rill else 1.28
				if rill and k==3: p.y -= 5.
			regions.append(rect)
			placements.append(Transform2D(0.,Vector2.ONE*zoom,0.,p-corner-stage3d.PIVOT*zoom))
			cast_piece(rect,p,Color(1,0,1),zoom)
			label(corner+Vector2(200,241),text,19,GOLD,true)

# Inspect the encoded material and tone before lighting. Count interior
# pixels whose material/tone pair differs from all four neighbors.
# Ignore silhouette pixels and camera depth.
const CROSS = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var painted = 0
var isolated = 0

func sample_clusters(tile,bounds):
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var c = tile.get_pixel(x,y)
			if c.a<.5: continue
			painted += 1
			var spike = true
			for d in CROSS:
				var adjacent = tile.get_pixel(x+d.x,y+d.y)
				if adjacent.a<.5 or (abs(c.r-adjacent.r)<.05 and abs(c.g-adjacent.g)<.06):
					spike = false
					break
			if spike: isolated += 1

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(1600,1080):
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var g = Gallery.new()
	g.area = 1 # Match the Hollow King caption with the Vault regalia.
	g.exploring = false
	root.add_child(g)
	g.set_process(false)
	g.position = Vector2.ZERO
	g.ground.hide()
	g.sound.music.stop()
	g.sound.suspend(true)
	var seen = []
	for i in g.total: seen.append({})
	var errors = 0
	var escaped = {}
	for degree in 360:
		g.degree = degree
		g.queue_redraw()
		await RenderingServer.frame_post_draw
		var img = g.stage3d.get_texture().get_image()
		for i in g.total:
			var tile = img.get_region(Rect2i(g.regions[i]))
			var bounds = tile.get_used_rect()
			if bounds.get_area()<350 or not Rect2i(2,2,296,296).encloses(bounds): errors+=1
			elif i<g.heroes and degree%15==0: sample_clusters(tile,bounds)
			var drawn = g.placements[i]*Rect2(bounds)
			if not Rect2(5,5,390,224).encloses(drawn.grow(2.)):
				escaped[i] = drawn
			seen[i][hash(tile.get_data())] = true
		if OS.get_cmdline_user_args().has("--frames") or degree in [0,42,90,160,180,270]:
			root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/cast-%03d.png"%degree)
	for i in g.total:
		if seen[i].size()<360:
			printerr("FAIL: ",i," only ",seen[i].size()," unique rotations")
			errors+=1
		else: print("PASS: 360 live orientations for figure ",i)
	if errors: printerr("FAIL: ",errors," empty, clipped or repeated rotations")
	else: print("PASS: every silhouette stays inside its tile")
	if not escaped.is_empty():
		printerr("FAIL: gallery crosses a label or border ",escaped)
		errors+=1
	else: print("PASS: every displayed pose clears its caption and frame")
	# 19.4% with the old procedural grain. Leave room for deliberate
	# single-pixel embroidery, blade glints and differences across GPUs.
	var rate = float(isolated)/maxi(1,painted)
	if painted==0 or rate>.07:
		printerr("FAIL: missing or noisy gallery, isolated fraction ",rate)
		errors+=1
	else: print("PASS: cohesive palette clusters, %.2f%% isolated pixels"%(100.*rate))
	g.queue_free()
	await create_timer(.25).timeout
	quit(1 if errors else 0)
