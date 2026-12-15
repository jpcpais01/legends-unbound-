extends RefCounted

# Traces of local trades and pilgrim offerings, drawn once on entering a
# region. The 2048-wide civic format receives the same light as the stone.
const CELL = Vector2i(128,96)
const FOOT = Vector2i(64,58)
const ROSE = [Color("761d41"),Color("db354a"),Color("ff8564")]
const LILY = [Color("775578"),Color("e3b2b4"),Color("fff4d7")]
const SUN = [Color("aa3a22"),Color("ff9324"),Color("ffdf76")]
const LEAF = [Color("182331"),Color("1e4541"),Color("377050"),Color("79933d"),Color("cad66f")]
const INK = Color("24182a")
const IVORY = Color("fff3bc")
var region = -1
var sheet: ImageTexture
var pieces = []
var wicks = {}
var canvas: Image
var pivot: Vector2i
var rng = RandomNumberGenerator.new()

func gather(a,actors,view):
	if a.area!=a.world.area or (not a.gear.detail and a.area!=a.world.CITY): return
	if region!=a.area: prepare(a.world)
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
	region = world.area
	pieces.clear()
	wicks.clear()
	canvas = Image.create(2048,CELL.y,false,Image.FORMAT_RGBA8)
	rng.seed = 711
	pivot = FOOT
	match region:
		world.CITY:
			offerings(world)
			pivot = FOOT+Vector2i(11*CELL.x,0)
			florist()
			place(world.PLANE*Vector2(718,827),11,.91)
			place(world.PLANE*Vector2(665,835),1,.73)
			pivot.x += CELL.x
			manuscript()
			place(world.PLANE*Vector2(322,1753),12,.7)
		world.RILL:
			# From the vats at Cider Green down to the stalls on Reed
			# Market. The last delivery waits on the abbey steps.
			apples()
			for p in [Vector2(314,207),Vector2(599,204),Vector2(494,1000),Vector2(2190,1467)]:
				place(world.PLANE*p,0,.92)
			pivot.x += CELL.x
			cider()
			for p in [Vector2(369,225),Vector2(1199,1568),Vector2(2132,1455),Vector2(3036,1217)]:
				place(world.PLANE*p,1)
			pivot.x += CELL.x
			sheaves()
			place(world.PLANE*Vector2(1137,1549),2,.83)
			pivot.x += CELL.x
			manuscript()
			place(world.PLANE*Vector2(3320,899),3,.86)
			pivot.x += CELL.x
			catch_basket()
			place(world.PLANE*Vector2(2276,1493),4,.87)
		world.PROLOGUE:
			# Catch brought to the priory and nets drying by the boats.
			catch_basket()
			place(world.PLANE*Vector2(605,831),0,.8)
			place(world.PLANE*Vector2(366,208),0,.79)
			pivot.x += CELL.x
			fishing_net()
			place(world.PLANE*Vector2(327,229),1)
			place(world.PLANE*Vector2(2963,1604),1,.86)
		world.MEADOW:
			sheaves()
			for prop in world.data.props:
				if prop[0]=="mill":
					var corner = Vector2(prop[1]-38.*prop[3],prop[2]+119.*prop[3])
					place(world.PLANE*corner,0,prop[3])
		1:
			# At Iron Steps someone was still writing. At Vigil the
			# ink has spilled over the last page.
			manuscript()
			place(world.PLANE*Vector2(249,725),0,.64)
			pivot.x += CELL.x
			wax()
			place(world.PLANE*Vector2(1284,1235),1,.72)
			pivot.x += CELL.x
			manuscript(true)
			place(world.PLANE*Vector2(2837,955),2,.6)
		0:
			forage()
			place(world.PLANE*Vector2(2075,399),0,.76)
			place(world.PLANE*Vector2(1520,290),0,.69)
	sheet = ImageTexture.create_from_image(canvas)
	canvas = null

func offerings(world):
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

# Shared wickerwork. Alternate the raised reeds on consecutive courses,
# bending the front of each course to follow the ellipse of the rim.
const REED = [Color("301f2a"),Color("593636"),Color("885135"),Color("b07649"),Color("d59e60")]
const CONTACT = Color("190f2488")
const PENUMBRA = Color("27192f44")

func stroke(a,b,color,width=1):
	var delta = b-a
	var n = maxi(absi(delta.x),absi(delta.y))
	for i in n+1:
		stamp(a+Vector2i((Vector2(delta)*i/maxi(n,1)).round()),width,width,color)

