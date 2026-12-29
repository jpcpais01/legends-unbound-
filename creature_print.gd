extends RefCounted

# A live figure and its floor mask share one vertex transform. Round the
# backing textures up to small fixed intervals so a breathing silhouette
# doesn't reallocate graphics memory every frame. Only draw the used area.
const FORGE=preload("res://forge.gd")
static var membrane:=PackedByteArray()
var image:ImageTexture
var shadow:ImageTexture
var witness:ImageTexture
var surface:Rect2
var floor_box:Rect2

static func upload(tex:ImageTexture,size:Vector2i,data:PackedByteArray)->ImageTexture:
	var pixels:=Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBA8,data)
	if not tex:return ImageTexture.create_from_image(pixels)
	if tex.get_size()==Vector2(size):tex.update(pixels)
	else:tex.set_image(pixels)
	return tex

func render(actor,body,shade,armor:=false,wings:Array=[])->bool:
	var fin:bool=not armor and actor.style==7
	var bank:int=199+actor.style if armor else 202+actor.pigment
	var scale:float=1.32 if armor and actor.style==0 else (1.56 if armor else actor.stature)
	var wind:Vector3=actor.wave if armor else Vector3.ZERO
	var paint:=FORGE.load_models()
	var mesh:=FORGE.load_models(FORGE.WATCH if armor else FORGE.FAUNA)
	var layer:=PackedByteArray()
	var joints:=PackedByteArray()
	var skin:=PackedByteArray()
	if fin:
		if membrane.is_empty():
			var source:Image=actor.SKIN.get_image()
			source.convert(Image.FORMAT_L8)
			membrane=source.get_data()
		skin=membrane
		layer=PackedInt32Array([actor.vertices.size(),actor.indices.size()]).to_byte_array()
		layer.append_array(actor.vertices.to_byte_array())
		layer.append_array(actor.texture_uv.to_byte_array())
		layer.append_array(actor.indices.to_byte_array())
	elif wings.size()==2:
		layer=mesh.surfaces[3]
		joints=wings[0].to_byte_array()
		joints.append_array(wings[1].to_byte_array())
	surface=Rect2(Vector2.ZERO,body.crop.size)
	floor_box=Rect2(Vector2.ZERO,shade.crop.size)
	# Four padding columns follow the raw depth plane. The colour page
	# has a unique size signature for the combat lighting pass.
	var size:=Vector2i((int(surface.size.x)/32+1)*32-1,ceili(surface.size.y/32.)*32+(7 if fin else 1))
	var mask:=Vector2i(ceili(floor_box.size.x/32.)*32,ceili(floor_box.size.y/32.)*32)
	var pin:Vector2=body.offset
	var sun:Vector2=shade.offset
	if armor:
		pin-=body.crop.position
		sun-=shade.crop.position
	var pose:=PackedFloat32Array([size.x,size.y,pin.x,pin.y,body.scale,
		actor.look.x,actor.look.y,.695,1.,actor.flash,actor.gleam,1.,0.,.48,.31,
		bank,wind.x,wind.y,wind.z]).to_byte_array()
	pose.append_array(actor.frames.to_byte_array())
	pose.append_array(PackedFloat32Array([scale,mask.x,mask.y,sun.x,sun.y,shade.scale]).to_byte_array())
	var data:PackedByteArray=ClassDB.class_call_static(&"CourierRaster",&"paint",
		pose,mesh.surfaces[actor.style],layer,joints,skin,paint.thread)
	var cut:=size.x*size.y*4
	var color_size:=size+Vector2i(4,0)
	var end:=cut+color_size.x*color_size.y*4
	if data.size()!=end+mask.x*mask.y*4:return false
	if fin:witness=upload(witness,size,data.slice(0,cut))
	image=upload(image,color_size,data.slice(cut,end))
	shadow=upload(shadow,mask,data.slice(end))
	return true
