extends RefCounted

# Lesson indices are saved. Cleared groups, the relic and both fires survive
# a cold launch. An interrupted fight restarts at the preceding milestone.
const ENCOUNTERS = {
	1:[[0,39,0,0]],
	3:[[0,42,-40,29],[0,38,50,-32]],
	5:[[0,38,-62,-23],[0,39,12,48],[0,38,72,-34]],
	7:[[0,72,-63,36],[1,49,64,5],[2,60,32,-97]]
}
const SUN = Color("ffcb66")
const SEA = Color("76e6de")
const GUIDE = preload("res://herald.gd")
const Residents = preload("res://residents.gd")
var herald = GUIDE.new()
var read_map = false
var tried = [false,false,false]
var bird = Vector2.INF
var velocity = Vector2.ZERO
var heading = Vector2.RIGHT
var flourish = 0.

enum Flight { LEAD, LAND, REST, LAUNCH }
var flight := Flight.LEAD
var flight_age := 0.
var waiting := 0.
var stay_at := Vector2.INF
var approach := Vector2.ZERO
var route_target := Vector2.INF
var seat := Vector2.ZERO
var boughs := []
var branch := {}
var planted := false
var lift_start := 0.
var call_after := 0.

func reset():
	change_flight(Flight.LEAD)
	waiting = 0.
	route_target = Vector2.INF
	planted = false
	boughs.clear()
	branch = {}
	call_after = 0.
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
	find_coins(a)
	# A chest and its lesson normally save together. If an imported save
	# already has the open lid, continue without granting a second sword.
	if i==4 and goal in w.opened:
		advance(a,goal)
		return
	for chest in w.data.caches:
		if chest in w.opened or a.hero.distance_to(chest)>53.: continue
		var reward = chest==w.data.caches[0]
		if reward and i!=4: continue
		if reward: advance(a,goal,false)
		var slot = 0 if reward else (3 if chest==w.data.caches[1] else 1)
		a.open_chest(chest,slot,1,false)
		# A runner can reach the cape before the pickup notice clears.
		if reward and a.gear.equipped[0]!=a.Gear.Weapon.FROSTBRAND:
			a.news += "  ·  Press I to equip" if a.keyboard_hints else "  ·  Equip in your bag"
		return
	if i in ENCOUNTERS:
		if not w.visited.has(i):
			# A pin past the cape should not wake the camp across the
			# flowers. A direct approach still meets the sentries.
			if distance<(270. if w.pinned.is_finite() else 390.):
				w.visited[i] = true
				for j in ENCOUNTERS[i].size():
					var e = ENCOUNTERS[i][j]
					a.camp_member(goal,Vector2(e[2],e[3]),e[0],e[1],j)
					a.mobs.back().wait = 1.65 if i==1 else .78+.36*j
		elif a.mobs.is_empty():
			if i==7:
				a.sound.emit_at("gate",goal)
				a.news = "The road to Rillhaven is open" if a.gear.traveler else "Dawn Gate stands open"
				a.notice = 2.
			advance(a,a.hero)
		w.track_encounter(a.hero,a.mobs)
	elif i==0 and distance<68.:
		advance(a,goal)
	elif i in [2,6] and distance<65.:
		if goal not in w.lit: w.lit.append(goal)
		var wounded = a.hp<a.gear.max_hp()
		a.hp = a.gear.max_hp()
		a.sound.emit_at("shrine",goal,0.,1. if i==2 else 1.12)
		a.news = "Healed  ·  Checkpoint saved" if wounded else "Starfall Priory  ·  Checkpoint saved"
		if i==2 and not Residents.marked(a,"finn",Residents.HELPED):
			a.news = "Checkpoint saved  ·  Finn needs a courier"
		elif i==6:
			a.news = "Beacon lit  ·  Noll trades by the tower"
			if Residents.has_delivery(a,"noll"): a.news = "Beacon lit  ·  Give Noll the letter at the tower"
		a.notice = 1.8 if i==2 else 2.2
		advance(a,goal)
	elif i==8 and distance<56.:
		a.cross_into(w.RILL if a.gear.traveler else 0)
		a.sound.lesson(9)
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

