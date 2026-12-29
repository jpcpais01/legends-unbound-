extends SceneTree
# Confirm actual sprite coverage on the final canvas, including both rig
# types, the king's moving vanes and the sky ray's textured membrane.
const SUBJECT=preload("res://specimen.gd")
const BOOK=preload("res://poses.gd")
var specimen
var panel
var rig
var held:=false
var tone:=Color.WHITE

func _initialize():
	if DisplayServer.get_name()=="headless" or OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func paint():
	if held:
		rig.draw(panel,Vector2(320,388),tone)

func snap():
	panel.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(640,512)
	panel=Node2D.new()
	root.add_child(panel)
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	panel.draw.connect(paint)
	var book=BOOK.new(BOOK.INDEX.decode(0))
	book.set_ink(panel)
	specimen=SUBJECT.new()
	specimen.visible=false
	panel.add_child(specimen)
	RenderingServer.set_default_clear_color(Color("161126"))
	var blank=(await snap()).get_data().to_int32_array()
	held=true
	var mobile=BOOK.STUDIO.FORGE.mobile()
	var sheet=Image.create_empty(1600,512,false,Image.FORMAT_RGBA8)
	for page in 10:
		specimen.display(page,Color.WHITE)
		var least=999999
		for i in 4:
			specimen.facing=[2.,5.,9.,14.][i]
			specimen.set_phase([.0,.38,.56,.81][i])
			rig=specimen.skate if page==8 else specimen.m.harness
			if mobile:
				if not rig.printed or not rig.printed.image or not rig.printed.shadow:
					push_error("Missing native actor "+str(page))
					quit(1)
					return
				var bounds=rig.printed.image.get_image().get_used_rect()
				var mask=rig.printed.shadow.get_image().get_used_rect()
				if bounds.get_area()<800 or mask.get_area()<100:
					push_error("Empty body or shadow "+str([page,i,bounds,mask]))
					quit(1)
					return
			var shot=await snap()
			var pixels=shot.get_data().to_int32_array()
			var area=0
			for k in pixels.size():
				if pixels[k]!=blank[k]:area+=1
			least=mini(least,area)
			if area<450:
				push_error("Missing screen pixels "+str([page,i,area]))
				quit(1)
				return
			if i==1:
				shot.resize(320,256,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(shot,Rect2i(0,0,320,256),Vector2i((page%5)*320,(page/5)*256))
		print("Page ",page," minimum pixels ",least)
	if OS.has_environment("NAME"):
		sheet.save_png(OS.get_environment("TMPDIR")+"/"+OS.get_environment("NAME")+".png")
	print("40 on-screen poses. Native path ",mobile)
	panel.queue_free()
	await create_timer(.24).timeout
	quit()