func basket(at):
	oval(at+Vector2i(8,3),28,10,PENUMBRA)
	oval(at+Vector2i(4,1),24,8,CONTACT)
	oval(at+Vector2i.UP*2,20,7,Color("160e22ba"))
	for y in 23:
		var r = 17+y/4
		for x in range(-r,r+1):
			var bend = roundi(6.*pow(float(x)/r,2.))
			var p = at+Vector2i(x,-y-bend)
			var tone = roundi(2.4-x*.056)
			if y%4==0: tone -= 1
			elif (x+24+3*(y/4))%6<2: tone += 1
			stamp(p,1,1,INK if abs(x)==r or y==0 else REED[clampi(tone,0,4)])
	var rim = at+Vector2i(0,-27)
	oval(rim,24,9,INK)
	oval(rim,23,8,REED[2])
	oval(rim+Vector2i.LEFT,22,8,REED[4])
	oval(rim,20,6,REED[1])
	oval(rim+Vector2i.DOWN,19,5,INK)
	for x in range(-20,21,4):
		var p = rim+Vector2i(x,roundi(6.6*sqrt(1.-pow(x/22.,2.))))
		stroke(p,p+Vector2i(2,2),REED[1])
		stamp(p+Vector2i.RIGHT,2,1,IVORY)
	return rim

func florist():
	petals(Vector2i(-5,2),ROSE)
	# A second bundle, already tied for the mirror.
	for j in 9:
		var tip = Vector2i(rng.randi_range(27,44),rng.randi_range(-9,6))
		stem(Vector2i(rng.randi_range(-5,4),16),tip)
		foliage(tip)
		floret(tip,LILY if j%3 else ROSE)
	stroke(Vector2i(13,5),Vector2i(17,12),ROSE[0],4)
	stroke(Vector2i(14,6),Vector2i(17,11),SUN[1],2)
	var rim = basket(Vector2i(-8,-2))
	for j in 19:
		var p = rim+Vector2i(rng.randi_range(-19,19),rng.randi_range(-18,1))
		stem(rim,p)
		foliage(p)
	for j in 16:
		var p = rim+Vector2i(rng.randi_range(-18,18),rng.randi_range(-17,2))
		floret(p,ROSE if j%4 else LILY)
	# Crimson ribbons trail over the lip and curl along the paving.
	for i in 41:
		var p = rim+Vector2i(10+roundi(2.*sin(i*.28)+maxi(0,i-24)),mini(i,24)+mini(i/4,7))
		stamp(p,7,2,ROSE[0])
		stamp(p+Vector2i.RIGHT,4,1,ROSE[1])
		stamp(p+Vector2i.RIGHT,1,1,ROSE[2])

func apple(p,gold):
	var fruit = SUN if gold else ROSE
	oval(p,6,6,INK)
	oval(p,5,5,fruit[0])
	oval(p-Vector2i.ONE,4,4,fruit[1])
	oval(p-Vector2i(2,2),2,2,fruit[2])
	stamp(p-Vector2i(3,3),2,1,IVORY)
	stroke(p+Vector2i(0,-3),p+Vector2i(2,-8),INK)
	if rng.randi_range(0,1):
		oval(p+Vector2i(4,-7),3,2,LEAF[1])
		stamp(p+Vector2i(4,-8),4,1,LEAF[4])

func apples():
	petals(Vector2i.ZERO,LILY)
	var rim = basket(Vector2i(-5,0))
	for row in 3:
		for i in row+2:
			var p = rim+Vector2i((2*i-row-1)*5,-13+row*7+rng.randi_range(-1,1))
			apple(p,i==row)
	for p in [Vector2i(23,4),Vector2i(37,9),Vector2i(-27,13)]:
		oval(p,8,4,CONTACT)
		apple(p+Vector2i.UP*5,p.x==37)

func cider():
	# Dark glazed bottles in a split ash crate with brass nail heads.
	# Lay in the back wall before the glass so only the necks protrude.
	oval(Vector2i(4,1),38,11,PENUMBRA)
	oval(Vector2i(0,0),31,8,CONTACT)
	stamp(Vector2i(-29,-31),59,24,INK)
	stamp(Vector2i(-27,-29),55,21,REED[1])
	for i in 4:
		var p = Vector2i(i*13-20,-24)
		var glass = LEAF if i%2 else REED
		oval(p,7,10,INK)
		oval(p,6,9,glass[2])
		stamp(p+Vector2i(-4,-21),8,15,INK)
		stamp(p+Vector2i(-3,-20),5,16,glass[2])
		stamp(p+Vector2i(-3,-23),6,4,REED[3])
		stamp(p+Vector2i(-5,-19),10,3,glass[1])
		stamp(p+Vector2i(-4,-19),6,1,IVORY)
		stamp(p+Vector2i(-2,-15),1,7,glass[4])
		stamp(p+Vector2i(-4,-5),2,4,IVORY)
		stamp(p+Vector2i(-5,0),10,6,Color("d8bb7e"))
		stamp(p+Vector2i(-3,1),4,3,ROSE[0])
	for i in 3:
		var p = Vector2i(-30,-18+i*7)
		stamp(p,61,7,INK)
		stamp(p+Vector2i.ONE,59,5,REED[2])
		stamp(p+Vector2i.ONE,59,1,REED[4])
		for j in 5: stamp(p+Vector2i(rng.randi_range(4,42),rng.randi_range(2,5)),9,1,REED[1])
	for x in [-28,22]:
		stamp(Vector2i(x,-19),7,23,INK)
		stamp(Vector2i(x+1,-18),5,21,REED[3])
		for y in [-16,-1]:
			stamp(Vector2i(x+2,y),3,3,INK)
			stamp(Vector2i(x+2,y),2,1,IVORY)
	apple(Vector2i(0,-7),false)

