extends RefCounted

const World = preload("res://exploration.gd")

const Helio = preload("res://heliostat.gd")
const HEADLAND = ["beacon","priory","skiff"]
const CIVIC = ["mirror","lamp","basin","minster","chapel","lantern"]
var rows = {}
# Typed draw data stays beside the gameplay dictionary. The renderer
# reads these fields for every visible root, including untouched grass.
class Tuft:
	var pose: Transform2D
	var rect: Rect2
	var source: Rect2
	var last := -1.
	var elemental := false
	var bend := 0.
	var squash := 0.
	var host: bool
	var flower: bool
	var vigor: float

	func _init(m: Dictionary):
		pose = Transform2D(0.,m.p)
		rect = m.rect
		source = m.source
		vigor = m.vigor
		flower = "flight" in m
		host = flower or "startled" in m

	# Keep the analytic gust in sync with actors.gdshader. Insect perches
	# need this angle on the CPU so their feet follow the exact blade.
	func tilt(t: float,meadow: bool) -> float:
		var p := pose.origin
		if meadow:
			var gust := sin(t*2.35-p.x*.014+p.y*.026)+.34*sin(t*4.3+p.x*.018+p.y*.04)
			return -.11+.138*gust+.52*bend
		var gust := sin(t*2.7-p.x*.014+p.y*.021)+.4*sin(t*5.2-p.x*.032)
		return .105*gust+.045*vigor+.54*bend

	# True when this tuft only needs wind. Keep per-root setup here so
	# the inner loop uses typed fields without any gameplay lookups.
	func draw_wind(canvas: Node2D,sheet: Texture2D,hero: Vector2,now: float,region: int,
			wave: Vector4,bugs: bool,m: Dictionary) -> bool:
		if elemental or flower: return false
		var root := pose.origin
		var d2 := root.distance_squared_to(hero)
		if wave.w<=0. and d2>111.*111. and not host and squash<.001 and absf(bend)<.001:
			# The vertex shader bends distant clumps about the same pivot.
			last = now
			canvas.draw_set_transform_matrix(pose)
			canvas.draw_texture_rect_region(sheet,rect,source,Color(.375,1.,1.))
			return true
		if bend!=0. or squash!=0. or d2<=(111.*111. if host else 56.*56.): return false
		if wave.w>0.:
			var ray := (root-Vector2(wave.x,wave.y))*Vector2(1.,1.754)
			if absf(ray.length()-wave.z)<=56.: return false
		# Quiet perches and roots outside a spell's crest still use the
		# original CPU wind, without running a zero-force spring.
		last = now
		if host and bugs: m.armed = true
		var stem := Vector2(-tilt(now,region==World.MEADOW),1.)
		var axis := World.EAST-stem*World.EAST.y if region==1 else Vector2.RIGHT
		canvas.draw_set_transform_matrix(Transform2D(axis,stem,root))
		canvas.draw_texture_rect_region(sheet,rect,source,Color(.5,1.,1.))
		return true

class Layer:
	var item: Dictionary
	var bounds: Rect2
	var y: float
	var overlap: bool

	func _init(m: Dictionary):
		item = m
		bounds = m.bounds
		y = m.paint_y
		overlap = m.name=="grass" and m.overlap

var cached: Array[Layer] = []
var window = Rect2()
var fuel = {}
var insects = preload("res://insects.gd").new()
var chests = preload("res://chests.gd").new()
var braziers = PackedVector2Array()
var watch_faces = PackedVector2Array()
var burning = []
var next_heat = 0.
const PATCH = 56.
const FIRE_LIMIT = 64
var area = -1
var spans = []
var trees = []
var foundations = []
var depth = preload("res://depth.gd").new()
var ripples = PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
var fittings = {}
var bar_source
var bar_rect

