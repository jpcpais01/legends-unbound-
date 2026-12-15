extends RefCounted

# Small things left by the pilgrims of Aurelis. Use a single row of the
# 2048-wide civic atlas format for the same lighting as the mirror stone.
const CELL = Vector2i(128,96)
const FOOT = Vector2i(64,63)
const ROSE = [Color("761d41"),Color("db354a"),Color("ff8564")]
const LILY = [Color("775578"),Color("e3b2b4"),Color("fff4d7")]
const SUN = [Color("aa3a22"),Color("ff9324"),Color("ffdf76")]
const LEAF = [Color("182331"),Color("1e4541"),Color("377050"),Color("79933d"),Color("cad66f")]
const INK = Color("24182a")
const IVORY = Color("fff3bc")
var sheet: ImageTexture
var pieces = []
var wicks = {}
var canvas: Image
var pivot: Vector2i
var rng = RandomNumberGenerator.new()

func gather(a,actors,view):
	if a.area!=a.world.CITY: return
	if not sheet: prepare(a.world)
	var visible = view.grow(65.)
	for m in pieces:
		if visible.has_point(m.p) and (a.gear.detail or m.has("mirror")):
			actors.append(m)

func place(p,index,scale=1.):
	var origin = Vector2i(CELL.x*index,0)
	var m = {"k":-13,"p":p,"tile":index,"source":Rect2(origin,CELL),
		"rect":Rect2(-Vector2(FOOT)*scale,Vector2(CELL)*scale)}
	pieces.append(m)
	return m

func prepare(world):
	canvas = Image.create(2048,CELL.y,false,Image.FORMAT_RGBA8)
	rng.seed = 711
	# Each square has its own flowers. A visitor has already lit one
	# candle. The others take their light from the mirror when restored.
	for i in world.data.shrines.size():
		var shrine = world.data.shrines[i]
		var bloom = [ROSE,LILY,SUN][i]
		var side = -1 if i==1 else 1
		pivot = FOOT+Vector2i(i*2*CELL.x,0)
		wicks[i*2] = []
		spray(Vector2i(-10*side,6),-side,bloom,6)
		for candle in [[-4,-6,20],[6,-4,12],[-11,1,13],[0,3,8],[10,4,6]].slice(0,5-i):
			var foot = Vector2i(candle[0]*side,candle[1])
			wicks[i*2].append(votive(foot,candle[2]))
		var lights = place(shrine+Vector2(49*side,30),i*2)
		lights.mirror = shrine
		pivot.x += CELL.x
		spray(Vector2i(5*side,2),side,bloom,11)
		var posy = place(shrine+Vector2(-55*side,32),i*2+1)
		posy.mirror = shrine
	for j in 5:
		pivot = FOOT+Vector2i((6+j)*CELL.x,0)
		planter([ROSE,LILY,SUN,ROSE,LILY][j],j)
	# Lamp feet along the Portico and Glasswalk. Keep clear of the
	# bridge parapets and the avenue through each compass.
	for prop in world.data.props:
		var p = world.PLANE*Vector2(prop[1],prop[2])
		if prop[0]=="lamp" and prop[3]==.93:
			var side = -1 if prop[1] in [351,1589,2824] else 1
			var index = 6+rng.randi_range(0,4)
			place(p+Vector2(22*side,10),index)
		elif prop[0]=="watchman0":
			place(p+Vector2(-47,75),7,.87)
			place(p+Vector2(-22,81),9,.62)
		elif prop[0]=="chapel":
			place(p+world.EAST*98.*prop[3]+world.SOUTH*13.,6,.82)
	sheet = ImageTexture.create_from_image(canvas)
	canvas = null

func paint(a,m):
	a.shadow(m.p,17. if m.has("mirror") else m.rect.size.x*.105)
	var fade = smoothstep(13.,42.,m.p.distance_to(a.hero))
	a.draw_texture_rect_region(sheet,Rect2(m.p+m.rect.position,m.rect.size),m.source,Color(Color.WHITE,.28+.72*fade))
	if not wicks.has(m.tile): return
	var lit = m.mirror in a.world.lit
	var t = a.clock if a.gear.detail and not a.gear.reduced_motion else 0.
	for wick in wicks[m.tile]:
		var p = m.p+Vector2(wick)
		var flicker = sin(t*7.+p.x)+.42*sin(t*16.+p.y)
		var tip = p+Vector2(flicker*.95,-7.-flicker)
		a.halo(p,Color("ff771b"),15.+flicker,.30)
		a.draw_line(p,tip,Color("eb5414"),3.4)
		a.draw_line(p,tip.lerp(p,.2),IVORY,1.7)
		if not lit: break

# Stamp short runs into the sprite once, keeping the irregular edges
# and one-pixel rims of the surrounding masonry.
func stamp(at,w,h,color):
	canvas.fill_rect(Rect2i(pivot+at,Vector2i(w,h)),color)

func oval(at,rx,ry,c):
	for y in range(-ry,ry+1):
		var x = roundi(rx*sqrt(1.-pow(float(y)/(ry+.35),2.)))
		stamp(at+Vector2i(-x,y),x*2+1,1,c)

