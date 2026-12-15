extends RefCounted

# Healing, regeneration, ward, haste, power.
# Half widths of the blown glass from shoulder to base, one per scanline.
const PROFILES = [
	[5,7,9,10,10,11,11,11,11,11,11,11,10,10,9,8,7,5],
	[3,4,5,6,7,7,8,9,9,10,10,10,10,9,9,8,7,5],
	[6,10,11,11,11,11,11,11,11,10,10,9,8,7,6,4,3,1],
	[3,3,4,4,5,6,6,7,7,8,9,9,10,10,11,11,11,10],
	[4,5,7,8,9,10,11,12,12,11,10,9,8,7,6,5,4,3],
]
const LIQUID = [
	["440e2b","800d32","b80b36","eb123b","ff3442","ff705a","ffaf89","ffe2bf"],
	["073138","005045","008455","0bb55b","35e561","9bff66","ccff92","ecffca"],
	["141b56","14297a","1045be","1562f1","279afa","57deff","97f6ff","dbfffd"],
	["662027","9a381b","c96208","e89008","ffb408","ffda34","ffed79","fff9b8"],
	["2e1153","45128a","7014c2","922def","b551ff","dd77ff","ffb2ff","ffe1ff"],
]
# Stencils use letters for metal and glass, digits for the liquid ramp.
const MATERIALS = {
	"b":Color("43281d"), "r":Color("75472c"), "o":Color("ac763b"), "g":Color("d4a04a"),
	"y":Color("ffd278"), "Y":Color("fff1ac"), "*":Color("fffff1"),
	"n":Color("172333"), "s":Color("44556b"), "t":Color("84a6bd"), "w":Color("d8eff6"),
}
const STOPPER = [
	"gyggogo",
	"oyogoorrr",
	"rgorrorbb",
	"brroorrbb",
	"oyYYygggoorgo",
	"gy*ygY64groyr",
	"roggr312rorob",
	"brororbrr",
	"twstnsw",
]
const SEALS = [
	["...***...", "...***...", "...**7...", "********7", "*******77", "777**7777", "...**7...", "...**7...", "...777..."],
	["......***", "...7****7", "..****.*7", ".7***.**7", ".7**.**7.", ".7*.**7..", "..**77...", ".7.......", "7........"],
	["....*....", "7*******7", "**77.7777", "**7...777", "**77.7777", ".**77777.", "..**777..", "...*77...", "....7...."],
	["....****.", "...****..", "..****...", ".****....", "7*******7", "....***7.", "...***7..", "..**7....", ".77......"],
	["....*....", "....*....", "...7*7...", "..7***7..", "7*******7", "..7***7..", "...7*7...", "....7....", "....7...."],
]

static func build() -> Array:
	var textures = []
	for i in PROFILES.size():
		var image = Image.create(29,29,false,Image.FORMAT_RGBA8)
		var palette = MATERIALS.duplicate()
		for j in LIQUID[i].size():
			palette[str(j)] = Color(LIQUID[i][j])
		_stamp(image,palette,STOPPER,1)
		var level = [13,14,13,14,12][i]
		_bowl(image,palette,PROFILES[i],level)
		_stamp(image,palette,SEALS[i],level+3)
		_trim(image,palette,i)
		image = _outline(image)
		textures.append(ImageTexture.create_from_image(image))
	return textures

static func _stamp(image,palette,rows,top):
	for y in rows.size():
		var row = rows[y]
		for x in row.length():
			if row[x]!=".":
				image.set_pixel(14+x-floori(row.length()*.5),top+y,palette[row[x]])

static func _bowl(image,palette,profile,level):
	for j in profile.size():
		var y = 10+j
		var r = profile[j]
		for x in range(-r,r+1):
			var a = absi(x)
			var inset = r-a
			var rim = inset==0 or j==profile.size()-1 or (j>0 and a>profile[j-1]) or a>profile[j+1]
			var depth = y-level
			var ink
			if rim:
				ink = "t" if depth<3 or (x>=0 and y>21) else "s"
				if x<0 and depth<1: ink = "w"
				if x>0 and y in [level-1,22,23]: ink = "w"
			elif depth<0:
				ink = "s" if inset<=1 or x in [-2,-1,2] else "n"
				if x<0 and inset==1: ink = "t"
				if depth==-1 and inset>2: ink = "2"
			elif depth==0:
				ink = "4" if inset>3 else "6"
			elif depth==1:
				ink = "6" if inset>3 else "3"
			else:
				# The curved base focuses the light opposite the white reflection.
				var glow = 5.-Vector2(x-3,y-24).length()*.32
				ink = str(clampi(roundi(glow)-maxi(0,3-inset),0,5))
				if inset==1 or y==26: ink = "1"
				if inset==2 and x<=0 and y>=22: ink = "3"
				if inset==3 and x>0 and depth<5: ink = "3"
				if inset==2 and x>=0 and y>=21: ink = "6"
				if x<0 and inset==1 and depth<6: ink = "4"
			if x<0 and inset==2 and depth in [-1,0,1,3]:
				ink = "*"
			if x<0 and inset==3 and depth in [0,1]:
				ink = "7"
			if x==r-3 and depth==3: ink = "6"
			if x==2-r and depth==5: ink = "6"
			image.set_pixel(14+x,y,palette[ink])

static func _trim(image,palette,i):
	match i:
		0:
			_stamp(image,palette,[".o.......o.", "..g.....g..", "...ygoyg...", ".....b....."],8)
		1:
			_stamp(image,palette,["..og...........", ".Yg5...........", "g76r...........", "g5r............","or............."],8)
		2:
			_stamp(image,palette,["ygorog.........ogorgy","ob.................ro","r...................b"],11)
		3:
			_stamp(image,palette,["y.....................y","gYg.................gyg","roggyoggoYYYygggoooggrb"],25)
		4:
			_stamp(image,palette,[".y...................y.","yo...................oy","g.....................g"],16)
			_stamp(image,palette,["g.......g",".oy...og.", "..gyYgo..","...brb..."],24)

static func _outline(image):
	var out = Image.create(29,29,false,Image.FORMAT_RGBA8)
	var edge = out.duplicate()
	edge.fill(Color("0e1119"))
	for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		out.blit_rect_mask(edge,image,Rect2i(0,0,29,29),d)
	out.blend_rect(image,Rect2i(0,0,29,29),Vector2i.ZERO)
	return out
