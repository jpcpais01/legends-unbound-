extends RefCounted

# One baked field drives collision, navigation, wading and the parchment map.
const MEADOW = 2
const CITY = 3
const PROLOGUE = 4
const RILL = 5
const CiderRoad = preload("res://rill.gd")
var hunt = Vector2.INF
const STEPS = ["Follow the swallow","First strike","Light the shrine","Weapon skill","Find Frostbrand",
	"Cape power","Light the beacon","Clear the court","Through the gate"]
# The two quiet tracks off the main pilgrimage have their own map symbols.
# Use stable save keys, independent of the order of lessons and chests.
const SHORE_FINDS = {14:"poppy_fields",15:"windward_bay"}
var lesson = 0
# Author terrain and save points in plan coordinates. Simulation and the
# camera live on the projected plane so stick direction stays screen-relative.
const START = Vector2(480,293)
const SUN_CAST = Vector2(.38,.38)
const EAST = Vector2(1.,-.625)
const SOUTH = Vector2(.8125,.75)
const PLANE = Transform2D(EAST,SOUTH,START-EAST*START.x-SOUTH*START.y)
var inverse := PLANE.affine_inverse()
var pass_at = PLANE*Vector2(3000,650)
var trailhead = PLANE*Vector2(3000,438)
const ORIGIN = Vector2(-416,-336)
const TILE = 16
const SIZE = Vector2i(256,168)
var atlas
var regions
var data = {}
var area = -1
var nav := AStarGrid2D.new()
var pinned = Vector2.INF
var lit = []
var opened = []
var visited = {}
var unlocked = false
var checkpoint = Vector2(480,293)
var destination = Vector2.ZERO
var route = PackedVector2Array()
var location = ""
var last_cell = Vector2i(-1,-1)

# The authored scale anchors the collision grid and the stone tree beds.
# Young orchard trees gain more height, spires grow taller than broadleaf
# crowns. Keep wind, perches and falling leaves in the same local frame.
static func tree_size(key,scale):
	var oak = key.begins_with("oak")
	var rise = (2.05 if oak else 2.45)+.44*(1.-smoothstep(.48,1.,scale))
	return Vector2(2. if oak else 2.18,rise)*scale

func _init():
	var source = JSON.parse_string(FileAccess.get_file_as_string("res://art/wilds.json"))
	atlas = source.atlas
	regions = source.regions
	for path in ["res://art/sunmeads.json","res://art/aurelis.json","res://art/strand.json","res://art/rillhaven.json"]:
		var field = JSON.parse_string(FileAccess.get_file_as_string(path))
		atlas.merge(field.atlas)
		regions.append(field.region)
	for r in regions:
		for key in ["shrines","packs","caches","nodes"]:
			r[key] = r[key].map(func(p): return PLANE*Vector2(p[0],p[1]))
		for key in ["exit","boss"]:
			r[key] = PLANE*Vector2(r[key][0],r[key][1])
	nav.region = Rect2i(Vector2i.ZERO,SIZE)
	nav.cell_size = Vector2.ONE*TILE
	nav.offset = ORIGIN+Vector2.ONE*8
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()

func begin(region,retry):
	pinned = Vector2.INF
	hunt = Vector2.INF
	if not retry or region!=area:
		lesson = 0
		lit.clear()
		opened.clear()
		unlocked = false
		checkpoint = Vector2(480,293)
	visited.clear()
	last_cell = Vector2i(-1,-1)
	if area!=region:
		area = region
		data = regions[area]
		for y in SIZE.y:
			var row = data.grid[y].to_ascii_buffer()
			for x in SIZE.x:
				nav.set_point_solid(Vector2i(x,y),row[x]==48)
		# Older terrain masks covered only a narrow strip at the front
		# of the gate. Reserve the entire 58-unit recess and the two
		# jambs while keeping the centre of the sill a reachable goal.
		if area!=MEADOW:
			var sill = cell(data.exit)
			for i in range(-10,11):
				for j in range(-4,1):
					if j<0 or absi(i)>=4:
						nav.set_point_solid(sill+Vector2i(i,j),true)
	if area==MEADOW: unlocked = true
	guide(checkpoint)

func milestones():
	if area==RILL: return CiderRoad.STOPS.map(func(i): return data.nodes[i])
	return [data.nodes[1],data.packs[0],data.shrines[0],data.packs[1],data.caches[0],
		data.packs[2],data.shrines[1],data.packs[3],data.exit]