func load_region(world):
	area = world.area
	spans.clear()
	trees.clear()
	foundations.clear()
	fittings.clear()
	var tuft = world.atlas["grass2_7" if area==World.MEADOW else ("grass1_2" if area==1 else "grass0_2")]
	fittings.tuft = Rect2(tuft[0],tuft[1],tuft[2],tuft[3])
	if area==world.MEADOW:
		var b = world.atlas.sail
		fittings.sail=[Rect2(b[4],b[5],b[2],b[3]),Rect2(b[0],b[1],b[2],b[3])]
	for i in world.data.bridges.size():
		var bridge = world.data.bridges[i]
		var at = world.PLANE*Vector2(bridge[0],bridge[2])
		var box = Rect2(at,world.EAST*(bridge[1]-bridge[0])).abs().grow(220.)
		# Standard 300-pixel spans share the first two day meshes.
		spans.append({"p":at,"key":"span%d_%d"%[1 if area==1 else 0,i%2 if area==World.CITY else i],"bounds":box})
	var gate_bars = world.atlas["bars%d"%(1 if area==1 else 0)]
	bar_source = Rect2(gate_bars[0],gate_bars[1],gate_bars[2],gate_bars[3])
	bar_rect = Rect2(Vector2(gate_bars[4],gate_bars[5]),bar_source.size)
	cached.clear()
	rows.clear()
	window = Rect2()
	fuel.clear()
	braziers.clear()
	watch_faces.clear()
	burning.clear()
	next_heat = 0.
	insects.reset()
	var items = []
	var carvings = []
	var covered = {}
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
	for entry in world.data.props:
		var key = entry[0]
		var b = world.atlas[key]
		var point = world.PLANE*Vector2(entry[1],entry[2])
		var size = Vector2(b[2],b[3])
		var dest = Rect2(Vector2(b[4],b[5])*entry[3],size*entry[3])
		var item = {"key":key,"scale":entry[3],"p":point,"k":-4,"name":key.rstrip("0123456789_"),
			"source":Rect2(Vector2(b[0],b[1]),size),"rect":dest,
			"bounds":Rect2(point+dest.position,dest.size).grow(96),
			"bend":0.,"squash":0.,"last":-1.}
		item.height = -dest.position.y
		items.append(item)
		if item.name in ["oak","fir","cypress"]:
			item.crown = World.tree_size(key,item.scale)
			item.rect = Rect2(Vector2(b[4],b[5])*item.crown,size*item.crown)
			item.height = -item.rect.position.y
			# The raw atlas omits the tips of the parallax layers. Allow
			# for a projected fork, taller poplar profile and wind travel.
			var pad = Vector2(98.,57.) if item.name=="oak" else Vector2(41.,22.)
			pad *= item.crown
			item.bounds = Rect2(point+item.rect.position-pad,item.rect.size+2.*pad)
			trees.append(item)
		if item.name in ["minster","priory","chapel","lantern"]: foundations.append(item)
		if item.name=="mill": item.bounds = item.bounds.grow(64)
		if item.name=="fire": braziers.append(point)
		if item.name in ["watchman","rock","pillar"]: carvings.append(item)
		if item.name=="grass":
			# A patch mixes short new growth and older seed heads.
			item.vigor = sin(point.x*.26+point.y*.13)
			# The vault's narrow roots run along a mortar joint. Keep
			# the eastward slope baked into these sprites at every scale.
			if area!=1:
				item.rect.position.y *= 1.+.18*item.vigor
				item.rect.size.y *= 1.+.18*item.vigor
			# The bend is a shear, so only the tips need lateral headroom.
			# Include the worst contact impulse, plus any airborne host.
			var pad = ceilf(item.rect.size.y*.91)+3.
			item.bounds = Rect2(point+item.rect.position,item.rect.size).grow_individual(pad,3.,pad,3.)
			# Light detail only thins overlapping sprays. A fixed world grid
			# prevents density changes as the camera moves. Keep every fuel
			# root, even where an identical tuft already fills the cell.
			var cell = Vector2i((point/Vector2(36,24)).floor())
			item.overlap = cell in covered
			covered[cell] = true
			item.lit_at = -INF
			item.blackened = -INF
			item.damp = -INF
			item.ice = -INF
			item.spread = false
			insects.inhabit(item,area)
			item[&"tuft"] = Tuft.new(item)
			# Fire sprites and insect reactions can rise above the shortest blades.
			item.bounds = item.bounds.expand(point-Vector2(0,81.))
			if "flight" in item: item.bounds = item.bounds.grow(82.)
			var patch = Vector2i((point/PATCH).floor())
			if not patch in fuel: fuel[patch] = []
			fuel[patch].append(item)
	arrange(carvings,world)
	depth.build(items)
	# Keep scenery in permanent projection order. Each row owns an ordered
	# slice of that list. Even a tall facade can be culled by its row bounds.
	items.sort_custom(depth.nearer_last)
	for item in items:
		var y = floori(item.paint_y/144.)
		if not rows.has(y): rows[y] = {"bounds":item.bounds,"items":[],"layers":[]}
		var row = rows[y]
		row.bounds = row.bounds.merge(item.bounds)
		row.items.append(item)
		row.layers.append(Layer.new(item))