func stem(start,end):
	var steps = ceili(start.distance_to(end))
	for i in steps:
		var p = Vector2i(Vector2(start).lerp(end,float(i)/steps).round())
		stamp(p,2,2,LEAF[0])
		stamp(p,1,1,LEAF[3])

func floret(p,colors):
	oval(p,4,3,LEAF[0])
	oval(p,3,3,colors[0])
	stamp(p+Vector2i(-2,-3),4,5,colors[1])
	stamp(p+Vector2i(-3,-2),6,3,colors[1])
	stamp(p+Vector2i(-2,-3),2,2,colors[2])
	stamp(p+Vector2i(1,-2),2,1,colors[2])
	stamp(p,2,2,colors[0])
	stamp(p-Vector2i.ONE,2,1,IVORY)

func foliage(p):
	oval(p,4,3,LEAF[0])
	for j in 7:
		var q = p+Vector2i(rng.randi_range(-5,5),rng.randi_range(-4,3))
		var tone = rng.randi_range(1,3)
		stamp(q,3,3,LEAF[0])
		stamp(q+Vector2i(-1,0),3,2,LEAF[tone])
		stamp(q-Vector2i.ONE,2,1,LEAF[tone+1])

func petals(at,bloom):
	for j in 20:
		var offset = Vector2(rng.randf_range(-1.,1.),rng.randf_range(-.25,1.))
		var p = at+Vector2i(offset*Vector2(43,25)*rng.randf_range(.27,1.))
		stamp(p,4,2,Color("2a1c316a"))
		stamp(p,3,1,bloom[0])
		stamp(p+Vector2i.UP,2,2,bloom[1])
		stamp(p-Vector2i.ONE,2,1,bloom[2])

func spray(at,side,bloom,count):
	petals(at,bloom)
	oval(at+Vector2i(16*side,1),20,7,Color("1713298a"))
	for j in 6:
		var end = at+Vector2i(side*rng.randi_range(16,26),rng.randi_range(-14,7))
		stem(at+Vector2i(-side*10,5),end)
		foliage(end)
	for j in count:
		var p = at+Vector2i(side*rng.randi_range(11,26),rng.randi_range(-13,6))
		floret(p,LILY if j%4==0 else bloom)
	# The red and gold knot echoes the streamers on the mirror.
	stamp(at+Vector2i(-2,-2),5,7,ROSE[0])
	stamp(at+Vector2i(-2,-2),4,5,ROSE[1])
	stamp(at+Vector2i(-1,-2),1,5,IVORY)

func votive(at,h):
	oval(at,7,4,Color("21172b9a"))
	oval(at,6,3,Color("b5836f"))
	oval(at,5,2,Color("efd293"))
	var top = at-Vector2i(0,h)
	stamp(top+Vector2i(-4,0),9,h,INK)
	stamp(top+Vector2i(-3,0),7,h,Color("a05b3e"))
	stamp(top+Vector2i(-3,0),5,h,Color("eaaa65"))
	stamp(top+Vector2i(-2,0),1,h-1,IVORY)
	stamp(top+Vector2i(2,0),1,h/2,IVORY)
	oval(top,4,2,IVORY)
	stamp(top+Vector2i(0,-2),1,3,INK)
	return top+Vector2i(0,-2)

func planter(bloom,index):
	petals(Vector2i.ZERO,bloom)
	# Slipped earthenware with a raised gilt band and a flared lip.
	for y in 18:
		var r = 10+roundi(y*.24)
		var band = y in [2,3,12,16]
		for x in range(-r,r+1):
			var p = Vector2i(x,-y-roundi(5.*pow(float(x)/r,2.)))
			var tone = clampi(roundi(2.-x*.15),1,3)
			var color = [INK,Color("64273a"),Color("ac4932"),Color("e07d46")][tone]
			if band: color = [INK,Color("a05a2e"),Color("e39743"),IVORY][tone]
			stamp(p,1,1,INK if abs(x)==r or y==0 else color)
	var rim = Vector2i(0,-22)
	oval(rim,16,7,INK)
	oval(rim,15,6,Color("f9b062"))
	oval(rim,13,5,INK)
	for j in 21:
		var p = rim+Vector2i(rng.randi_range(-18,18),rng.randi_range(-16,3))
		stem(rim,p)
		foliage(p)
	for edge in [-1,1]:
		var root = rim+Vector2i(edge*15,-4)
		var tip = root+Vector2i(edge*5,10+index*2)
		stem(root,tip)
		for j in 4:
			var leaf = Vector2i(Vector2(root).lerp(tip,j*.32))
			leaf.x += 2 if j%2 else -2
			stamp(leaf,4,4,LEAF[0])
			stamp(leaf-Vector2i.ONE,4,3,LEAF[2])
			stamp(leaf-Vector2i.ONE,2,1,LEAF[4])
	for j in 11+index:
		var p = rim+Vector2i(rng.randi_range(-19,19),rng.randi_range(-23,2))
		stem(p+Vector2i.DOWN*6,p)
		floret(p,LILY if j%5==1 else bloom)
