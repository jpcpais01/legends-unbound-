extends RefCounted

enum { HEALTH, RENEWAL, WARD, HASTE, MIGHT }
const NAMES = ["Heartblood","Wildleaf","Azure Ward","Sunstride","Royal Thistle"]
const EFFECTS = ["Restore 35% health","Recover 4% health each second for 10s",
	"Take 50% less damage for 12s","Move 25% faster for 12s","Deal 30% more damage for 12s"]
const TINT = [Color("ff6561"),Color("7ee494"),Color("73ceff"),Color("ffcc57"),Color("d4a0ff")]
const DURATION = [0.,10.,12.,12.,12.]
const RECOVERY = 1.25
# Map coordinates along dry approaches to landmarks. A fixed place ID
# survives death, leaving the area and loading an earlier checkpoint.
const SITES = [
	[[500,396,0],[483,1217,1],[1523,593,3],[1891,1393,0],[2611,753,2],[3059,1345,4]],
	[[452,396,2],[563,1185,0],[931,1265,3],[1315,689,4],[2515,721,1],[3139,1249,0]],
	[[564,332,3],[1204,684,1],[723,1409,2],[1699,1073,0],[2419,1249,4],[2835,881,3]],
	[[460,403,4],[963,657,0],[1731,897,2],[2708,1564,3],[2979,913,1],[835,1601,0]],
	[[452,396,0],[707,1041,1],[1299,977,2],[1875,1217,3],[2435,1441,4],[3107,593,0]],
	[[467,401,0],[339,977,1],[611,1761,3],[1523,1473,2],[1379,1025,4],
	[1971,337,0],[2291,1009,1],[2515,1713,3],[3260,1363,2],[3251,865,4]]
]
var bottles = []
var remaining = [0.,0.,0.,0.,0.]
var cooldown = 0.
var hint_shown = false
var icons = preload("res://flasks.gd").build()
var hud = preload("res://potion_hud.gd").new()

func reset(a):
	hud.cancel()
	remaining.fill(0.)
	cooldown = 0.
	bottles.clear()
	if not a.exploring: return
	var sites = SITES[a.area]
	for index in sites.size():
		var id = a.area*100+index
		if id in a.gear.taken_potions: continue
		var site = sites[index]
		var point = a.world.PLANE*Vector2(site[0],site[1])
		bottles.append({"p":point,"kind":site[2],"id":id,"pull":0.})

# Give each group of five defeats one vial in addition to normal loot.
# Rotate through the full set without changing the equipment RNG stream.
func reward(a,m):
	if not a.exploring or (m.k!=3 and a.gear.kills%5!=2): return
	var origin = m.p
	var dest = origin
	for j in 6:
		var step = Vector2.from_angle(a.hero.angle_to_point(origin)-1.2+j*1.05)*Vector2(42,32)
		var point = a.world.move(origin,step)
		if a.drops.all(func(d): return d.landing.distance_to(point)>35.) and not a.world.wet(point):
			dest = point
			break
	var kind = (int(a.gear.kills/5.)+a.area+int(m.k==3)*2)%NAMES.size()
	bottles.append({"p":origin,"kind":kind,"id":-1,"pull":0.,"age":0.,"origin":origin,"dest":dest})

func collect(a,b):
	a.gear.potions[b.kind] += 1
	if b.id>=0: a.gear.taken_potions[b.id] = true
	bottles.erase(b)
	a.gear.save()
	if not hint_shown and a.hp>0 and not hud.opened:
		hud.message = "Hold to switch potions"
		hud.feedback = 2.
		hint_shown = true
	a.sound.ui("take0",1.17,-10.)
	a.fx("text",a.hero-Vector2(0,115),TINT[b.kind],.91,"+1 "+NAMES[b.kind],Vector2.UP*29.)

func settle(a):
	# A transition banks enemy loot and pickups in flight, never distant sites.
	for b in bottles.duplicate():
		if b.id<0 or b.pull>0.: collect(a,b)

