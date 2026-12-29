extends RefCounted

# A model lives in the same forward, right, up space as the animation rig.
# The shared buffers never change. An actor only supplies its joint frames.
const RAIMENT="res://art/raiment.folio"
const FAUNA="res://art/fauna.folio"
const WATCH="res://art/watch.folio"
const STEEL="res://art/steel.folio"
const RAMPS=256
const WARDROBE=7
const FULL=WARDROBE+32*6+3+16
static var _cache:Dictionary={}

static func mobile()->bool:
	return (OS.has_feature("android") or OS.get_name()=="Android" or OS.get_environment("STARFALL_RASTER")=="1") and ClassDB.class_exists(&"CourierRaster")

static func _surface(buffer:PackedByteArray,at:int,dest:Array,volumes:Array,joints:int)->int:
	if at+12>buffer.size():return -1
	var vertices:=buffer.decode_u32(at)
	var count:=buffer.decode_u32(at+4)
	var boxes:=buffer.decode_u32(at+8)
	at+=12
	if boxes==0 or boxes>64 or at+28*boxes>buffer.size():return -1
	var supports:=PackedVector4Array()
	for i in boxes:
		var j:=buffer.decode_u32(at)
		if j>=joints:return -1
		var b:=buffer.slice(at+4,at+28).to_float32_array()
		supports.append(Vector4(b[0],b[1],b[2],1.))
		supports.append(Vector4(b[3],b[4],b[5],float(3*j)))
		at+=28
	volumes.append(supports)
	if vertices<3 or count<3 or count%3!=0 or at+40*vertices+4*count>buffer.size():return -1
	var surface=[]
	surface.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
		surface[k]=buffer.slice(at,at+12*vertices).to_vector3_array()
		at+=12*vertices
	for k in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		surface[k]=buffer.slice(at,at+8*vertices).to_vector2_array()
		at+=8*vertices
	surface[Mesh.ARRAY_INDEX]=buffer.slice(at,at+4*count).to_int32_array()
	dest.append(surface)
	return at+4*count

static func unpack(source:String)->Dictionary:
	var file:=FileAccess.open(source,FileAccess.READ)
	if file==null or file.get_length()<16:return {}
	if file.get_buffer(4).get_string_from_ascii()!="INK3":return {}
	var size:=file.get_32()
	var n:=file.get_32()
	var tiles:=file.get_32()
	if tiles!=(FULL if source==STEEL else WARDROBE):return {}
	var start:=4*RAMPS*tiles
	if n<1 or n>32 or size<=start or size>16777216:return {}
	var data:=file.get_buffer(file.get_length()-16).decompress(size,FileAccess.COMPRESSION_ZSTD)
	if data.size()!=size:return {}
	var inks:=Image.create_from_data(RAMPS,tiles,false,Image.FORMAT_RGBA8,data.slice(0,start))
	var shapes=[]
	var volumes=[]
	for i in n:
		start=_surface(data,start,shapes,volumes,48 if source==FAUNA else 23)
		if start<0:return {}
	if start!=size:return {}
	return {"colors":inks,"parts":shapes,"volumes":volumes}

# Do expensive vertex packing one surface at a time between cover draws.
# A partly uploaded model is private to the loader until every piece
# and the ink table are ready, including when a failed load is retried.
static func mount_until(source:String,raw:Dictionary,deadline:int)->bool:
	if raw.is_empty() or _cache.has(source):return true
	if not raw.has("staged"):raw.staged=[]
	var meshes:Array=raw.staged
	if not raw.has("surfaces"):raw.surfaces=[]
	while meshes.size()<raw.parts.size():
		var i:=meshes.size()
		# Pack the joint geometry once. Exclude projectiles from the
		# Watch collection, which use their own instanced flight pass.
		if source==STEEL or source==RAIMENT or (mobile() and (source==FAUNA or (source==WATCH and i<4))):
			var parts:Array=raw.parts[i]
			var packed:=PackedInt32Array([parts[Mesh.ARRAY_VERTEX].size(),parts[Mesh.ARRAY_INDEX].size()]).to_byte_array()
			for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
				packed.append_array(parts[k].to_byte_array())
			raw.surfaces.append(packed)
		var shape:=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,raw.parts[i])
		meshes.append(shape)
		raw.parts[i]=null
		if deadline>0 and meshes.size()<raw.parts.size() and Time.get_ticks_usec()>=deadline:
			return false
	var palette:Texture2D
	if source!=STEEL and _cache.has(STEEL):palette=_cache[STEEL].inks
	else:palette=ImageTexture.create_from_image(raw.colors)
	_cache[source]={"inks":palette,"mesh":meshes,"bounds":raw.volumes,"surfaces":raw.surfaces}
	if source==STEEL:_cache[source].thread=raw.colors.get_data()
	return true

static func mount(source:String,raw:Dictionary):
	mount_until(source,raw,0)

static func load_models(source:String=STEEL)->Dictionary:
	if not _cache.has(source):
		mount(source,unpack(source))
	if not _cache.has(source):return {}
	return _cache[source]