func find_coins(a):
	var w = a.world
	for index in w.SHORE_FINDS:
		var key = w.SHORE_FINDS[index]
		if key in a.gear.discoveries: continue
		var p = w.data.nodes[index]
		if a.hero.distance_squared_to(p)>60.*60. or not w.clear_line(a.hero,p): continue
		a.gear.discoveries[key] = true
		a.award_coins(3)
		a.gear.save()
		if w.pinned==p:
			w.pinned = Vector2.INF
			w.last_cell = Vector2i(-1,-1)
		a.sound.emit_at("shine",p,-5.,1.24)
		a.sparks(p-Vector2(0,20),SUN,12)
		a.news = "A purse among the poppies" if index==14 else "A sailor’s purse in the sand"
		a.notice = 1.8
		flourish = 1.

func threat_distance(a):
	var nearest = INF
	for m in a.mobs:
		if m.hp>0: nearest = minf(nearest,m.p.distance_to(a.hero))
	return nearest

func plant_branches(a):
	planted = true
	if a is Dictionary and not a.has("grove"): return
	# Permanent low forks, on the side facing the path. Use the same
	# branch geometry, wind and depth anchor as the local shore birds.
	for tree in a.grove.trees:
		var oak: bool = tree.name=="oak"
		var side := 1.
		var best := INF
		for node in a.world.data.nodes:
			var d: float = tree.p.distance_squared_to(node)
			if d<best:
				best = d
				side = 1. if node.x>=tree.p.x else -1.
		var span: float = (55. if oak else 33.)*tree.crown.x
		var lift: float = clampf((62. if oak else 55.)*tree.crown.y,103.,137.)
		var root: Vector2 = tree.p-Vector2(0,lift*.69)
		boughs.append({"tree":tree,"root":root,"phase":tree.p.x*.17,
				"home":tree.p+Vector2(side*span,4.),"lift":lift+4.})

func gather(a,actors,view):
	if not planted: return
	var box: Rect2 = view.grow(32.)
	for b in boughs:
		if box.has_point(b.home-Vector2(0,b.lift)) or box.has_point(b.root):
			actors.append({"k":-14,"p":b.tree.p+Vector2(0,.1),"b":b})

func pick_seat(a,aim: Vector2,goal: Vector2) -> bool:
	branch = {}
	var best := INF
	for b in boughs:
		var pos: Vector2 = b.home-Vector2(0,b.lift)
		var offset: Vector2 = pos-a.hero
		# A perch must stay close, visible and on the way to the objective.
		if offset.y>117. or offset.y< -168. or offset.length()>232. or offset.dot(aim)<12.: continue
		if offset.distance_to(Vector2(0,-52))<76.: continue
		var score: float = pos.distance_squared_to(goal-Vector2(0,39.))
		if score>=best or score>238.*238.: continue
		best = score
		branch = b
	if branch:
		seat = branch.home
		herald.support = branch.lift
		return true
	# Beach and bridge landings need dry footing, away from the player,
	# potions and destination markers. Prefer the leading side of the path.
	var world = a.world
	for reach in [112.,91.,133.,77.]:
		for offset in [.22,-.22,.0,.48,-.48]:
			var p: Vector2 = a.hero+aim.rotated(offset)*reach
			if p.y-a.hero.y>117. or p.distance_to(a.hero-Vector2(0,47))<64.: continue
			if not world.walkable(p) or world.wet(p) or not world.clear_line(a.hero,p): continue
			if p.distance_to(world.destination)<54.: continue
			var clear := true
			if not (a is Dictionary) or a.has("potions"):
				for bottle in a.potions.bottles:
					if p.distance_to(bottle.p)<46.: clear=false
			if not clear: continue
			seat = p
			herald.support = 0.
			return true
	return false

func change_flight(next: Flight):
	flight = next
	flight_age = 0.

func guide_call(a,flutter):
	if a is Dictionary and not a.has("sound"): return
	if a.clock<call_after or herald.retreat>.01: return
	a.sound.bird_call(bird,flutter,true)
	call_after = a.clock+(2. if flutter else 1.)

