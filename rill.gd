extends RefCounted

# A chapter stop is a named landmark on the winding road. Only the next
# encounter can wake up, even where opposite riverbanks almost touch.
const STOPS = [1,2,3,5,6,7,10,11,12,13,15,16,17,18]
const OBJECTIVES = ["Bramble Lane","Orchard Cross","Shrine of Rain","The Granary","Foxglove Hill",
	"The Graftkeeper","High Pasture","The Long Acre","Reed Market","Shrine of Springs","The Cloister",
	"Water Abbey","Abbess of Tides","Dawn Gate"]
const KEEPER = 5
const ABBESS = 12
const PACKS = {1:[0,1,0],3:[0,2,0],KEEPER:[3],7:[0,1,1,0],
	8:[2,0,1,0],10:[0,2,1,2],ABBESS:[3]}
const HEALTH = [43,38,53,335,490]
const STRENGTH = {1:0,3:7,7:13,8:17,10:22}
const RESTS = {0:"A gift from the apple pickers",4:"Graftkeeper  ·  Dodge roots diagonally",
	6:"The last bell hangs at Water Abbey",11:"Abbess  ·  Step between the jets"}
const GEAR = preload("res://gear.gd")
const Residents = preload("res://residents.gd")
# Uncommon equipment on the road, with the two signature weapons tied to
# bosses. The five spur roads offer alternate builds, never mandatory gear.
const REWARDS = {0:[1,0],1:[2,1],3:[3,4],KEEPER:[0,GEAR.Weapon.POMMEL],
	8:[1,5],10:[4,1],ABBESS:[0,GEAR.Weapon.BELL]}
const CHESTS = [[0,GEAR.Weapon.BOW],[1,1],[2,1],[3,4],[1,5]]

static func hint(a):
	# IDs point to the player's current control layout, including moved
	# buttons. Keep the route visible until the target is actually near.
	var pc = a.keyboard_hints
	var w = a.world
	var i = w.lesson
	if i==0 and not a.started and not w.pinned.is_finite():
		return [3,"Use WASD to follow the road" if pc else "Drag the stick to follow the road"]
	var distance = a.strand.threat_distance(a)
	if distance<225.:
		var healing = a.strand.healing_hint(a)
		if healing: return healing
	if i in [1,3] and distance<170.:
		return a.strand.ability_hint(a,1 if i==1 else 2)
	if w.pinned.is_finite():
		var inn = a.doors.destination(w.pinned)
		return [-1,inn if inn else "Treasure at "+w.place_name(w.pinned)]
	if i==6 and a.unread and not a.mobs and a.gear.equipped[0]!=GEAR.Weapon.POMMEL:
		if a.last_pickup==Vector2i(0,GEAR.Weapon.POMMEL):
			return [5,"Press I to try the Orchard Saber" if pc else "Open your bag to try the Orchard Saber"]
	return [-1,campaign_goal(a,i)]

static func cue(a):
	return hint(a)[1]

static func campaign_goal(a,i):
	if i==0:
		if a.world.location=="Cider Green": return "Visit a lit door to trade, rest or help"
		return "Collect the gift on Bramble Lane"
	if i==9 and Residents.has_delivery(a,"bryn") and a.hero.distance_to(a.world.data.nodes[12])<400.:
		return "Bryn takes Nell’s loaf at Reed Market"
	if i in [2,9]:
		if a.hp<a.gear.max_hp(): return "Approach the shrine to heal"
		return "Light the "+OBJECTIVES[i]
	if i==4: return "Foxglove Hill  ·  Linn sells cloaks"
	if i==KEEPER: return "Face the Graftkeeper at the bellfoundry"
	if i==6: return "Cross Chime Bridge to High Pasture"
	if i==11: return "Pass Water Abbey on the way to court"
	if i==ABBESS: return "Face the Abbess in Chapter Court"
	if a.world.unlocked: return "Enter the Dawnwild"
	if i==1: return "Watch for diving moths at Orchard Cross"
	if i==3: return "Cross Willow Bridge to the Granary"
	if a.mobs.size()==1: return "Defeat the "+a.mobs[0].title
	if a.mobs:
		var action = {7:"Sidestep diving moths",8:"Reclaim the market",
			10:"Silence the choir"}.get(i,"Clear the road")
		return action+"  ·  %d left"%a.mobs.size()
	return "Reach "+OBJECTIVES[i]

static func defeat(a,m):
	var w = a.world
	var i = w.lesson
	if i not in PACKS or not w.visited.has(i): return
	for other in a.mobs:
		if other.hp>0: return
	if i==ABBESS:
		a.sound.emit_at("gate",w.data.exit)
		a.sound.bells.celebrate(a.sound,m.p)
		a.news = "The abbey bell rings again"
		a.notice = 1.6
	if i in [KEEPER,ABBESS]:
		a.hp = a.gear.max_hp()
		a.illuminate(m.p,a.GOLD,.85)
	complete(a,i,m.p)

