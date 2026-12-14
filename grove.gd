extends RefCounted

const SHEET = preload("res://art/grove.png")
const CHUNK = 384.
var buckets = {}
var area = -1
var bar_source
var bar_rect

func bucket(p):
	return Vector2i((p/CHUNK).floor())

func load_region(world):
	area = world.area
	var gate_bars = world.atlas["bars%d"%area]
	bar_source = Rect2(gate_bars[0],gate_bars[1],gate_bars[2],gate_bars[3])
	bar_rect = Rect2(Vector2(gate_bars[4],gate_bars[5]),bar_source.size)
	buckets.clear()
	for entry in world.data.props:
		var key = entry[0]
		var b = world.atlas[key]
		var point = Vector2(entry[1],entry[2])
		var id = bucket(point)
		if not id in buckets: buckets[id] = []
		var size = Vector2(b[2],b[3])
		var dest = Rect2(Vector2(b[4],b[5])*entry[3],size*entry[3])
		var item = {"p":point,"k":-4,"name":key.rstrip("0123456789_"),
			"source":Rect2(Vector2(b[0],b[1]),size),"rect":dest,
			"bounds":Rect2(point+dest.position,dest.size).grow(24),
			"bend":0.,"squash":0.,"last":-1.}
		buckets[id].append(item)

func gather(world,actors,view):
	if world.area!=area: load_region(world)
	var start = bucket(view.position-Vector2(305,64))
	var stop = bucket(view.end+Vector2(305,480))
	for x in range(start.x,stop.x+1):
		for y in range(start.y,stop.y+1):
			for item in buckets.get(Vector2i(x,y),[]):
				if item.bounds.intersects(view): actors.append(item)

func paint(a,m):
	var p = m.p
	var hero_offset = p-a.hero
	var t = a.clock
	var slant = 0.
	var height = 1.
	# Red tags animated foliage and blue tags the portal in the grove shader.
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
		slant = .066*gust+.59*m.bend
		height = 1.-.56*m.squash
	elif m.name in ["oak","pillar","watchman"]:
		slant = clampf((p.x-a.camera.x-480.)*.000086,-.059,.059)
		if m.name=="oak":
			slant += .008*gust
			tint.r = .5
		opacity = lerpf(1.,.14,smoothstep(0.,32.,hero_offset.y))
	elif m.name=="altar" or m.name=="gate":
		opacity = lerpf(1.,.25,smoothstep(0.,32.,hero_offset.y))
	elif m.name=="chest" and p in a.world.opened:
		return
	if m.name=="watchman":
		a.halo(p-Vector2(0,241),a.ICE if a.area else a.GOLD,130.,.21+.023*gust)
	if m.name=="gate":
		a.halo(p-Vector2(0,283),a.RED if a.area else a.ICE,100.,.27+.05*gust)
		a.draw_set_transform(p)
		if a.world.unlocked:
			a.draw_texture_rect_region(SHEET,Rect2(-61,-246,122,246),m.source,Color(1.,1.,0.))
		else:
			a.draw_texture_rect_region(SHEET,bar_rect,bar_source,Color(1.,1.,1.,opacity))
		a.draw_set_transform(Vector2.ZERO)
		if a.world.unlocked:
			a.halo(p-Vector2(0,66),a.ICE,147.,.26+.06*gust)
			for i in 23:
				var u = fposmod(t*.32+i*.097,1.)
				var q = p+Vector2(sin(i*12.+t)*66.,-u*205.)
				a.draw_rect(Rect2(q,Vector2(2,4)),Color(a.ICE,1.-u))
	a.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-slant,height),p))
	a.draw_texture_rect_region(SHEET,m.rect,m.source,Color(tint,opacity))
	a.draw_set_transform(Vector2.ZERO)
	match m.name:
		"altar":
			var active = p in a.world.lit
			var c = a.ICE if active else a.GOLD
			var q = p-Vector2(0,110+sin(3*t)*4)
			a.halo(q,c,83.,.51)
			a.diamond(q,11,a.INK)
			a.diamond(q,9,c)
			a.diamond(q,7,Color.WHITE if active else a.INK)
			a.diamond(q,4,c)
			if not active: a.label(q-Vector2(0,37),"Light shrine",15,a.CREAM)
		"fire":
			var q = p-Vector2(0,36)
			a.halo(q,Color("ff801f"),96.,.41+.065*gust)
			a.magic.stamp(a,"flame",q,t*20+p.x,Vector2(.55,.79))
		"chest":
			a.halo(p-Vector2(0,18),a.GOLD,39.,.4+.12*gust)
			a.diamond(p-Vector2(0,39+sin(4*t)*3),6,a.GOLD)
		"gate":
			if (p-a.camera).y>163.:
				a.label(p-Vector2(0,56),"Enter" if a.world.unlocked else "Sealed",16,a.CREAM,true)
		"watchman":
			a.halo(p-Vector2(-4,222),a.RED if a.area else a.ICE,28.,.34+.055*gust)