# Choose the least repeated nearby carving once, before the camera
# culls anything. Keep the original foot, obstacle and shadow anchors.
func arrange(carvings,world):
	var used = {}
	var palette = "1" if area==1 else "0"
	var standard = "pillar"+palette+"_2"
	var ruin = "pillar"+palette+"_0"
	var guards = carvings.filter(func(m): return m.name=="watchman")
	for item in carvings:
		var choices
		if item.name=="rock":
			var stone = "rock"+palette+"_"
			choices = [stone+"0",stone+"1",stone+"2",stone+"3",stone+"4"]
		elif item.name=="watchman":
			# Paired guards at a gate or minster turn toward each other.
			var folded = false
			for other in guards:
				var offset = world.inverse.basis_xform(other.p-item.p)
				if absf(offset.y)<1. and offset.x<0.: folded = true
			if folded: item.key += "_1"
			# Project the eyes from the two poses in tools/relief.py.
			var turn = 1.19 if folded else .26
			var size = .93 if folded else 1.
			var face = World.SOUTH*cos(turn)-World.EAST*sin(turn)
			item.eyes = item.p+(face*52.*size-Vector2(0,55.+171.*size))*item.scale
			watch_faces.append(item.eyes)
			continue
		elif item.key.ends_with("_1"):
			choices = [item.key,item.key+"_1",item.key+"_2"]
		else:
			if item.key==standard: continue
			choices = [ruin,ruin+"_1",ruin+"_2",ruin+"_3"]
		var best = -1.
		for key in choices:
			var distance = INF
			for p in used.get(key,[]):
				distance = minf(distance,item.p.distance_squared_to(p))
			if distance>best:
				best = distance
				item.key = key
		if not used.has(item.key): used[item.key] = []
		used[item.key].append(item.p)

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
					m[&"tuft"].elemental = true
					m.lit_at = a.clock+r*.002
					m.spread = false
					burning.append(m)
				elif a.world.clear_line(center,m.p):
					if m.lit_at>-INF:
						m.lit_at = -INF
						burning.erase(m)
						a.fx("steam",m.p,a.ICE,.68)
					m[&"tuft"].elemental = true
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
	for row in rows.values():
		if row.bounds.intersects(view):
			for item in row.items:
				if item.bounds.intersects(view): actors.append(item)

func ordered(world,actors: Array,view: Rect2,detail: bool=true):
	if world.area!=area: load_region(world)
	if not window.encloses(view):
		window = view.grow(56.)
		cached.clear()
		for row in rows.values():
			if not row.bounds.intersects(window): continue
			for layer: Layer in row.layers:
				if layer.bounds.intersects(window): cached.append(layer)
	depth.sort_visible(actors)
	var ordered_items := []
	var index := 0
	var count: int = actors.size()
	var next_y: float = actors[0].paint_y if count else INF
	for layer in cached:
		if not layer.bounds.intersects(view): continue
		if not detail and layer.overlap and layer.item.lit_at==-INF: continue
		# Most comparisons have different depth. Only a tied coordinate
		# needs the secondary keys (actual foot height and spawn order).
		while next_y<layer.y or (next_y==layer.y and depth.nearer_last(actors[index],layer.item)):
			ordered_items.append(actors[index])
			index+=1
			next_y = actors[index].paint_y if index<count else INF
		ordered_items.append(layer.item)
	while index<actors.size():
		ordered_items.append(actors[index])
		index+=1
	return ordered_items

# Draw contact on the soil before feet, wildlife and grass are sorted.
# The large projected shadows already live in the region lighting maps.
func root_shadows(a,view):
	var fringe = view.grow(168.)
	for m in trees:
		if not fringe.has_point(m.p): continue
		var radius = 76. if m.name=="oak" else (40. if m.name=="fir" else 32.)
		if area==World.CITY: radius = 30.
		var r = radius*m.scale
		a.draw_set_transform(m.p,0.,Vector2(1.,.42))
		a.halo(Vector2(3,5),Color("130f1d"),r*1.72,.66)
		a.halo(Vector2(0,2),Color("0c0a19"),r,.58)
	a.draw_set_transform(Vector2.ZERO)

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
	root_shadows(a,view)
	for m in foundations:
		if view.intersects(m.bounds):
			a.draw_set_transform_matrix(masonry(m))
			a.draw_mesh(a.scenery[m.name+"_sill"],a.RELIEF)
	for span in spans:
		if view.intersects(span.bounds):
			a.draw_set_transform(span.p)
			a.draw_mesh(a.scenery[span.key],a.RELIEF)
	a.draw_set_transform(Vector2.ZERO)
	if a.gear.detail: preload("res://birds.gd").shadows(a,view)

