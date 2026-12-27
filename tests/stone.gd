extends SceneTree

# Optional renderer test, run on a desktop display with STARFALL_TEST=1.
# Compare the shipped mesh against one uncut painting that uses the
# same pixel-centre rule. Exercise both full and partial stone courses.
const STREET=preload("res://masonry.gd")
const SIZES=[
	Vector2i(1280,720),Vector2i(1920,864),Vector2i(1420,800),Vector2i(2340,1080),
	Vector2i(1640,926),Vector2i(1280,960),Vector2i(1920,1080),Vector2i(2400,1080),
	Vector2i(2778,1284),Vector2i(2532,1170),Vector2i(2960,1440)
]
const CORNERS=[
	Vector2(1300,1316),Vector2(625,1847),Vector2(1893,103),Vector2(2566,1150),
	Vector2(341,336),Vector2(-28,1226),Vector2(1534,2370),Vector2(2078,1629)
]
var paving
var control

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1" or DisplayServer.get_name()=="headless":
		quit(1)
		return
	run.call_deferred()

func reference():
	# With no cut, every vertex has zero translation into the atlas.
	var full=preload("res://art/paving.png")
	var d=full.get_size()
	control.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(d.x,0),d,Vector2(0,d.y)]),
		PackedColorArray([Color.WHITE]),PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]),full)

func sample_board(actual:bool):
	paving.visible=actual
	control.visible=not actual
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()

func run():
	paving=STREET.new()
	control=Node2D.new()
	control.draw.connect(reference)
	control.material=paving.material
	root.add_child(paving)
	root.add_child(control)
	var total=0
	for screen in SIZES:
		root.size=screen
		await process_frame
		await process_frame
		assert(root.size==screen)
		for point in CORNERS:
			paving.position=-point
			control.position=-point
			paving.stage(root.get_visible_rect().size,point,Color(.841,.795,.931,1.))
			control.self_modulate=paving.self_modulate
			var uncut=await sample_board(false)
			var built=await sample_board(true)
			if uncut!=built:
				push_error("Stonework differs at %s on %s" % [point,screen])
				quit(1)
				return
			total+=1
		print("Full image matched at ",screen)
	print(total," matching views on ",SIZES.size()," surfaces.")
	paving.queue_free()
	control.queue_free()
	await create_timer(.1).timeout
	quit()
