extends RefCounted

# Lesson indices are saved. Cleared groups, the relic and both fires survive
# a cold launch. An interrupted fight restarts at the preceding milestone.
const ENCOUNTERS = {
	1:[[0,30,0,0]],
	3:[[0,33,-27,12],[0,30,49,-12]],
	5:[[0,29,-42,-23],[0,30,18,33],[0,30,51,-34]],
	7:[[0,46,-46,-22],[1,38,38,32],[2,43,78,-64]]
}
const SUN = Color("ffcb66")
const SEA = Color("76e6de")
const GUIDE = preload("res://herald.gd")
var herald = GUIDE.new()
var read_map = false
var tried = [false,false,false]
var bird = Vector2.INF
var velocity = Vector2.ZERO
var heading = Vector2.RIGHT
var flourish = 0.

func reset():
	bird = Vector2.INF
	read_map = false
	tried.fill(false)
	flourish = 0.
	herald = GUIDE.new()
	velocity = Vector2.ZERO

func travel(a):
	var w = a.world
	var i = w.lesson
	var goal = w.milestones()[i]
	var distance = a.hero.distance_to(goal)
	for chest in w.data.caches:
		if chest in w.opened or a.hero.distance_to(chest)>53.: continue
		var reward = chest==w.data.caches[0]
		if reward and i!=4: continue
		if reward: advance(a,goal,false)
		var slot = 0 if reward else (3 if chest==w.data.caches[1] else 1)
		a.open_chest(chest,slot,1,false)
		return
	if i in ENCOUNTERS:
		if not w.visited.has(i):
			if distance<395.:
				w.visited[i] = true
				for j in ENCOUNTERS[i].size():
					var e = ENCOUNTERS[i][j]
					a.camp_member(goal,Vector2(e[2],e[3]),e[0],e[1],j)
		elif a.mobs.is_empty():
			if i==7:
				a.sound.emit_at("gate",goal)
				a.news = "Dawn Gate stands open"
				a.notice = 2.
			advance(a,a.hero)
	elif i==0 and distance<68.:
		advance(a,goal)
	elif i in [2,6] and distance<65.:
		w.lit.append(goal)
		var wounded = a.hp<a.gear.max_hp()
		a.hp = a.gear.max_hp()
		a.sound.emit_at("shrine",goal,0.,1. if i==2 else 1.12)
		a.news = "Health restored  ·  Checkpoint reached" if wounded else "Checkpoint reached"
		if i==6: a.news = "The beacon burns again"
		a.notice = 2.
		advance(a,goal)
	elif i==8 and distance<56.:
		a.collect_all()
		a.area = 0
		a.reset()
		a.remember_journey()
		a.sound.lesson(9)
		a.news = "Beyond the sea  ·  The Dawnwild"
		a.notice = 3.
		a.started = true
		return
	w.guide(a.hero)

func advance(a,at,persist=true):
	var w = a.world
	a.sound.lesson(w.lesson)
	w.seek_lesson(w.lesson+1,a.hero)
	a.sparks(at-Vector2(0,44),SUN,22)
	a.illuminate(at,SUN,.85)
	flourish = 1.
	tried.fill(false)
	a.remember_journey(persist)

func threat_distance(a):
	var nearest = INF
	for m in a.mobs:
		if m.hp>0: nearest = minf(nearest,m.p.distance_to(a.hero))
	return nearest

