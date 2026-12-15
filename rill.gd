extends RefCounted

# A chapter stop is a named landmark on the winding road. Only the next
# encounter can wake up, even where opposite riverbanks almost touch.
const STOPS = [1,2,3,5,6,7,10,11,12,13,15,16,17,18]
const OBJECTIVES = ["Bramble Lane","Orchard Cross","Shrine of Rain","The Granary","Foxglove Hill",
	"The Graftkeeper","High Pasture","The Long Acre","Reed Market","Shrine of Springs","The Cloister",
	"Water Abbey","Abbess of Tides","Dawn Gate"]
const KEEPER = 5
const ABBESS = 12
const PACKS = {0:[0],1:[0,1],3:[0,2,0],4:[1,1,1],KEEPER:[3],6:[1,0,1],
	7:[0,0,0,0],8:[2,0,1],10:[0,2,1,0],11:[2,1,2],ABBESS:[3]}
const HEALTH = [38,34,51,310,458]
const GEAR = preload("res://gear.gd")
# Uncommon equipment on the road, with the two signature weapons tied to
# bosses. The five spur roads offer alternate builds, never mandatory gear.
const REWARDS = {0:[1,0],1:[2,0],3:[3,4],KEEPER:[0,GEAR.Weapon.POMMEL],
	8:[1,5],10:[4,1],ABBESS:[0,GEAR.Weapon.BELL]}
const CHESTS = [[0,GEAR.Weapon.BOW],[1,1],[2,1],[3,4],[1,5]]

static func cue(a):
	var i = a.world.lesson
	if i==0:
		if not a.started: return "Drag the left stick to follow the road"
		return "Hold attack near the Thornling" if a.mobs else "Follow the cider road"
	if i==1 and a.mobs.size()==2: return "Use your weapon art against the pair"
	if i in [2,9]: return "Light the "+OBJECTIVES[i]
	if i==3 and a.mobs.size()>=2: return "Use your cape to break the circle"
	if i==KEEPER: return "Climb to the bellfoundry"
	if i==6 and a.unread and not a.mobs: return "Try the Orchard Saber in your bag"
	if i==ABBESS: return "Face the Abbess in Chapter Court"
	if a.world.unlocked: return "Enter the Dawnwild"
	if a.mobs.size()==1: return "Defeat the "+a.mobs[0].title
	if a.mobs:
		var action = {4:"Scatter the moths",7:"Break the thorn wall",8:"Reclaim the market",
			10:"Guard the crossing",11:"Silence the choir"}.get(i,"Clear the road")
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
		a.sound.emit_at("wild/bell",m.p,-5.,1.)
		a.news = "The abbey bell rings again"
		a.notice = 1.6
	if i in [KEEPER,ABBESS]:
		a.hp = a.gear.max_hp()
		a.illuminate(m.p,a.GOLD,.85)
	w.seek_lesson(i+1,a.hero)
	# Commit the drop and checkpoint together. Quitting during the fall
	# cannot lose the weapon, and the collection animation grants no copy.
	a.remember_journey(i not in REWARDS)
	if i in REWARDS:
		var reward = REWARDS[i]
		a.spawn_drop(m.p,reward[0],reward[1],i in [KEEPER,ABBESS])
		a.drops.back().banked = a.gear.drop(reward[0],reward[1],i in [KEEPER,ABBESS])

static func travel(a):
	var w = a.world
	var i = w.lesson
	var goal = w.data.nodes[STOPS[i]]
	var distance = a.hero.distance_to(goal)
	for j in w.data.caches.size():
		var p = w.data.caches[j]
		if p not in w.opened and a.hero.distance_to(p)<53.:
			a.open_chest(p,CHESTS[j][0],CHESTS[j][1],false)
	if i in PACKS:
		if not w.visited.has(i) and distance<430. and w.path(a.hero,goal).size()<43:
			w.visited[i] = true
			for j in PACKS[i].size():
				var k = PACKS[i][j]
				var offset = [Vector2.ZERO,Vector2(75,-39),Vector2(-79,-21),Vector2(-22,62)][j]
				var health = HEALTH[4 if i==ABBESS else k]
				if k!=3:
					health += [0,5,0,6,8,0,16,13,17,0,24,28][i]
					if i in [7,11]: offset *= 1.65
				a.camp_member(goal,offset,k,health,j)
				var m = a.mobs.back()
				a.Bestiary.configure(m,i==ABBESS)
				if k==3: a.guardian = m
		# Direct the player back to stragglers if the fight leaves the road.
		var nearest = INF
		var point = Vector2.INF
		for m in a.mobs:
			var d = m.p.distance_squared_to(a.hero)
			if d<nearest:
				nearest = d
				point = m.p
		if point.is_finite() and (not w.hunt.is_finite() or w.hunt.distance_to(point)>24.):
			w.hunt = point
			w.last_cell = Vector2i(-1,-1)
	elif i in [2,9] and distance<65.:
		w.lit.append(goal)
		a.hp = a.gear.max_hp()
		a.sound.emit_at("shrine",goal,0.,1. if i==2 else 1.12)
		a.illuminate(goal,a.ICE,1.)
		a.sparks(goal-Vector2(0,44),a.GOLD,22)
		a.news = "Rain on the apple trees" if i==2 else "The abbey stirs across the river"
		a.notice = 2.
		w.seek_lesson(i+1,a.hero)
		a.remember_journey()
	elif w.unlocked and distance<56.:
		a.collect_all()
		a.sound.ui("portal")
		a.area = 0
		a.reset()
		a.remember_journey()
		a.news = "Beyond the Rill  ·  The Dawnwild"
		a.notice = 3.
		a.started = true
		return
	w.guide(a.hero)

static func chart(a):
	var w = a.world
	for j in STOPS.size():
		var p = w.chart_point(w.data.nodes[STOPS[j]])
		var size = 7. if j in [2,KEEPER,9,ABBESS,13] else 3.
		a.diamond(p,size+2,a.INK)
		a.diamond(p,size,a.ICE if j<w.lesson else (a.RED if j in [KEEPER,ABBESS] else a.GOLD))
		if j==w.lesson:
			a.ring(p,13.,a.INK,4)
			a.ring(p,13.,a.CREAM,2)
	for p in w.data.caches:
		var q = w.chart_point(p)
		var amber = Color("ffa342") if p not in w.opened else a.BRASS
		a.draw_rect(Rect2(q-Vector2(9,7),Vector2(18,14)),a.INK)
		a.draw_rect(Rect2(q-Vector2(7,5),Vector2(14,10)),amber,p not in w.opened)
		a.draw_line(q-Vector2(7,1),q+Vector2(7,-1),a.INK,2.)
		a.draw_rect(Rect2(q-Vector2(1.5,2),Vector2(3,4)),a.CREAM)
		if p==w.pinned: a.ring(q,12.,a.CREAM,2)
	var you = w.chart_point(a.hero)
	a.draw_circle(you,8.,a.INK)
	a.draw_circle(you,6.,a.ICE)
	a.label(Vector2(257,88),"The Cider Road",19,a.GOLD,true)
	a.label(Vector2(257,113),"%02d / %d   ·   "%[w.lesson+1,STOPS.size()]+OBJECTIVES[w.lesson],14,a.CREAM)
	a.label(Vector2(235,496),"●  You",14,a.ICE)
	a.label(Vector2(480,496),"Tap the chest again to return" if w.pinned.is_finite() else "Tap an amber chest to take a detour",14)
	a.label(Vector2(723,496),"◆  Chests  %d/5"%w.opened.size(),14,Color("ffac60"))
