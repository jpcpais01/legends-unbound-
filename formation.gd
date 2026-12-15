extends RefCounted

# Screen-space half extents. A Nightwing's wings reach much farther
# sideways than its collision circle, and a staff rises above its owner.
const SIZE = [Vector2(26,42), Vector2(49,34), Vector2(38,57), Vector2(49,65)]
const REACH = [62.,70.,274.,90.]
const STRIP = 256.
var columns = {}

# Only built when entering a region. The silhouettes are soft constraints,
# never extra navigation walls or cover against attacks.
func build(grove):
	columns.clear()
	for row in grove.rows.values():
		for item in row.items:
			if item.name in ["grass","rock","rail"]: continue
			var width = minf(74.,item.rect.size.x*.5)
			if item.name in ["oak","cypress","fir"]: width = 25.
			# Bridge lamps sit on raised stone piers.
			var base = 100. if item.name in ["lamp","fire"] else 10.
			var rect = Rect2(item.p-Vector2(width,item.height),Vector2(width*2.,item.height+base))
			if item.name=="watchman": rect = rect.grow_individual(38.,0.,38.,0.)
			# The moving lid and projecting clasp exceed the old atlas tile.
			if item.name=="chest": rect = Rect2(item.p-Vector2(53,85),Vector2(106,122))
			for i in range(floori((rect.position.x-70.)/STRIP),floori((rect.end.x+70.)/STRIP)+1):
				if not columns.has(i): columns[i] = []
				columns[i].append(rect)

func scenery(p: Vector2,k: int) -> float:
	var size = SIZE[k]
	var center = p-Vector2(0,45)
	var cost = 0.
	for rect in columns.get(floori(p.x/STRIP),[]):
		var d = (center-rect.get_center()).abs()-rect.size*.5
		if d.x<size.x and d.y<size.y:
			cost += minf(size.x-d.x,size.y-d.y)
	return cost

func spawn(a,center: Vector2,offset: Vector2,k: int,guard: bool) -> Vector2:
	# Prefer the authored side of camp, then fan out on reachable ground.
	var best = INF
	var point = center
	var preferred = center+offset
	var size = SIZE[k]
	# Leave one sentry on the inner perimeter in undisturbed camps.
	var inner = guard and (not a.started or a.hero.distance_to(center)>210.)
	for i in (13 if inner else 37):
		var p = preferred
		if i>0:
			var r = [68.,112.,159.][(i-1)/12]
			p = center+Vector2.from_angle(offset.angle()+i*TAU/12.+r*.007)*Vector2(r,r*.72)
		if not a.world.walkable(p): continue
		var cost = p.distance_to(preferred)*.19+scenery(p,k)*3.
		if a.started and k<2 and p.distance_squared_to(a.hero)<263.*263.:
			cost += scenery(p.move_toward(a.hero,38.),k)*2.
		var d_hero = p-a.hero
		var gap = d_hero.abs()/(size+Vector2(60,77))
		if a.started:
			cost += maxf(0.,1.-maxf(gap.x,gap.y))*180.
			# Keep the approach clear of the plume and the blade. Leave
			# space for the objective at the foot of the screen.
			if absf(d_hero.y)<154.: cost += maxf(0.,size.x+43.-absf(d_hero.x))
			if absf(d_hero.x)<158. and d_hero.y>166. and d_hero.y<302.: cost += 40.
			# The first lesson should begin in sword range when the knight
			# is already at the marker, including approaches from due south.
			if a.area==a.world.PROLOGUE and a.world.lesson==1 and not inner:
				cost += maxf(0.,d_hero.length()-a.REACH[0])*.42
		elif d_hero.length()<55.: cost += 45.
		for other in a.mobs:
			if other.hp<=0 or p.distance_squared_to(other.p)>210.*210.: continue
			var d = (p-other.p).abs()
			var span = size+SIZE[other.k]+Vector2(33,24)
			var separation = d/span
			cost += maxf(0.,1.-maxf(separation.x,separation.y))*135.
			# Break up matching rows, especially pairs of identical creatures.
			if k==other.k: cost += maxf(0.,50.-d.y)*.65
			cost += maxf(0.,size.x-d.x)*.5
		if cost>=best or not a.world.clear_line(center,p): continue
		best = cost
		point = p
		if best==0.: break
	return point

# Pick a reachable flank, keeping it until the next navigation refresh.
# In tight spaces fall back to the original direct approach.
func flank(a,m) -> Vector2:
	var preferred = m.p-a.hero
	var best = INF
	var slot = Vector2.ZERO
	for side in [-1,1]:
		for slope in [-.76,0.,.76]:
			var offset = Vector2(side,slope).normalized()*(REACH[m.k]-4.)
			var p = a.hero+offset
			var cost = preferred.distance_to(offset)+scenery(p,m.k)*2.7
			if m.slot==offset: cost -= 24.
			for other in a.mobs:
				if is_same(m,other) or other.hp<=0: continue
				var at = other.p
				if other.awake and other.slot!=Vector2.ZERO and other.p.distance_squared_to(a.hero)<155.*155.:
					at = a.hero+other.slot
				var gap = SIZE[m.k]+SIZE[other.k]
				var d = (p-at).abs()/gap
				cost += maxf(0.,1.-maxf(d.x,d.y))*215.
			if cost>=best or not a.world.clear_line(a.hero,p) or not a.world.clear_line(m.p,p): continue
			best = cost
			slot = offset
	return slot

# Round the knight instead of taking a shortcut through the cape when
# changing sides. Keep the steering tangent until the destination opens up.
func course(m,hero: Vector2) -> Vector2:
	var delta = m.p-hero
	var v = m.p.direction_to(hero+m.slot)
	if m.slot==Vector2.ZERO or delta.is_zero_approx(): return v
	var radius = REACH[m.k]-10.
	if delta.dot(v)>=0. or absf(delta.cross(v))>radius: return v
	var angle = asin(minf(1.,radius/delta.length()))
	return -delta.normalized().rotated(angle if delta.cross(v)<0. else -angle)
