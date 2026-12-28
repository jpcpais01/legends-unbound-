extends RefCounted

# One small motion track per blade. The rig, combat simulation and
# cloth all share the same positions, including between compass points.
const FOLIO="res://art/courier.folio"
const FORGE=preload("res://forge.gd")
const STYLES=3
const HEADINGS=16
const SUB=2
const CELL_COUNT=383+142*SUB
const JOINTS=23
const MARKS=7
const VERSION=3
const POSE_BYTES=CELL_COUNT*JOINTS*48
const PIN_BYTES=CELL_COUNT*MARKS*12
const TRACK_BYTES=POSE_BYTES+PIN_BYTES+HEADINGS*CELL_COUNT*22*4
const TRACK="user://spire.dat"
static var prepared:Dictionary={}

static func owns(slot:int,records:Dictionary)->bool:
	return slot==0 or (slot==1 and records.get("bellwater",false)==true) or (slot==2 and records.get("wreck",false)==true)

static func owns_coat(slot:int,records:Dictionary,rescued:Array)->bool:
	if slot>=0 and slot<STYLES:return owns(slot,records)
	if slot==3:
		var best=records.get("rescued",0)
		return (best is int and best>=3) or rescued.count(true)==3
	if slot==5:
		var drills=records.get("practice",0)
		return drills is int and drills==1023
	var wins=records.get("wins",0)
	return slot==4 and wins is int and wins>0

# The cover and the live rig use the same validated choices. An old
# save, a locked selection or a broken preference defaults to the Courier.
static func attire()->Vector2i:
	var cfg:=ConfigFile.new()
	if cfg.load(TRACK)!=OK:return Vector2i.ZERO
	var feats=cfg.get_value("play","records",{})
	if not feats is Dictionary:return Vector2i.ZERO
	var blade=cfg.get_value("play","sword",0)
	var coat=cfg.get_value("play","costume",0)
	var rescues=cfg.get_value("run","rescued",[])
	if not blade is int or not owns(blade,feats):blade=0
	if not coat is int or not owns_coat(coat,feats,rescues if rescues is Array else []):coat=0
	return Vector2i(blade,coat)

static func preferred()->int:
	return attire().x

static func decode(slot:int)->Dictionary:
	if slot<0 or slot>=STYLES:return {}
	var file:=FileAccess.open(FOLIO,FileAccess.READ)
	if file==null:return {}
	var spec:=file.get_buffer(24).to_int32_array()
	if spec!=PackedInt32Array([VERSION,STYLES,HEADINGS,CELL_COUNT,JOINTS,MARKS]):return {}
	var data:PackedByteArray
	for i in STYLES:
		var size:=file.get_32()
		var packed:=file.get_32()
		if size!=TRACK_BYTES or packed<1 or packed>size:return {}
		if file.get_position()+packed>file.get_length():return {}
		if i!=slot:
			file.seek(file.get_position()+packed)
			continue
		data=file.get_buffer(packed).decompress(size,FileAccess.COMPRESSION_ZSTD)
		if data.size()!=size:return {}
	if file.get_position()!=file.get_length():return {}
	var joints:=data.slice(0,POSE_BYTES).to_vector4_array()
	var pins:=data.slice(POSE_BYTES,POSE_BYTES+PIN_BYTES).to_vector3_array()
	var offsets:=data.slice(POSE_BYTES+PIN_BYTES).to_int32_array()
	var keys:Array[PackedInt32Array]=[]
	keys.resize(HEADINGS*CELL_COUNT)
	for i in keys.size():
		keys[i]=offsets.slice(i*22,i*22+22)
	return {"slot":slot,"keys":keys,"joints":joints,"pins":pins,"length":pins[0].distance_to(pins[1])}

# Only byte buffers and uncompressed Images cross the reader thread.
# Equipping another sword replaces a track and reuses the GPU meshes.
const SHAPES=[FORGE.STEEL,FORGE.RAIMENT,FORGE.WATCH,FORGE.FAUNA]
const OPEN_COUNT=len(SHAPES)
static func opening(slot:int)->Dictionary:
	var book:=decode(slot)
	if book.is_empty():return {}
	book.assets=[]
	for path in SHAPES:
		var source:=FORGE.unpack(path)
		if source.is_empty():return {}
		book.assets.append(source)
	return book

static func upload(book:Dictionary,budget_us:int)->float:
	if not book.has("assets"):return OPEN_COUNT
	var cursor:int=book.get("uploaded",0)
	var end:=Time.get_ticks_usec()+budget_us
	while cursor<OPEN_COUNT:
		var current:Dictionary=book.assets[cursor]
		if not FORGE.mount_until(SHAPES[cursor],current,end):
			book.uploaded=cursor
			return cursor+float(current.staged.size())/current.parts.size()
		book.assets[cursor]=null
		cursor+=1
		if Time.get_ticks_usec()>=end:break
	book.uploaded=cursor
	return cursor

static func read()->Dictionary:
	if not prepared.is_empty():
		var result=prepared
		prepared={}
		return result
	return decode(preferred())