func seek_lesson(index,here):
	hunt = Vector2.INF
	var last = milestones().size()-1
	lesson = clampi(index,0,last)
	unlocked = lesson==last
	# Use authored, reachable points. Never write the player's mid-fight
	# position, or place a returning player on the far side of the gate.
	checkpoint = START if lesson==0 else milestones()[lesson-1]
	if checkpoint in data.caches: checkpoint = move(checkpoint,Vector2(0,51))
	if checkpoint in data.shrines: checkpoint = move(checkpoint,Vector2(0,39))
	last_cell = Vector2i(-1,-1)
	# A cleared fight or an incidental milestone does not cancel a detour.
	# begin() clears pins on retry and guide() clears a claimed treasure.
	guide(here)

func track_encounter(hero,mobs):
	# Both opening roads can end a fight well away from its original camp.
	# Follow the nearest survivor. Keep tracking on a detour, but leave the
	# route to the chest alone until the player returns to the main trail.
	var nearest = INF
	var point = Vector2.INF
	for m in mobs:
		if m.hp<=0: continue
		var d = m.p.distance_squared_to(hero)
		if d<nearest:
			nearest = d
			point = m.p
	if point.is_finite() and (not hunt.is_finite() or hunt.distance_to(point)>24.):
		hunt = point
		if not pinned.is_finite(): last_cell = Vector2i(-1,-1)

func threshold(p):
	if area!=MEADOW: return 0.
	# Follow the northern approach, including both sides of Saffron Pass.
	p = inverse*p
	return (1.-smoothstep(130.,540.,absf(p.x-3000.)))*(1.-smoothstep(470.,810.,p.y))

func forecourt():
	# Continue just outside the gate's trigger, facing the same plaza even
	# after a cold launch. The last mirror remains the fallback checkpoint.
	var approach = move(data.exit,data.exit.direction_to(data.boss)*128.)
	return approach if approach.distance_to(data.exit)>60. else data.shrines.back()+Vector2(0,39)

func chart_point(p):
	var middle = PLANE*(ORIGIN+Vector2(SIZE)*TILE*.5)
	return Vector2(480,269)+(p-middle)*.104

func chapter_chart(a,title,steps,treasures):
	var remaining = 0
	for chest in treasures:
		var q = chart_point(chest).round()
		a.chart_treasure(q,chest in opened)
		if chest not in opened: remaining += 1
		if chest==pinned:
			a.ring(q,14.,a.INK,4.)
			a.ring(q,14.,a.CREAM,2.)
	a.chart_player()
	# Keep the checkpoint count in view during a detour, with the actual
	# destination named beneath it. The ring marks the selected treasure.
	var heading = Vector2(273,91)
	a.label(heading,title,19,a.GOLD,true)
	for side in [-1,1]:
		var edge = heading+Vector2(0,17)
		a.draw_line(edge+Vector2(side*7,0),edge+Vector2(side*72,0),a.BRASS)
	a.diamond(heading+Vector2(0,17),3.,a.GOLD)
	a.label(heading+Vector2(0,36),"%d / %d   ·   "%[lesson+1,steps.size()]+steps[lesson],15,a.CREAM)
	var tip = "Tap a chest to take a detour"
	if area==PROLOGUE: tip = "Tap a chest or coin to explore"
	if pinned.is_finite():
		a.label(heading+Vector2(0,58),"Detour  ·  "+place_name(pinned),14,Color("ffac60"))
		tip = "Tap the same mark to return"
	elif area==PROLOGUE:
		a.label(heading+Vector2(0,58),place_name(milestones()[lesson]),14,a.ICE)
	if remaining==0 and not pinned.is_finite():
		if area!=PROLOGUE or SHORE_FINDS.values().all(func(key): return key in a.gear.discoveries):
			tip = "All treasures found"
	a.label(Vector2(231,496),"●  You",14,a.ICE)
	a.label(Vector2(480,496),tip,14)
	a.chart_treasure(Vector2(676,496),remaining==0)
	a.label(Vector2(736,496),"Chests  %d/%d"%[treasures.size()-remaining,treasures.size()],14,Color("ffac60"))

func choose_route(p,here,discoveries={}):
	# A second tap on the same landmark restores automatic guidance.
	var nearest = 23.
	var target = Vector2.INF
	var choices = data.caches+data.shrines
	if area in [PROLOGUE,RILL]:
		choices = data.caches.slice(1) if area==PROLOGUE else data.caches
		if area==PROLOGUE:
			for index in SHORE_FINDS:
				if SHORE_FINDS[index] not in discoveries: choices.append(data.nodes[index])
		if p.distance_to(chart_point(milestones()[lesson]))<16.:
			pinned = Vector2.INF
			last_cell = Vector2i(-1,-1)
			guide(here)
			return true
	for landmark in choices:
		if landmark in opened or landmark in lit: continue
		var distance = p.distance_to(chart_point(landmark))
		if distance<nearest:
			target = landmark
			nearest = distance
	if target==Vector2.INF: return false
	pinned = target if target!=pinned else Vector2.INF
	last_cell = Vector2i(-1,-1)
	guide(here)
	return true