# Carvings span the east axis. Depth advances south and height stays vertical.
func facade(m):
	return m.name in ["gate","chest","altar","pillar","watchman","fire","rock"]

func masonry(m):
	return Transform2D(World.EAST,Vector2.DOWN,m.p).scaled_local(Vector2.ONE*m.scale)

func socket(a,m,lift,depth):
	return m.p+(a.world.SOUTH*depth-Vector2(0,lift))*m.scale

func roots(a,m,gust):
	# Small sprays grow through the exposed ends of the roots. They
	# belong to the tree, with no separate collision or fuel patch.
	var span = (23. if area==World.CITY else 81.) if m.name=="oak" else 26.
	for side in [-1,1]:
		var phase = sin(m.p.x*.31+side)
		var base = m.p+Vector2(side*span*(.87+.28*phase),span*.18)*m.scale
		var size = Vector2(32.,17.)*(1.+.25*phase)*m.scale
		if area==World.CITY:
			base.y += 6.*m.scale
			size *= .92
		elif m.name!="oak":
			# Short, staggered fans leave some roots exposed on the bank.
			base += Vector2(phase*6.,side*3.)*m.scale
			size *= Vector2(.78,.93+.20*side)
		a.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-gust*.1,1.),base))
		a.draw_texture_rect_region(a.HARVEST if area==World.MEADOW else a.GROVE,
			Rect2(-size*Vector2(.5,.91),size),fittings.tuft,Color(.5,1.,1.))
	a.draw_set_transform(Vector2.ZERO)

# The renderer calls this path directly for any clump that needs CPU
# animation. It also serves the single-prop painter used by the probes.
func active_grass(a,m: Dictionary,p: Vector2,hero_offset: Vector2,t: float):
	var tuft: Tuft = m[&"tuft"]
	var dt := maxf(0.,t-tuft.last)
	tuft.last = t
	var distance := (hero_offset*Vector2(1.,1.43)).length()
	var contact := 1.-smoothstep(8.,56.,distance)
	var lean := clampf(hero_offset.x*.061+a.velocity.x*.002,-1.,1.)*contact
	var wave: Vector4 = a.magic.wave
	if wave.w>0.:
		var ray := (p-Vector2(wave.x,wave.y))*Vector2(1.,1.754)
		var push := wave.w*(1.-smoothstep(8.,56.,absf(ray.length()-wave.z)))
		lean = clampf(lean+ray.normalized().x*push,-1.,1.)
		contact = maxf(contact,.8*push)
	# Springs only run where a foot or a wave has actually moved the blades.
	if contact>0. or tuft.bend!=0. or tuft.squash!=0.:
		tuft.bend = lerpf(tuft.bend,lean,1.-exp(-dt*(19. if contact>.1 else 5.)))
		tuft.squash = lerpf(tuft.squash,contact,1.-exp(-dt*(17. if contact>.1 else 6.)))
		m.bend = tuft.bend
		m.squash = tuft.squash
	var tint := Color(.5,1.,1.)
	var charred := 0.
	var burning_now: bool = m.lit_at>-INF
	tuft.elemental = burning_now or m.blackened>=t or m.ice>=t
	if tuft.elemental:
		if m.blackened>t: charred = smoothstep(0.,2.,m.blackened-t)
		if burning_now: charred = smoothstep(.34,2.,t-m.lit_at)
		tint.g = 1.-charred
		var chill := maxf(0.,m.ice-t)
		tint.b = 1.-.34*smoothstep(0.,.8,chill)*(1.-smoothstep(2.42,2.7,chill))
	var slant := tuft.tilt(t,area==World.MEADOW)*(1.-charred)
	var height := (1.-.53*tuft.squash)*(1.-.78*charred)
	var stem := Vector2(-slant,height)
	var base = World.EAST-stem*World.EAST.y if area==1 else Vector2.RIGHT
	a.draw_set_transform_matrix(Transform2D(base,stem,p))
	a.draw_texture_rect_region(a.HARVEST if area==World.MEADOW else a.GROVE,m.rect,m.source,tint)
	a.draw_set_transform(Vector2.ZERO)
	if tuft.host and not tuft.elemental and a.gear.detail and not a.gear.reduced_motion:
		if "flight" in m: insects.butterfly(a,m,distance,contact,dt,slant,height)
		else: insects.disturb(a,m,distance,contact)
	if burning_now:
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

