extends RefCounted

const World = preload("res://exploration.gd")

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
		# Both meadow crossings use the 300-pixel day bridge.
		spans.append({"p":at,"key":"span%d_%d"%[1 if area==1 else 0,i],"bounds":box})
	var gate_bars = world.atlas["bars%d"%(1 if area==1 else 0)]
	bar_source = Rect2(gate_bars[0],gate_bars[1],gate_bars[2],gate_bars[3])
	bar_rect = Rect2(Vector2(gate_bars[4],gate_bars[5]),bar_source.size)
	buckets.clear()
	fuel.clear()
	braziers.clear()
	burning.clear()
	next_heat = 0.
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
		if item.name=="mill": item.bounds = item.bounds.grow(64)
		if item.name=="fire": braziers.append(point)
		if item.name=="grass":
			item.lit_at = -INF
			item.blackened = -INF
			item.damp = -INF
			item.ice = -INF
			item.spread = false
			var patch = Vector2i((point/PATCH).floor())
			if not patch in fuel: fuel[patch] = []
			fuel[patch].append(item)
		buckets[id].append(item)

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
	var start = bucket(view.position-Vector2(414,175))
	var stop = bucket(view.end+Vector2(414,720))
	for x in range(start.x,stop.x+1):
		for y in range(start.y,stop.y+1):
			for item in buckets.get(Vector2i(x,y),[]):
				if item.bounds.intersects(view): actors.append(item)

func crossings(a,view):
	if area!=a.area: load_region(a.world)
	for span in spans:
		if view.intersects(span.bounds):
			a.draw_set_transform(span.p)
			a.draw_mesh(a.scenery[span.key],a.RELIEF)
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
	if m.name=="gate": hero_offset.y -= hero_offset.x*a.world.EAST.y
	var t = a.clock
	var slant = 0.
	var height = 1.
	# The grass tint carries burn and frost state to the shader.
	var tint = Color.WHITE
	var opacity = 1.
	var gust = sin(t*2.7-p.x*.014+p.y*.021)+.4*sin(t*5.2-p.x*.032)
	if m.name=="grass":
		var dt = maxf(0.,t-m.last)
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
	elif m.name in ["oak","pillar","watchman","mill","fir","belfry"]:
		opacity = lerpf(1.,.14,smoothstep(0.,32.,hero_offset.y))
	elif m.name=="altar" or m.name=="gate":
		opacity = lerpf(1.,.25,smoothstep(0.,32.,hero_offset.y))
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
			# The mountain road continues physically through the open arch.
			a.draw_texture_rect_region(a.GROVE,Rect2(-61,-246,122,246),bar_source,Color(1.,1.,0.))
		a.draw_set_transform(Vector2.ZERO)
		if a.world.unlocked:
			a.halo(p-Vector2(0,66),a.ICE,147.,.26+.06*gust)
			for i in 23:
				var u = fposmod(t*.32+i*.097,1.)
				var q = p+Vector2(sin(i*12.+t)*66.,-u*205.)
				a.draw_rect(Rect2(q,Vector2(2,4)),Color(a.ICE,1.-u))
	if m.key in a.scenery:
		if facade(m): a.draw_set_transform_matrix(masonry(m))
		else: a.draw_set_transform(p,0.,Vector2.ONE*m.scale)
		a.draw_mesh(a.scenery[m.key],a.RELIEF,Transform2D.IDENTITY,Color(1.,1.,1.,opacity))
	else:
		a.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-slant,height),p))
		a.draw_texture_rect_region(a.HARVEST if area==a.world.MEADOW else a.GROVE,m.rect,m.source,Color(tint,opacity))
	a.draw_set_transform(Vector2.ZERO)
	match m.name:
		"mill":
			var hub = p-Vector2(115,308)*m.scale
			var plane = Transform2D(a.world.SOUTH,Vector2.DOWN,hub)
			var sail = fittings.sail
			for i in 4:
				var turn = .42*t+.087*sin(t*1.6)+p.x*.023+i*PI*.5
				a.draw_set_transform_matrix(plane*Transform2D(turn,Vector2.ZERO).scaled_local(Vector2.ONE*m.scale))
				a.draw_texture_rect_region(a.HARVEST,sail[0],sail[1],Color(1,1,1,opacity))
			a.draw_set_transform(Vector2.ZERO)
			a.draw_circle(hub,13.*m.scale,Color(a.INK,opacity))
			a.draw_circle(hub,9.*m.scale,Color(a.GOLD,opacity))
			a.draw_circle(hub,5.*m.scale,Color(a.BRASS,opacity))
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
			if not active:
				var guide = center+Vector2(0,44+3*sin(t*3))
				a.diamond(guide,8,Color(a.INK,opacity))
				a.diamond(guide,6,Color(a.GOLD,opacity))
				a.diamond(guide,3,Color(a.CREAM,opacity))
		"grass":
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
			a.halo(q,c,83.,.51)
			a.diamond(q,11,a.INK)
			a.diamond(q,9,c)
			a.diamond(q,7,Color.WHITE if active else a.INK)
			a.diamond(q,4,c)
			if not active: a.label(q-Vector2(0,37),"Light shrine",15,a.CREAM)
		"fire":
			var q = socket(a,m,36.,0.)
			a.halo(q,Color("ff801f"),96.,.41+.065*gust)
			a.magic.stamp(a,"flame",q,t*20+p.x,Vector2(.55,.79))
		"chest":
			a.halo(socket(a,m,18.,15.),a.GOLD,39.,.4+.12*gust)
			a.diamond(socket(a,m,39.,15.)-Vector2(0,sin(4*t)*3),6,a.GOLD)
		"gate":
			if area==a.world.MEADOW:
				if not a.world.unlocked and (p-a.camera).y>161.:
					a.label(p-Vector2(0,68),"Ring all three bells",16,a.CREAM,true)
			elif (p-a.camera).y>163.:
				a.label(p-Vector2(0,56),"Enter" if a.world.unlocked else "Sealed",16,a.CREAM,true)
		"watchman":
			a.halo(socket(a,m,224.,42.)-Vector2(18,12)+Vector2(4,0),a.RED if a.area==1 else a.ICE,28.,.34+.055*gust)