static func complete(a,i,at):
	a.world.seek_lesson(i+1,a.hero)
	# Commit the drop and checkpoint together. Quitting during the fall
	# cannot lose the weapon, and the collection animation grants no copy.
	a.remember_journey(i not in REWARDS)
	if i in REWARDS:
		var reward = REWARDS[i]
		a.spawn_drop(at,reward[0],reward[1],i in [KEEPER,ABBESS])
		a.drops.back().banked = a.gear.drop(reward[0],reward[1],i in [KEEPER,ABBESS])

static func marker(a):
	var w = a.world
	if w.lesson not in RESTS: return
	var goal = w.data.nodes[STOPS[w.lesson]]
	if a.hero.distance_squared_to(goal)<820.*820.: a.strand.gold_marker(a,goal)

static func travel(a):
	var w = a.world
	var i = w.lesson
	var goal = w.data.nodes[STOPS[i]]
	var distance = a.hero.distance_to(goal)
	for j in w.data.caches.size():
		var p = w.data.caches[j]
		if p not in w.opened and a.hero.distance_to(p)<53.:
			a.open_chest(p,CHESTS[j][0],CHESTS[j][1],false)
	if i in RESTS and distance<70. and w.clear_line(a.hero,goal):
		a.award_coins(3)
		a.sound.emit_at("shine",goal,-5.,1.12)
		a.illuminate(goal,a.GOLD,.65)
		a.sparks(goal-Vector2(0,25),a.GOLD,14)
		a.news = RESTS[i]
		a.notice = 2.35 if i in [4,11] else 1.65
		complete(a,i,goal)
	elif i in PACKS:
		# Give the cottages and side roads space. Check the actual route
		# once in range so a bend in the river never starts a distant fight.
		var radius = 265. if w.pinned.is_finite() else 400.
		if not w.visited.has(i) and distance<radius and w.path(a.hero,goal).size()<38:
			w.visited[i] = true
			for j in PACKS[i].size():
				var k = PACKS[i][j]
				var offset = [Vector2.ZERO,Vector2(75,-39),Vector2(-79,-21),Vector2(-22,62)][j]
				var health = HEALTH[4 if i==ABBESS else k]
				if k!=3:
					health += STRENGTH[i]
					if i in [7,10]: offset *= 1.55
				a.camp_member(goal,offset,k,health,j)
				var m = a.mobs.back()
				a.Bestiary.configure(m,i==ABBESS)
				m.wait += j*.27
				if k==3: a.guardian = m
		w.track_encounter(a.hero,a.mobs)
	elif i in [2,9] and distance<65.:
		if goal not in w.lit: w.lit.append(goal)
		a.hp = a.gear.max_hp()
		a.sound.emit_at("shrine",goal,0.,1. if i==2 else 1.12)
		a.illuminate(goal,a.ICE,1.)
		a.sparks(goal-Vector2(0,44),a.GOLD,22)
		a.news = "Shrine of Rain  ·  Health restored" if i==2 else "The abbey stirs across the river"
		a.notice = 2.
		w.seek_lesson(i+1,a.hero)
		a.remember_journey()
	elif w.unlocked and distance<56.:
		a.cross_into(0)
		return
	w.guide(a.hero)

static func chart(a):
	var w = a.world
	for j in STOPS.size():
		var p = w.chart_point(w.data.nodes[STOPS[j]]).round()
		var boss = j in [KEEPER,ABBESS]
		var color = a.ICE if j<w.lesson else (Color("ff785a") if boss else a.HONEY)
		if j==w.lesson:
			a.ring(p,14.,a.INK,4.)
			a.ring(p,14.,a.HONEY,2.)
		if boss:
			# Crown the two guardian stops, even after the road is clear.
			a.draw_circle(p,10.,a.INK)
			a.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-4),p+Vector2(-3,0),
				p+Vector2(0,-6),p+Vector2(3,0),p+Vector2(7,-4),p+Vector2(5,3),p+Vector2(-5,3)]),color)
			a.draw_rect(Rect2(p+Vector2(-5,4),Vector2(10,1)),color)
		elif j==STOPS.size()-1:
			a.draw_circle(p,10.,a.INK)
			a.draw_polyline(PackedVector2Array([p+Vector2(-5,6),p+Vector2(-5,-2),
				p+Vector2(0,-7),p+Vector2(5,-2),p+Vector2(5,6)]),color,2.)
			a.diamond(p,2.,a.CREAM)
		elif j in RESTS and j>=w.lesson:
			a.strand.coin(a,p,7.)
		elif j in [2,9]:
			a.diamond(p,11.,a.INK)
			a.diamond(p,8.,color)
			a.diamond(p,4.,a.INK)
		else:
			a.diamond(p,7.,a.INK)
			a.diamond(p,4.,color)
	w.chapter_chart(a,"The Cider Road",OBJECTIVES,w.data.caches)