func fly(a,dt):
	var w = a.world
	if not planted: plant_branches(a)
	var point: Vector2 = w.waypoint(a.hero,w.route,10)
	var aim: Vector2 = a.hero.direction_to(point)
	if aim==Vector2.ZERO: aim = heading
	var goal: Vector2 = a.hero.move_toward(point,129.)
	var reduced: bool = a.gear.reduced_motion
	var threat: float = 1.-smoothstep(215.,305.,threat_distance(a))
	herald.retreat = threat if bird==Vector2.INF or reduced else move_toward(herald.retreat,threat,4.*dt)
	var marker := false
	if w.destination in w.data.shrines and w.destination.distance_to(a.hero)<216.:
		var side = -1. if a.hero.x<w.destination.x else 1.
		goal = w.destination+Vector2(79.*side,-59.)
		aim = Vector2(-side,0.)
		marker = true
	elif w.unlocked and w.pinned==Vector2.INF and a.hero.distance_to(w.data.exit)<192.:
		goal = w.data.exit+Vector2(94.,-79.)
		marker = true
	elif goal.distance_to(a.hero)<52.:
		goal += Vector2(44,-40)
	if bird==Vector2.INF or bird.distance_to(goal)>530.:
		herald.wake.clear()
		herald.tuck = 0.
		herald.toe = 0.
		branch = {}
		bird = goal
		heading = aim
		velocity = Vector2.ZERO
		change_flight(Flight.LEAD)
		herald.settle = 0.
		herald.support = 0.
		stay_at = a.hero
		waiting = 0.
	var move: bool = a.hero.distance_squared_to(stay_at)>3.*3.
	var redirect: bool = route_target!=w.destination or marker or threat>.01
	route_target = w.destination
	if move or redirect:
		stay_at = a.hero
		waiting = 0.
		if flight in [Flight.LAND,Flight.REST]:
			if flight==Flight.REST: guide_call(a,true)
			lift_start = herald.settle
			change_flight(Flight.LAUNCH)
	else: waiting += dt
	if flight==Flight.LEAD and waiting>1.18:
		if pick_seat(a,aim,goal):
			change_flight(Flight.LAND)
			approach = bird
		else: waiting = .35
	flight_age += dt
	var old: Vector2 = bird
	herald.brake = 0.
	herald.thrust = 0.
	if flight in [Flight.LAND,Flight.REST]:
		var perch := seat
		if branch: perch += a.roosts.sway(a,branch)
		if flight==Flight.LAND:
			var u := minf(1.,flight_age/(.72 if not branch else .94))
			var arc := 0. if reduced else 17.*sin(PI*u)*sin(PI*u)
			bird = approach.lerp(perch,smoothstep(0.,1.,u))+aim.orthogonal()*arc
			herald.settle = smoothstep(.10,.93,u)
			herald.brake = smoothstep(.17,.61,u)
			var travel_dir: Vector2 = perch-Vector2(0,herald.support+8.)-approach+Vector2(0,55.)
			if travel_dir.length_squared()>45.*45.:
				aim = aim.rotated(aim.angle_to(travel_dir)*(1.-smoothstep(.48,.97,u)))
			if u>=1.:
				change_flight(Flight.REST)
				guide_call(a,false)
		else:
			bird = perch
			herald.brake = 1.-smoothstep(0.,.26,flight_age)
		velocity = (bird-old)/dt if dt>0. else Vector2.ZERO
	else:
		var drift: Vector2 = Vector2.ZERO if reduced else herald.drift()
		if flight==Flight.LAUNCH:
			var u := minf(1.,flight_age/.41)
			herald.settle = lift_start*(1.-smoothstep(0.,1.,u))
			herald.thrust = 1.-smoothstep(.44,1.,u)
			if u>=1.:
				change_flight(Flight.LEAD)
				branch = {}
				herald.support = 0.
		var delta: Vector2 = goal+aim*drift.x+aim.orthogonal()*drift.y-bird
		var jump := smoothstep(.0,.11,flight_age) if flight==Flight.LAUNCH else 1.
		velocity = velocity.lerp((delta*7.).limit_length(425.*jump),1.-exp(-dt*15.))
		bird += velocity*dt
		if not reduced: aim = aim.rotated(-.15*cos(herald.time*1.72)*(1.-herald.cruise))
		var pursuit = smoothstep(42.,86.,delta.length())
		aim = aim.rotated(aim.angle_to(delta)*pursuit)
	var turn = heading.angle_to(aim)
	heading = heading.rotated(clampf(turn*(1.-exp(-dt*8.)),-dt*8.,dt*8.)).normalized()
	herald.advance(dt,velocity.length(),turn,reduced,bird,heading)
	flourish = maxf(0.,flourish-1.25*dt)

