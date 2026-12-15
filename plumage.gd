extends RefCounted

# Each pose is stamped once, including the hidden wing. One draw per bird
# keeps the feather colours intact even as the whole bird fades away.
enum { REST, BLINK, ALERT, LEFT, RIGHT, LEAN, DIP, PECK, TURN, PREEN,
	OPEN, RAISE, HIGH, DRIVE, LEVEL, LOW, RECOVER, COUNT }
const CELL = 42
const FOOT = Vector2i(21,32)
const BEAT = [HIGH,DRIVE,LEVEL,LOW,RECOVER,RAISE]
const HZ = [4.6,3.6,4.9,4.3,3.2,5.6]
const SIZE = [1.,1.06,1.,1.,1.04,.94]
var sheets = {}

func paint(a,p:Vector2,area:int,heading:Vector2,t:float,flap:float,peck:float,preen:float,step:float,alpha:float):
	if alpha<=0.: return
	if not sheets.has(area): sheets[area] = ImageTexture.create_from_image(_atlas(area))
	var pose = REST
	if flap>.08:
		pose = OPEN if flap<.42 else RAISE
		if flap>.75:
			pose = BEAT[floori(fposmod(t*HZ[area],1.)*BEAT.size())]
	elif peck>.13:
		pose = PECK if peck>.76 else (DIP if peck>.42 else LEAN)
	elif preen>.15:
		pose = PREEN if preen>.59 else TURN
	elif absf(step)>.26:
		pose = LEFT if step<0. else RIGHT
	elif fposmod(t,3.17)>3.075:
		pose = BLINK
	elif sin(t*3.1)+sin(t*5.2)>1.24:
		pose = ALERT
	var face = -1. if heading.x<0. else 1.
	var pitch = heading.normalized().y*.36*flap*face
	a.draw_set_transform(p.round(),pitch,Vector2(face,1.)*SIZE[area])
	a.draw_texture_rect_region(sheets[area],Rect2(-FOOT.x,-FOOT.y,CELL,CELL),
		Rect2(pose*CELL,0,CELL,CELL),Color(1,1,1,alpha))
	a.draw_set_transform(Vector2.ZERO)

# Ink, primary feathers, coverts and bars (0-5), bib (6-8), belly (9-B),
# then bill, cheek, legs and nape (C-F). Rows follow the world area IDs.
enum { ROBIN, RAVEN, FINCH, DOVE, GULL, SWALLOW }
const PALETTES = [
	"241b2a 49303b 774435 a66342 d99c66 ffdea0 a93523 ed5620 ff9a38 c78b60 fce2ae fff9de e49c41 ffca79 8b492c 955535",
	"100f20 1b1a34 252747 393969 5562a0 918bc8 20182f 382551 714d82 18172e 26263f 849ac4 635e85 f59749 463651 374573",
	"281b28 31273a 453244 665055 d5ad6a fff3cb c56913 ffb915 ffe250 ebaf3a ffee88 fffde0 ff9250 ffe04c b36339 dfa631",
	"312337 4d465e 827f97 b2b2c7 e3dedb fff8dc 654774 448782 80c6ad a7959e e3d7c6 fffbeb ee7750 dcad78 b44b42 d6d0cf",
	"202038 28283d 53607c 889ab1 bccfd8 fffff3 9da0ae e1e4df fffdf0 9b9fb8 e8ece8 fffff9 ffb527 d28426 df722e fffbec",
	"181528 1e2644 243d68 296995 37a2bf 90e8ec 715767 cbbab0 fff7dc b2a4a1 f9f2d9 fffff7 86746e 91e4df 915f51 275579"
]
const LIDS = ["888","333","888","BBB","BBB","333"]
const HEADS = [
	["..00000",".0344440","0344D8880","033DDB070","023870070","027877780",".2677770","..66770"],
	["..00000",".0354430","034433320","0332DD010","0321D0010","022221110",".1277710","..17761"],
	["..00000",".0D11110","0DDD11180","0DD88B080","0D8870080","078887780",".7788880","..77770"],
	["..00000",".0BBBBB0","0BBBBBBB0","0FBBBD0B0","0FFBB00A0","0FFFAAAB0",".2888770","..87776"],
	["..00000",".0BBBBB0","0BBBBBBB0","0BBBBB0B0","0FBBA00B0","0FABBBBB0",".7AABBB0","..78BB7"],
	["..00000",".0344440","034D54320","0222DD010","011110010","0FF1AAAB0",".2888BB0","..77BB7"]
]
const BODY = [
	"......000000","....0334FFFF0","..033444FF8880",".023344FF788880",
	"0123344F7788880","012334467777880",".1223366777770",
	"..0129966677A0","....099AAAAA0","......099990",".......0000"
]
const FOLDED = [
	".......24443",".....23455443","...1234443332","..12343333221",
	"012553222251","0112255511",".0111110"
]
const TAIL = [
	["0000","0143100",".01232100","..01122222","....001111"],
	["..000000","00344332000","02333322222",".0122221111","...0111110",".....000"],
	["00..000","015011100",".011251110","..00111111",".....00000"],
	[".0000000","03455554400","02444433333",".0122333333","..01112221","....00000"],
	["0000","0BB50000",".0ABBBBBB0","..0AAAAAAA","...0999999",".....00000"],
	["003100","..00133100","....0012322",".......0111","....0012211","..0134100","000000"]
]

