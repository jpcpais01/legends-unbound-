extends RefCounted

const World = preload("res://exploration.gd")
# Foraging spots in plan coordinates. The last two numbers are the
# offsets to cover, in either direction, along a clear patch of ground.
const RUNS = {
	World.RILL:[Vector4(534,464,84,60),Vector4(374,1420,70,83),Vector4(1240,1084,90,63),
		Vector4(1339,503,96,-50),Vector4(2446,1220,70,83),Vector4(2250,1772,70,83)],
	0:[Vector4(354,257,103,34),Vector4(653,1012,96,-50),
		Vector4(702,1407,70,83),Vector4(2330,1800,51,95)],
	World.PROLOGUE:[Vector4(327,339,52,36),Vector4(237,1510,52,36),Vector4(3072,1630,52,36)],
	World.MEADOW:[Vector4(565,421,89,61),Vector4(1350,640,89,61),
		Vector4(1702,1333,89,61),Vector4(2842,923,51,95),Vector4(355,1198,70,83)]
}
enum { EMERGE, FEED, LISTEN, BOLT, HIDE }
var rng = RandomNumberGenerator.new()
var animal = {}
var rest = 0.
var sheet

func reset():
	animal.clear()
	rest = 0.

func _visit(a):
	var nearest = 410.
	var site
	for run in RUNS[a.area]:
		var d = a.hero.distance_to(World.PLANE*Vector2(run.x,run.y))
		if d>105. and d<nearest:
			nearest = d
			site = run
	if site==null: return
	var p = World.PLANE*Vector2(site.x,site.y)
	var lane = World.PLANE.basis_xform(Vector2(site.z,site.w))
	# Approach from the bank or grass farthest from the knight.
	var side = 1 if (a.hero-p).dot(lane)>0. else -1
	animal = {"k":-10,"p":p-lane*side,"home":p,"lane":lane,"side":side,
		"time":0.,"life":rng.randf_range(6.,11.),"state":EMERGE,"u":-1.,"lift":0.,"alpha":0.}

func _danger(a):
	for enemy in a.mobs:
		if enemy.awake and enemy.p.distance_squared_to(a.hero)<330.*330.: return true
	return false

func advance(a,dt):
	if not a.exploring or a.gear.reduced_motion or not RUNS.has(a.area):
		if animal: reset()
		return
	if animal.is_empty():
		rest -= dt
		if rest>0.: return
		rest = .4
		if _danger(a): return
		_visit(a)
		if animal.is_empty(): return
	var m = animal
	m.time += dt
	var offset = a.hero-m.p
	var d = offset.length()
	if m.state<HIDE and (d>630. or _danger(a)):
		m.state = HIDE
	if m.state<HIDE: m.alpha = smoothstep(0.,.25,m.time)
	if m.state<BOLT:
		if d<102.+minf(43.,a.velocity.length()*.22) or (a.swing>0. and d<226.) or m.time>m.life:
			m.state = BOLT
			# Keep the same position and hop height even if a sprint
			# interrupts the approach halfway through a bound.
			var side = -1 if offset.dot(m.lane)>0. else 1
			if side!=m.side: m.u = -m.u
			m.side = side
		elif m.state!=EMERGE and d<178.:
			m.state = LISTEN
			if absf(offset.x)>12.: m.side = signf(offset.x)
		elif m.state!=EMERGE and d>196.:
			m.state = FEED
	if m.state==EMERGE or m.state==BOLT:
		var crab = a.area==World.PROLOGUE
		var leaps = 3 if a.area==World.MEADOW else 4
		if m.state==EMERGE:
			m.u = minf(0.,m.u+dt/.95)
			if m.u==0.: m.state = FEED
		else:
			m.u = minf(1.,m.u+dt/(.59 if crab else .72))
		var arc = sin(PI*fposmod(m.u*leaps,1.))
		m.lift = 0. if crab else arc*(11. if a.area==World.MEADOW else 6.)
		m.p = m.home+m.lane*(m.u*m.side)
		if m.u>=1.: m.state = HIDE
	if m.state==HIDE:
		m.alpha -= dt*4.
		if m.alpha<=0.:
			animal.clear()
			rest = rng.randf_range(11.,23.)

func gather(a,actors,view):
	if animal.is_empty() or a.gear.reduced_motion or not view.grow(50.).has_point(animal.p): return
	if sheet==null: sheet = _atlas()
	var m = animal
	var frame = 0
	if m.state==LISTEN: frame = 0 if fposmod(m.time,1.75)>1.56 else 2
	elif m.state==EMERGE or m.state==BOLT:
		var steps = 14 if a.area==World.PROLOGUE else (6 if a.area==World.MEADOW else 8)
		frame = 3+floori(fposmod(m.u*steps,2.))
	elif fposmod(m.time,3.8)>.3 and fposmod(m.time,3.8)<.66: frame = 2
	elif sin(m.time*6.7)>.12: frame = 1
	var row = 0 if a.area==World.MEADOW else (2 if a.area==World.PROLOGUE else 1)
	m.region = Rect2(frame*32,row*28,32,28)
	a.shadow(m.p,(13.-m.lift*.32)*m.alpha)
	_draw(a,m,true)
	actors.append(m)

func paint(a,m):
	_draw(a,m,false)

