extends RefCounted

# Plan coordinates. Each pool has 84 pixels of open water in every
# direction, including room for the startled fish and their shadows.
const BEACHES = [Vector2(754,369),Vector2(521,1742),Vector2(1630,1940),
	Vector2(3230,1870),Vector2(1202,739)]
const FORDS = [Vector2(1119,614),Vector2(1302,1488),Vector2(2209,1560),
	Vector2(2304,561),Vector2(1010,1030),Vector2(2080,235)]
const RILLS = [Vector2(780,290),Vector2(873,1276),Vector2(1620,701),
	Vector2(1788,1630),Vector2(2616,340)]
const BACK = Color("103956")
const SILVER = Color("a8efdf")
const GLINT = Color("fff7cf")
var dives = {}

func reset():
	dives.clear()

func pools(a):
	if a.gear.reduced_motion: return []
	if a.area==a.world.MEADOW: return FORDS
	if a.area==a.world.RILL: return RILLS
	if a.area==a.world.PROLOGUE: return BEACHES
	return []

func advance(a,dt:float):
	var sites = pools(a)
	if sites.is_empty(): return
	var feet = a.world.inverse*a.hero
	for site in sites:
		var away = site-feet
		if dives.has(site):
			# Wait for the hero to pass or stand still before surfacing.
			var dive = dives[site]
			dive.age += dt
			if a.moving and away.length()<156. and dive.age>2.:
				# A fresh step during the return sends the fish back down.
				dive.age = maxf(2.,dive.age-6.*dt)
			if dive.age>=4.:
				dives.erase(site)
		elif a.moving and away.length()<125.:
			dives[site] = {"age":0.,"away":away.normalized()}

func draw(a,view:Rect2):
	var sites = pools(a)
	if sites.is_empty(): return
	for mob in a.mobs:
		if mob.awake: return
	var bounds = view.grow(110.)
	for index in sites.size():
		var site = sites[index]
		if not bounds.has_point(a.world.PLANE*site): continue
		var dive = dives.get(site)
		var age = dive.age if dive else -1.
		if age>.55 and age<=2.: continue
		var away = dive.away if dive else Vector2.ZERO
		for i in 4:
			var t = a.clock+index*2.7
			var turn = t*.92+.28*sin(t*1.63)-i*.48
			var radius = 25.+(6. if i%2 else -6.)
			var offset = Vector2(cos(turn),sin(turn)*.74)*radius
			var course = Vector2(-sin(turn),cos(turn)*.74)
			# A wave of alarm travels from the leader to the stragglers.
			var jump = clampf((age-.027*i)/.46,0.,1.) if age<1. else 0.
			if jump>0.:
				var dart = away.rotated(.2*(i-1.5))
				offset += dart*(32.*jump*(2.-jump))
				course = course.rotated(course.angle_to(dart)*smoothstep(0.,.21,jump))
			var point = a.world.PLANE*(site+offset)
			var alpha = smoothstep(13.,43.,point.distance_to(a.hero))*(1.-smoothstep(.26,1.,jump))
			alpha *= .61+.19*sin(t*1.13+i*1.73)
			if age>2.: alpha *= smoothstep(2.,4.,age)
			if alpha<.02: continue
			_fish(a,point,course,t+i*1.9,jump,alpha)

# The silver stripe rolls into the sun as the forked tail beats.
func _fish(a,p:Vector2,course:Vector2,t:float,jump:float,alpha:float):
	var scale = .94+.09*sin(t*.47)
	var axis = course.normalized()*scale
	var x = a.world.PLANE.basis_xform(axis)
	var y = a.world.PLANE.basis_xform(axis.orthogonal())
	var wave = t*15.+jump*8.
	var bend = sin(wave)*1.24
	var root = p-x*4.4+y*bend
	var tip = root-x*4.1+y*(sin(wave-.62)*1.42)
	var nose = p+x*5.9
	var shade = Vector2(2,3)
	var back = Color(BACK,alpha)
	var flash = smoothstep(.47,1.,cos(t*3.1+course.angle()))
	var light = .92 if a.area==a.world.PROLOGUE else .68
	var stripe = Color("ffc165") if a.area==a.world.RILL else SILVER
	var silver = Color(stripe.lerp(GLINT,flash),lerpf(light,1.,flash)*alpha)
	a.draw_line(root+shade,nose+shade,Color(BACK,.33*alpha),4.)
	a.draw_line(root,tip+y*2.3,back,1.5)
	a.draw_line(root,tip-y*2.3,back,1.5)
	a.draw_line(root,nose,back,3.)
	a.draw_line(p-x,p+x*4.,back,4.7)
	a.draw_line(root,p+x*3.9+y*.8,silver,1.44)
	a.draw_line(p+x*2.4,p+x*4.4,Color(GLINT,flash*alpha),1.46)
