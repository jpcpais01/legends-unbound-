extends RefCounted

const SHEET = preload("res://art/grove.png")
const CHUNK = 384.
var buckets = {}
var area = -1

func bucket(p):
	return Vector2i((p/CHUNK).floor())

func load_region(world):
	area = world.area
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
	var opacity = 1.
	var gust = sin(t*2.7-p.x*.014+p.y*.021)+.4*sin(t*5.2-p.x*.032)
	if m.name=="grass":
		var dt = maxf(0.,t-m.last)
		m.last = t
		var distance = (hero_offset*Vector2(1.,1.43)).length()
		var contact = 1.-smoothstep(8.,56.,distance)
		var lean = clampf(hero_offset.x*.061+a.velocity.x*.002,-1.,1.)*contact
		# Spring back slowly after the supporting foot has passed the clump.
		m.bend = lerpf(m.bend,lean,1.-exp(-dt*(19. if contact>.1 else 5.)))
		m.squash = lerpf(m.squash,contact,1.-exp(-dt*(17. if contact>.1 else 6.)))
		slant = .066*gust+.59*m.bend
		height = 1.-.56*m.squash
	elif m.name=="oak" or m.name=="pillar":
		slant = clampf((p.x-a.camera.x-480.)*.000086,-.059,.059)
		if m.name=="oak": slant += .009*gust
		opacity = lerpf(1.,.14,smoothstep(0.,32.,hero_offset.y))
	elif m.name=="altar" or m.name=="gate":
		opacity = lerpf(1.,.25,smoothstep(0.,32.,hero_offset.y))
	elif m.name=="chest" and p in a.world.opened:
		return
	elif m.name=="gate" and a.world.unlocked:
		for i in 10:
			var u = fposmod(t*.52+i*.1,1.)
			a.halo(p-Vector2(0,24+u*151),a.ICE,95.-u*44.,.36)
			a.magic.stamp(a,"flame",p+Vector2(sin(i*11.+t)*44.,-u*132.),t*18+i,Vector2(.6,1.4),0.,1.-u,a.ICE)
	a.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-slant,height),p))
	a.draw_texture_rect_region(SHEET,m.rect,m.source,Color(1.,1.,1.,opacity))
	a.draw_set_transform(Vector2.ZERO)
	match m.name:
		"altar":
			var active = p in a.world.lit
			var c = a.ICE if active else a.GOLD
			var q = p-Vector2(0,110+sin(3*t)*4)
			a.halo(q,c,83.,.51)
			a.diamond(q,16,a.INK)
			a.diamond(q,14,c)
			a.diamond(q,10,Color.WHITE if active else a.INK)
			a.diamond(q,6,c)
			if not active: a.label(q-Vector2(0,37),"Light shrine",15,a.CREAM)
		"fire":
			var q = p-Vector2(0,36)
			a.halo(q,Color("ff9730"),80.,.31+.054*gust)
			a.magic.stamp(a,"flame",q,t*20+p.x,Vector2(.44,.55))
		"chest":
			a.halo(p-Vector2(0,18),a.GOLD,39.,.4+.12*gust)
			a.diamond(p-Vector2(0,39+sin(4*t)*3),6,a.GOLD)
		"gate":
			a.label(p-Vector2(0,89),"Enter" if a.world.unlocked else "Sealed",18,a.GOLD,true)
