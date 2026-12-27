extends RefCounted

# A facing contains the source drawing, its projection onto the ground,
# the double-size painted portrait and their common joint index. A change
# of sword never loads the other two sets of textures into video memory.
const FOLIO="res://art/courier.folio"
const STYLES=3
const HEADINGS=16
const CELL_COUNT=525
const PORTRAITS=20
const WIDTH=1408
const VERSION=2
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

static func group(data:PackedInt32Array,start:int,count:int,fields:int,id:int,keys:Array,regions:Array)->int:
	var k=start
	for j in count:
		keys.append(data.slice(k,k+fields))
		k+=fields
		var m:=data[k]
		k+=1
		var strips=[]
		for strip in m:
			var size=Vector2(data[k+2],data[k+3])
			var dst=Rect2(Vector2(data[k+4],data[k+5]),size)
			var src=Rect2(Vector2(data[k],data[k+1]),size)
			strips.append([id,dst,src])
			k+=6
		regions.append(strips)
	return k

static func unpack(page:PackedByteArray,id:int,book:Dictionary)->bool:
	if page.size()<28:return false
	var header:=page.slice(0,28).to_int32_array()
	if header[0]!=WIDTH or header[2]!=768 or header[4]!=WIDTH:return false
	var start:=28+4*header[6]
	if start<28 or start>page.size():return false
	var data:=page.slice(28,start).to_int32_array()
	var next:=group(data,0,CELL_COUNT,22,id,book.keys,book.parts)
	next=group(data,next,PORTRAITS,6,id,book.faces,book.large)
	if next!=data.size():return false
	for i in 3:
		var w:=header[i*2]
		var h:=header[i*2+1]
		if h<=0 or h>4096:return false
		var stop=start+w*h
		if stop>page.size():return false
		var image:=Image.create_from_data(w,h,false,Image.FORMAT_L8,page.slice(start,stop))
		if image==null or image.is_empty():return false
		book.sheets[i].append(image)
		start=stop
	return start==page.size()

static func decode(slot:int)->Dictionary:
	if slot<0 or slot>=STYLES:return {}
	var file:=FileAccess.open(FOLIO,FileAccess.READ)
	if file==null:return {}
	var spec:=file.get_buffer(20).to_int32_array()
	if spec!=PackedInt32Array([VERSION,STYLES,HEADINGS,CELL_COUNT,PORTRAITS]):return {}
	var result={"slot":slot,"keys":[],"parts":[],"faces":[],"large":[],"sheets":[[],[],[]]}
	for i in HEADINGS:
		# Each compressed facing carries a checksum and one chunk for
		# each blade. Keep the requested ink and discard the other two
		# before the next facing. No second atlas goes to the GPU.
		var header:=file.get_buffer(20).to_int32_array()
		if header.size()!=5:return {}
		var size:=header[0]
		var packed:=header[1]
		if size<64 or size>25165824 or packed<1 or packed>size:return {}
		var start:=0
		var length:=0
		for j in STYLES:
			if header[j+2]<28:return {}
			if j==slot:start=length
			length+=header[j+2]
		if length!=size:return {}
		var bytes:=file.get_buffer(packed)
		if bytes.size()!=packed:return {}
		var pages:=bytes.decompress(size,FileAccess.COMPRESSION_ZSTD)
		if pages.size()!=size:return {}
		if not unpack(pages.slice(start,start+header[slot+2]),i,result):return {}
	if file.get_position()!=file.get_length():return {}
	return result

# The two longest sequences are paletted, one byte per texel end to end.
# Unpack on the reader. A change at the armory only reloads the blade.
const CAST=["lumen","visitors"]
static var cast_pages:Dictionary={}

static func read_cast(key:String)->Image:
	if key not in CAST:return null
	var bytes:=FileAccess.get_file_as_bytes("res://art/"+key+"_ink.folio")
	if bytes.size()<9:return null
	var w:=bytes.decode_u32(0)
	var h:=bytes.decode_u32(4)
	if w<1 or h<1 or w>4096 or h>4096:return null
	var pixels:=bytes.slice(8).decompress(w*h,FileAccess.COMPRESSION_ZSTD)
	if pixels.size()!=w*h:return null
	return Image.create_from_data(w,h,false,Image.FORMAT_L8,pixels)

static func cast_page(key:String)->Texture2D:
	# Synchronous path for a standalone scene or a tool opening the atlas.
	if not cast_pages.has(key):
		var page:=read_cast(key)
		if page==null:return null
		cast_pages[key]=ImageTexture.create_from_image(page)
	return cast_pages[key]

static func opening(slot:int)->Dictionary:
	var book:=decode(slot)
	if book.is_empty():return {}
	book.cast=[]
	for key in CAST:
		var page:=read_cast(key)
		if page==null:return {}
		book.cast.append(page)
	return book

# A cold launch brings in 50 pages. Budget their transfer across
# frames and drop each CPU copy as soon as its ink lives on the GPU.
# No textures are created by the file reader or an armory worker.
const PAGE_COUNT=HEADINGS*3
const OPEN_COUNT=PAGE_COUNT+2
static func upload(book:Dictionary,budget_us:int)->int:
	var cursor=book.get("uploaded",0)
	var end=Time.get_ticks_usec()+budget_us
	while cursor<PAGE_COUNT:
		var layer=book.sheets[cursor%3]
		var face=cursor/3
		layer[face]=ImageTexture.create_from_image(layer[face])
		cursor+=1
		if Time.get_ticks_usec()>=end:break
	if cursor>=PAGE_COUNT and book.has("cast"):
		while cursor<OPEN_COUNT and Time.get_ticks_usec()<end:
			var i=cursor-PAGE_COUNT
			if not cast_pages.has(CAST[i]):
				cast_pages[CAST[i]]=ImageTexture.create_from_image(book.cast[i])
			book.cast[i]=null
			cursor+=1
	book.uploaded=cursor
	return cursor

static func read()->Dictionary:
	if not prepared.is_empty():
		var result=prepared
		prepared={}
		return result
	return decode(preferred())