func forage():
	var rim = basket(Vector2i(-7,1))
	for j in 10: foliage(rim+Vector2i(rng.randi_range(-15,13),rng.randi_range(-7,0)))
	for j in 13:
		var p = rim+Vector2i(rng.randi_range(-14,14),rng.randi_range(-13,-3))
		if j==12:
			p = Vector2i(23,9)
			oval(p,7,3,CONTACT)
		stamp(p-Vector2i(2,8),5,8,REED[2])
		stamp(p-Vector2i(2,8),3,7,IVORY)
		p.y -= 9
		oval(p,8,5,INK)
		oval(p,7,4,ROSE[0])
		oval(p-Vector2i.ONE,6,4,REED[2] if j%3 else REED[3])
		stamp(p-Vector2i(4,3),3,2,IVORY)
		stamp(p+Vector2i(1,-2),2,1,REED[4])

func catch_basket():
	var rim = basket(Vector2i(4,0))
	for j in 5:
		var p = rim+Vector2i(16-j*7,-j*2)
		var d = Vector2i(-1,0) if j%2 else Vector2i(1,0)
		var tip = p+d*13+Vector2i.UP*9
		for end in [tip+Vector2i(1,-5),tip+d*6]:
			stroke(p,end,INK,4)
			stroke(p,end,Color("587985"),2)
		p -= d*4
		oval(p,11,5,INK)
		oval(p,10,4,Color("497684"))
		oval(p+Vector2i.UP,9,3,Color("8ab6bc"))
		stamp(p+Vector2i(-7,-3),13,2,Color("d8edda"))
		stamp(p+d*(-6)-Vector2i.ONE,3,3,INK)
		stamp(p+d*(-6)-Vector2i.ONE,1,1,IVORY)
	# A coil of mooring line. Leave daylight through the eye.
	oval(Vector2i(-23,6),17,7,CONTACT)
	for i in 3:
		var p = Vector2i(-23-i,5-i*3)
		oval(p,15,6,INK)
		oval(p,14,5,Color("487677"))
		oval(p,10,3,Color("273644"))
		for j in 35:
			var q = p+Vector2i(Vector2.from_angle(j*TAU/35.)*Vector2(12,4))
			stamp(q,2,1,Color("9fb3a1"))
	oval(Vector2i(-25,-1),8,2,PENUMBRA)

func fishing_net():
	# Sag the belly of the net and bunch the far edge. The lead line
	# trails off into a loop beside the catch.
	var knots = []
	for row in 9:
		var course = []
		for i in 10:
			var t = float(i)/9.
			var x = -46+55*t+row*(4.+.9*sin(6.*t))
			var y = -29*t+row*(2.9+.65*cos(4.*t))+6.*sin(t*PI)
			course.append(Vector2i(roundi(x),roundi(y)+rng.randi_range(-1,1)))
		knots.append(course)
	for layer in 2:
		for j in knots.size():
			for i in knots[j].size():
				var p = knots[j][i]
				var col = Color("849888") if (i+j)%3 else Color("567975")
				var neighbors = []
				if i>0: neighbors.append(knots[j][i-1])
				if j>0: neighbors.append(knots[j-1][i])
				for next in neighbors:
					if layer==0:
						stroke(p,next,Color("231b2b70"),2)
					else:
						stroke(p,next,col)
	for i in 5:
		var p = knots[i*2][0]
		oval(p+Vector2i(1,2),6,4,CONTACT)
		oval(p,4,3,INK)
		oval(p,3,2,REED[2])
		stamp(p-Vector2i(2,2),3,2,REED[4])
	var end = knots[0][-1]
	for j in 60:
		var a = j*.12
		var q = end+Vector2i(15.-15.*cos(a),7.*sin(a)+a*.6)
		stamp(q,3,3,CONTACT)
		stamp(q,2,1,REED[3])

