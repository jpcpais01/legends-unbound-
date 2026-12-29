extends SubViewport

const FORGE=preload("res://forge.gd")
const LIGHT=preload("res://repousse.gdshader")
const JOINTS=23
const BATTLE=Vector2i(324,352)
const FOOT=Vector2(162,219)
const SALON=Vector2i(460,440)
const PORTRAIT=Vector2i(460,504)
const SUN=Vector2i(208,144)
const STONE=Vector2(90,56)
const SHADE=preload("res://stonecast.gdshader")
var material:=ShaderMaterial.new()
var palette:Texture2D
var steel:=MeshInstance3D.new()
var actor:MeshInstance3D
var crest:MeshInstance3D
var outfit:=-1
var last_heading:=Vector2.ZERO
var leaves:Array[MeshInstance3D]=[]
var choice:=-1
var offset=Vector2.ZERO
var scale:=1.
var matrices:=PackedVector4Array()
var supports:=PackedVector4Array()
var crop:=Rect2()
var extent:=Rect2()
const DEFAULT_LENS=Vector2(.695,1.)
const TIDE_LENS=Vector2(-.695,1.)
var lens:=DEFAULT_LENS
var straight:=false

func incline(value:Vector2):
	if lens==value:return
	lens=value
	material.set_shader_parameter("lens",lens)
	if scarf:scarf.incline(lens)

const SILK=preload("res://taffeta.gd")
var scarf
var pin:=Vector3.ZERO
var ray:=Vector2(.48,.31)
var aperture:=Vector4.ZERO

var gallery:=FORGE.STEEL

# Keep the raw depth witness separate from the character that reaches
# the screen. The finished sheet has its own texture and no palette lookup.
static var safe_sprites:=false
var direct:=false
var color_sheet:ImageTexture
var rescue
var printed:=false
var paper:ImageTexture
var dirty:=true
var hem:=PackedByteArray()
var warmth:=.0
var gleam:=.0

func portrait()->Texture2D:
	if not printed:return get_texture()
	if not dirty and paper:return paper
	var press:=FORGE.load_models()
	var bare:=PackedByteArray()
	var body:=bare
	var detail:=bare
	if actor and actor.visible:
		var pieces:Array=FORGE.load_models(FORGE.RAIMENT).surfaces
		body=pieces[0]
		detail=pieces[outfit+1]
	var pose:=PackedFloat32Array([size.x,size.y,offset.x,offset.y,scale,
		last_heading.x,last_heading.y,lens.x,lens.y,warmth,gleam,
		float(not straight),float(material.shader==SHADE),ray.x,ray.y,
		maxi(0,outfit),pin.x,pin.y,pin.z]).to_byte_array()
	pose.append_array(matrices.to_byte_array())
	var bytes:PackedByteArray=ClassDB.class_call_static(&"CourierRaster",&"paint",
		pose,press.surfaces[choice],body,detail,hem,press.thread)
	var split:=size.x*size.y*4
	var color_size:=0 if material.shader==SHADE else (size.x+4)*size.y*4
	if bytes.size()!=split+color_size:
		color_sheet=null
		printed=false
		render_target_update_mode=SubViewport.UPDATE_ONCE
		return get_texture()
	if color_size:
		var frame:=Image.create_from_data(size.x+4,size.y,false,Image.FORMAT_RGBA8,bytes.slice(split))
		if not color_sheet:color_sheet=ImageTexture.create_from_image(frame)
		elif color_sheet.get_size()!=Vector2(frame.get_size()):color_sheet.set_image(frame)
		else:color_sheet.update(frame)
		bytes.resize(split)
	var image:=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,bytes)
	if not paper:paper=ImageTexture.create_from_image(image)
	elif paper.get_size()!=Vector2(size):paper.set_image(image)
	else:paper.update(image)
	dirty=false
	return paper

func ready_sheet(heading:Vector2,step:int)->Texture2D:
	if not safe_sprites and printed:
		portrait()
		if color_sheet:return color_sheet
	if not rescue:rescue=preload("res://traveller.gd").new()
	if rescue.select(choice,heading,step):return rescue.image
	return color_sheet

