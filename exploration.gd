extends RefCounted

# One baked field drives collision, navigation, wading and the parchment map.
const MEADOW = 2
# Author terrain and save points in plan coordinates. Simulation and the
# camera live on the projected plane so stick direction stays screen-relative.
const START = Vector2(480,293)
const EAST = Vector2(1.,-.625)
const SOUTH = Vector2(.8125,.75)
const PLANE = Transform2D(EAST,SOUTH,START-EAST*START.x-SOUTH*START.y)
var inverse = PLANE.affine_inverse()
var pass_at = PLANE*Vector2(3000,650)
var trailhead = PLANE*Vector2(3000,438)
const ORIGIN = Vector2(-416,-336)
const TILE = 16
const SIZE = Vector2i(256,168)
var atlas
var regions
var data = {}
var area = -1
var nav = AStarGrid2D.new()
var chart
var chart_image
var lit = []
var opened = []
var visited = {}
var unlocked = false
var checkpoint = Vector2(480,293)
var destination = Vector2.ZERO
var route = PackedVector2Array()
var location = ""
var last_cell = Vector2i(-1,-1)

func _init():
	var source = JSON.parse_string(FileAccess.get_file_as_string("res://art/wilds.json"))
	atlas = source.atlas
	regions = source.regions
	var meadow = JSON.parse_string(FileAccess.get_file_as_string("res://art/sunmeads.json"))
	atlas.merge(meadow.atlas)
	regions.append(meadow.region)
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

func begin(region,retry,defer_upload=false):
	if not retry or region!=area:
		lit.clear()
		opened.clear()
		unlocked = false
		checkpoint = Vector2(480,293)
	visited.clear()
	last_cell = Vector2i(-1,-1)
	if area!=region:
		area = region
		data = regions[area]
		var paper = Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGB8)
		var sea = Color("12212d")
		var ground = [Color("70593e"),Color("514350"),Color("b38a3f")][area]
		var sand = Color("cda76b")
		var moss = [Color("414534"),Color("302e40"),Color("607038")][area]
		for y in SIZE.y:
			var row = data.grid[y].to_ascii_buffer()
			for x in SIZE.x:
				var kind = row[x]-48
				nav.set_point_solid(Vector2i(x,y),kind==0)
				var noise = sin(x*.23+y*.08)*cos(y*.32)+.41*sin(y*13.+x*3.1)
				var ink = sea
				if kind>0:
					ink = ground.lerp(moss,.45+.37*noise)
					if area==MEADOW and x>190 and y<61: ink = Color("9ab6c5")
					if kind==2: ink = Color("346368")
					if x>0 and (row[x-1]==48 or (y>0 and data.grid[y-1][x]=="0")):
						ink = ink.lerp(sand,.54)
				elif y>1 and data.grid[y-1][x]!="0":
					ink = Color("091320")
				paper.set_pixel(x,y,ink*(1.+.055*noise))
		chart_image = paper
		if not defer_upload: upload_chart()
	if area==MEADOW: pass_gate(lit.size()==data.shrines.size())
	guide(checkpoint)

func frost(p):
	p = inverse*p
	return smoothstep(2430.,2790.,p.x)*(1.-smoothstep(460.,765.,p.y)) if area==MEADOW else 0.

func pass_gate(open):
	unlocked = open
	last_cell = Vector2i(-1,-1)
	for i in range(-2,3):
		nav.set_point_solid(cell(pass_at)+Vector2i(i,0),not open)

func upload_chart():
	chart = ImageTexture.create_from_image(chart_image)
	chart_image = null

func cell(p):
	return Vector2i(((inverse*p-ORIGIN)/TILE).floor())

func walkable(p):
	var id = cell(p)
	return nav.is_in_boundsv(id) and not nav.is_point_solid(id)

func wet(p):
	var id = cell(p)
	return nav.is_in_boundsv(id) and data.grid[id.y][id.x]=="2"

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

func clear_line(p,q):
	var count = ceili(p.distance_to(q)/8.)
	for i in range(1,count+1):
		if not walkable(p.lerp(q,float(i)/count)): return false
	return true

func path(p,q):
	return PLANE*nav.get_point_path(cell(p),cell(q))

func waypoint(p,points,look):
	if points.is_empty(): return p
	for i in range(mini(look,points.size()-1),0,-1):
		if clear_line(p,points[i]): return points[i]
	return points[0]

func guide(p):
	if cell(p)==last_cell: return
	last_cell = cell(p)
	var closest = INF
	for i in data.nodes.size():
		var d = p.distance_squared_to(data.nodes[i])
		if d<closest:
			location = data.names[i]
			closest = d
	if lit.size()==data.shrines.size():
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
	if area==MEADOW:
		if not unlocked: return "BELLS  %d / 3"%lit.size()
		return "NORTH ROAD" if location=="Frostmarch" else "TO THE PASS"
	if unlocked: return "ENTER GATE"
	if lit.size()==data.shrines.size(): return "SLAY KING"
	return "SHRINES  %d / 2"%lit.size()