func paint(a,m,foreground=false):
	var p = m.p
	if m.name=="grass":
		active_grass(a,m,p,p-a.hero,a.clock)
		return
	if m.name=="rail":
		a.draw_set_transform(m.anchor)
		a.draw_mesh(a.scenery[m.key],a.RELIEF)
		a.draw_set_transform(Vector2.ZERO)
		return
	var t = a.clock
	var opacity = 1.
	var gust = sin(t*2.7-p.x*.014+p.y*.021)+.4*sin(t*5.2-p.x*.032)
	if (m.name in CIVIC or m.name in HEADLAND or "crown" in m
			or m.name in ["gate","pillar","watchman","altar","mill","cider"]):
		# Alpha carries the depth tag, never whole-object opacity.
		opacity = a.cover.tag(m.bounds,foreground)
	elif m.name=="chest":
		chests.paint(a,m)
		return
	var measure = foreground and opacity<.99 and m.bounds.intersects(a.cover.region)
	if m.name=="watchman":
		a.halo(m.eyes-Vector2(0,38)*m.scale,a.ICE if a.area==1 else a.GOLD,130.,.21+.023*gust)
	if m.name=="gate":
		a.halo(socket(a,m,283.,0.),a.RED if a.area==1 else a.ICE,100.,.27+.05*gust)
		a.draw_set_transform_matrix(masonry(m))
		if not a.world.unlocked:
			a.draw_texture_rect_region(a.GROVE,bar_rect,bar_source,Color(0.,1.,1.,opacity))
			if measure: a.cover.panel(masonry(m),a.GROVE,bar_rect,bar_source,Color(0,1,1))
		a.draw_set_transform(Vector2.ZERO)
	if m.key in a.facets:
		var bob = m.name=="skiff" and not a.gear.reduced_motion
		var swell = sin(t*1.83+p.x*.03) if bob else 0.
		var sheet = a.HOUSES if m.name=="cider" else a.HARVEST if m.name=="mill" else (a.HEADLAND if m.name in HEADLAND else a.CIVIC)
		var frame = Transform2D(swell*.013,p+Vector2(0,swell*2.7)).scaled_local(Vector2.ONE*m.scale)
		a.draw_set_transform_matrix(frame)
		if measure: a.cover.mesh(frame,a.facets[m.key],sheet)
		a.draw_mesh(a.facets[m.key],sheet,Transform2D.IDENTITY,Color(1.,1.,1.,opacity))
		if m.key in ["priory","lantern1"]:
			a.sound.bells.paint(a,m,frame,measure,opacity)
	elif m.key in a.scenery:
		var frame = masonry(m) if facade(m) else Transform2D(0.,p).scaled_local(m.crown if "crown" in m else Vector2.ONE*m.scale)
		a.draw_set_transform_matrix(frame)
		if measure: a.cover.mesh(frame,a.scenery[m.key],a.RELIEF)
		a.draw_mesh(a.scenery[m.key],a.RELIEF,Transform2D.IDENTITY,Color(1.,1.,1.,opacity))
		# The veil touches the front edge of the opening. The soffit
		# behind it can no longer hide one half of the luminous curtain.
		if m.name=="gate" and a.world.unlocked:
			a.draw_texture_rect_region(a.GROVE,Rect2(-61,-247,122,247),bar_source,Color(1.,1.,0.,opacity))
			if measure: a.cover.panel(frame,a.GROVE,Rect2(-61,-247,122,247),bar_source,Color(1,1,0))
			if not a.gear.reduced_motion:
				for i in 26:
					var u = fposmod(t*(.21+.047*sin(i))+i*.38197,1.)
					var lift = u*237.
					var arch = maxf(0.,(lift-165.)/81.6)
					var dx = (54.-54.*arch*arch)*sin(i*12.+.68*t+u)
					var glint = Color(a.CREAM,sin(u*PI)*a.cover.detail_alpha(a,frame*Vector2(dx,-lift),foreground))
					a.draw_rect(Rect2(roundf(dx),-lift,1.4,2.+i%4),glint)
	else:
		a.draw_set_transform(p)
		a.draw_texture_rect_region(a.HARVEST if area==a.world.MEADOW else a.GROVE,m.rect,m.source,Color(1.,1.,1.,opacity))
	a.draw_set_transform(Vector2.ZERO)
	match m.name:
		"oak","cypress","fir":
			roots(a,m,gust)
		"beacon":
			var lamp = p+Vector2(-81,-497)*m.scale
			var turn_view = clampf((p.x-a.camera.x-a.CENTER.x)/1050.,-.76,.76)
			lamp.x += m.scale*turn_view*(497.*.021-22.*.058)
			var strength = a.cover.detail_alpha(a,lamp,foreground)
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
			# Only dim a luminous face when it actually crosses the figure.
			var focus = p-Vector2(0.,99. if m.name!="basin" else 42.)*m.scale
			var overlap = 1.-smoothstep(24.,67.,focus.distance_to(a.hero-Vector2(0,55)))
			Helio.light(a,m,lerpf(1.,.31,overlap) if foreground else 1.)
		"minster","chapel","lantern":
			if m.key=="lantern1": return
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
		"cider":
			hearth(a,m,foreground)
		"mill":
			var hub = p-Vector2(115,308)*m.scale
			# Keep the axle embedded in the angled west wall.
			var turn_view = clampf((p.x-a.camera.x-a.CENTER.x)/1050.,-.76,.76)
			hub.x += m.scale*turn_view*(308.*.021-21.*.058)
			var plane = Transform2D(a.world.SOUTH,Vector2.DOWN,hub)
			var sail = fittings.sail
			var spin = .42*t+.087*sin(t*1.6)+p.x*.023
			for i in 4:
				var turn = spin+i*PI*.5
				var frame = plane*Transform2D(turn,Vector2.ZERO).scaled_local(Vector2.ONE*m.scale)
				a.draw_set_transform_matrix(frame)
				if measure: a.cover.panel(frame,a.HARVEST,sail[0],sail[1],Color.WHITE)
				a.draw_texture_rect_region(a.HARVEST,sail[0],sail[1],Color(1,1,1,opacity))
			# The axle projects out from the wall. The brass cap and
			# rivets turn with the cloth while the upper rim catches sun.
			a.draw_set_transform_matrix(plane.scaled_local(Vector2.ONE*m.scale))
			opacity = a.cover.detail_alpha(a,hub,foreground)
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
			elif area!=World.PROLOGUE and (area!=World.RILL or a.world.destination==p):
				var caption = q-Vector2(0,37)
				var room = smoothstep(49.,85.,((caption-a.hero+Vector2(0,55))*Vector2(.81,1.)).length())
				a.label(caption,"Light shrine",15,Color(a.CREAM,room*clearance))
		"fire":
			var q = socket(a,m,36.,0.)
			if area==1 and a.gear.detail and not a.gear.reduced_motion: insects.moth(a,q)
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
		"watchman":
			a.halo(m.eyes,a.RED if a.area==1 else a.ICE,28.,.34+.055*gust)

