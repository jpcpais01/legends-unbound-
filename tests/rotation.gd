extends SceneTree
# Render the actual geometry through an entire turn, including bearings
# between the old sectors. Freeze cloth and phase so only yaw can vary.
class Gallery extends "res://arena.gd":
	var degree = 0
	var regions = []
	const ENEMIES = ["Husk","Nightwing","Oracle","Hollow King"]

	func _draw():
		regions.clear()
		draw_rect(Rect2(0,0,1600,1080),Color("0c1421"))
		var yaw = PI*.5+deg_to_rad(degree)
		for index in 16:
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
			var zoom = 1.55
			if index<12:
				gear.equipped = [index,index%5,(index*2)%5,index%4,index%4]
				var held = Arms.pose(self,index,"idle",0.,yaw,true)
				rect = stage3d.knight(self,held,Transform2D.IDENTITY,yaw,true)
				text = Gear.NAMES[0][index]
				if index%6 in [2,3,4]: zoom = 1.27
			else:
				var k = index-12
				rect = stage3d.creature(self,k,yaw,.24,"idle",.18,[.92,.77,.94,1.27][k])
				p.y -= [0.,34.,12.,0.][k]
				text = ENEMIES[k]
				if k==3: zoom = 1.28
			regions.append(rect)
			cast_piece(rect,p,Color(1,0,1),zoom)
			label(corner+Vector2(200,241),text,19,GOLD,true)

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(1600,1080):
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var g = Gallery.new()
	g.exploring = false
	root.add_child(g)
	g.set_process(false)
	g.position = Vector2.ZERO
	g.ground.hide()
	g.sound.music.stop()
	g.sound.suspend(true)
	var seen = []
	for i in 16: seen.append({})
	var errors = 0
	for degree in 360:
		g.degree = degree
		g.queue_redraw()
		await RenderingServer.frame_post_draw
		var img = g.stage3d.get_texture().get_image()
		for i in 16:
			var tile = img.get_region(Rect2i(g.regions[i]))
			var bounds = tile.get_used_rect()
			if bounds.get_area()<350 or not Rect2i(2,2,296,296).encloses(bounds): errors+=1
			seen[i][hash(tile.get_data())] = true
		if OS.get_cmdline_user_args().has("--frames") or degree in [0,42,90,160,180,270]:
			root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/cast-%03d.png"%degree)
	for i in 16:
		if seen[i].size()<360:
			printerr("FAIL: ",i," only ",seen[i].size()," unique rotations")
			errors+=1
		else: print("PASS: 360 live orientations for figure ",i)
	if errors: printerr("FAIL: ",errors," empty, clipped or repeated rotations")
	else: print("PASS: every silhouette stays inside its tile")
	g.queue_free()
	await create_timer(.25).timeout
	quit(1 if errors else 0)