func coin(a,p,r):
	a.draw_circle(p,r+1.5,a.INK)
	a.draw_circle(p,r,Color("d37b2b"))
	a.draw_circle(p-Vector2(0,1.5),r-.5,SUN)
	a.ring(p-Vector2(0,1.5),r*.72,Color("a25b22"),1.25)
	a.diamond(p-Vector2(0,1.5),r*.45,a.CREAM)

func gold_marker(a,at):
	var glint = .5 if a.gear.reduced_motion else .5+.5*cos(a.clock*3.)
	a.shadow(at,19.)
	a.halo(at-Vector2(0,16),SUN,45.,.33+.19*glint)
	coin(a,at-Vector2(6,10),7.)
	coin(a,at+Vector2(8,-9),6.)
	coin(a,at-Vector2(0,22.+3.*glint),10.)
	a.diamond(at+Vector2(8,-31),2.+3.*glint,a.CREAM)

func marker(a):
	var w = a.world
	var t = 0. if a.gear.reduced_motion else a.clock
	for index in w.SHORE_FINDS:
		if w.SHORE_FINDS[index] in a.gear.discoveries: continue
		var at = w.data.nodes[index]
		if at.distance_squared_to(a.hero)>820.*820.: continue
		gold_marker(a,at)
	if threat_distance(a)<220. and w.pinned==Vector2.INF: return
	var p = w.destination
	if p.distance_to(a.hero)>580.: return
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

func attack_hint(a):
	return [0,"Move close and hold J for a combo" if a.keyboard_hints else "Move close and hold Attack for a combo"]

func ability_hint(a,id):
	var name = a.Gear.SKILLS[a.gear.equipped[0]] if id==1 else a.Gear.SUPERS[a.gear.equipped[2]]
	if a.cooldown[id]>0.:
		return [0,("Hold J while " if a.keyboard_hints else "Hold Attack while ")+name+" recharges"]
	var key = "K" if id==1 else "L"
	var source = "weapon" if id==1 else "cape"
	return [id,("Press "+key+" for " if a.keyboard_hints else "Tap the "+source+" for ")+name]

func healing_hint(a):
	if a.hp*2>a.gear.max_hp() or a.potions.cooldown>0. or a.gear.potions[0]==0: return []
	if a.gear.selected_potion==0:
		return [6,"Press Q to drink Heartblood" if a.keyboard_hints else "Tap the bottle to heal"]
	return [6,"Press 1 then Q to heal" if a.keyboard_hints else "Hold the bottle to choose Heartblood"]

