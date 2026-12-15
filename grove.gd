extends RefCounted

const World = preload("res://exploration.gd")

const Helio = preload("res://heliostat.gd")
const HEADLAND = ["beacon","priory","cypress","skiff"]
const CIVIC = ["mirror","lamp","basin","minster","chapel","lantern"]
const CHUNK = 384.
var buckets = {}
var fuel = {}
var braziers = PackedVector2Array()
var burning = []
var next_heat = 0.
const PATCH = 56.
const FIRE_LIMIT = 64
var area = -1
var spans = []
var depth = preload("res://depth.gd").new()
var ripples = PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var fittings = {}
var bar_source
var bar_rect

func bucket(p):
	return Vector2i((p/CHUNK).floor())

func load_region(world):
	area = world.area
	spans.clear()
	fittings.clear()
	if area==world.MEADOW:
		for key in ["sail","bell"]:
			var b = world.atlas[key]
			fittings[key]=[Rect2(b[4],b[5],b[2],b[3]),Rect2(b[0],b[1],b[2],b[3])]
	for i in world.data.bridges.size():
		var bridge = world.data.bridges[i]
		var at = world.PLANE*Vector2(bridge[0],bridge[2])
		var box = Rect2(at,world.EAST*(bridge[1]-bridge[0])).abs().grow(220.)
		# Standard 300-pixel spans share the first two day meshes.
		spans.append({"p":at,"key":"span%d_%d"%[1 if area==1 else 0,i%2 if area==World.CITY else i],"bounds":box})
	var gate_bars = world.atlas["bars%d"%(1 if area==1 else 0)]
	bar_source = Rect2(gate_bars[0],gate_bars[1],gate_bars[2],gate_bars[3])
	bar_rect = Rect2(Vector2(gate_bars[4],gate_bars[5]),bar_source.size)
	buckets.clear()
	fuel.clear()
	braziers.clear()
	burning.clear()
	next_heat = 0.
	var items = []
	for index in spans.size():
		var span = spans[index]
		var b = world.data.bridges[index]
		var half = (b[1]-b[0])*.5
		for side in [-1,1]:
			var p = span.p+World.EAST*half+World.SOUTH*(68.*side)
			var rail = {"p":p,"anchor":span.p,"name":"rail","k":-4,"height":92.,
				"key":("near" if side==1 else "far")+span.key,"bounds":span.bounds}
			# The first two regions embed their rear railing inside
			# the end pillars. Only the exposed run can occlude them.
			var inset = 32. if side<0 and area in [0,1] else 0.
			rail.deck = half
			depth.outline(rail,Vector3(half-inset,-4,4))
			items.append(rail)
			var id = bucket(p)
			if not id in buckets: buckets[id] = []
			buckets[id].append(rail)
	for entry in world.data.props:
		var key = entry[0]
		var b = world.atlas[key]
		var point = world.PLANE*Vector2(entry[1],entry[2])
		var id = bucket(point)
		if not id in buckets: buckets[id] = []
		var size = Vector2(b[2],b[3])
		var dest = Rect2(Vector2(b[4],b[5])*entry[3],size*entry[3])
		var item = {"key":key,"scale":entry[3],"p":point,"k":-4,"name":key.rstrip("0123456789_"),
			"source":Rect2(Vector2(b[0],b[1]),size),"rect":dest,
			"bounds":Rect2(point+dest.position,dest.size).grow(55 if key.begins_with("oak") else 96),
			"bend":0.,"squash":0.,"last":-1.}
		item.height = -dest.position.y
		items.append(item)
		if item.name=="mill": item.bounds = item.bounds.grow(64)
		if item.name=="fire": braziers.append(point)
		if item.name=="grass":
			item.lit_at = -INF
			item.blackened = -INF
			item.damp = -INF
			item.ice = -INF
			item.spread = false
			# Flowers carry a small fraction of the animated pollinators.
			if area==world.MEADOW and int(key.get_slice("_",1))>=9 and int(entry[1]+entry[2])%7==0:
				item.flight = 0.
				item.side = 1. if sin(point.x)>0. else -1.
			var patch = Vector2i((point/PATCH).floor())
			if not patch in fuel: fuel[patch] = []
			fuel[patch].append(item)
		buckets[id].append(item)
	depth.build(items)

