extends RefCounted

# A wall occupies a rectangle in the map's east/south axes. Each vertical
# screen column intersects a different part of that rectangle, including
# the return on the left. Sizes use the same units as the scenery builders:
# half breadth, rear and front relative to the authored pivot.
const World = preload("res://exploration.gd")
const FOOT = {
	"gate":Vector3(166,-58,0),"pillar":Vector3(34,-34,34),
	"watchman":Vector3(51,-34,19),"altar":Vector3(45,-36,36),
	"chest":Vector3(28,-16,16),
	"mill":Vector3(103,-103,103),"minster":Vector3(240,-590,0),
	"chapel":Vector3(118,-340,0),"lantern":Vector3(55,-110,0),
	"mirror":Vector3(36,-32,32),"basin":Vector3(65,-65,65),
	"cider":Vector3(76,-76,76),"priory":Vector3(160,-408,0),"beacon":Vector3(100,-200,0),
	"skiff":Vector3(109,-27,27)
}
const STRIP = 96.
const SLOPE = World.EAST.y
const RISE = World.SOUTH.y-SLOPE*World.SOUTH.x
var columns = {}

static func outline(item,foot):
	item.foot = foot
	item.west = item.p.x-foot.x+World.SOUTH.x*foot.y
	item.east = item.p.x+foot.x+World.SOUTH.x*foot.z
	item.paint_y = item.p.y+(foot.y+foot.z)*.5*World.SOUTH.y
	# Furniture and railings can extend beyond their atlas rectangle.
	var left = Vector2(item.west,item.p.y-SLOPE*foot.x+World.SOUTH.y*foot.y)
	var right = Vector2(item.east,item.p.y+SLOPE*foot.x+World.SOUTH.y*foot.z)
	item.bounds = item.bounds.expand(left).expand(right).expand(left-Vector2(0,item.height)).expand(right-Vector2(0,item.height))

static func section(item,x):
	var d = clampf(x,item.west,item.east)-item.p.x
	var f = item.foot
	var rear = maxf(f.y,(d-f.x)/World.SOUTH.x)
	var front = minf(f.z,(d+f.x)/World.SOUTH.x)
	return item.p.y+SLOPE*d+RISE*(rear+front)*.5

func build(items):
	columns.clear()
	var solids = []
	var after = []
	var incoming = []
	for i in items.size():
		var m = items[i]
		m.order = i
		if m.name in FOOT: outline(m,FOOT[m.name]*m.scale)
		if not m.has("foot"): continue
		after.append([])
		incoming.append(0)
		var j = solids.size()
		for k in j:
			var other = solids[k]
			var low = maxf(other.west,m.west)
			var high = minf(other.east,m.east)
			# Include the deck ends in the ordering graph, even on a
			# long span whose near rail projects clear of a rear pier.
			if low>=high:
				if other.name!="rail" or m.name!="pillar": continue
				var delta = m.p-other.p
				var south = (delta.y-delta.x*SLOPE)/RISE
				if south>=-90. or south< -182.: continue
				if absf(delta.x-World.SOUTH.x*south)>other.deck+45.: continue
				after[j].append(k)
				incoming[k] += 1
				continue
			var x = (low+high)*.5
			var offset = section(m,x)-section(other,x)
			var first = j if offset<0. else k
			var last = k if first==j else j
			after[first].append(last)
			incoming[last] += 1
		solids.append(m)
	# Topological order, with ordinary floor Y as the tie-breaker between
	# independent buildings. Do this once for the whole region so the
	# camera cannot change a pair's order by culling a third object.
	var ordered = []
	for step in solids.size():
		var best = -1
		for i in solids.size():
			if incoming[i]!=0: continue
			if best<0 or solids[i].paint_y<solids[best].paint_y: best = i
		if best<0:
			push_error("Intersecting scenery footprints")
			break
		ordered.append(solids[best])
		incoming[best] = -1
		for j in after[best]: incoming[j] -= 1
	# Only move keys in the runs where a sloping facade reversed the
	# original order. Pool adjacent inversions, keeping a subpixel gap.
	var groups = []
	for m in ordered:
		groups.append(Vector2(m.paint_y,1))
		while groups.size()>1:
			var a = groups[-2]
			var b = groups[-1]
			if a.x/a.y+.01*(a.y+b.y)<b.x/b.y: break
			groups.pop_back()
			groups[-1] = a+b
	var cursor = 0
	for group in groups:
		for i in int(group.y):
			var m = ordered[cursor]
			cursor += 1
			m.paint_y = group.x/group.y+.01*(i-(group.y-1.)*.5)
			var pad = 150. if m.name=="rail" else 0.
			for ix in range(floori((m.west-pad)/STRIP),floori((m.east+pad)/STRIP)+1):
				if not columns.has(ix): columns[ix] = []
				columns[ix].append(m)
	for item in items:
		if not item.has("foot"): item.paint_y = point(item.p)

func point(p: Vector2) -> float:
	var column = columns.get(floori(p.x/STRIP))
	if column==null: return p.y
	var low := -INF
	var high := INF
	for m: Dictionary in column:
		var behind
		if p.x<m.west or p.x>m.east:
			# At the ends of the bridge a hand or foot can still cross
			# the rail even when the actor's pivot is outside its column.
			if m.name!="rail": continue
			var offset = p-m.p
			var south = (offset.y-offset.x*SLOPE)/RISE
			if absf(offset.x-World.SOUTH.x*south)>m.deck or absf(south)>143.: continue
			behind = south<0.
		else: behind = p.y<section(m,p.x)
		if behind:
			high = m.paint_y-.002
			break
		low = m.paint_y+.002
	return clampf(p.y,low,high)

func sort_visible(actors):
	for i in actors.size():
		var m = actors[i]
		if m.k==-4: continue
		m.order = -actors.size()+i
		m.paint_y = point(m.p)
	actors.sort_custom(nearer_last)

static func nearer_last(a: Dictionary,b: Dictionary) -> bool:
	if a.paint_y!=b.paint_y: return a.paint_y<b.paint_y
	# A wall can clamp several feet to the same side of its threshold.
	# Preserve their depth relative to one another before using spawn order.
	if a.p.y!=b.p.y: return a.p.y<b.p.y
	return a.order<b.order