func _draw(a,m,shadow):
	var anchor = a.shadow_plane(m.p) if shadow else Transform2D(0.,m.p)
	var color = Color(0,0,0,.33*m.alpha) if shadow else Color(1,1,1,m.alpha)
	var scale = Vector2(m.side,1.)*1.65
	a.draw_set_transform_matrix(anchor*Transform2D(0.,scale,0.,Vector2.UP*m.lift))
	var region = m.region
	# On open sand a crab slips down into its burrow, claws last.
	if a.area==World.PROLOGUE:
		region.size.y -= roundf(13.*(1.-m.alpha))
	a.draw_texture_rect_region(sheet,Rect2(-16,-region.size.y,32,region.size.y),region,color)
	a.draw_set_transform(Vector2.ZERO)

# One tiny sheet shared by all visits. Stamp from back to front so ears,
# paws and claws can articulate without scaling or distorting the pixels.
const INK = Color("2c1b2b")
const CREAM = Color("fff5d8")
const FUR = [INK,Color("67434a"),Color("a97858"),Color("dca56d"),Color("ffdb9a"),CREAM,Color("df8278")]
const RUSSET = [INK,Color("64263a"),Color("a73e2c"),Color("e37433"),Color("ffbb57"),CREAM,Color("e48767")]
const SHELL = [INK,Color("7d2634"),Color("b93832"),Color("f7613c"),Color("ffa54c"),CREAM,Color("e89085")]

func _stamp(image,palette,at,lines,side=1):
	for y in lines.size():
		var line = lines[y]
		for x in line.length():
			var c = line.unicode_at(x)-48
			if c>=0: image.set_pixel(at.x+x*side,at.y+y,palette[c])

func _atlas():
	var image = Image.create(160,84,false,Image.FORMAT_RGBA8)
	for frame in 5:
		var foot = Vector2i(frame*32+16,27)
		_mammal(image,foot,frame,true)
		_mammal(image,foot+Vector2i(0,28),frame,false)
		_crab(image,foot+Vector2i(0,56),frame)
	return ImageTexture.create_from_image(image)

func _mammal(image,foot,frame,hare):
	var palette = FUR if hare else RUSSET
	var high = frame==2
	var stretch = frame==3
	var crouch = frame==1 or frame==4
	var hip = foot+Vector2i(-7,-10+int(crouch))
	if hare:
		_stamp(image,FUR,hip+Vector2i(-4,3-int(stretch)*2),[
			".111","15551","15541",".141"])
	else:
		var tail = hip+Vector2i(-7,-7-int(high))
		if stretch:
			_stamp(image,RUSSET,hip+Vector2i(-9,0),[
				"....111111","..114433321",".14433222221","143322111121","132211...121","1111......11"])
		else:
			tail.x += int(crouch)
			_stamp(image,RUSSET,tail,[
				"...11111","..1444431",".145433321","14433222321","14332211221",
				"143221.121","13321...1","13321","132221",".13221",".132321",
				"..132321","..12332211","...12233221","....1122221","......1111"])
	if stretch:
		_stamp(image,palette,foot+Vector2i(-14,-4),["....111111","..11332221","144321111",".1111"])
		_stamp(image,palette,foot+Vector2i(2,-4),["11111",".13331111","..13444441","...111111"])
	else:
		_stamp(image,palette,foot+Vector2i(-6,-2),["1344441.13441","0111110.01110"])
	_stamp(image,palette,hip,[
		"...111111","..1444444111",".144333333331","14333332234441",
		"14333222345541","13333221245541","1233222124551",".12222214551","..111111111"])
	var head = foot+Vector2i(1+int(stretch)*2,-13-3*int(high)+int(crouch)*3)
	if high:
		_stamp(image,palette,head+Vector2i(-3,4),[
			".1333331","133334541","133344541","133245541","13224551","1223441",".11111"])
	if hare and (high or frame==0):
		_stamp(image,palette,head+Vector2i(-3,-8),[
			"00....00","041..141","1461.161","1461.161",".1461161",".1461161","..13331","..13331","...131"])
	elif hare:
		_stamp(image,palette,head+Vector2i(-8,-4),[
			"..0011","....14311","0011.146311","14331114631",".1466633331","..11122331"])
	else:
		_stamp(image,palette,head+Vector2i(0,-3),["0...0","131.131","1431131","1433321","1233321"])
	_stamp(image,palette,head,[
		"..11111",".1444431","143333341","133335031","1233300340",".123345561","..1245541","...11111"])

func _crab(image,foot,frame):
	for side in [-1,1]:
		var step = int(frame==4 if side==1 else frame==3)
		_stamp(image,SHELL,foot+Vector2i(side*3,-4+step),[
			".111111","22343331","33111211","21...11"],side)
		var claw = foot+Vector2i(side*5,-10-int(frame==2)*3-int(frame==1 and side==1)*2)
		_stamp(image,SHELL,claw,[
			"....11",".11.141","141.1431","13414331","12333321",".122221",".12111","121"],side)
	_stamp(image,SHELL,foot+Vector2i(-6,-10),[
		"..11.....11","..051...150","..001111100",".14445444441",
		"1433433343331","1333333333321","1233322233221",".12244444221","..111111111"])