# Fire lives in simulation time, independent of visibility or frame rate.
# Only real grass roots can propagate it. The same collision grid used by
# movement cuts the path at stone walls, deep channels and flooded banks.
func intensity(age):
	return smoothstep(0.,.24,age)*(1.-smoothstep(1.38,2.52,age))

func affect(a,center,radius,element):
	var start = Vector2i(((center-Vector2.ONE*radius)/PATCH).floor())
	var end = Vector2i(((center+Vector2.ONE*radius)/PATCH).floor())
	for x in range(start.x,end.x+1):
		for y in range(start.y,end.y+1):
			for m in fuel.get(Vector2i(x,y),[]):
				var r = m.p.distance_to(center)
				if r>radius: continue
				if element=="fire":
					if burning.size()>=FIRE_LIMIT: return
					if m.damp>a.clock or m.blackened>a.clock or m.lit_at>-INF: continue
					if a.world.wet(m.p) or a.world.wet(center): continue
					if not a.world.clear_line(center,m.p): continue
					var dry = true
					for j in range(1,ceili(r/8.)):
						if a.world.wet(center.lerp(m.p,8.*j/r)):
							dry = false
							break
					if not dry: continue
					m.lit_at = a.clock+r*.002
					m.spread = false
					burning.append(m)
				elif a.world.clear_line(center,m.p):
					if m.lit_at>-INF:
						m.lit_at = -INF
						burning.erase(m)
						a.fx("steam",m.p,a.ICE,.68)
					m.damp = a.clock+4.
					m.ice = a.clock+2.7 if element=="ice" else -INF

func tick(a):
	if burning.is_empty(): return
	var hot = a.clock>=next_heat
	if hot: next_heat = a.clock+.49
	var victims = []
	for m in burning.duplicate():
		var age = a.clock-m.lit_at
		if age<0.: continue
		var seed_phase = sin(m.p.x*.31+m.p.y*.71)
		if not m.spread and age>.42+.13*seed_phase:
			m.spread = true
			affect(a,m.p,48.+6.*seed_phase,"fire")
		if age>2.55:
			m.lit_at = -INF
			m.blackened = a.clock+26.
			burning.erase(m)
			continue
		if age<.19 or age>2.: continue
		if hot:
			for mob in a.mobs:
				if mob.hp>0 and mob.k!=1 and m.p.distance_squared_to(mob.p)<31.*31. and not mob in victims and a.world.clear_line(m.p,mob.p):
					victims.append(mob)
	for mob in victims: a.hit(mob,4,0.,Color("ff9c36"))

func gather(world,actors,view):
	if world.area!=area: load_region(world)
	var start = bucket(view.position-Vector2(500,420))
	var stop = bucket(view.end+(Vector2(640,1040) if area in [World.CITY,World.PROLOGUE] else Vector2(414,720)))
	for x in range(start.x,stop.x+1):
		for y in range(start.y,stop.y+1):
			for item in buckets.get(Vector2i(x,y),[]):
				if item.bounds.intersects(view): actors.append(item)

func flock_origin(a,size):
	# Extend the loop beyond the view by a full flock length. The
	# position is world anchored so the birds travel if the camera turns.
	var x = fposmod(a.clock*98.-a.camera.x*.77,size.x+1740.)-480.
	return a.camera-a.extra+Vector2(x,180.+37.*sin(a.clock*.65))

func flock_offset(t,i):
	var side = -1 if i%2 else 1
	return Vector2(-i*34+5.*sin(t*1.3),side*(13+i*8)+4.*sin(1.52*t))