# The outer primaries separate at the top of the stroke. On recovery
# the wrist folds back, bringing the tips in close to the tail.
const FAN = [
	"..........00",".......0..050","....0..040.540","....030.050450",
	".0...043044450",".031.043344450","..033333344450","0..02233344450",
	"02110223344550",".022223334450","..01222345540","....012344440",
	".....02334430","......0233330",".......023332","........12332",".........1232"
]
const POINTED = [
	"......00","......010",".......010",".......0110",
	".......01220",".......01220",".......02330",".......023340",
	"......0233440","......02334450",".....023344450",".....023344450",
	".....023344450",".....023344450","......02334450",".......0233440","........023340"
]
const SWEEP = [
	"0000..00","0123102300",".01223234300","...0123344430",
	".0011233344540","...012233445540",".....0123344450",
	"......012233440","........0123332","..........12332"
]
const BENT = [
	".........000","......0034540","...0012344440",".012233334440",
	"01111223334430","..011122333430",".....012223332","........011122"
]
const EDGE = ["......0000000","00012344455540","011122333344432","...01111222221","........0011"]

func _stamp(img:Image,ink:Array,at:Vector2i,rows:Array,mirror:int=1,flip:int=1,turn:bool=false):
	for y in rows.size():
		var line:String = rows[y]
		for x in line.length():
			var i = line.unicode_at(x)
			if i==46: continue # A dot leaves the underlying layer visible.
			var offset = Vector2i(-y,x) if turn else Vector2i(x*mirror,y*flip)
			img.set_pixelv(at+offset,ink[i-48 if i<65 else i-55])

func _atlas(area:int):
	var img = Image.create(CELL*COUNT,CELL,false,Image.FORMAT_RGBA8)
	var ink = []
	var shade = []
	for hex in PALETTES[area].split(" "):
		ink.append(Color(hex))
		shade.append(Color(hex).darkened(.28))
	for pose in COUNT:
		_pose(img,ink,shade,FOOT+Vector2i(pose*CELL,0),area,pose)
	return img

func _pose(img,ink,shade,p,area,pose):
	var flying = pose>=OPEN
	var down = pose==PECK
	var low = pose==LEAN or pose==DIP or down
	var chest = p+Vector2i(-8,-14)
	if pose==LEFT or pose==RIGHT or pose==DIP or down: chest.y += 1
	if flying: chest.y -= 1
	var tail = chest+Vector2i(-5 if area==FINCH else -6,1)
	if low or pose==ALERT: tail.y -= 2
	if flying: tail.y += 2
	_stamp(img,ink,tail,TAIL[area])
	if pose==ALERT or low:
		_stamp(img,ink,tail+Vector2i(4,4),[".22222","..111111","....0111"])
	if not flying or pose==OPEN:
		var stride = 1 if pose==LEFT else (-1 if pose==RIGHT else 0)
		for s in [-1,1]:
			var foot = p+Vector2i(s*2-1,-5)
			_stamp(img,ink,foot,[".0",".E"])
			_stamp(img,ink,foot+Vector2i(stride*s,2),[".E",".0"])
			_stamp(img,ink,foot+Vector2i(stride*s,4-int(stride*s>0)),["0E0"])
	if flying:
		_wing(img,shade,chest+Vector2i(5,-4),pose,area)
	_stamp(img,ink,chest,BODY)
	if not flying:
		_stamp(img,ink,chest+Vector2i(-2,1),FOLDED)
		if area==DOVE:
			_stamp(img,ink,chest+Vector2i(3,3),["..1.1",".1.1","1.1"])
		if area==GULL:
			_stamp(img,ink,chest+Vector2i(-3,4),["00111","0151511","011110"])
	var head = chest+Vector2i(8,-5)
	if pose==ALERT: head += Vector2i(-1,-1)
	if pose==LEFT or pose==RIGHT: head.x += 1
	if low or flying:
		head += Vector2i(2,3)
		if pose==DIP: head += Vector2i(2,3)
		if down: head += Vector2i(1,6)
	if pose==TURN or pose==PREEN:
		head += Vector2i(4,2 if pose==PREEN else 0)
	_head(img,ink,head,area,pose)
	if flying:
		_wing(img,ink,chest+Vector2i(0,1),pose,area)

func _head(img,ink,head,area,pose):
	var back = pose==TURN or pose==PREEN
	var face = -1 if back else 1
	if pose==PECK or pose==DIP:
		# Tip the crown forward and close the gap between nape and back.
		_stamp(img,ink,head+Vector2i(-2,-1),["2FFF","27FF7","77887","78887","78887"])
		_stamp(img,ink,head+Vector2i(7,-1),HEADS[area],1,1,true)
		_stamp(img,ink,head+Vector2i(2,6),["0C0","0E0",".0"])
		return
	_stamp(img,ink,head,HEADS[area],face)
	if pose==BLINK or pose==PREEN:
		_stamp(img,ink,head+Vector2i(4*face,3),[LIDS[area],"000"],face)
	if pose==PREEN:
		_stamp(img,ink,head+Vector2i(5*face,6),["0C0",".E0","..0"],face)
	elif pose==LEAN:
		_stamp(img,ink,head+Vector2i(8,5),["00","0C0",".0E0","...0"])
	elif area==RAVEN or area==GULL:
		_stamp(img,ink,head+Vector2i(8*face,3),["0000","0CCC0","011110"],face)
	else:
		_stamp(img,ink,head+Vector2i(8*face,3),["00","0CC0","00"],face)

func _wing(img,ink,shoulder,pose,area):
	var feathers = BENT
	if pose==HIGH or pose==LOW: feathers = POINTED if area in [GULL,SWALLOW] else FAN
	if pose==DRIVE: feathers = SWEEP
	if pose==LEVEL: feathers = EDGE
	if pose==OPEN: feathers = FOLDED
	var flip = -1 if pose==LOW or pose==RECOVER else 1
	var root = shoulder+Vector2i(10,4)
	var corner = root-Vector2i(12,(feathers.size()-1)*flip)
	_stamp(img,ink,corner,feathers,1,flip)
