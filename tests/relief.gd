extends SceneTree

# Optional renderer check. Compare actual GPU pixels, including GLES
# packing, a side-on view and the depth of a sweep through the torso.
const INDEX=preload("res://frame_index.gd")
const BOOK=preload("res://poses.gd")
const EXHIBIT=preload("res://exhibit.gd")
const F=Vector2(230.,262.)
var panel
var rig
var sword
var swatch
var order=-1
var type=.25
var examples=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1" or DisplayServer.get_name()=="headless":
		quit(1)
		return
	run.call_deferred()

func paint():
	if sword:
		panel.draw_texture(sword.lens.get_texture(),Vector2.ZERO)
		return
	var zoom=rig.stage.scale
	rig.draw(panel,F,Color.WHITE,zoom)
	if order<0:return
	var o=F
	var mag=1.
	if type==.5:
		o=Vector2.ZERO
		mag=zoom
		panel.draw_set_transform(F,.0,Vector2.ONE*mag)
	var points=PackedVector2Array([o+Vector2(-151,-201),o+Vector2(151,-201),o+Vector2(-151,71),o+Vector2(151,71)])
	var tones=PackedColorArray()
	tones.resize(4)
	tones.fill(Color(.0,.09375 if not order else .90625,type,.724))
	RenderingServer.canvas_item_add_triangle_array(panel.get_canvas_item(),
		PackedInt32Array([0,1,2,2,1,3]),points,tones,
		PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]),
		PackedInt32Array(),PackedFloat32Array(),swatch.get_rid())
	panel.draw_set_transform(Vector2.ZERO)

func sample(slot:int):
	order=slot
	panel.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func depth(which:float):
	type=which
	if type==.5:rig.stage.resize(rig.STUDIO.SALON,Vector2(230,278),1.257)
	else:rig.stage.resize(rig.STUDIO.BATTLE,rig.STUDIO.FOOT)
	rig.expose(Vector2.from_angle(1.4*type),22)
	rig.reveal(panel.material)
	panel.material.set_shader_parameter("actor_pins",Vector4(0.,0.,F.x,F.y))
	panel.material.set_shader_parameter("twin_foot",F)
	panel.material.set_shader_parameter("twin",rig.stage.get_texture())
	var body=await sample(-1)
	var back=await sample(0)
	var front=await sample(1)
	var ink=rig.stage.get_texture().get_image()
	var active=0
	var occluded=0
	var exposed=0
	var edge=0
	for y in range(ink.get_height()):
		for x in range(ink.get_width()):
			var c=ink.get_pixel(x,y)
			if c.a<.5:continue
			assert(c.r8>=64 and c.g8>=64 and c.b8>=64 and c.b8<224)
			var pos=Vector2i(Vector2(x,y)+F-rig.stage.offset)
			if c.b8<94:edge+=1
			if pos.y<15 or pos.y>=root.size.y or pos.x<50 or pos.x>=root.size.x-50:continue
			var reference=body.get_pixelv(pos)
			if reference==back.get_pixelv(pos):occluded+=1
			if reference!=front.get_pixelv(pos):exposed+=1
			active+=1
	print("Depth ",which," · ",active," px, ",occluded," behind, ",exposed," in front, ",edge," steel.")
	assert(active>2000 and edge>84)
	assert(occluded==active and exposed>active*.99)
	examples+=active

func inspect(id:int):
	sword.open(panel,id)
	var areas=[]
	var hues={}
	for i in 12:
		sword.pose=Basis(Vector3.RIGHT,PI*.5+TAU*i/12.)
		sword.goal=sword.pose
		sword.automatic=false
		sword.advance(.0,false,false)
		var shown=await sample(-1)
		var raw=sword.lens.get_texture().get_image()
		var used=raw.get_used_rect()
		assert(Rect2i(Vector2i.ONE,raw.get_size()-2*Vector2i.ONE).encloses(used))
		var area=0
		for x in range(used.position.x,used.end.x):
			for y in range(used.position.y,used.end.y):
				var data=raw.get_pixel(x,y)
				if data.a<.5:continue
				assert(data.r8>=64 and data.g8>=64 and data.b8>=74 and data.b8<=102)
				assert((data.b8-64)%10<=8)
				if data.b8>=84 and data.b8<94:area+=1
				hues[shown.get_pixel(x,y).to_rgba32()]=true
		areas.append(area)
	print("Steel ",id," · ",areas," edge pixels, ",hues.size()," colours.")
	assert(areas[0]>areas[3]*1.45 and areas[6]>areas[9]*1.45)
	assert(areas.min()>640 and hues.size()>64)

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(460,440)
	panel=Node2D.new()
	root.add_child(panel)
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	panel.draw.connect(paint)
	rig=BOOK.new(INDEX.decode(2))
	rig.set_ink(panel)
	panel.material.set_shader_parameter("costume",2)
	var image=Image.create_empty(384,384,false,Image.FORMAT_RGBA8)
	image.fill(Color(.73,.32,.52,1.))
	swatch=ImageTexture.create_from_image(image)
	for unit in [.25,.5,.75]:
		await depth(unit)
	sword=EXHIBIT.new()
	for id in 3:await inspect(id)
	print("Three solid blades and ",examples," depth samples in play, the Armory and mirror combat.")
	panel.queue_free()
	await create_timer(.14).timeout
	quit()
