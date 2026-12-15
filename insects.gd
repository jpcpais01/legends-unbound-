extends RefCounted

# A few clumps host insects. Placement is stable across visits and never
# borrows a roll from combat or loot. Only visible hosts need updating.
const World = preload("res://exploration.gd")
var next_start = 0.
var flights = []

func reset():
	next_start = 0.
	flights.clear()

func inhabit(m,area):
	var meadow = area==World.MEADOW
	var kind = int(m.key.get_slice("_",1)) if meadow else -1
	var pattern = hash(m.p)
	var orchard = area==World.RILL and m.key in ["grass0_5","grass0_7"]
	if ((meadow and kind>=9) or orchard) and pattern%8==0:
		m.flight = 0.
		m.side = 1. if pattern%3 else -1.
	elif pattern%(10 if meadow else 5)==1:
		m.startled = -INF
		m.armed = true
		m.scatter = Vector2.ZERO
		m.chaff = meadow and kind<6 and pattern%3==0

func wings(a,p,beat,color,alpha):
	var ink = Color("382637",alpha)
	var span = 2.+4.8*absf(beat)
	for side in [-1,1]:
		var tip = p+Vector2(side*span,-3.+beat*2.7)
		a.draw_line(p,tip,ink,4.)
		a.draw_line(p,tip,Color(color,alpha),2.4)
		a.draw_line(p+Vector2.DOWN,p+Vector2(side*span*.61,1.8),Color(color.darkened(.21),alpha),2.)
	a.draw_line(p-Vector2(0,2),p+Vector2(0,2),ink,1.5)

func visibility(a,p):
	return smoothstep(25.,65.,p.distance_to(a.hero-Vector2(0,52)))

func butterfly(a,m,distance,contact,dt,slant,height):
	# The feet ride the swaying flower. A startled butterfly climbs quickly
	# then spirals back to that same moving perch after the boot has passed.
	var phase = a.clock+m.p.x*.29
	var close = maxf(contact,1.-smoothstep(31.,105.,distance))
	if close>.1 and m.flight<.1: m.side = 1. if m.p.x>a.hero.x else -1.
	m.flight = lerpf(m.flight,close,1.-exp(-dt*(9. if close>m.flight else .72)))
	var perch = m.p+Vector2(slant,-height)*m.rect.size.y*.84
	var air = m.p+Vector2(m.side*58.+sin(phase*3.)*13.,-m.rect.size.y-59.+sin(phase*5.)*8.)
	var p = perch.lerp(air,m.flight)
	var beat = lerpf(sin(phase*2.)*.62,sin(phase*22.),smoothstep(0.,.42,m.flight))
	var wing = Color("fff7cb") if m.vigor>0. else Color("f49e27")
	if a.area==World.RILL: wing = Color("85e9fc") if m.vigor>0. else Color("ff9f79")
	wings(a,p,beat,wing,visibility(a,p))

func disturb(a,m,distance,contact):
	# A held bend cannot keep spawning insects. Rearm only after the
	# foot or wave moves well clear, even if a neighbour flew first.
	if distance>102. and contact<.05:
		if not m.armed: m.armed = true
		return
	var near = distance<(40. if m.chaff else 66.)
	if not m.armed or (not near and contact<=.27): return
	var wave = a.magic.wave
	if a.velocity.length_squared()<4. and wave.w<=0.: return
	m.armed = false
	if a.clock<next_start or a.clock-m.startled<7.: return
	var source = a.hero if near else Vector2(wave.x,wave.y)
	if a.world.wet(m.p) or not a.world.clear_line(source,m.p): return
	# Fan outward even on a head-on approach.
	var side = 1. if m.p.x>source.x else -1.
	var dir = (source.direction_to(m.p)+Vector2(side*.86,.32*m.vigor)).normalized()
	dir.y *= .68
	var travel = dir*(83.+15.*m.vigor)
	for i in 3:
		if a.world.clear_line(m.p,m.p+travel) and not a.world.wet(m.p+travel):
			m.scatter = travel
			m.startled = a.clock
			flights.append(m)
			next_start = a.clock+(.78 if a.area==1 else .46)
			break
		travel *= .72

# A leap can span several clumps. Once above the heads of grain it
# should stay visible until the insect dives back into cover.
func airborne(a):
	if a.gear.reduced_motion: flights.clear()
	for i in range(flights.size()-1,-1,-1):
		var m = flights[i]
		var age = a.clock-m.startled
		if age>1.3: flights.remove_at(i)
		else: flight(a,m,age)

func flight(a,m,age):
	if a.area==1:
		var u = age/1.3
		var p = m.p+m.scatter*u+Vector2(9.*sin(age*13.),-16.-76.*sin(PI*u)-9.*sin(age*21.))
		wings(a,p,sin(age*36.),Color("b1dded"),visibility(a,p)*smoothstep(0.,.08,u)*(1.-smoothstep(.72,1.,u)))
	elif m.chaff:
		for i in 4:
			var u = age/(.77+i*.14)
			if u>1.: continue
			var drift = Vector2(sin(i+u*5.)*10.+24.*u,-m.rect.size.y*.72-98.*u+134.*u*u)
			var p = m.p+drift+m.scatter*u*(.28+i*.15)
			var alpha = visibility(a,p)*(1.-smoothstep(.55,1.,u))
			a.draw_line(p,p+Vector2.from_angle(i+u*9.)*4.,Color("ffedac",alpha),1.6)
	else:
		hopper(a,m,age,m.scatter)
		if m.vigor>.58: hopper(a,m,age-.105,m.scatter*.69)

func hopper(a,m,age,travel):
	var u = age/(.55+.06*m.vigor)
	if u<0. or u>1.: return
	var lift = 4.*u*(1.-u)*(55.+12.*m.vigor)
	var p = m.p+travel*u-Vector2(0,10.+lift)
	var alpha = visibility(a,p)*smoothstep(0.,.08,u)*(1.-smoothstep(.82,1.,u))
	var ink = Color("25281d",alpha)
	var side = signf(travel.x)
	# Trailing legs fold up at the apex. The back tips down for landing.
	var tail = p+Vector2(-side*8.,3.-6.*u)
	var knee = p+Vector2(-side*6.,-2.-2.*sin(PI*u))
	var toe = tail+Vector2(-side*(6.-4.*u),4.)
	a.draw_line(knee,toe,ink,1.6)
	a.draw_line(knee,p,ink,3.)
	a.draw_line(tail,p,ink,5.)
	a.draw_line(tail,p,Color("a5d44f",alpha),2.6)
	a.draw_line(p,knee,Color("ffe590",alpha),1.3)
	a.draw_rect(Rect2(p-Vector2(2,3),Vector2(5,5)),ink)
	a.draw_rect(Rect2(p-Vector2(1,2),Vector2(3,3)),Color("cadc55",alpha))
	a.draw_rect(Rect2(p+Vector2(side,-2),Vector2.ONE),ink)
	a.draw_line(p+Vector2(side,-2),p+Vector2(side*5.,-5.),ink,1.)

func moth(a,center):
	var phase = a.clock*2.5+center.x
	var flee = 1.-smoothstep(36.,114.,center.distance_to(a.hero))
	var p = center+Vector2(cos(phase)*(42.+12.*sin(phase*1.6)),-51.-42.*flee+14.*sin(2.*phase)+5.*sin(phase*4.6))
	wings(a,p,sin(phase*13.),Color("ffe5b1"),visibility(a,p)*.86)