func cell(p: Vector2) -> Vector2i:
	return Vector2i(((inverse*p-ORIGIN)/TILE).floor())

func walkable(p: Vector2) -> bool:
	var id = cell(p)
	return nav.is_in_boundsv(id) and not nav.is_point_solid(id)

func wet(p: Vector2) -> bool:
	var id = cell(p)
	return nav.is_in_boundsv(id) and data.grid[id.y].unicode_at(id.x)==50

func depth_sample(id):
	if not nav.is_in_boundsv(id): return 0.
	if data.has("depth"): return float(data.depth[id.y].unicode_at(id.x)-48)/9.
	# Legacy shorelines span one to three cells. Grade the shelf from
	# ankle-deep beside the sand towards knee-deep at its outer edge.
	if data.grid[id.y][id.x]!="2": return 0.
	for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var neighbor = id+offset
		if nav.is_in_boundsv(neighbor) and data.grid[neighbor.y][neighbor.x]=="1": return .32
	return .76

func water_depth(p):
	# Interpolate at cell centres in plan space. The grid still decides
	# where one can stand, including dry bridge decks above deep channels.
	if not wet(p): return 0.
	var sample_at = (inverse*p-ORIGIN)/TILE-Vector2.ONE*.5
	var corner = Vector2i(sample_at.floor())
	var f = sample_at-Vector2(corner)
	var top = lerpf(depth_sample(corner),depth_sample(corner+Vector2i.RIGHT),f.x)
	var bottom = lerpf(depth_sample(corner+Vector2i.DOWN),depth_sample(corner+Vector2i.ONE),f.x)
	return lerpf(top,bottom,f.y)

func move(p,delta):
	var count = maxi(1,ceili(delta.length()/7.))
	var part = delta/count
	for i in count:
		var next = p+part
		if walkable(next):
			p = next
		else:
			# Slide along a riverbank or a parapet, including on cardinal input.
			var step = inverse.basis_xform(part)
			var along = EAST*step.x
			var across = SOUTH*step.y
			if not along.is_zero_approx() and walkable(p+along): p += along
			elif walkable(p+across): p += across
	return p

func clear_line(p: Vector2,q: Vector2) -> bool:
	var count := ceili(p.distance_to(q)/8.)
	var previous := Vector2i(-1,-1)
	for i in range(1,count+1):
		var id := cell(p.lerp(q,float(i)/count))
		if i>1 and id==previous: continue
		if not nav.is_in_boundsv(id) or nav.is_point_solid(id): return false
		previous = id
	return true

func path(p,q):
	return PLANE*nav.get_point_path(cell(p),cell(q))

func waypoint(p,points,look):
	if points.is_empty(): return p
	for i in range(mini(look,points.size()-1),0,-1):
		if clear_line(p,points[i]): return points[i]
	return points[0]

func place_name(p):
	var closest = INF
	var title = ""
	for i in data.nodes.size():
		var d = p.distance_squared_to(data.nodes[i])
		if d<closest:
			title = data.names[i]
			closest = d
	return title

func guide(p):
	if pinned in opened or pinned in lit:
		pinned = Vector2.INF
		last_cell = Vector2i(-1,-1)
	if cell(p)==last_cell: return
	last_cell = cell(p)
	location = place_name(p)
	if pinned!=Vector2.INF:
		route = path(p,pinned)
		if not route.is_empty():
			destination = pinned
			return
		pinned = Vector2.INF
	if area in [PROLOGUE,RILL]:
		destination = hunt if hunt.is_finite() else milestones()[lesson]
		route = path(p,destination)
	elif lit.size()==data.shrines.size():
		destination = data.exit if unlocked else data.boss
		route = path(p,destination)
	else:
		var shortest = INF
		for shrine in data.shrines:
			if shrine in lit: continue
			var points = path(p,shrine)
			if points.size()<shortest:
				shortest = points.size()
				destination = shrine
				route = points

func task():
	if area==RILL: return CiderRoad.OBJECTIVES[lesson].to_upper()
	if area==PROLOGUE: return STEPS[lesson].to_upper()
	if area==MEADOW: return "TO AURELIS"
	if unlocked: return "ENTER GATE"
	if area==CITY:
		return "SLAY REGENT" if lit.size()==data.shrines.size() else "MIRRORS  %d / 3"%lit.size()
	if lit.size()==data.shrines.size(): return "SLAY KING"
	return "SHRINES  %d / 2"%lit.size()