func pollinator(a,m,t,contact,dt):
	# Rest on a flower head, then flutter away from a nearby footstep.
	# Hold the side of departure through the landing to avoid flipping.
	var phase = t+m.p.x*.29
	var close = 1.-smoothstep(31.,105.,contact)
	if close>.1 and m.flight<.1: m.side = 1. if m.p.x>a.hero.x else -1.
	m.flight = lerpf(m.flight,close,1.-exp(-dt*(9. if close>m.flight else .72)))
	var flight = m.flight
	var range_y = m.rect.size.y*.91
	var p = m.p+Vector2(sin(phase*1.3)*13.+m.side*48.*flight,-range_y-6.-flight*55.+sin(phase*2.)*5.)
	var beat = sin(phase*17.)
	var spread = 1.6+absf(beat)*4.3
	var wing = Color("fff7cb") if m.side>0 else Color("f49e27")
	var fade = smoothstep(24.,72.,p.distance_to(a.hero-Vector2(0,52)))
	for sign_x in [-1,1]:
		var tip = p+Vector2(sign_x*spread,-3.3+beat*1.9)
		a.draw_line(p,tip,Color("5c3619",fade),3.7)
		a.draw_line(p,tip,Color(wing,fade),2.1)
	a.draw_line(p-Vector2(0,1.6),p+Vector2(0,1.6),Color("372f26",fade),1.1)

func crossings(a,view):
	# A boot's wave remains at its contact point after the hero moves on.
	var count = 0
	for effect in a.effects:
		if effect.kind!="ripple": continue
		ripples[count] = Vector3(effect.p.x,effect.p.y,effect.life-effect.t)
		count+=1
		if count==ripples.size(): break
	a.ground.material.set_shader_parameter("print_count",count)
	if count>0: a.ground.material.set_shader_parameter("footprints",ripples)
	if area!=a.area: load_region(a.world)
	for span in spans:
		if view.intersects(span.bounds):
			a.draw_set_transform(span.p)
			a.draw_mesh(a.scenery[span.key],a.RELIEF)
	a.draw_set_transform(Vector2.ZERO)
	if area==World.MEADOW:
		var origin = flock_origin(a,view.size)
		for i in 6:
			var q = origin+flock_offset(a.clock+i*.31,i)+Vector2(32.,99.)
			if view.grow(20.).has_point(q):
				a.draw_set_transform(q,0.,Vector2(1.,.51))
				a.halo(Vector2.ZERO,Color("182035"),16.,.32*(1.-a.world.threshold(a.hero)))
		a.draw_set_transform(Vector2.ZERO)

# Carvings span the east axis. Depth advances south and height stays vertical.
func facade(m):
	return m.name in ["gate","chest","altar","pillar","watchman","fire"]

func masonry(m):
	return Transform2D(World.EAST,Vector2.DOWN,m.p).scaled_local(Vector2.ONE*m.scale)

func socket(a,m,lift,depth):
	return m.p+(a.world.SOUTH*depth-Vector2(0,lift))*m.scale