func rectangle(frame:Texture2D,foot:Vector2,zoom:float)->Rect2:
	if frame==color_sheet:
		var ratio:=zoom/scale
		return Rect2(foot.round()-offset*ratio,frame.get_size()*ratio)
	return Rect2(foot.round()+zoom*rescue.box.position,zoom*rescue.box.size)

func display(canvas:Node2D,foot:Vector2,zoom:float,tint:Color,heading:Vector2,step:int)->bool:
	if not direct and not safe_sprites:return false
	var frame:=ready_sheet(heading,step)
	if not frame:return false
	# Use absolute canvas coordinates and the entire image. No transformed
	# crop, texture alias or GPU coverage calculation.
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_texture_rect(frame,rectangle(frame,foot,zoom),false,tint)
	return true

func refresh():
	dirty=true
	if not printed:render_target_update_mode=SubViewport.UPDATE_ONCE

func _init(cast:=false,collection:=FORGE.STEEL):
	gallery=collection
	var mode:=OS.get_environment("STARFALL_RASTER")
	direct=collection==FORGE.STEEL and (OS.has_feature("android") or OS.get_name()=="Android" or mode in ["1","frames"])
	printed=direct and mode!="frames" and ClassDB.class_exists(&"CourierRaster")
	gui_disable_input=true
	handle_input_locally=false
	own_world_3d=true
	transparent_bg=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=400.
	camera.near=.1
	camera.far=800.
	camera.position.z=400.
	add_child(camera)
	material.shader=SHADE if cast else LIGHT
	matrices.resize(3*JOINTS)
	for bone in JOINTS:
		joint(bone,Transform3D.IDENTITY)
	attach(steel)
	if cast:resize(SUN,STONE,.5)
	else:resize(BATTLE,FOOT)
	select(0)

func attach(item:MeshInstance3D):
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.custom_aabb=AABB(Vector3(-224,-224,-224),Vector3(448,448,448))
	item.material_override=material
	add_child(item)

func dress():
	if not actor:
		actor=MeshInstance3D.new()
		attach(actor)
		actor.mesh=FORGE.load_models(FORGE.RAIMENT).mesh[0]
		crest=MeshInstance3D.new()
		attach(crest)
		appoint(0)
	actor.visible=true
	crest.visible=true
	measure()

# One common body and one small fitting per mantle. Both use the same
# joint palette, depth and lighting. No duplicate body meshes in memory.
func appoint(style:int):
	if outfit==style or not crest:return
	outfit=style
	crest.mesh=FORGE.load_models(FORGE.RAIMENT).mesh[style+1]
	measure()
	if last_heading!=Vector2.ZERO:
		frame(last_heading)
		refresh()

func select(sword:int):
	if choice==sword:return
	dirty=true
	choice=sword
	var models=FORGE.load_models(gallery)
	palette=models.inks
	steel.mesh=models.mesh[sword]
	measure()

func measure():
	supports=FORGE.load_models(gallery).bounds[choice]
	if actor and actor.visible:
		var bodies:Array=FORGE.load_models(FORGE.RAIMENT).bounds
		supports.append_array(bodies[0])
		supports.append_array(bodies[1+outfit])

# Two copies share one wing mesh and the depth buffer of the armor.
# Their kinetic chains are independent. There is no near/far wing swap.
func array_wings(sides:Array,form:int,heat:float,shine:float):
	while leaves.size()<sides.size():
		var glass=MeshInstance3D.new()
		attach(glass)
		glass.mesh=FORGE.load_models(gallery).mesh[form]
		glass.material_override=ShaderMaterial.new()
		glass.material_override.shader=material.shader
		glass.material_override.set_shader_parameter("facing",Vector2.RIGHT)
		if material.shader==LIGHT:
			glass.material_override.set_shader_parameter("prismatic",true)
			glass.material_override.set_shader_parameter("stature",1.56)
		leaves.append(glass)
	for i in leaves.size():
		var glass=leaves[i]
		glass.visible=i<sides.size()
		if not glass.visible:continue
		var shader=glass.material_override
		shader.set_shader_parameter("aperture",aperture)
		shader.set_shader_parameter("bones",sides[i])
		if material.shader==LIGHT:
			shader.set_shader_parameter("flare",heat)
			shader.set_shader_parameter("time_of_day",shine)