# Flues on the near slope, projected with the same footing and parallax
# as facets.gd. A thin plume drifts along the roof before dispersing.
func hearth(a,m,front):
	if not a.gear.detail or a.gear.reduced_motion: return
	var vent = {"cider0":Vector2(61,-349),"cider1":Vector2(-50,-248),"cider2":Vector2(-46,-366)}[m.key]
	var turn = clampf((m.p.x-a.camera.x-a.CENTER.x)/1050.,-.76,.76)
	var lift = -vent.y-.625*vent.x+1.2578125*76.
	vent.x += turn*(lift*.021+3.77)
	var start = m.p+vent*m.scale
	var screen = start-a.camera
	if screen.y< -4. or screen.y>640.+a.extra.y: return
	var time = a.clock+m.p.x*.027
	var fade = a.cover.detail_alpha(a,start,front)
	for i in 13:
		var u = fposmod(time*.29+i/13.,1.)
		var wind = sin(time*1.6-u*5.7)
		var drift = 5.*sin(time*2.7-u*7.9)+u*(37.+18.*wind)
		var center = start+Vector2(u*drift,-92.*u)*m.scale
		var strength = .135*fade*(1.-u)*(1.-u)*smoothstep(0.,.09,u)
		var r = m.scale*(6.+u*22.)
		a.halo(center,Color("dcd6c7"),r,strength)
		a.halo(center+Vector2(-r*.31,2),Color("fff0da"),r*.6,strength*.76)