func paint(a,m):
	var p = m.p
	var hero_offset = p-a.hero
	if m.name=="rail":
		a.draw_set_transform(m.anchor)
		a.draw_mesh(a.scenery[m.key],a.RELIEF)
		a.draw_set_transform(Vector2.ZERO)
		return
	if m.has("foot"): hero_offset.y = depth.section(m,a.hero.x)-a.hero.y
	var t = a.clock
	var slant = 0.
	var height = 1.
	var dt = 0.
	# The grass tint carries burn and frost state to the shader.
	var tint = Color.WHITE
	var opacity = 1.
	var gust = sin(t*2.7-p.x*.014+p.y*.021)+.4*sin(t*5.2-p.x*.032)
	if m.name=="grass":
		dt = maxf(0.,t-m.last)
		m.last = t
		var distance = (hero_offset*Vector2(1.,1.43)).length()
		var contact = 1.-smoothstep(8.,56.,distance)
		var lean = clampf(hero_offset.x*.061+a.velocity.x*.002,-1.,1.)*contact
		# The same elliptical crest that refracts the floor parts the grass.
		var wave = a.magic.wave
		if wave.w>0.:
			var ray = (p-Vector2(wave.x,wave.y))*Vector2(1.,1.754)
			var push = wave.w*(1.-smoothstep(8.,56.,absf(ray.length()-wave.z)))
			lean = clampf(lean+ray.normalized().x*push,-1.,1.)
			contact = maxf(contact,.8*push)
		# Spring back slowly after the supporting foot has passed the clump.
		m.bend = lerpf(m.bend,lean,1.-exp(-dt*(19. if contact>.1 else 5.)))
		m.squash = lerpf(m.squash,contact,1.-exp(-dt*(17. if contact>.1 else 6.)))
		var charred = smoothstep(0.,2.,m.blackened-t) if m.blackened>t else 0.
		if m.lit_at>-INF:
			charred = smoothstep(.34,2.,t-m.lit_at)
		tint.g = 1.-charred
		var chill = maxf(0.,m.ice-t)
		tint.b = 1.-.34*smoothstep(0.,.8,chill)*(1.-smoothstep(2.42,2.7,chill))
		if area==a.world.MEADOW:
			tint.r = .5
			gust = sin(t*2.35-p.x*.014+p.y*.026)+.34*sin(t*4.3+p.x*.018+p.y*.04)
			slant = (-.11+.138*gust+.52*m.bend)*(1.-charred)
		else:
			slant = (.035*gust+.48*m.bend)*(1.-charred)
		height = (1.-.43*m.squash)*(1.-.78*charred)
	elif m.name in CIVIC or m.name in HEADLAND:
		opacity = lerpf(1.,.12,smoothstep(-19.,22.,hero_offset.y))
	elif m.name in ["gate","pillar","watchman","altar"]:
		# Several carved surfaces can overlap the same pixel. Lower
		# their combined density only in the hero's silhouette.
		opacity = lerpf(1.,.045,smoothstep(-9.,24.,hero_offset.y))
	elif m.name in ["oak","mill","fir","belfry"]:
		opacity = lerpf(1.,.14,smoothstep(0.,32.,hero_offset.y))
	elif m.name=="chest" and p in a.world.opened:
		return
	if m.name=="watchman":
		a.halo(socket(a,m,245.,38.)-Vector2(16,12),a.ICE if a.area==1 else a.GOLD,130.,.21+.023*gust)
	if m.name=="gate":
		a.halo(socket(a,m,283.,0.),a.RED if a.area==1 else a.ICE,100.,.27+.05*gust)
		a.draw_set_transform_matrix(masonry(m))
		if not a.world.unlocked:
			a.draw_texture_rect_region(a.GROVE,bar_rect,bar_source,Color(0.,1.,1.,opacity))
		elif area!=a.world.MEADOW:
			# The road to Aurelis continues physically through the open arch.
			a.draw_texture_rect_region(a.GROVE,Rect2(-61,-246,122,246),bar_source,Color(1.,1.,0.))
		a.draw_set_transform(Vector2.ZERO)
		if a.world.unlocked:
			a.halo(p-Vector2(0,66),a.ICE,147.,.26+.06*gust)
			for i in 23:
				var u = fposmod(t*.32+i*.097,1.)
				var q = p+Vector2(sin(i*12.+t)*66.,-u*205.)
				a.draw_rect(Rect2(q,Vector2(2,4)),Color(a.ICE,1.-u))
	if m.name in HEADLAND:
		var bob = m.name=="skiff" and not a.gear.reduced_motion
		var swell = sin(t*1.83+p.x*.03) if bob else 0.
		a.draw_set_transform(p+Vector2(0,swell*2.7),swell*.013)
		a.draw_texture_rect_region(a.HEADLAND,m.rect,m.source,Color(1.,1.,1.,opacity))
	elif m.name in CIVIC:
		a.draw_set_transform(p)
		a.draw_texture_rect_region(a.CIVIC,m.rect,m.source,Color(1.,1.,1.,opacity))
	elif m.key in a.scenery:
		if facade(m): a.draw_set_transform_matrix(masonry(m))
		else: a.draw_set_transform(p,0.,Vector2.ONE*m.scale)
		a.draw_mesh(a.scenery[m.key],a.RELIEF,Transform2D.IDENTITY,Color(1.,1.,1.,opacity))
	else:
		a.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-slant,height),p))
		a.draw_texture_rect_region(a.HARVEST if area==a.world.MEADOW else a.GROVE,m.rect,m.source,Color(tint,opacity))
	a.draw_set_transform(Vector2.ZERO)
	match m.name:
		"beacon":
			var lamp = p+Vector2(-81,-497)*m.scale
			var glow = 1.-smoothstep(100.,310.,hero_offset.length())
			var strength = lerpf(1.,opacity,glow)
			a.halo(lamp-Vector2(0,57)*m.scale,a.GOLD,40.,.29*strength)
			if a.world.lit.size()>=2:
				var beat = 0. if a.gear.reduced_motion else gust
				a.halo(lamp,Color("ff872e"),(155.+12.*beat)*m.scale,.63*strength)
				a.halo(lamp,Color("ffe188"),69.*m.scale,.66*strength)
				for j in 7:
					var f = 0. if a.gear.reduced_motion else sin(t*(4.+j*.3)+j*2.)
					var foot = lamp+Vector2(6.*(j-3),19)*m.scale
					var tip = foot+Vector2(6.*f+4.*beat,-58.+8.*abs(j-3)+9.*f)*m.scale
					var side = Vector2(8,0)*m.scale
					a.draw_colored_polygon(PackedVector2Array([foot-side,tip,foot+side]),Color(Color("ff962f") if j%2 else Color("fff7a1"),strength))
				a.halo(lamp,a.CREAM,40.,.72*strength)
		"priory":
			var lit = a.world.lit.size()>0
			var glass = p-Vector2(0,178)*m.scale
			var color = Color("ffe292") if lit else Color("7cd8ff")
			a.halo(glass,color,102.*m.scale,.37 if lit else .2)
			for socket_at in [Vector2(-50,-54),Vector2(50,-116)]:
				a.halo(p+socket_at*m.scale,a.GOLD,47.*m.scale,.35+.06*gust)
		"mirror","basin","lamp":
			Helio.light(a,m,lerpf(1.,opacity,1.-smoothstep(70.,180.,hero_offset.length())))
		"minster","chapel","lantern":
			var big = m.name=="minster"
			var h = 294. if big else (170. if m.name=="chapel" else 185.)
			var glass = p-Vector2(0,h)*m.scale
			var intensity = .18+.04*gust+.05*a.world.lit.size()
			a.halo(glass,Color("67dcff"),(168. if big else 83.)*m.scale,intensity)
			a.halo(glass,a.CREAM,(61. if big else 29.)*m.scale,intensity+.07)
			if m.name!="lantern":
				for side in [-1,1]:
					var dx = side*(82. if big else 47.)
					var lamp = p+(World.EAST*dx-Vector2(0,103. if big else 79.))*m.scale
					a.halo(lamp,a.GOLD,62.,.27+.045*gust)
		"mill":
			var hub = p-Vector2(115,308)*m.scale
			var plane = Transform2D(a.world.SOUTH,Vector2.DOWN,hub)
			var sail = fittings.sail
			var spin = .42*t+.087*sin(t*1.6)+p.x*.023
			for i in 4:
				var turn = spin+i*PI*.5
				a.draw_set_transform_matrix(plane*Transform2D(turn,Vector2.ZERO).scaled_local(Vector2.ONE*m.scale))
				a.draw_texture_rect_region(a.HARVEST,sail[0],sail[1],Color(1,1,1,opacity))
			# The axle projects out from the wall. The brass cap and
			# rivets turn with the cloth while the upper rim catches sun.
			a.draw_set_transform_matrix(plane.scaled_local(Vector2.ONE*m.scale))
			a.draw_circle(Vector2.ZERO,17.,Color(a.INK,opacity))
			a.draw_circle(Vector2.ZERO,14.,Color("824635",opacity))
			a.draw_arc(Vector2.ZERO,14.,2.55,5.51,20,Color(a.GOLD,opacity),2.6)
			a.draw_circle(Vector2.ZERO,9.,Color(a.INK,opacity))
			a.draw_circle(Vector2.ZERO,6.,Color(a.BRASS,opacity))
			a.draw_arc(Vector2.ZERO,5.,2.76,4.76,12,Color(a.CREAM,opacity),1.6)
			for j in 4:
				var pin = Vector2.from_angle(spin+j*PI*.5)*11.
				a.draw_circle(pin,1.9,Color(a.GOLD,opacity))
			a.draw_set_transform(Vector2.ZERO)
		"belfry":
			var active = p in a.world.lit
			var pivot = p-Vector2(0,181.)
			var bell = fittings.bell
			var age = t-a.ring_times.get(p,-100.)
			var swing = .72*sin(age*7.2)*exp(-age*.74)+.042*gust
			a.draw_set_transform(pivot,swing,Vector2.ONE*1.27)
			a.draw_texture_rect_region(a.HARVEST,bell[0],bell[1],Color(1,1,1,opacity))
			a.draw_set_transform(Vector2.ZERO)
			var center = pivot+Vector2(0,60).rotated(swing)
			a.halo(center,a.GOLD,105.,(.68 if active else .23)*opacity)
			for i in 3:
				var radius = (age-.36*i)*108.
				if radius>0 and radius<176.:
					a.draw_set_transform(center,0.,Vector2(1.,.51))
					a.ring(Vector2.ZERO,radius,Color(a.CREAM,.82*(1.-radius/176.)),2.)
					a.draw_set_transform(Vector2.ZERO)
			if active:
				for i in 9:
					var light = fposmod(t*.28+i*.381,1.)
					var spark = center+Vector2(33.*sin(i*7.+t*.84),34.-115.*light)
					var glow = sin(light*PI)*opacity
					a.halo(spark,a.GOLD,11.,.4*glow)
					a.diamond(spark,1.8,Color(a.CREAM,glow))
			else:
				var guide = center+Vector2(0,44+3*sin(t*3))
				a.diamond(guide,8,Color(a.INK,opacity))
				a.diamond(guide,6,Color(a.GOLD,opacity))
				a.diamond(guide,3,Color(a.CREAM,opacity))
		"grass":
			if area==World.MEADOW and "flight" in m and m.lit_at==-INF and m.blackened<t:
				pollinator(a,m,t,hero_offset.length(),dt)
			if m.lit_at>-INF:
				var age = t-m.lit_at
				var heat = intensity(age)
				if heat<.01: return
				# Keep the torso readable when the hero runs through the blaze.
				var visibility = smoothstep(13.,61.,hero_offset.length())
				var size = (.47+.12*sin(p.x*3.1))*(.55+.45*visibility)
				var alpha = minf(1.,heat*2.)*(.46+.48*visibility)
				a.magic.stamp(a,"flame",p,age*24+p.x,Vector2(.49,size*heat),0.,alpha)
				for i in 3:
					var f = fposmod(age*1.6+i*.32+p.x*.03,1.)
					var q = p+Vector2(sin(f*6.+p.y)*8.+12.*f,-f*62.)
					a.draw_line(q,q+Vector2(1,3),Color("ffce59",heat*(1.-f)),1.5)
		"altar":
			var active = p in a.world.lit
			var c = a.ICE if active else a.GOLD
			var q = socket(a,m,108.,13.)-Vector2(5,4)-Vector2(0,sin(3*t)*4)
			# Keep the marker and lettering out of the head and shoulders
			# when the shrine is between the player and the camera.
			var clearance = smoothstep(32.,88.,(q-a.hero+Vector2(0,51)).length())
			if clearance<.02: return
			c = Color(c,clearance)
			a.halo(q,c,83.,.51*clearance)
			a.diamond(q,11,Color(a.INK,clearance))
			a.diamond(q,9,c)
			a.diamond(q,7,Color(Color.WHITE if active else a.INK,clearance))
			a.diamond(q,4,c)
			if active:
				# Rays emerge from the spokes of the lit solar wheel.
				for i in 8:
					var v = Vector2.from_angle(PI*.25*i)
					v.y -= v.x*.3
					var pulse = .5+.5*sin(t*2.5+i*PI*.25)
					a.draw_line(q+v*18.,q+v*(25.+pulse*9.),Color(c,.45*pulse*clearance),1.5)
					a.diamond(q+v*26.,1.4,Color(a.CREAM,.77*pulse*clearance))
			elif area!=World.PROLOGUE:
				var caption = q-Vector2(0,37)
				var room = smoothstep(49.,85.,((caption-a.hero+Vector2(0,55))*Vector2(.81,1.)).length())
				a.label(caption,"Light shrine",15,Color(a.CREAM,room*clearance))
		"fire":
			var q = socket(a,m,36.,0.)
			a.halo(q,Color("ff801f"),96.,.41+.065*gust)
			a.magic.stamp(a,"flame",q,t*20+p.x,Vector2(.55,.79))
			# Short-lived sparks lift from the coals into the crosswind.
			for i in 7:
				var life = fposmod(t*(.67+i*.057)+p.x*.06+i*.617,1.)
				var drift = 5.*sin(7.*life+p.y+i*2.)+18.*life*gust
				var spark = q+Vector2(drift+12.*sin(i*4.),-life*(73.+6.*i))
				var heat = (1.-life)*(1.-life)
				var col = Color("ff6726").lerp(a.CREAM,heat)
				a.draw_line(spark,spark+Vector2(-gust,2.+heat),Color(col,1.-life),1.+heat)
		"chest":
			a.halo(socket(a,m,18.,15.),a.GOLD,39.,.4+.12*gust)
			var glint = socket(a,m,39.,15.)-Vector2(0,sin(4*t)*3)
			var shine = smoothstep(.72,1.,sin(t*2.7+p.y))
			a.diamond(glint,7,a.INK)
			a.diamond(glint,5,a.GOLD)
			a.diamond(glint,2,a.CREAM)
			if shine>0.:
				a.halo(glint,a.GOLD,44.,shine*.66)
				a.draw_line(glint-Vector2(16,0)*shine,glint+Vector2(16,0)*shine,Color(a.CREAM,shine),1.)
				a.draw_line(glint-Vector2(0,10)*shine,glint+Vector2(0,10)*shine,Color(a.CREAM,shine),1.)
		"gate":
			if area==a.world.MEADOW:
				if not a.world.unlocked and (p-a.camera).y>161.:
					a.label(p-Vector2(0,68),"Ring all three bells",16,a.CREAM,true)
			elif (p-a.camera).y>163.:
				a.label(p-Vector2(0,56),"Enter" if a.world.unlocked else "Sealed",16,a.CREAM,true)
		"watchman":
			a.halo(socket(a,m,224.,42.)-Vector2(18,12)+Vector2(4,0),a.RED if a.area==1 else a.ICE,28.,.34+.055*gust)
