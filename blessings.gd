extends RefCounted

# A stroke, a spell and a sidestep each keep their own gesture. No
# extra input is needed, and a missed attack cannot spend the reward.
const INK=preload("res://art/canticle.png")
const ROSE=preload("res://art/starstone.png")
const FIRE=Color("ff712e")
const MOON=Color("6bffe4")
const ORCHID=Color("ec87ff")
const NAMES=["Sunsteel","Moonwell","Comet Heart"]
const STEEL=32
const SAP=3
const MANA=4
const EMBER=288
const PLANE=Vector2(1.,.695)
const RAY=Vector2(1.,1./.695)
const WAVE_SPEED=767.
const RANGE=418.
const DESCENT=.349
const CRATER=117.
const HEAL=13
const CARVING=132
const METEOR=141
const CUES=["scorch","migrate","dew","infall","starstone"]
var a
var waves=[]
var birds=[]
var stones=[]
var swarm=0
var shorn=[]
var craters=[]
var last_dew=-1.

func _init(world):
	a=world

func clear():
	waves.clear()
	birds.clear()
	stones.clear()
	swarm=0
	last_dew=-1.
	step()

func finish():
	var rank=a.skills[0]
	if not rank:return
	# Register the arc in the plane of the flags. Its centre runs ahead
	# of the two tips by 61 units, projected again only at the very end.
	var axis=(a.face*RAY).normalized()
	var limit=a.prop_distance(a.hero,axis*PLANE,RANGE)
	if limit<12.:return
	waves.append({"t":-.033,"origin":a.hero,"p":a.hero,"reach":limit,"axis":axis,
		"side":Vector2(-axis.y,axis.x),"r":.0,"touched":[],"rank":rank,"spent":-.1})
	a.sound("scorch",-7.,1.02,a.hero)

func carve(w,dt:float):
	w.t+=dt
	if w.t<=.0:return
	if w.spent>=.0:
		w.spent+=dt
		return
	var before=w.r
	w.r=minf(w.reach,46.+w.t*WAVE_SPEED)
	w.p=w.origin+w.axis*w.r*PLANE
	var span=reach_scale(w.r)
	for m in a.enemies:
		if m.hp<=.0 or not a.active[m.room] or w.touched.has(m.id):continue
		var d=(m.p-w.origin)*RAY
		var along=d.dot(w.axis)
		if along<.0 or along>w.r+36. or along<before-104.:continue
		var across=d.dot(w.side)
		if absf(across)>94.*span+12.:continue
		var lateral=clampf(across/(94.*span),-1.,1.)
		var mark=along+61.*lateral*lateral*span
		if mark>w.r+32. or mark<before-36.:continue
		if not a.visible_line(w.origin,m.p):continue
		w.touched.append(m.id)
		a.strike(m,CARVING*w.rank,(w.axis*PLANE).normalized(),FIRE,.65)
	if w.r>=w.reach:
		w.spent=.0
		if w.reach<RANGE-1.:
			a.sound("spark",-14.,.72,w.p)
			a.sparks(w.p-Vector2(0,39),FIRE,6,.47,-w.axis)
			a.drift.sweep(w.p,-w.axis*PLANE,67.,.91)

static func reach_scale(radius:float)->float:
	return .44+.56*smoothstep(42.,163.,radius)

func sip(m,spell:Array):
	var rank=a.skills[1]
	if not rank or spell.has(m.id):return
	# All five facets share one call per target. The set belongs to
	# the cast, so a second spell between two hits cannot reset it.
	spell.append(m.id)
	var start=m.p-Vector2(0.,77. if m.boss else 45.)
	if m.room==a.WRECK:start=a.storm.lock_point()
	var fold=start.direction_to(a.hero-Vector2(0,56)).orthogonal()
	if fold.length_squared()<.3:fold=Vector2.RIGHT
	var side=1. if swarm%2==0 else -1.
	var n=swarm%3
	var lift=Vector2(0,-89.-n*19.)+side*fold*Vector2(64.,18.)
	var at=minf(start.distance_to(a.hero)/926.,.38)
	birds.append({"t":-.079-.041*mini(birds.size(),4),"len":.531+at,"start":start,"p":start,
		"bow":lift,"rank":rank,"angle":.0,"phase":swarm*3,"trail":PackedVector2Array(),
		"wait":.0,"released":false})
	swarm+=1

func fly(b,dt:float):
	b.t+=dt
	if b.t<.0:return
	if not b.released:
		b.released=true
		a.sound("migrate",-10.,.964+.023*(b.phase%7),b.p)
	var u=clampf(b.t/b.len,.0,1.)
	var prior=b.p
	var at=a.hero-Vector2(0,54)
	var x=u*(.55+.45*u)
	b.p=b.start.lerp(at,x)+b.bow*(4.*x*(1.-x))
	var shift=(b.p-prior)*RAY
	if shift.length_squared()>.0001:b.angle=shift.angle()
	b.wait-=dt
	if b.wait<=.0:
		b.wait+=.021
		b.trail.append(prior)
		if b.trail.size()>8:b.trail.remove_at(0)
	if u>=1. and a.hero_hp>.0:
		var gained=minf(a.maximum()-a.hero_hp,HEAL*b.rank)
		a.hero_hp+=gained
		if gained>.0:
			last_dew=a.time
			a.sound("dew",-9.,1.12-.025*(b.phase%7),a.hero)
			a.sparks(at,MOON,5,.31,Vector2.UP)
			a.effects.append({"type":"flash","p":at,"c":MOON,"val":.45,"t":.0,"len":.187})

