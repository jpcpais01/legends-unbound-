extends RefCounted

# A completely separate set of ready-to-draw RGBA frames for devices on
# which the extension is unavailable or a pose produced no body pixels.
# Keep a single file handle and cache just the last decoded frame per actor.
const PATH="res://art/traveller.folio"
static var sheet:FileAccess
static var poses:=PackedInt32Array()
static var offsets:=PackedInt32Array()
var last:=-1
var image:ImageTexture
var box:Rect2

static func open()->bool:
	if sheet:return true
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if not file:return false
	var count:=file.get_32()
	if count<1 or count>256:return false
	poses=file.get_buffer(4*count).to_int32_array()
	offsets=file.get_buffer(4*(count*48+1)).to_int32_array()
	if offsets.size()!=count*48+1 or offsets[-1]!=file.get_length():return false
	sheet=file
	return true

static func key(blade:int,dir:Vector2,step:int)->int:
	var index:=0
	var gap:=10000
	# Restrict selection to the current move. The end of one cut should
	# never start the next cut early, even on the last recovery frame.
	var base:=0
	var end:=40
	# Collapse transition tracks to their parent move. CARRY runs in
	# twelve ticks, the corresponding walking cycle uses twenty-eight.
	if step>=354 and step<450:
		var cycle:=step-354
		step=(68 if cycle>=36 and cycle<72 else 40)+roundi(28.*(cycle%12)/12.)
	elif step>=450 and step<468:step=96+51*((step-450)/9)+37
	elif step>=312:step=0
	if step>=300:base=300;end=312
	elif step>=96:
		base=96+51*((step-96)/51)
		end=base+51
	elif step>=68:base=68;end=96
	elif step>=40:base=40;end=68
	for i in poses.size():
		if poses[i]<base or poses[i]>=end:continue
		var distance:=absi(poses[i]-step)
		if distance<gap:
			index=i
			gap=distance
	var facing:=posmod(roundi(dir.angle()*8./PI),16)
	return (16*blade+facing)*poses.size()+index

func select(blade:int,dir:Vector2,step:int)->bool:
	if not open():return false
	var k:=key(blade,dir,step)
	if last==k:return true
	sheet.seek(offsets[k])
	var rect:=sheet.get_buffer(16).to_int32_array()
	var n:=offsets[k+1]-offsets[k]-16
	if rect.size()!=4 or n<1 or n>524288 or rect[2]<1 or rect[2]>328 or rect[3]<1 or rect[3]>352:return false
	var length:=rect[2]*rect[3]*4
	var pixels:=sheet.get_buffer(n).decompress(length,FileAccess.COMPRESSION_ZSTD)
	if pixels.size()!=length:return false
	var frame:=Image.create_from_data(rect[2],rect[3],false,Image.FORMAT_RGBA8,pixels)
	# Reuse the same handle so a queued draw can't lose its texture.
	if image:image.set_image(frame)
	else:image=ImageTexture.create_from_image(frame)
	box=Rect2(rect[0]-162,rect[1]-219,rect[2],rect[3])
	last=k
	return true