func cue(a):
	var w = a.world
	var distance = threat_distance(a)
	var near = distance<185.
	var pc = a.keyboard_hints
	if near:
		var healing = healing_hint(a)
		if healing: return healing
	if w.pinned!=Vector2.INF and not near:
		if distance<250.: return [-1,"The swallow returns after combat"]
		var inn = a.doors.destination(w.pinned)
		return [-1,"Visit "+inn if inn else "Follow the swallow to "+w.place_name(w.pinned)]
	match w.lesson:
		0:
			if a.started: return [-1,"Follow the swallow into the gold ring"]
			return [3,"Use WASD to follow the swallow" if pc else "Drag the stick to follow the swallow"]
		1:
			if tried[0] and near: return [0,"Keep holding J to chain strikes" if pc else "Keep holding Attack to chain strikes"]
			return attack_hint(a)
		2:
			if a.hp<a.gear.max_hp(): return [-1,"Approach the shrine to heal"]
			return [-1,"Reach the shrine to set a checkpoint"]
		3:
			if near: return ability_hint(a,1)
			if a.hero.distance_to(w.data.shrines[0])<210. and not Residents.marked(a,"finn",Residents.VISITED):
				return [-1,"Finn waits inside the lit priory door"]
			if not read_map and not a.mobs:
				return [4,"Press M to mark a chest or coin" if pc else "Open the map to mark a chest or coin"]
			return [-1,"Cross Gull Bridge to Coral Reach"]
		4: return [-1,"Walk up to the chest to claim Frostbrand"]
		5:
			if distance<240.: return ability_hint(a,2)
			if a.unread and a.gear.equipped[0]!=a.Gear.Weapon.FROSTBRAND:
				return [5,"Press I to equip Frostbrand" if pc else "Open your bag to equip Frostbrand"]
			return [-1,"Follow the shore to the Cape"]
		6: return [-1,"Light the shrine beneath the beacon"]
		7:
			if distance<310.: return [-1,"Step out of red marks before the hit"]
			return [-1,"Clear the High Court to open Dawn Gate"]
	return [-1,"Go through Dawn Gate to Rillhaven" if a.gear.traveler else "Walk through Dawn Gate to the Dawnwild"]

func ribbon(a):
	# Text and touch hints refer to the same input device. The tutorial takes
	# the place of the normal objective, keeping the shrine and path clear.
	if a.notice>0.:
		if a.unread and a.world.data.caches[0] in a.chest_openings and a.gear.equipped[0]!=a.Gear.Weapon.FROSTBRAND:
			highlight(a,5)
		return
	var info = cue(a)
	# The compass remains when the guide makes room for combat. It follows
	# the same path as the bird, even if a survivor moves behind cover.
	var title = "%s   ·   %d/%d"%[a.world.location,a.world.lesson+1,a.world.STEPS.size()]
	a.draw_objective(title,info[1],a.route_bearing())
	highlight(a,info[0])

func highlight(a,id):
	if id<0 or a.keyboard_hints: return
	var pos
	var radius
	if id<3:
		pos = a.BUTTONS[id]+a.bottom_right
		radius = a.control_radius(id)+5.
	elif id==3:
		pos = a.STICK+a.bottom_left
		radius = a.STICK_RADIUS+7.
	elif id==6:
		pos = a.potions.hud.center(a)
		radius = 33.
	else:
		pos = Vector2(798+62*(id-4),a.MENU_Y)+a.top_right
		radius = 25.
	var t = 0. if a.gear.reduced_motion else a.clock
	a.ring(pos,radius,a.INK,3.)
	a.ring(pos,radius,Color(SUN,.81+.18*cos(4*t)),1.6)
	a.diamond(pos-Vector2(0,radius),4.,a.CREAM)

func chart(a):
	var w = a.world
	var points = w.milestones()
	for i in points.size():
		var p = w.chart_point(points[i]).round()
		var color = a.GOLD if i>w.lesson else (SUN if i==w.lesson else SEA)
		if i==w.lesson:
			a.ring(p,14.,a.INK,4.)
			a.ring(p,14.,SUN,2.)
		a.draw_circle(p,11.,a.INK)
		a.ring(p,10.,color,1.6)
		a.label(p,str(i+1),13,color)
	for index in w.SHORE_FINDS:
		if w.SHORE_FINDS[index] in a.gear.discoveries: continue
		var at = w.data.nodes[index]
		var p = w.chart_point(at).round()
		if at==w.pinned:
			a.ring(p,14.,a.INK,4.)
			a.ring(p,14.,a.CREAM,2.)
		coin(a,p,8.)
	# Frostbrand is milestone five. The two other chests are detours.
	w.chapter_chart(a,"The Pilgrim’s Way",w.STEPS,w.data.caches.slice(1))