func step():
	shorn=[]
	craters=[]

func dash(from:Vector2):
	var rank=a.skills[2]
	if not rank or a.hero.distance_squared_to(from)<.01:return
	var x=from*RAY
	var y=a.hero*RAY
	for m in a.enemies:
		if m.hp<=.0 or not a.active[m.room] or shorn.has(m.id):continue
		var point=m.p*RAY
		if (point-x).dot(y-x)<.0:continue
		var nearest=Geometry2D.get_closest_point_to_segment(point,x,y)
		var radius=74. if m.boss else 58.
		if point.distance_squared_to(nearest)>radius*radius:continue
		if not a.visible_line(nearest*PLANE,m.p):continue
		shorn.append(m.id)
		a.strike(m,EMBER*rank,a.dodge,a.MAUVE)
		mark(m.p,rank)

func mark(at:Vector2,rank:int):
	# A tight group shares one strike. Clumps should never receive
	# five overlapping explosions from one short dash.
	var order=0
	for stone in stones:
		if not is_same(stone.stopped,craters):continue
		order+=1
		if a.ground_distance(stone.p,at)<CRATER and a.visible_line(stone.p,at):return
	var axis=Vector2(.315 if a.dodge.x>=.0 else -.315,1.).normalized()
	stones.append({"p":at,"t":-.029*mini(order,4),"axis":axis,"rank":rank,"fell":false,"stopped":craters})
	a.sound("infall",-8.,.964,at)

func land(stone):
	stone.fell=true
	a.sound("starstone",-6.,.94,stone.p)
	a.sparks(stone.p,ORCHID,16,1.05,Vector2.UP)
	a.drift.sweep(stone.p,Vector2.ZERO,CRATER,1.43,.0,true)
	a.effects.append({"type":"flash","p":stone.p-Vector2(0,8),"t":.0,"len":.17,"val":.87,"c":a.MAUVE})
	for m in a.enemies:
		if m.hp<=.0 or not a.active[m.room]:continue
		if stone.stopped.has(m.id) or a.ground_distance(stone.p,m.p)>CRATER or not a.visible_line(stone.p,m.p):continue
		stone.stopped.append(m.id)
		var d=stone.p.direction_to(m.p) if stone.p!=m.p else stone.axis
		a.strike(m,METEOR*stone.rank,d,ORCHID,1.18)

func tick(dt:float):
	for i in range(waves.size()-1,-1,-1):
		var w=waves[i]
		carve(w,dt)
		if w.spent>.111:waves.remove_at(i)
	for i in range(birds.size()-1,-1,-1):
		var b=birds[i]
		fly(b,dt)
		if b.t>=b.len:birds.remove_at(i)
	for i in range(stones.size()-1,-1,-1):
		var s=stones[i]
		s.t+=dt
		if not s.fell and s.t>=DESCENT:land(s)
		if s.t>=DESCENT+.431:stones.remove_at(i)

static func heat(w):
	return smoothstep(.0,.053,w.t)*(1.-smoothstep(.0,.111,w.spent))

static func glitter(s):
	return smoothstep(.015,DESCENT,s.t)*(1.-smoothstep(.364,.763,s.t))

func light():
	for s in stones:
		a.bounce(s.p,ORCHID,184.,.47*glitter(s))
	for w in waves:
		a.bounce(w.p,FIRE,149.,.36*heat(w))
	for b in birds:
		if b.t>.0:a.bounce(b.p+Vector2(0,39),MOON,95.,.16)

func dew(ui,start:Vector2,width:float):
	var t=a.time-last_dew
	if t>.56:return
	var x=clampf(a.hero_hp/a.maximum(),.0,1.)*width
	var at=start+Vector2(roundf(x),.0)
	var pulse=(1.-smoothstep(.0,.56,t))*(.48 if a.soft_light else 1.)
	ui.glow(at,51.,32.,MOON,pulse*.89)
	ui.gem(at,5.,Color(a.IVORY,pulse))
	for k in 3:
		var y=t*(31.+k*8.)
		ui.gem(at+Vector2((k-1)*y*.6,-4.-y),2.+float(k%2),Color(MOON,pulse))

func inlay(at:Vector2,slot:int,angle:float,gain:float):
	if gain<.02:return
	var axis=Vector2.from_angle(angle)
	a.paper.draw_set_transform_matrix(Transform2D(axis*PLANE,-axis.orthogonal()*PLANE,at))
	var rect=Rect2(258*(slot%2),258*(slot/2),258,258)
	a.paper.draw_texture_rect_region(ROSE,Rect2(-129,-129,258,258),rect,Color(Color.WHITE,gain))
	a.paper.draw_set_transform(Vector2.ZERO)