# A shadow and its actor are cropped to the actual posed geometry. The
# four boxes along the sword keep a narrow thrust inexpensive on mobile.
func bounds(heading:Vector2,cast:bool)->Rect2:
	return project(matrices,supports,heading,cast,straight,ray,lens)

static func project(frames:PackedVector4Array,regions:PackedVector4Array,heading:Vector2,cast:bool,
		upright:=false,light:=Vector2(.48,.31),eye:=DEFAULT_LENS)->Rect2:
	var lo:=Vector2(INF,INF)
	var hi:=-lo
	for i in range(0,regions.size(),2):
		var anchor:=regions[i]
		var span:=regions[i+1]
		var k:=int(span.w)
		span.w=.0
		var right:=frames[k]*heading.x-frames[k+1]*heading.y
		var down:=(frames[k]*heading.y+frames[k+1]*heading.x)*eye.x
		if cast:
			right+=light.x*frames[k+2]
			down+=light.y*frames[k+2]
		elif upright:down=-frames[k+2]
		else:down-=frames[k+2]*eye.y
		var p:=Vector2(anchor.dot(right),anchor.dot(down))
		var radius:=Vector2(span.dot(right.abs()),span.dot(down.abs()))
		lo=lo.min(p-radius)
		hi=hi.max(p+radius)
	return Rect2(lo,hi-lo)

func frame(heading:Vector2):
	extent=bounds(heading,material.shader==SHADE)
	fit()

func fit():
	var shape:=extent
	if scarf:shape=extent.merge(scarf.fasten(pin))
	var pad:=Vector2.ONE*2.
	var a:Vector2=(offset+shape.position*scale).floor()-pad
	var b:Vector2=(offset+shape.end*scale).ceil()+pad
	crop=Rect2(a,b-a).intersection(Rect2(Vector2.ZERO,Vector2(size)))


func resize(resolution:Vector2i,pivot:Vector2,magnify:=1.):
	if size!=resolution:size=resolution
	dirty=true
	offset=pivot
	scale=magnify
	var centre=(Vector2(size)*.5-pivot)/magnify
	aperture=Vector4(centre.x,centre.y,2.*magnify/size.x,2.*magnify/size.y)
	material.set_shader_parameter("aperture",aperture)
	if scarf:scarf.dye.set_shader_parameter("aperture",aperture)

func hang(cloth):
	if outfit!=cloth.style:appoint(cloth.style)
	if not scarf:
		scarf=SILK.new(palette,aperture)
		scarf.incline(lens)
		add_child(scarf)
	scarf.wear(cloth)
	if printed:hem=cloth.hem.to_byte_array()
	fit()
	refresh()

func moonlight():
	ray=Vector2(-.584,.32)
	material.set_shader_parameter("ray",ray)
	resize(SUN,Vector2(119.,56.),.5)

func joint(id:int,basis:Transform3D):
	write(matrices,id,basis.basis,basis.origin)

static func write(rows:PackedVector4Array,id:int,b:Basis,p:Vector3):
	rows[id*3]=Vector4(b.x.x,b.y.x,b.z.x,p.x)
	rows[id*3+1]=Vector4(b.x.y,b.y.y,b.z.y,p.y)
	rows[id*3+2]=Vector4(b.x.z,b.y.z,b.z.z,p.z)

func expose(heading:Vector2,heat:float,shine:float,known:=Rect2()):
	last_heading=heading
	if known.has_area():
		extent=known
		fit()
	else:frame(heading)
	material.set_shader_parameter("bones",matrices)
	material.set_shader_parameter("facing",heading)
	if material.shader==LIGHT:
		material.set_shader_parameter("flare",heat)
		material.set_shader_parameter("time_of_day",shine)
	warmth=heat
	gleam=shine
	refresh()