func fly(a,dt):
	var w = a.world
	var point = w.waypoint(a.hero,w.route,10)
	var aim = a.hero.direction_to(point)
	var goal = a.hero.move_toward(point,129.)
	# Yield the focus to nearby enemies. Ease the swallow out of sight before
	# the player closes to striking distance, even on a treasure detour.
	var retreat = 1.-smoothstep(215.,305.,threat_distance(a))
	herald.retreat = retreat if bird==Vector2.INF or a.gear.reduced_motion else move_toward(herald.retreat,retreat,4.*dt)
	if w.destination in w.data.shrines and w.destination.distance_to(a.hero)<216.:
		# Fly beside the sun disc, pointing at it instead of crossing the gold.
		var side = -1. if a.hero.x<w.destination.x else 1.
		goal = w.destination+Vector2(79.*side,-59.)
		aim = Vector2(-side,0.)
	elif w.unlocked and w.pinned==Vector2.INF and a.hero.distance_to(w.data.exit)<192.:
		goal = w.data.exit+Vector2(94.,-79.)
	elif goal.distance_to(a.hero)<52.:
		goal += Vector2(44,-40)
	var still = a.gear.reduced_motion
	if bird==Vector2.INF or bird.distance_to(goal)>530.:
		herald.wake.clear()
		bird = goal
		heading = aim if aim.length_squared()>.01 else Vector2.RIGHT
		velocity = Vector2.ZERO
	var drift = Vector2.ZERO if still else herald.drift()
	var delta = goal+aim*drift.x+aim.orthogonal()*drift.y-bird
	# A damped chase takes the chatter out of cell-to-cell path changes.
	# On a detour, turn into the new path before pointing down it again.
	velocity = velocity.lerp((delta*7.).limit_length(425.),1.-exp(-dt*15.))
	bird += velocity*dt
	if not still:
		aim = aim.rotated(-.15*cos(herald.time*1.72)*(1.-herald.cruise))
	if aim==Vector2.ZERO: aim = heading
	var pursuit = smoothstep(42.,86.,delta.length())
	var turn = heading.angle_to(aim.rotated(aim.angle_to(delta)*pursuit))
	heading = heading.rotated(clampf(turn*(1.-exp(-dt*8.)),-dt*8.,dt*8.)).normalized()
	herald.advance(dt,velocity.length(),turn,still,bird,heading)
	flourish = maxf(0.,flourish-1.25*dt)

func marker(a):
	var w = a.world
	if threat_distance(a)<220. and w.pinned==Vector2.INF: return
	var p = w.destination
	if p.distance_to(a.hero)>580.: return
	var t = 0. if a.gear.reduced_motion else a.clock
	a.draw_at(p,0.,Vector2(1.,.51))
	a.halo(Vector2.ZERO,SUN,82.,.27)
	for j in 8:
		var u = j*PI*.25+t*.22
		a.draw_arc(Vector2.ZERO,44.,u,u+.59,12,Color(SUN,.86),2.,true)
		a.diamond(Vector2.from_angle(u-.1)*44.,3.2,a.CREAM)
	a.draw_at(Vector2.ZERO)
	for j in 11:
		var age = fposmod(t*.47+j*.277,1.)
		var q = p+Vector2(39*cos(j*2.4+t*.6),-53.*age)
		a.diamond(q,2.,Color(a.CREAM,sin(age*PI)))

func cue(a):
	var w = a.world
	var near = threat_distance(a)<185.
	var pc = a.keyboard_hints
	if w.pinned!=Vector2.INF:
		return [-1,"The swallow returns after combat"] if threat_distance(a)<250. else [-1,"Follow the swallow to the hidden chest"]
	match w.lesson:
		0:
			if a.started: return [-1,"Follow the golden swallow to the rise"]
			return [3,"Use WASD to follow the swallow" if pc else "Drag the stick to follow the swallow"]
		1: return [0,"Move close and hold J to strike" if pc else "Move close and hold Attack"]
		2:
			if a.hp<a.gear.max_hp(): return [-1,"Approach the shrine to heal"]
			return [-1,"Reach the shrine to set a checkpoint"]
		3:
			if not near and not read_map:
				return [4,"Press M to find hidden chests" if pc else "Tap the map to find hidden chests"]
			if not near: return [-1,"Cross Gull Bridge to Coral Reach"]
			if tried[1] and a.cooldown[1]>0.: return [0,"Keep attacking while your skill recharges"]
			return [1,("Press K for " if pc else "Tap to cast ")+a.Gear.SKILLS[a.gear.equipped[0]]]
		4: return [-1,"Approach the chest at Smuggler’s Rest"]
		5:
			if not near and a.unread:
				return [5,"Open your bag with I to equip Frostbrand" if pc else "Open your bag to equip Frostbrand"]
			if not near: return [-1,"Follow the shore to the Cape"]
			if tried[2] and a.cooldown[2]>0.: return [0,"Finish the fight with your weapon"]
			return [2,("Press L for " if pc else "Tap to cast ")+a.Gear.SUPERS[a.gear.equipped[2]]]
		6: return [-1,"Light the shrine beneath the beacon"]
		7:
			if a.mobs and threat_distance(a)<310.: return [-1,"Step out of red marks before the hit"]
			return [-1,"Face the last guardians in the High Court"]
	return [-1,"Walk through Dawn Gate to the Dawnwild"]