func floor_marks():
	var gain=.52 if a.soft_light else 1.
	for s in stones:
		if s.t<.0:continue
		var u=clampf(s.t/DESCENT,.0,1.)
		var t=maxf(.0,(s.t-DESCENT)/.431)
		var pulse=1.-smoothstep(.0,1.,t)
		a.pool(s.p,ORCHID,CRATER*1.52,glitter(s)*.5*gain)
		inlay(s.p,0,.24*u-.32*t,.79*smoothstep(.0,.128,u)*pulse*gain)
		if u<1.:inlay(s.p,1,-.38*u,.76*smoothstep(.0,.55,u)*gain)
		else:
			inlay(s.p,2,.0,(1.-smoothstep(.27,1.,t))*.93)
			inlay(s.p,3,.0,(1.-smoothstep(.0,.82,t))*gain)
		if u<1.:
			a.edge_wave(s.p,29.+(CRATER-29.)*(1.-u),Color(ORCHID,(.47+.28*u)*gain),2.)
		else:
			var r=CRATER*(1.-(1.-t)**4)
			a.edge_wave(s.p,r,Color(ORCHID,pulse*gain),1.+3.*pulse)
			for i in 7:
				var p=s.p+Vector2.from_angle(2.4*i)*r*PLANE
				a.flare(p,ORCHID,14.+21.*pulse,t+1.6*i,pulse*gain)
	for w in waves:
		if w.t<=.0:continue
		a.pool(w.p,FIRE,132.,.396*heat(w)*gain)
	for b in birds:
		if b.t<=.0:continue
		a.pool(b.p+Vector2(0,56.),MOON,56.,.28*gain)

func queue(stack):
	for s in stones:
		if s.t>=.0 and s.t<DESCENT:stack.append({"z":s.p.y+2.,"stone":s})
	for w in waves:
		if w.t>.0:stack.append({"z":w.p.y+7.,"sunsteel":w})

func star(s):
	var u=s.t/DESCENT
	var ink=minf(smoothstep(.0,.105,u),1.)*(.6 if a.soft_light else 1.)
	var offset=451.*(1.-u**1.61)
	var at=s.p-s.axis*offset
	var size=.69+.31*u
	var cel=mini(23,floori(u*24.))
	var rect=Rect2(160*(cel%8),1864+240*(cel/8),160,240)
	a.halo(at,ORCHID,91.,.69*ink)
	a.draw_set_transform(at,s.axis.angle()-PI*.5,Vector2.ONE*size)
	a.draw_texture_rect_region(INK,Rect2(-80,-218,160,240),rect,Color(Color.WHITE,ink))
	a.draw_set_transform(Vector2.ZERO)
	a.flare(at-s.axis*9.,a.IVORY,36.+7.*sin(u*TAU),-u*1.45,.75*ink)

func sunlight(w):
	var u=heat(w)
	if u<.01:return
	var cel=floori(w.t*53.)%24
	var rect=Rect2(160*(cel%8),216*(cel/8),160,216)
	var size=reach_scale(w.r)
	var ink=u*(.68 if a.soft_light else 1.)
	var pos=w.p-Vector2(0.,38.)
	# Width is measured along the same projected tangent used by carve().
	# Never stretch the leading edge in camera space after the turn.
	var shift=Transform2D(w.axis*PLANE*size,w.side*PLANE*size,pos)
	a.halo(pos,FIRE,103.,ink*.48)
	a.draw_set_transform_matrix(shift)
	a.draw_texture_rect_region(INK,Rect2(-132,-108,160,216),rect,Color(Color.WHITE,ink))
	a.draw_set_transform(Vector2.ZERO)
	for i in [-1,0,1]:
		var p=shift*Vector2(-56.*absi(i),i*91.)
		a.flare(p,a.GOLD,19.+8.*size,w.t*8.+i,ink*.68)

func flock():
	for b in birds:
		if b.t<=.0:continue
		var u=b.t/b.len
		var ink=smoothstep(.0,.131,u)*(1.-smoothstep(.89,1.,u))
		var size=.68+.211*sin(PI*u)
		var d=posmod(roundi(b.angle*8./PI),16)
		var j=posmod(floori(b.t*57.)+b.phase,16)
		var frame=Rect2(d*80,648+j*76,80,76)
		var fade=ink*(.65 if a.soft_light else 1.)
		var tail:PackedVector2Array=b.trail
		if tail.size()>1:
			for n in range(1,tail.size()):
				a.draw_line(tail[n-1],tail[n],Color(MOON,fade*n*.053),1.85)
		a.halo(b.p,MOON,42.,.48*fade)
		a.draw_texture_rect_region(INK,Rect2((b.p-frame.size*.5*size).round(),frame.size*size),frame,Color(Color.WHITE,ink))
		if tail.size()>4:a.flare(tail[1],a.IVORY,8.,b.t*3.,fade*.79)