func sheaves():
	for dx in [-17,16]:
		var root = Vector2i(dx,0 if dx<0 else 9)
		oval(root,25,9,CONTACT)
		for j in 35:
			var start = root+Vector2i(rng.randi_range(-16,16),rng.randi_range(-4,3))
			var tip = root+Vector2i(rng.randi_range(-15,15),rng.randi_range(-49,-39))
			var knot = root+Vector2i(rng.randi_range(-7,7),-23)
			var tone = rng.randi_range(1,3)
			stroke(start,knot,REED[tone-1],2)
			stroke(start,knot,REED[tone])
			stroke(knot,tip,REED[tone],2)
			for k in 5:
				var p = tip+Vector2i((k%2)*2,k*2)
				stamp(p,3,3,REED[tone])
				stamp(p,2,2,REED[tone+1])
		for y in 7:
			stamp(root+Vector2i(-10,y-26),21,1,REED[1 if y%3 else 3])

func manuscript(spilled=false):
	# Bow the leaves toward the spine and foreshorten them onto
	# the stone. The red book tape continues past the binding.
	oval(Vector2i(-4,3),34,11,PENUMBRA)
	for j in range(-11,12):
		for x in range(-27,28):
			var fold = absi(x)
			var y = roundi(1.7*cos(fold*.20)-x*.48)
			var p = Vector2i(x-6+roundi(j*.74),y+j)
			var tone = Color("63414a") if j>7 else Color("913f3c")
			var page = Color("b5956f").darkened(.035*maxi(0,7-fold))
			if j==8: page = Color("60403d")
			elif j==7 or j==-9: page = Color("e4c185")
			elif fold>5 and fold<21 and (j+6)%3==0:
				if rng.randf()>.22: page = Color("663f45") if j==-6 else Color("745146")
			if fold<25 and j>=-9 and j<=8: tone = page
			if fold>=26 or absi(j)==11: tone = INK
			stamp(p+Vector2i(3,5),2,3,CONTACT)
			stamp(p+Vector2i(0,3),1,2,INK)
			stamp(p+Vector2i.DOWN,1,3,ROSE[0])
			stamp(p,1,2,tone)
	stroke(Vector2i(-6,2),Vector2i(6,18),ROSE[0],3)
	stroke(Vector2i(-6,2),Vector2i(6,18),ROSE[1])
	if spilled:
		var blot = Color("221e39")
		oval(Vector2i(11,-7),8,5,blot)
		for j in 17:
			var p = Vector2i(rng.randi_range(10,27),rng.randi_range(-12,-1))
			oval(p,rng.randi_range(1,4),2,blot)
		stroke(Vector2i(13,-9),Vector2i(16,0),blot,2)
		stroke(Vector2i(17,-4),Vector2i(24,7),blot)
	# A raven quill, either in the inkpot or lying beside it.
	var neck = Vector2i(26,-15) if not spilled else Vector2i(29,-9)
	oval(neck+Vector2i(3,14),12,5,CONTACT)
	oval(neck+Vector2i.DOWN*9,8,7,INK)
	oval(neck+Vector2i(-1,8),6,5,Color("384976"))
	stamp(neck+Vector2i(-4,5),2,3,Color("a1bcce"))
	stamp(neck+Vector2i(-5,0),11,4,REED[2])
	for j in 28:
		var p = neck+Vector2i(j*2/3,-j)
		if spilled: p = neck+Vector2i(21-j,6+j/2)
		var w = roundi(5*sin(j*PI/28.))
		if j%8:
			if spilled: stamp(p-Vector2i.DOWN*w,2,2*w+1,Color("384463"))
			else: stamp(p-Vector2i.RIGHT*w,2*w+1,2,Color("384463"))
		stamp(p,1,2,Color("97a9ac"))

func wax():
	oval(Vector2i.ZERO,24,7,CONTACT)
	for j in 14:
		var p = Vector2i(rng.randi_range(-23,17),rng.randi_range(-8,8))
		oval(p,6,3,Color("65434b"))
		oval(p,5,2,Color("94625c"))
	for foot in [Vector2i(-12,-4),Vector2i(0,-6),Vector2i(11,3)]:
		votive(foot,rng.randi_range(7,22))
	for i in 19:
		var p = Vector2i(rng.randi_range(-27,31),rng.randi_range(4,16))
		stamp(p,4,2,CONTACT)
		stamp(p+Vector2i.UP,3,2,ROSE[0])
		stamp(p+Vector2i.UP,2,1,REED[2])