func ribbon(a):
	# Text and touch hints refer to the same input device. The tutorial takes
	# the place of the normal objective, keeping the shrine and path clear.
	if a.notice>0.: return
	var info = cue(a)
	a.draw_objective("%s   ·   %d/%d"%[a.world.location,a.world.lesson+1,a.world.STEPS.size()],info[1])
	var id = info[0]
	if id<0 or a.keyboard_hints: return
	var pos
	var radius
	if id<3:
		pos = a.BUTTONS[id]+a.bottom_right
		radius = a.control_radius(id)+5.
	elif id==3:
		pos = a.STICK+a.bottom_left
		radius = a.STICK_RADIUS+7.
	else:
		pos = Vector2(798+62*(id-4),a.MENU_Y)+a.top_right
		radius = 25.
	var t = 0. if a.gear.reduced_motion else a.clock
	a.ring(pos,radius,a.INK,3.)
	a.ring(pos,radius,Color(SUN,.81+.18*cos(4*t)),1.6)
	a.diamond(pos-Vector2(0,radius),4.,a.CREAM)

func chart(a):
	var w = a.world
	var marked = w.pinned!=Vector2.INF
	var points = w.milestones()
	for i in points.size():
		var p = w.chart_point(points[i])
		var color = a.BRASS if i>w.lesson else (SUN if i==w.lesson else SEA)
		if i==w.lesson:
			a.halo(p,SUN,28.,.65)
			a.ring(p,14.,a.INK,3.)
			a.ring(p,14.,SUN,1.4)
		a.draw_circle(p,11.,a.INK)
		a.ring(p,10.,color,1.6)
		a.label(p,str(i+1),13,color)
	for chest in w.data.caches.slice(1):
		var p = w.chart_point(chest)
		a.diamond(p,9,a.INK)
		a.diamond(p,6,Color("ff9c43") if chest not in w.opened else a.BRASS)
		if chest in w.opened: a.diamond(p,4,a.INK)
		if chest==w.pinned:
			a.ring(p,13,a.INK,4)
			a.ring(p,13,a.CREAM,2)
	var you = w.chart_point(a.hero)
	var f = Vector2.from_angle(a.face)
	a.draw_circle(you,6.,a.INK)
	a.draw_circle(you,4.,SEA)
	a.draw_colored_polygon(PackedVector2Array([you+f*10.,you+f.orthogonal()*3.,you-f.orthogonal()*3.]),Color.WHITE)
	a.label(Vector2(268,94),"The Pilgrim’s Way",18,a.GOLD,true)
	a.label(Vector2(268,120),"%d / 9   ·   "%(w.lesson+1)+w.STEPS[w.lesson],15,a.CREAM)
	a.label(Vector2(268,145),["Saltwind Rise","The Green","Starfall Priory","Coral Reach","Smuggler’s Rest","The Cape","Beacon Hill","The High Court","Dawn Gate"][w.lesson],14,SEA)
	a.label(Vector2(216,496),"●  You",14,SEA)
	a.label(Vector2(480,496),"Tap the ring to return to the trail" if marked else "Tap a treasure to guide the swallow",14)
	a.label(Vector2(728,496),"◆  Treasure",14,Color("ffac60"))
