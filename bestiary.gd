extends RefCounted

# Species own their attacks. The shared patrol and formation still use the
# matching gait (walker, flier, caster, heavy) in m.k.
enum { THORNLING, MOTH, CANTOR, KEEPER, ABBESS }
const TITLES = ["Thornling","Glass Moth","Orchard Cantor","The Graftkeeper","Abbess of Tides"]
const DAMAGE = [6,5,7,11,13]
const RADIUS = [43.,39.,55.,43.,73.]
const TINT = [Color("ff7a56"),Color("88f3f5"),Color("ffa7cb"),Color("ffd371"),Color("86e6fe")]

static func configure(m,final_boss=false):
	m.species = ABBESS if final_boss else m.k
	m.title = TITLES[m.species]
	m.wait = minf(m.wait,.72)
	m.warning_time = [.64,.56,.81,.9,1.][m.species]

static func reach(m):
	# The Abbess approaches between fans so melee builds get a full combo.
	if m.species==ABBESS and m.turn<0: return 98.
	return [62.,70.,239.,127.,257.][m.species]

static func commit(a,m):
	m.wind = m.warning_time
	m.rays = 0
	m.marks = [m.aim]
	var enraged = m.hp*2<=m.max
	if m.species==KEEPER:
		# Successive root-knots form a row. At half life a second row
		# grows across it. Corners are safe even at melee range.
		for i in ([0,2,1,3] if enraged else [0,2]):
			var axis = Vector2.from_angle(m.dir+i*PI*.5)
			var p = m.aim+axis*78.
			if a.world.clear_line(m.p,p): m.marks.append(p)
	elif m.species==ABBESS and m.turn>0:
		m.rays = 5 if enraged else 3
		m.surge_angle = m.dir

static func direction(m,i):
	return Vector2.from_angle(m.surge_angle+(i-(m.rays-1)*.5)*.64)

static func release(a,m):
	var id = m.species
	var tint = TINT[id]
	m.wait = [1.32,1.2,1.61,1.18,1.44][id]
	if id==ABBESS: m.turn *= -1
	if m.rays:
		for i in m.rays:
			a.projectile(m.p,direction(m,i),154.,DAMAGE[id],tint,true)
		a.illuminate(m.p,tint,.7)
		return
	if id==MOTH:
		# Carry the dive past the mark. Use ordinary swept movement so
		# the flier still respects waterways and the knight can parry.
		m.push = Vector2.from_angle(m.dir)*431.
	elif id==CANTOR:
		m.patrol.flank(a,m)
		a.fx("vespers",m.aim,tint,.6,RADIUS[id])
	elif id==ABBESS:
		a.fx("upwelling",m.aim,tint,.54)
	else:
		a.fx("claw",m.aim-Vector2(0,41),a.RED,.21,m.dir)
	var contact = false
	for p in m.marks:
		if id==KEEPER: a.fx("rootburst",p,tint,.51,p.x*.23)
		if id!=ABBESS: a.fx("rupture",p,a.RED,.37,RADIUS[id])
		a.sparks(p,tint,10)
		if a.hero.distance_to(p)<RADIUS[id]: contact = true
	if contact and a.world.clear_line(m.p,a.hero):
		a.incoming(DAMAGE[id],Vector2.from_angle(m.dir),m)

static func warning(a,m):
	var t = 1.-m.wind/m.warning_time
	var tint = TINT[m.species]
	if m.rays:
		for i in m.rays:
			var dir = direction(m,i)
			var start = m.p+dir*27.
			var tip = m.p+dir*286.
			a.draw_line(start,tip,Color(a.INK,.78),5.)
			a.draw_line(start,tip,a.RED,2.)
			var head = start.lerp(tip,t)
			var fin = dir.orthogonal()*7.
			a.draw_polyline(PackedVector2Array([head-dir*14.+fin,head,head-dir*14.-fin]),tint,3.)
		return
	var radius = RADIUS[m.species]
	for p in m.marks:
		a.draw_circle(p,radius,Color(a.RED,.08+.14*t))
		a.ring(p,radius,Color("471524"),5.)
		a.ring(p,radius,a.RED,2.)
		for i in 6:
			var angle = i*TAU/6.
			var dir = Vector2.from_angle(angle)
			var edge = dir.orthogonal()*5.
			var end = p+dir*(radius+9.)
			a.draw_colored_polygon(PackedVector2Array([end-edge,end+edge,end-dir*8.]),tint)
			a.draw_arc(p,radius-4.,angle,angle+t*.99,10,a.CREAM,2.)

# Layer foam over a deeper pool so the surface stays visible on bright
# court stone. Only the warning before release is an active damage zone.
static func pool(a,p,t):
	var fade = 1.-smoothstep(.42,1.,t)
	var radius = RADIUS[ABBESS]*(.28+.72*(1.-pow(1.-t,4)))
	a.draw_at(p,0.,Vector2(1.,.61))
	a.draw_circle(Vector2.ZERO,radius,Color("09415c",.69*fade))
	for i in 12:
		var rot = TAU*i/12.-t*1.6
		var r = radius*(.9+.08*cos(i*4.3+t*4.))
		a.draw_arc(Vector2.ZERO,r,rot,rot+.65,10,Color("0abac9",fade),6.)
		a.draw_arc(Vector2.ZERO,r+3.,rot,rot+.46,10,Color("bcfafa",fade),2.)
		a.draw_arc(Vector2.ZERO,r*.67,rot+.26,rot+.54,8,Color("78cad4",fade),1.6)
	a.draw_at(Vector2.ZERO)
	a.magic.splash(a,p,t,2.4,true)
	if t>.14: a.magic.splash(a,p,(t-.14)/.86,1.6,false)