func advance(a,dt):
	cooldown = maxf(0.,cooldown-dt)
	var prior = ceili(remaining[RENEWAL])
	for i in range(1,remaining.size()): remaining[i] = maxf(0.,remaining[i]-dt)
	var ticks = prior-ceili(remaining[RENEWAL])
	if ticks>0: heal(a,.04*ticks,RENEWAL)
	for i in range(bottles.size()-1,-1,-1):
		var b = bottles[i]
		if b.pull==0.:
			if b.id>=0:
				if b.p.distance_squared_to(a.hero)>72.*72. or not a.world.clear_line(a.hero,b.p): continue
			else:
				var age = b.age
				b.age += dt
				b.p = b.origin.lerp(b.dest,minf(1.,b.age/.42))
				if age<.42 and b.age>=.42: a.sound.emit_at("drop0",b.p,-8.,1.24)
				if b.age<.91: continue
			a.sound.emit_at("magnet",b.p,-12.,1.2)
		b.pull += dt
		b.p = b.p.move_toward(a.hero,dt*690.*smoothstep(0.,.16,b.pull))
		if b.pull>.14 and b.p.distance_squared_to(a.hero)<14.*14.: collect(a,b)

func heal(a,fraction,kind):
	var before = a.hp
	a.hp = mini(a.gear.max_hp(),a.hp+roundi(a.gear.max_hp()*fraction))
	if a.hp>before:
		a.fx("text",a.hero-Vector2(0,102),TINT[kind],.72,"+%d HP"%(a.hp-before),Vector2.UP*33.)

func drink(a):
	var i = a.gear.selected_potion
	if cooldown>0. or a.hp<=0: return
	var reason = ""
	if a.gear.potions[i]<=0: reason = "Empty · Hold to switch"
	elif remaining[i]>0.: reason = NAMES[i]+" is active"
	elif i in [HEALTH,RENEWAL] and a.hp>=a.gear.max_hp(): reason = "Health is full"
	if reason!="":
		hud.message = reason
		hud.feedback = 1.3
		a.sound.ui("locked",1.1,-13.)
		return
	hud.feedback = 0.
	a.started = true
	cooldown = RECOVERY
	a.gear.potions[i] -= 1
	a.gear.save()
	remaining[i] = DURATION[i]
	if i==HEALTH: heal(a,.35,i)
	else: a.fx("text",a.hero-Vector2(0,107),TINT[i],.8,NAMES[i],Vector2.UP*26.)
	a.sound.emit_at("shine",a.hero,-6.,.92+i*.08)
	a.illuminate(a.hero,TINT[i],.71)
	for j in 10:
		var offset = Vector2(sin(j*2.4)*22.,-13.-j*3.)
		a.fx("spark",a.hero+offset,TINT[i],.41+.04*j,3.,Vector2(-offset.x,-53.-j*4.))

func gather(a,actors,view):
	for b in bottles:
		if not view.has_point(b.p): continue
		# Ground the bottle in the same cast light as the knight. The
		# glass lets a small colored patch through at its base.
		a.shadow(b.p,11.)
		if b.pull==0. and (b.id>=0 or b.age>.42):
			a.draw_set_transform_matrix(a.shadow_plane(b.p))
			a.draw_texture_rect(icons[b.kind],Rect2(-14,-27,29,29),false,Color("1412256b"))
			a.halo(Vector2(0,-11),TINT[b.kind],13.,.34)
			a.draw_at(Vector2.ZERO)
		actors.append({"k":-15,"p":b.p,"bottle":b})

func paint(a,b):
	var lift = 0.
	if b.id<0:
		var t = clampf(b.age/.42,0.,1.)
		lift = 36.*(1.-t)+140.*t*(1.-t)+4.*sin(PI*clampf((b.age-.42)/.17,0.,1.))
	lift += 41.*smoothstep(0.,.17,b.pull)
	var at = (b.p-Vector2(0,13+lift)).round()
	var color = TINT[b.kind]
	var beat = 0. if a.gear.reduced_motion else sin(a.clock*2.7+b.p.x*.1)
	a.halo(at,color,22.+3.*beat,.34)
	var glass = Color("cedafa") if a.area==1 else Color("ffeddb")
	a.draw_texture_rect(icons[b.kind],Rect2(at-Vector2(14,14),Vector2(29,29)),false,glass)
	if beat>.73:
		var c = Color(a.CREAM,(beat-.73)/.27)
		var glint = at+Vector2(-5,-3)
		a.draw_line(glint-Vector2(0,5),glint+Vector2(0,5),c)
		a.draw_line(glint-Vector2(3,0),glint+Vector2(3,0),c)
