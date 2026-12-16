extends Node2D

signal home_requested
var on_title = false

const Bestiary = preload("res://bestiary.gd")
const Patrol = preload("res://patrol.gd")
const Arms = preload("res://arms.gd")
const SwordForms = preload("res://sword_forms.gd")
const SwordRig = preload("res://sword_rig.gd")
var sword_forms = SwordForms.build()
var sword_arts = SwordForms.arts()
var stroke: SwordForms.Stroke
const Gear = preload("res://gear.gd")
const DESIGN_SIZE = Vector2(960,540)
const CENTER = Vector2(480,293)
const BAG_OFFSET = Vector2(44,0)
const TouchEditor = preload("res://touch_editor.gd")
var touch_editor = TouchEditor.new()
var STICK = TouchEditor.DEFAULTS[4]
const STICK_HIT = 105.
const STICK_TRAVEL = 58.
const STICK_RADIUS = 70.
const KEYS = [KEY_J,KEY_K,KEY_L]
var BUTTONS = TouchEditor.DEFAULTS.slice(0,4)
const RADII = [46,34,34,34]
# Combo is 1, 2, 0. Heavy finishes commit to a downward blow.
const BASIC_CLIPS = [
	["drive","cut","return"], ["hew","sweep","return"],
	["drive","drive","return"], ["hew","sweep","return"],
	["cast","cast","cast"], ["draw","draw","draw"]
]
const REACH = [93,111,144,99,410,460]
const DELAY = [.32,.45,.36,.51,.39,.29]
const POWER = [1.,1.5,1.1,1.75,1.13,.83]
# Projected torso capsules shared by blades and projectile impacts.
const CHEST = [43.,48.,55.,76.]
const SPINE = [13.,11.,17.,31.]
const RADIUS = [19.,20.,20.,35.]
const GOLD = Color("dbb578")
const ICE = Color("91d5dc")
const RED = Color("ee4432")
const VIOLET = Color("c78cb9")
var frames
var inspect_yaw = PI*.25
var inspect_touch = -10
var gear = Gear.new()
var potions = preload("res://potions.gd").new()
var sound = preload("res://sound.gd").new()
var hero = CENTER
var hp = 120
var face = 1.08
var attack_dir = 0.
var close_grip = 0.
var grove
var cut_path = []
var touched = []
var previous_cut = 0.
var impact_time = -1.
var impact_load = 0.
var hero_length = 0
var hero_start = {}
var carriage = preload("res://carriage.gd").new()
var feet = preload("res://footwork.gd").new()
var litter = preload("res://litter.gd").new()
var roosts = preload("res://roosts.gd").new()
var fauna = preload("res://fauna.gd").new()
var tracks = preload("res://tracks.gd").new()
var shoal = preload("res://shoal.gd").new()
var wading = preload("res://wading.gd").new()
var entry_pose
var recovery
var release_phase = CONTACT
var moving = false
var clock = 0.
const CONTACT = 1./3.
const TRAIL_TIME = .104
var swing = 0.
var combat_view = 0.
var reveal_until = -1.
var contact_frame = CONTACT
var duration = .32
var velocity = Vector2.ZERO
var travel_face = 1.08
var pending = false
var target = null
var step = Vector2.ZERO
var action = 0
var clip = "cut"
var attack_item = 0
var attack_weapon = 0
var attack_cape = 0
var power = 0
var blast = 0
var fields = []
var chain_left = 0.
var buffered = -1
var buffer_left = 0.
const BUFFER = .17
const GUARD_WINDOW = .16
const SURGE_WIND = .7
var guard_until = -1.
var guard_button = -1
var guard_flash = 0.
var ward_time = 0.
var pulse = 0.
var flash_at = Vector2.ZERO
var flash_color = GOLD
var combo = 0
var cooldown = [0.,0.,0.]
var delay = [.32,3.,10.]
var invul = 0.
var shake = 0.
var formation = preload("res://formation.gd").new()
var mobs = []
var drops = []
var chest_openings = {}
var shots = []
var effects = []
var spare_sparks: Array[Dictionary] = []
var touches = {}
var keyboard_hints = OS.has_feature("pc")
var stick_id = -10
var stick_origin := Vector2.ZERO
var stick = Vector2.ZERO
var area = 0
var doors = preload("res://doorways.gd").new()
var strand = preload("res://strand.gd").new()
var arrival = 0.
var ring_times = {}
var pass_armed = true
var world
var exploring = true
var camera = Vector2.ZERO
var focus_point = Vector2.ZERO
var look_ahead = Vector2.ZERO
var gate_view = 0.
var guardian = null
var screen = ""
var pause_menu = preload("res://pause.gd").new()
var slot = 0
var page = 0
var inspected = -1
var started = false
var news = ""
var notice = 0.
var unread = false
var last_pickup = Vector2i.ZERO
var echo_timer = 0.
var dash = Vector2.ZERO
var dash_time = 0.
var storm = 0.
var storm_tick = 0.
var level = 1

# Keep simulation and menus in the original coordinate system. The camera reveals
# extra floor to either side. HUD anchors and their hit tests share the same offsets.
var extra = Vector2.ZERO
var top_left = Vector2.ZERO
var top_right = Vector2.ZERO
var bottom_left = Vector2.ZERO
var bottom_right = Vector2.ZERO

func update_layout():
	potions.hud.cancel()
	pause_menu.finish(self)
	var viewport = get_viewport_rect()
	extra = (viewport.size-DESIGN_SIZE)*.5
	position = extra-camera
	# Android draws edge to edge. Apply one symmetric margin to the whole
	# viewport instead of adding a second device-specific status bar inset.
	var inset = (viewport.size*.03).round()
	top_left = inset-extra
	top_right = Vector2(-top_left.x,top_left.y)
	bottom_left = -top_right
	bottom_right = -top_left
	touch_editor.resize(self)
	# A rotation or window resize invalidates positions of held touches.
	touches.clear()
	stick_id = -10
	stick = Vector2.ZERO
	queue_redraw()

func _ready():
	get_viewport().size_changed.connect(update_layout)
	gear.restore()
	update_layout()
	for state in frames.hero_clips:
		hero_start[state] = hero_length
		hero_length += int(frames.hero_clips[state])
	gear.apply_settings()
	sound.muted = gear.muted
	add_child(sound)
	reset(true)
	set_process_input(true)

func award_coins(amount: int):
	gear.coins += amount
	fx("text",hero-Vector2(0,142),GOLD,.94,"+%d gold"%amount,Vector2.UP*29.)

func remember_journey(persist=true):
	gear.record({"area":area,"lesson":world.lesson,"lit":world.lit.map(func(p): return (world.inverse*p).round()),
		"opened":world.opened.map(func(p): return (world.inverse*p).round()),
		"unlocked":world.unlocked,"summit":area==world.MEADOW and world.checkpoint==world.trailhead,
		"first_light":area==world.CITY and world.unlocked and world.checkpoint==world.forecourt()})
	if persist: gear.save()

func cross_into(region: int):
	collect_all()
	sound.ui("portal")
	area = region
	if gear.traveler: gear.chapter = maxi(gear.chapter,gear.ROAD.find(region))
	if gear.traveler and gear.journal.has(area):
		gear.journey = gear.journal[area]
		resume_journey()
	else:
		reset()
	remember_journey()
	arrival = 3.8

func resume_journey():
	var journey = gear.journey
	area = journey.area
	reset()
	for point in journey.lit:
		var p = world.PLANE*point
		if p in world.data.shrines and p not in world.lit:
			world.lit.append(p)
			world.checkpoint = p+Vector2(0,39)
	for point in journey.opened:
		var p = world.PLANE*point
		if p in world.data.caches: world.opened.append(p)
	world.unlocked = journey.unlocked
	if area in [world.PROLOGUE,world.RILL]:
		world.seek_lesson(journey.get("lesson",0),hero)
	elif area==world.MEADOW:
		world.unlocked = true
		if journey.get("summit",false):
			world.checkpoint = world.trailhead
		elif journey.lit:
			# Old saves used a shrine as their last resting point.
			var old = world.PLANE*journey.lit.back()+Vector2(0,39)
			if world.walkable(old) and not world.path(old,world.data.exit).is_empty():
				world.checkpoint = old
	elif area==world.CITY and world.unlocked and journey.get("first_light",false):
		world.checkpoint = world.forecourt()
	hero = world.checkpoint
	feet.reset(hero,face)
	carriage = preload("res://carriage.gd").new()
	world.last_cell = Vector2i(-1,-1)
	world.guide(hero)
	follow(0.)
	populate()

func reset(prepared=false):
	hp = gear.max_hp()
	wading = preload("res://wading.gd").new()
	strand.reset()
	stroke = null
	tracks = preload("res://tracks.gd").new()
	litter.reset()
	fauna.reset()
	roosts.reset()
	shoal.reset()
	if not prepared:
		world.begin(area,screen=="lost")
		grove.load_region(world)
	formation.build(grove)
	doors.build(world)
	cut_path.clear()
	touched.clear()
	entry_pose = null
	close_grip = 0.
	recovery = null
	hero = world.checkpoint
	arrival = 0.
	ring_times.clear()
	pass_armed = true
	focus_point = hero-CENTER
	guardian = null
	face = 1.08
	travel_face = face
	feet.reset(hero,face)
	carriage = preload("res://carriage.gd").new()
	velocity = Vector2.ZERO
	pending = false
	buffered = -1
	pulse = 0.
	target = null
	chain_left = 0.
	sound.score(area)
	combo = 0
	shake = 0.
	follow(0.)
	level = 1+int(gear.kills/12.)
	shots.clear()
	fields.clear()
	effects.clear()
	drops.clear()
	potions.reset(self)
	chest_openings.clear()
	mobs.clear()
	cooldown.fill(0.)
	guard_flash = 0.
	guard_until = -1.
	guard_button = -1
	ward_time = 0.
	swing = 0.
	combat_view = 0.
	reveal_until = -1.
	notice = 0.
	invul = 0.
	storm = 0.
	dash_time = 0.
	moving = false
	started = false
	change_screen("")
	if exploring: populate()

func follow(dt):
	# Ease a short lead independently so reversing the stick cannot whip the view.
	var lead = (velocity*.11).limit_length(18.)
	look_ahead = look_ahead.lerp(lead,1.-exp(-dt*5.) if dt else 1.)
	var aim = (hero-CENTER+look_ahead)
	# Frame the guardian's crown from below. Keep close combat centered.
	if guardian!=null and guardian.hp>0 and not gear.reduced_motion:
		var offset = guardian.p-hero
		var share = 1.-smoothstep(256.,417.,offset.length())
		aim.y -= clampf((-offset.y-65.)*.78,0.,125.)*share
		aim.x += clampf(offset.x*.2,-54.,54.)*share
	# Keep tall shrine crowns in frame as the player approaches from below.
	# Blend by position, never by active quest (which changes on contact).
	elif not gear.reduced_motion and area in [world.CITY,world.PROLOGUE]:
		for shrine in world.data.shrines:
			var distance = hero.distance_to(shrine)
			if distance>380.: continue
			var offset = hero.y-shrine.y
			# Mirrors have a high crown and offerings spread across the dais.
			# Frame that whole circle as we close the last stretch of road.
			var rise = clampf(offset*.79,0.,80.) if area==world.CITY else clampf((offset-65.)*.55,0.,54.)
			aim.y -= rise*(1.-smoothstep(196.,380.,distance))
	if area in [world.PROLOGUE,world.RILL] and not gear.reduced_motion and guardian==null:
		var lift = sound.bells.framing(hero)
		if lift>0.:
			for m in mobs:
				if m.awake and m.hp>0: lift *= smoothstep(271.,416.,hero.distance_to(m.p))
			aim.y = minf(aim.y,hero.y-CENTER.y+look_ahead.y-lift)
			if lift>0.: aim.y = maxf(aim.y,hero.y-430.)
	# Reveal the high spire on approach. Never pull the camera away from a fight.
	var reveal = 1.-smoothstep(115.,322.,hero.distance_to(world.data.exit))
	if area==world.MEADOW or (guardian!=null and guardian.hp>0): reveal = 0.
	if reveal>0.:
		for m in mobs:
			if m.awake and m.hp>0 and hero.distance_to(m.p)<271.:
				reveal = 0.
				break
	gate_view = lerpf(gate_view,reveal,1.-exp(-dt*6.) if dt else 1.)
	var framing = Vector2(hero.x-CENTER.x, maxf(hero.y-456.,world.data.exit.y-412.))
	aim = aim.lerp(framing,gate_view)
	focus_point = focus_point.lerp(aim,1.-exp(-dt*9.) if dt else 1.)
	# Keep the boots above the bottom edge even during a sudden reversal.
	focus_point.y = maxf(focus_point.y,hero.y-479.)
	# Snap the world translation to display pixels, including at fractional
	# screen scales. Nearest sampling then stays locked to the same texels.
	var pixels = get_viewport().get_screen_transform().get_scale()
	var pan = focus_point+Vector2(sin(clock*53),cos(clock*66))*shake*[0.,.35,1.][gear.camera_shake]
	camera = (pan*pixels).round()/pixels
	position = extra-camera

func populate():
	if area in [world.MEADOW,world.PROLOGUE,world.RILL]: return
	# The Sunmeads are a respite. Aurelis is the third combat region.
	var difficulty = 1.6 if area==world.CITY else float(area)
	var health_scale = 1.+difficulty*.36+gear.cycle*.44
	var woodland = area==0 and gear.traveler and (gear.chapter>=2 or gear.campaign!=null)
	for i in world.data.packs.size():
		if world.visited.has(i): continue
		var point = world.data.packs[i]
		if hero.distance_to(point)>760.: continue
		world.visited[i] = true
		# Keep the village, shrine approaches and far lake quiet. Larger
		# groups hold the ford, the stairs and the road to Highwatch.
		if woodland and i in [0,1,4,5,8,12]: continue
		var strength = [0,0,4,5,0,0,5,6,0,5,4,6,0][i] if woodland else 3+i%3
		for j in strength:
			var k = (j+i)%3
			var offset = Vector2.from_angle(j*2.4+i)*Vector2(70,40)
			var health = int([35,28,44][k]*health_scale)
			camp_member(point,offset,k,health,j)
	if world.lit.size()==world.data.shrines.size() and guardian==null and not world.unlocked:
		guardian = dict_mob(world.data.boss,3,int(380*health_scale))
		mobs.append(guardian)

func open_chest(p,part,item,boss):
	if p in world.opened: return
	# Save the reward and the open lid in the same gear write. Only the
	# short reveal is transient, so a retry never spawns another pickup.
	world.opened.append(p)
	world.guide(hero)
	award_coins(6 if boss else 4)
	remember_journey(false)
	var prize = make_drop(p,part,item,boss,true)
	prize.start = clock
	chest_openings[p] = prize
	sound.emit_at("chest",p)
	collect(prize)

func travel():
	if area==world.RILL:
		world.CiderRoad.travel(self)
		return
	if area==world.PROLOGUE:
		strand.travel(self)
		return
	for p in world.data.caches:
		if p not in world.opened and hero.distance_to(p)<53:
			var part = randi()%5
			open_chest(p,part,gear.roll_drop(part,drops,true),true)
	for p in world.data.shrines:
		if p not in world.lit and hero.distance_to(p)<65:
			world.lit.append(p)
			world.last_cell = Vector2i(-1,-1)
			world.checkpoint = p+Vector2(0,39)
			hp = gear.max_hp()
			if area==world.CITY:
				ring_times[p] = clock
				sound.mirror(p,world.lit.size()-1)
				# A mirror's first flash opens a moment of shelter even in
				# a crowded courtyard. Distant shots keep their trajectories.
				for shot in shots.duplicate():
					if shot.enemy and p.distance_squared_to(shot.p)<=250.*250.:
						fx("solar_spark",shot.p,GOLD,.25)
						shots.erase(shot)
				invul = maxf(invul,1.1)
				ward_time = maxf(ward_time,1.1)
				news = ["A mirror catches the dawn","Light crosses the rooftops","The Sun Regent awakens"][world.lit.size()-1]
			else:
				sound.emit_at("shrine",p,0.,1. if world.lit.size()==1 else 1.12)
				news = "Shrine lit · Health restored" if world.lit.size()==1 else "The King awakens"
			illuminate(p,GOLD if area==world.CITY else ICE,1.)
			sparks(p-Vector2(0,74),GOLD,38)
			notice = 2.
			remember_journey()
	if area==world.MEADOW and world.checkpoint!=world.trailhead:
		var plan = world.inverse*hero
		if plan.y<=650 and plan.x>2600:
			world.checkpoint = world.trailhead
			remember_journey()
	var distance = hero.distance_to(world.data.exit)
	if distance>110.: pass_armed = true
	if world.unlocked and distance<56 and pass_armed:
		collect_all()
		if area==0 and gear.traveler and not gear.campaign:
			pass_armed = false
			gear.chapter = 3
			remember_journey()
			change_screen("horizon")
		elif area==world.CITY:
			pass_armed = false
			world.checkpoint = world.forecourt()
			remember_journey()
			change_screen("won")
		else:
			sound.ui("portal")
			area += 1
			reset()
			remember_journey()
			if area in [world.MEADOW,world.CITY]: arrival = 3.8
		return
	populate()
	world.guide(hero)

func camp_member(point,offset,k,health,index):
	var m = dict_mob(formation.spawn(self,point,offset,k,index==0),k,health)
	# Opposite lead feet and wingbeats. Keep seed and stride in sync with
	# the sound bank, and leave the global encounter RNG untouched.
	for i in index:
		var other = mobs[mobs.size()-1-i]
		if other.k!=k: continue
		m.variant = true
		m.stride = other.stride+.46
		if k==1: m.seed = other.seed+.5/2.35
		break
	mobs.append(m)

func dict_mob(p,k,health):
	var offset = randf()*5.
	return {
		"patrol":Patrol.new(p,k,offset),"home":p,"awake":false,"repath":0.,"via":p,"slot":Vector2.ZERO,
		"p":p,"k":k,"hp":health,"max":health,"seed":offset,"wait":.6+randf(),
		"wind":0.,"exposure":0.,"aim":hero,"flash":0.,"slow":0.,"push":Vector2.ZERO,"reaction":Vector2.ZERO,
		"phase":0,"surge":0.,"surge_angle":0.,"rays":0,"turn":1,"rest_until":0.,"dir":wrapf(offset*TAU,-PI,PI),"stride":0.,"running":false,"recover":0.
	}

func change_screen(s):
	potions.hud.cancel()
	pause_menu.finish(self)
	if screen=="controls": touch_editor.restore(self)
	# Submenus opened from pause return there, never into live combat.
	if pause_menu.nested and s=="" and screen in ["map","bag","controls"]: s = "pause"
	pause_menu.nested = screen=="pause" and s in ["map","bag","controls"] and not on_title
	if s=="pause": pause_menu.cursor = -1
	if on_title and screen=="bag" and s=="":
		home_requested.emit()
		return
	if screen!=s and not on_title:
		if s=="lost" or s=="won": sound.ui(s,1.,0.)
		elif s!="": sound.ui("open",.83 if s=="map" else 1.)
		elif screen!="": sound.ui("close")
	screen = s
	inspect_touch = -10
	buffered = -1
	touches.clear()
	stick_id = -10
	stick = Vector2.ZERO
	if area==world.PROLOGUE and s=="map": strand.read_map = true
	if s == "bag":
		# Show a new reward even if its weapon lives on another page.
		# A second tap on the row is still needed to equip it.
		inspected = -1
		if unread and last_pickup.x>=0 and last_pickup.y>=0:
			slot = last_pickup.x
			inspected = last_pickup.y
		elif area==world.PROLOGUE and world.lesson==5 and unread:
			slot = 0
			inspected = Gear.Weapon.FROSTBRAND
		page = int((inspected if inspected>=0 else gear.equipped[slot])/Gear.PAGE_SIZE)
		unread = false
	queue_redraw()

func _notification(what):
	if on_title and screen!="bag": return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen in ["door","inside"]:
			doors.back()
			return
		if potions.hud.opened:
			potions.hud.cancel()
			return
		if screen=="horizon": change_screen("")
		elif screen in ["","bag","pause","map","controls"]: change_screen("pause" if screen=="" else "")
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		potions.hud.cancel()
		pause_menu.finish(self)
		if screen=="controls": touch_editor.cancel_drag(self)
		if started and screen == "":
			change_screen("pause")

func menu_click(p):
	if screen=="horizon":
		if Rect2(354,310,252,55).has_point(p): home_requested.emit()
		elif Rect2(354,373,252,50).has_point(p): change_screen("")
		return
	if screen=="map":
		if doors.pin(self,p):
			change_screen("")
			return
		if world.choose_route(p,hero,gear.discoveries):
			news = "Following the main road" if world.pinned==Vector2.INF else "Route marked on your map"
			notice = 1.65
		change_screen("")
		return
	if screen == "bag":
		if p.distance_to(Vector2(801,91)) < 28 or not Rect2(28,58,817,424).has_point(p):
			change_screen("")
		elif p.x > 229 and p.x < 418 and p.y >= 177 and p.y < 437:
			inspected = -1
			slot = int((p.y-177)/52)
			sound.ui("select",.9+slot*.05)
			page = int(gear.equipped[slot]/Gear.PAGE_SIZE)
			queue_redraw()
		elif slot==0 and Rect2(442,111,354,42).has_point(p):
			inspected = -1
			page = int((p.x-442)/Gear.TAB_WIDTH)
			sound.ui("select",1.+page*.12)
			queue_redraw()
		elif Rect2(442,155,354,49*Gear.PAGE_SIZE).has_point(p):
			var idx = page*Gear.PAGE_SIZE+int((p.y-155)/49)
			if idx>=gear.ranks[slot].size(): return
			inspected = idx
			queue_redraw()
			if gear.ranks[slot][idx] > 0:
				var lost = gear.max_hp()-hp
				if idx!=gear.equipped[slot] and (slot==0 or slot==2) and swing>0:
					# Cancel windup if the source item changes while paused.
					if pending:
						cooldown[action] = 0.
						guard_until = -1.
					pending = false
					swing = 0.
					chain_left = 0.
					entry_pose = null
					recovery = null
				gear.equipped[slot] = idx
				hp = maxi(1,gear.max_hp()-lost)
				sound.ui("equip"+str(slot))
				gear.save()
			else: sound.ui("locked")
		return
	if screen=="pause":
		pause_menu.press(self,p)
	elif Rect2(354,310,252,55).has_point(p):
		if screen == "won":
			gear.cycle += 1
			gear.taken_potions.clear()
			gear.journey = {}
			gear.journal.clear()
			gear.discoveries.clear()
			gear.chapter = 0
			gear.save()
			area = 0
		reset()
	elif Rect2(354,373,252,50).has_point(p):
		if screen=="won":
			change_screen("")
		elif screen=="lost":
			reset()
			change_screen("bag")
		queue_redraw()

func stick_center() -> Vector2:
	# The saved layout is the resting position, never a capture zone.
	return STICK+bottom_left if stick_id==-10 else stick_origin

func drag_stick(p: Vector2):
	var delta := p-stick_origin
	stick = (delta/STICK_TRAVEL).limit_length()
	# Beyond full travel let the base follow the thumb. Reversing never
	# requires dragging all the way back across the screen.
	if delta.length_squared()>STICK_TRAVEL*STICK_TRAVEL:
		stick_origin = p-stick*STICK_TRAVEL

func _input(e):
	if screen in ["door","inside"]:
		doors.input(self,e)
		return
	if screen=="" and potions.hud.input(self,e): return
	if screen=="controls":
		touch_editor.input(self,e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if screen=="" and e.keycode==KEY_E:
			doors.begin(self)
			return
		if screen=="horizon" and e.keycode==KEY_ESCAPE:
			change_screen("")
			return
		if e.keycode in KEYS or e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_M,KEY_I,KEY_B]:
			keyboard_hints = true
		if screen=="pause":
			pause_menu.key(self,e)
			return
		if e.keycode in [KEY_ESCAPE,KEY_P,KEY_I,KEY_B,KEY_M]:
			if screen in ["","pause","bag","map"]:
				change_screen(("map" if e.keycode==KEY_M else "bag" if e.keycode in [KEY_I,KEY_B] else "pause") if screen == "" else "")
		elif e.keycode == KEY_ENTER and screen != "":
			menu_click(Vector2(480,335))
		elif screen == "" and e.keycode in KEYS:
			started = true
			cast(KEYS.find(e.keycode),true)
		return
	var mouse = e is InputEventMouseButton or e is InputEventMouseMotion
	if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	var id = -1 if mouse else e.index
	var p = e.position-extra
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return
	if screen=="pause":
		if e is InputEventScreenDrag or e is InputEventMouseMotion:
			pause_menu.slide(self,id,p.x)
		elif e.pressed:
			pause_menu.press(self,p,id)
		elif id==pause_menu.pointer:
			pause_menu.finish(self,true)
		return
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if screen=="bag" and id==inspect_touch:
			inspect_yaw = wrapf(inspect_yaw-e.relative.x*.024,-PI,PI)
			queue_redraw()
		if id==stick_id: drag_stick(p)
		return
	if not e.pressed or e.is_canceled():
		touches.erase(id)
		if id==inspect_touch: inspect_touch = -10
		if id == stick_id:
			stick_id = -10
			stick = Vector2.ZERO
		return
	if screen=="bag" and Rect2(31,152,188,288).has_point(p-BAG_OFFSET):
		inspect_touch = id
		return
	if screen != "":
		menu_click(p-BAG_OFFSET if screen=="bag" else p)
		return
	if doors.interact(self,p): return
	keyboard_hints = false
	var corner = p-top_right
	if corner.y < 86 and corner.x > 765:
		change_screen("pause" if corner.x > 894 else "bag" if corner.x > 827 else "map")
		return
	for i in 3:
		if p.distance_to(BUTTONS[i]+bottom_right) < RADII[i]+11:
			touches[id] = i
			started = true
			cast(i,true)
			return
	# The first unclaimed touch owns movement until lift or cancellation.
	# Attack, potion, door and menu touches keep their own pointer IDs.
	if stick_id==-10:
		stick_id = id
		stick_origin = p
		stick = Vector2.ZERO
		started = true

func fx(kind,p,c,life,extra=0.,vel=Vector2.ZERO):
	match kind:
		"frost","bloom":
			grove.affect(self,p,185. if kind=="frost" else 143.,"ice")
			if kind=="bloom": sound.emit_at("shatter",p)
		"tide":
			grove.affect(self,p,320.,"water")
		"solar","eruption","cyclone":
			grove.affect(self,p,277. if kind=="solar" else (160. if kind=="cyclone" else extra),"fire")
			if kind=="eruption": sound.emit_at("eruption",p)
		"collapse","steam","drain":
			sound.emit_at(kind,p,-3.,1.,.16)
		"storm":
			if life<.5: sound.emit_at("pulse",p,-5.)
		"thunder":
			sound.emit_at("zap",p,-7.,1.,.09)
		"solar_spark":
			sound.emit_at("shine",p,-6.)
	var effect: Dictionary
	if kind=="spark" and not spare_sparks.is_empty():
		effect = spare_sparks.pop_back()
		effect.p = p
		effect.c = c
		effect.t = life
		effect.life = life
		effect.extra = extra
		effect.v = vel
	else:
		effect = {"kind":kind,"p":p,"c":c,"t":life,"life":life,"extra":extra,"v":vel}
	effects.append(effect)
	return effect

func sparks(p,c,n):
	for i in n:
		fx("spark",p,c,randf_range(.15,.43),randf_range(2,5),Vector2.from_angle(randf()*TAU)*randf_range(40,196))

# Only an actual collision earns a refund. Auto-repeat and pre-existing
# protection cannot earn one, and a volley spends the window just once.
func incoming(amount,direction,attacker=null):
	# A blocked attack still needs to be visible during the guard reaction.
	reveal_until = maxf(reveal_until,clock+.30)
	var chest = hero+feet.weight+Vector2.DOWN*wading.depth
	if invul<=0.:
		var at = chest-Vector2.DOWN*(49.*feet.stature)
		fx("impact",at,RED,.18,[direction.angle(),false,hero.y-at.y])
		hurt(amount)
		return
	if clock>guard_until+.00001: return
	guard_until = -1.
	guard_flash = .55
	cooldown[guard_button] = maxf(0.,cooldown[guard_button]-.35*delay[guard_button])
	var at = chest-(direction*23.+Vector2(0,52))*feet.stature
	sound.perfect_guard(at)
	illuminate(at,GOLD,1.1)
	fx("impact",at,GOLD,.23,[direction.angle(),true,hero.y-at.y])
	fx("text",hero-Vector2(0,128),GOLD,.75,"Perfect Guard",Vector2.UP*29.)
	for i in range(-4,5):
		fx("spark",at,GOLD,.29,4.,-direction.rotated(i*.29)*(145.-abs(i)*13.))
	if attacker!=null and attacker.k!=3:
		attacker.push = -direction*183.
		attacker.flash = .125
		attacker.reaction = -direction

func hurt(amount):
	if invul > 0: return
	reveal_until = maxf(reveal_until,clock+.30)
	if potions.remaining[potions.WARD]>0.: amount = maxi(1,roundi(amount*.5))
	invul = .57
	hp = maxi(0,hp-amount)
	sound.emit_at("pain",hero,0.,.86 if amount>=20 else 1.,.1,3)
	shake = 4.
	illuminate(hero,RED,.85)
	fx("text",hero-Vector2(0,108),RED,.66,"-"+str(amount),Vector2(0,-39))
	if hp == 0:
		collect_all()
		gear.save()
		change_screen("lost")

func hit(m,amount,push=0.,element=GOLD,contact=Vector2.INF,source=-1,heavy=false,travel=Vector2.ZERO):
	if m.hp <= 0: return
	if potions.remaining[potions.MIGHT]>0.: amount *= 1.3
	var crit = randf() < gear.bonus(4,gear.equipped[4])*.01
	var dmg = maxi(1,roundi(amount*(1.85 if crit else 1.)))
	m.hp -= dmg
	sound.impact(m,dmg,crit,source,heavy)
	if not m.awake: m.repath = 0.
	m.awake = true
	m.flash = .125
	var height = CHEST[m.k]
	var point = m.p-Vector2(0,height) if contact==Vector2.INF else contact
	m.reaction = hero.direction_to(m.p)
	var impact_axis = m.reaction
	if not travel.is_zero_approx():
		# The shoulders recoil along the passing edge. The centre of mass
		# still moves mostly away from the blow, keeping the combo in reach.
		impact_axis = travel.normalized()
		m.reaction = m.reaction.lerp(impact_axis,.32).normalized()
	fx("impact",point,element,.15 if travel!=Vector2.ZERO else .19,[impact_axis.angle(),crit,m.p.y-point.y,m.k])
	if push>0.: m.push = m.reaction*push*(.24 if m.k==3 else 1.)
	fx("text",Vector2(m.p.x,m.p.y-(86 if m.k!=3 else 136)),GOLD if crit else Color.WHITE,.51,str(dmg)+("!" if crit else ""),Vector2(randf_range(-24,24),-56))
	sparks(point,GOLD if crit else element,5)
	if m.hp <= 0:
		fx("ashes",m.p,GOLD,.42,[m.k,m.p.angle_to_point(hero),m.get("species",-1)])
		sparks(m.p-Vector2(0,39),VIOLET if area==1 else GOLD,15)
		if m==guardian and area!=world.RILL:
			world.unlocked = true
			world.last_cell = Vector2i(-1,-1)
			sound.emit_at("gate",m.p)
			news = "First Light awaits" if area==world.CITY else "The gate is open"
			notice = 2.
		gear.kills += 1
		gear.coins += 2 if m.k==3 else 1
		if gear.kills%12==0:
			level += 1
			sound.ui("level")
			hp = gear.max_hp()
			fx("text",hero-Vector2(0,80),GOLD,1.3,"LEVEL "+str(level),Vector2(0,-30))
		if area==world.RILL:
			world.CiderRoad.defeat(self,m)
		elif m.k == 3 or (area!=world.PROLOGUE and gear.kills%3==1):
			var part = 0 if gear.kills==1 or m.k==3 else randi()%5
			var item = gear.regent_drop(drops) if area==world.CITY and m==guardian else gear.roll_drop(part,drops,m.k==3)
			spawn_drop(m.p,part,item,m.k==3)
		potions.reward(self,m)

# Choose the destination once. Leave the space directly in front of the
# approaching knight clear, and throw from the lining over the near lip.
func drop_site(origin,from_case):
	var bearing = hero.angle_to_point(origin)+.78+drops.size()*2.4
	var side = -1. if hero.x>origin.x else 1.
	var best = origin
	var score = -INF
	for j in 8:
		var step = Vector2.from_angle(bearing+j*TAU/8.)*Vector2(48,33)
		if from_case:
			var direction = side if j%2==0 else -side
			var x = [65.,46.,26.,9.][j>>1]*direction
			step = Vector2(x,46.+5.*(j>>1)-x*.25)
		var site = origin+step
		if not world.walkable(site) or not world.clear_line(origin,site): continue
		var distance = minf(71.,site.distance_to(hero))
		for other in drops:
			distance = minf(distance,site.distance_to(other.landing))
		for key in chest_openings:
			distance = minf(distance,site.distance_to(chest_openings[key].landing))
		var quality = distance-.8*j
		if quality>score:
			score = quality
			best = site
		if distance>=67.: break
	return best

# First lift the item into view in the opening. The lid hitting its stop
# supplies the upward impulse, even at a 30 Hz display rate.
const LIFT_TIME = .102

func make_drop(origin,slot,item,boss,from_case):
	var tier = Gear.TIERS[slot][item]
	var landing = drop_site(origin,from_case)
	var delay = (.22 if gear.reduced_motion else .34) if from_case else 0.
	var fall = (LIFT_TIME+.745+.047*tier) if from_case else (.44+.066*tier)
	var dwell = [.49,.62,1.04,1.24][tier]
	var pickup = fall+(maxf(.82,dwell) if from_case else dwell)
	return {"p":origin,"origin":origin,"landing":landing,"tier":tier,"t":-delay,
		"slot":slot,"item":item,"boss":boss,"fall":fall,"pickup":pickup,
		"from_case":from_case,"rebound":.145+.019*tier,"pull":.22}

func spawn_drop(origin,slot,item,boss=false):
	drops.append(make_drop(origin,slot,item,boss,false))

# At contact, keep a little lateral momentum through the first rebound.
# Start a chest throw vertically so the prize actually clears the rim.
func drop_floor(d,t):
	var u = clampf(t/d.fall,0.,1.)
	if d.from_case:
		const RUN_UP = .22
		u = (u*u/(2.*RUN_UP) if u<RUN_UP else u-RUN_UP*.5)/(1.-RUN_UP*.5)
	var skid = 1.-clampf((t-d.fall)/d.rebound,0.,1.)
	return d.origin.lerp(d.landing,u*(1.-.065*skid*skid))

func drop_altitude(d,t):
	var age = t-d.fall
	var force = float(d.tier)
	if age<0.:
		if d.from_case and t<LIFT_TIME: return lerpf(1.,24.,smoothstep(0.,LIFT_TIME,t))
		var start = 24. if d.from_case else 39.
		var flight = d.fall-LIFT_TIME if d.from_case else d.fall
		var elapsed = flight+age
		var gravity = 970. if gear.reduced_motion else 1620.
		return lerpf(start,15.,elapsed/flight)-.5*gravity*elapsed*age
	var bounce = 0.
	if not gear.reduced_motion:
		# Two parabolas with progressively less energy at each contact.
		var phase = age/d.rebound
		var u = phase if phase<1. else minf(1.,(phase-1.)/.43)
		bounce = 4.*u*(1.-u)*(6.+2.5*force)*(1. if phase<1. else .185)
	var hover = 25.+1.2*force
	if not gear.reduced_motion: hover += (1.6+.57*force)*sin(age*(6.3+force))
	var settle = d.rebound*1.43
	var height = lerpf(15.+bounce,hover,smoothstep(settle,settle+.2,age))
	var pull = clampf((t-d.pickup)/d.pull,0.,1.)
	var lift = 0. if gear.reduced_motion else 14.*sin(PI*pull)
	return lerpf(height,43.,smoothstep(0.,1.,pull))+lift

func drop_height(d):
	return drop_altitude(d,d.t)

func advance_drops(dt):
	var index := 0
	while index<drops.size():
		var count := drops.size()
		advance_drop(drops[index],dt)
		if drops.size()==count: index+=1
	# Chests are already saved. Their visual copies never participate in
	# the roll pool, collect_all, or the inventory write on landing.
	if chest_openings:
		for key in chest_openings.keys():
			advance_drop(chest_openings[key],dt)

func advance_drop(d,dt):
	var previous = d.t
	d.t += dt
	if d.from_case and previous<0. and d.t>=0.:
		sound.emit_at("magnet",d.origin,-12.,.79)
	if d.t<0.: return
	if d.from_case and not gear.reduced_motion and previous<LIFT_TIME and d.t>=LIFT_TIME:
		sound.emit_at("mail",d.origin,-13.,.72)
	if previous<d.fall+d.rebound:
		d.p = drop_floor(d,d.t)
	if previous<d.fall and d.t>=d.fall:
		sound.emit_at("drop"+str(d.tier),d.p,-3.)
		if world.wet(d.p):
			sound.emit_at("splash0",d.p,-10.,1.16)
			fx("ripple",d.p,ICE,.56)
	if d.t<d.pickup: return
	if previous<d.pickup:
		sound.emit_at("magnet",d.p,-9.)
		d.pull = clampf(d.p.distance_to(hero)/780.+.105,.2,.65)
	# Track a moving recipient, including a dash across the return path.
	var u = minf(1.,(d.t-d.pickup)/d.pull)
	d.p = d.landing.lerp(hero,u*u)
	if u<1.: return
	if d.from_case:
		chest_openings.erase(d.origin)
		sound.ui("take"+str(d.tier))
	else:
		collect(d)
	if not gear.reduced_motion:
		var center = hero-Vector2(0,43)
		for j in 5+d.tier:
			var dir = Vector2.from_angle(j*2.4)
			fx("spark",center+dir*6.,Gear.COLORS[d.tier],.22,3.,dir*73.+Vector2.UP*42.)

func collect(d):
	# A king stays defeated once the hero claims the reward.
	if d.boss and world.unlocked and area!=world.MEADOW: remember_journey(false)
	news = d.banked if d.has("banked") else gear.drop(d.slot,d.item,d.boss)
	unread = true
	last_pickup = Vector2i(d.slot,d.item)
	notice = 2.
	if not d.get("from_case",false):
		sound.ui("take"+str(Gear.TIERS[d.slot][d.item]))
		drops.erase(d)

func collect_all():
	potions.settle(self)
	for d in drops.duplicate(): collect(d)

func stride_name():
	if feet.run_mix>.25: return "run" if feet.run_mix>.75 else "jog"
	return "walk" if feet.speed>11. else "idle"

# The same pelvis pivot drives the drawn torso, its shadow, the blade
# sweep and the launch socket. Keep the gait alive through attack clips.
func upper_pose(state,t):
	var stride = smoothstep(5.,110.,feet.speed)
	var beat = feet.phase*TAU
	var rest = 1.-smoothstep(0.,36.,feet.speed) if state=="idle" or (swing>0. and stroke) else 0.
	var tilt = .018*sin(clock*1.35)*rest+.084*feet.bank.x
	var offset = Vector2(0,-1.42*sin(clock*2.7)*rest+1.6*feet.bank.y)
	# Forward pitch lives in the 3D chest joint. A screen-space lean on
	# top doubled it in side views and made the runner rock end to end.
	# Here the shoulders roll across the stride, projected by the facing.
	var roll = stride*lerpf(.023,.043,feet.run_mix)*sin(beat-.56)*feet.direction
	tilt += roll*sin(face)
	if swing>0. and stroke:
		# The sword rig already rotates about the pelvis in three dimensions.
		var gait = 1.-smoothstep(0.,.16,t)*(1.-smoothstep(.72,1.,t))
		if t<.155 and entry_pose and entry_pose.outgoing:
			gait *= 1.-entry_pose.outgoing.influence*(1.-smoothstep(0.,.155,t))
		tilt *= gait
		offset *= gait
	elif swing>0.:
		var front = Vector2.from_angle(attack_dir)
		var recoil = release_kick(t)
		var load = smoothstep(0.,.145,t)*(1.-smoothstep(.145,.28,t))
		var finish = smoothstep(.23,.44,t)*(1.-smoothstep(.44,.84,t))
		var drive = .16 if state=="hew" else (.025 if state=="draw" else .084)
		tilt += front.x*(drive*finish-.075*load)
		# Blend the running lean out through the load and back into the
		# final guard. Keep a little torso sway even during the pass.
		var gather = smoothstep(0.,.21,t)*(1.-smoothstep(.66,1.,t))
		tilt += .15*gather*feet.run_mix*front.x
		offset.y += 2.*feet.run_mix*front.y*gather
		if impact_load>0.:
			var age = clock-impact_time
			var response = impact_load*sin(age*45.)*exp(-age*23.)
			offset -= front*response*3.
			tilt -= front.x*.059*response
		tilt -= front.x*recoil*(.065 if attack_weapon>=4 else .033)
		offset -= front*recoil*(3.3 if attack_weapon>=4 else 1.8)
		var drive_weight = smoothstep(0.,.19,t)*(1.-smoothstep(.72,1.,t))
		offset += front*stride*sin(beat-.4)*2.1*drive_weight
	var pivot = hero+feet.weight-Vector2(0,45.*feet.stature-wading.depth)
	var origin = pivot+(Vector2(0,45)+offset).rotated(tilt)*feet.stature
	return Transform2D(tilt,Vector2.ONE*feet.stature,0.,origin)

func release_kick(t):
	var u = maxf(0.,t-CONTACT)
	return sin(22.*u)*exp(-7.*u)*(1.-smoothstep(.38,.66,u))

func launch_point(hand,item,angle,z):
	if item%Gear.FAMILIES==5: return hand
	# Both crystal centres lie on the longitudinal axis of the solid.
	return hand+Vector2.UP.rotated(angle)*(65. if item==4 else 62.)*z*feet.stature

func weapon_socket():
	var t = progress()
	var pose = upper_pose(clip,t)
	var held = Arms.pose(self,attack_item,clip,t,face)
	var hand = pose*Arms.xy(held.grip)
	return launch_point(hand,attack_item,held.rotation+pose.get_rotation(),held.view.z)

# Launch every lane from a common point. Sweep the short distance from
# the caster to the socket too, so close targets and walls cannot be skipped.
func launch(dir,speed,amount,c,lane=0,relic=-1):
	var socket = weapon_socket()
	var depth = (32. if attack_weapon==5 else 71.)*sin(attack_dir)*feet.stature
	var base = Vector2(socket.x,hero.y+depth)
	var aim = target.p if target!=null else hero
	var heading = base.direction_to(aim) if target!=null and (aim-base).dot(dir)>10. else dir
	var spread = .105 if relic==Gear.Weapon.DAWNSTRING else .135
	projectile(hero,heading.rotated(lane*spread),speed,amount,c,false,lane,relic,base,socket)

func projectile(p,dir,speed,amount,c,enemy,lane=0,relic=-1,base=Vector2.INF,socket=Vector2.INF):
	var attached = socket!=Vector2.INF
	if not attached: base = p
	var lift = base.y-socket.y if attached else 55.
	shots.append({"p":base,"v":dir*speed,"dmg":amount,"c":c,"enemy":enemy,"t":2.1,
		"lane":lane,"item":-1 if enemy else attack_item,"relic":relic,"struck":[],"source":p,"launching":attached,"lift":lift})
	if attached and lane==0:
		fx("release",socket,c,.145,[dir.angle(),lift])

# Share the crystal transform with the continuous strike pose.
func oracle_socket(m):
	var gem = preload("res://cast.gd").oracle_gem(m.dir)
	return m.p+Vector2.from_angle(m.dir)*12.-Vector2(0,8+sin((clock+m.seed)*3)*4)+gem

func current_pose(item):
	var state = clip if swing>0. else stride_name()
	var t = progress() if swing>0. else (feet.phase if state!="idle" else fposmod(clock*.62,1.))
	return Arms.pose(self,item,state,t,face)

# Choose the centre between the outer shoulders of a reachable group.
# Anchor the sector on a real foe, so two opposite packs never average to
# an empty direction. Keep following the cluster only until release.
func sword_bearing(anchor,reach,form,visible=null):
	var axis = hero.angle_to_point(anchor.p)
	var left = 0.
	var right = 0.
	for other in (mobs if visible==null else visible):
		if other.hp<=0 or is_same(other,anchor): continue
		var distance = hero.distance_squared_to(other.p)
		if distance<64. or distance>reach*reach: continue
		var turn = angle_difference(axis,hero.angle_to_point(other.p))
		if absf(turn)>1.24 or (visible==null and not world.clear_line(hero,other.p)): continue
		left = minf(left,turn)
		right = maxf(right,turn)
	form.spread = smoothstep(.12,.75,right-left)
	return axis+(left+right)*.5

# If a companion spell finishes the selected foe, keep the windup on
# this side of the knight. Never turn around to chase a replacement.
func follow_sword(dt):
	var reach = REACH[attack_weapon]
	if target==null or target.hp<=0 or not world.clear_line(hero,target.p):
		target = null
		var forward = Vector2.from_angle(attack_dir)
		var best = INF
		for m in mobs:
			if m.hp<=0 or hero.distance_squared_to(m.p)>reach*reach: continue
			var alignment = forward.dot(hero.direction_to(m.p))
			if alignment<.25 or not world.clear_line(hero,m.p): continue
			var cost = hero.distance_to(m.p)-alignment*32.
			if cost<best:
				best = cost
				target = m
	if target==null or hero.distance_squared_to(target.p)<=64.: return
	var old_spread = stroke.spread
	var bearing = sword_bearing(target,reach,stroke)
	stroke.spread = move_toward(old_spread,stroke.spread,dt*10.)
	attack_dir = rotate_toward(attack_dir,bearing,dt*8.)

# A press just before recovery ends is retained, even if the finger lifts.
# Held actions use the same path without enqueuing repeats.
func cast(index, press=false, queued_age=INF):
	if screen != "": return
	if cooldown[index]>0 or dash_time>0 or pending or swing>duration*.53:
		if press and cooldown[index]<=BUFFER:
			buffered = index
			buffer_left = BUFFER
		return
	var item = gear.equipped[0]
	var weapon = item%Gear.FAMILIES
	var aim = Vector2.from_angle(face)
	var best = INF
	var distance = INF
	var focus = null
	var next_beat = combo if chain_left>0. else 0
	var form = sword_forms[item][next_beat] if index==0 and item in sword_forms else null
	var cleave = form and form.crossing
	var limit = REACH[weapon]+36. if index==0 and weapon<4 else 510.
	# A crossing cut scores every pair in the group. Test each sight
	# line only once, preserving spawn order for ties. Never reuse this
	# list on a later frame, when a target may be behind cover.
	var visible = null
	if cleave:
		visible = []
		for m in mobs:
			if m.hp>0 and hero.distance_to(m.p)<=limit and world.clear_line(hero,m.p):
				visible.append(m)
	for m in (visible if cleave else mobs):
		if m.hp<=0: continue
		var d = hero.distance_to(m.p)
		if not cleave and (d>limit or not world.clear_line(hero,m.p)): continue
		var axis = hero.direction_to(m.p)
		var score = d + 13.*(1.-aim.dot(axis))
		if index==0 and weapon<4 and d>REACH[weapon]+20.: score += 43.
		if cleave and d<=REACH[weapon]:
			# Prefer a tight pair over an isolated opponent a little closer.
			# Beyond the cut's reach a neighbour cannot influence targeting.
			for other in visible:
				if is_same(m,other): continue
				if hero.distance_squared_to(other.p)>REACH[weapon]*REACH[weapon]: continue
				var alignment = axis.dot(hero.direction_to(other.p))
				if alignment>.33:
					score -= 13.+6.*alignment
		if m == target: score -= 13.
		if score < best:
			focus = m
			best = score
			distance = d
	target = focus
	if cleave: form.spread = 0.
	if focus != null and distance>.1:
		aim = hero.direction_to(focus.p)
		if cleave: aim = Vector2.from_angle(sword_bearing(focus,REACH[weapon],form,visible))
	# Capture the outgoing local motion before changing target or clip.
	var outgoing = current_pose(item)
	entry_pose = outgoing.local
	entry_pose.outgoing = outgoing.skeleton
	recovery = null
	touched.clear()
	previous_cut = .18
	impact_load = 0.
	attack_dir = aim.angle()
	action = index
	if index==0:
		combo = (combo+1)%3 if chain_left>0 else 1
		chain_left = .81
	stroke = sword_arts.get(item) if index==1 else form
	if index==0: delay[0] = stroke.seconds if stroke else DELAY[weapon]
	cooldown[index] = delay[index]
	clip = stroke.clip if stroke else BASIC_CLIPS[weapon][combo]
	if index==1 and weapon<4 and not stroke: clip = ["drive","hew","drive","sweep"][weapon]
	if index==2: clip = "cast"
	duration = [delay[0],.35,.41][index]
	swing = duration
	# Give the opening pose room to read, without slowing the combo or
	# changing the skill timers. CONTACT remains frame eight of the artwork.
	release_phase = [.43,.43,.39,.45,.39,.44][weapon] if index==0 else CONTACT
	if stroke: release_phase = stroke.contact
	contact_frame = release_phase
	pending = true
	attack_item = item
	attack_weapon = weapon
	attack_cape = gear.equipped[2]
	power = gear.bonus(0,item)+level-1
	blast = gear.bonus(2,attack_cape)
	# Step into reach progressively during anticipation. Never pull a retreating player back.
	step = Vector2.ZERO
	close_grip = 0.
	if index==0 and weapon<4 and focus!=null:
		if velocity.dot(aim)>-24:
			# At full pike extension, step through the reach lost to
			# shorter arms. The point must still physically touch.
			var extension = Arms.REACH*(1.-feet.stature) if weapon==2 else 0.
			step = aim*clampf(distance-REACH[weapon]*.72,0.,20.+extension)
		# Fold the elbow to put the blade past the wrist in close quarters.
		close_grip = 1.-smoothstep(33.,65.,distance-step.length())
	if index!=0:
		# A queued tap keeps its original timestamp, even if the player
		# held the same button through the previous move's recovery.
		var age = 0. if press else queued_age
		if age<=GUARD_WINDOW and invul<=0.:
			guard_until = clock+GUARD_WINDOW-age
			guard_button = index
		invul = maxf(invul,.21)
	if area==world.PROLOGUE and mobs: strand.tried[index] = true
	sound.windup(item,index,attack_cape,duration*release_phase)

func release_attack():
	pending = false
	var index = action
	var weapon = attack_weapon
	var cape = attack_cape
	sound.release(attack_item,index,cape,combo)
	var dir = Vector2.from_angle(attack_dir)
	var origin = hero-Vector2(0,49)
	var dist = INF if target==null else hero.distance_to(target.p)
	if index==2:
		var tint = [GOLD,ICE,VIOLET,Color("79f4aa"),Color("c89bff")][cape]
		illuminate(hero,tint,1.)
		fx(["solar","tide","storm","briar","ward"][cape],hero,tint,.52 if cape==2 else .94,320.)
		sparks(origin,tint,36)
		invul = maxf(invul,.84)
		shake = 5.
		if cape==4:
			shots = shots.filter(func(s): return not s.enemy or s.p.distance_to(hero)>320.)
			ward_time = 2.45
			invul = maxf(invul,ward_time)
		if cape==1: hp = mini(gear.max_hp(),hp+45)
		if cape==2:
			storm = 3.
			storm_tick = .5
		for m in mobs:
			if hero.distance_to(m.p)<320 and world.clear_line(hero,m.p):
				hit(m,power*[4.,2.,2.6,3.,3.2][cape]+blast,30. if cape==3 else 300.,tint)
				if cape==3:
					m.slow = 4.5
					m.bound = true
				if cape==2: fx("thunder",m.p,VIOLET,.52)
		return
	if index==1 and attack_item>=Gear.FAMILIES:
		relic_skill(dir)
		return
	if weapon >= 4:
		var n = (7 if weapon == 5 else 5) if index==1 else 1
		var hue = VIOLET if weapon==4 else GOLD
		illuminate(origin+dir*27,hue,.64)
		for i in n:
			var lane = i-int(n*.5)
			launch(dir,575,power*POWER[weapon]*(2.2 if index else 1.),hue,lane)
		return
	# Basic melee is resolved after the animated wrist and pelvis advance.
	if index==0: return
	var reach = 209.
	var hue = [GOLD,ICE,Color("61f5ff"),Color("ff8751")][weapon]
	invul = maxf(invul,.43)
	if weapon in [0,2]:
		dash = dir*minf(1080.,maxf(0.,dist-23.)/.14)
		dash_time = .14
		echo_timer = 0.
		var travel = 0.
		while travel<reach:
			var next = minf(reach,travel+7.)
			if not world.clear_line(hero+dir*travel,hero+dir*next): break
			travel = next
		if travel>0.:
			var count = clampi(ceili((travel-9.)/28.),0,7)
			var wave = fx("rush" if weapon==0 else "spear",hero,hue,.78,[attack_dir,travel,count])
			wave.merge({"previous":0.,"next":0,"done":false,"struck":[],"damage":power*3.2})
		return
	elif weapon==1:
		fx("frost",hero,hue,.96,attack_dir)
	else:
		fx("cyclone",hero,hue,.61,attack_dir)
	var connected = false
	for m in mobs:
		if m.hp<=0: continue
		if hero.distance_to(m.p)<=reach+(26 if m.k==3 else 0) and world.clear_line(hero,m.p):
			hit(m,power*3.2,185,hue)
			if weapon==1 and m.slow<2.4:
				m.slow = 2.4
				m.bound = false
			connected = true
	if connected:
		shake = 2.8
		illuminate(origin+dir*minf(reach,dist),hue,.9)

# The leading edge does the work. Collide the segment actually crossed by
# the spell this tick, then leave the fading trail behind with no extra hits.
func advance_rush(f,t):
	if f.done: return
	var dir = Vector2.from_angle(f.extra[0])
	var head = minf(1.,t*5.2)*f.extra[1]
	var start = f.p+dir*f.previous
	var end = f.p+dir*head
	if f.kind=="rush":
		while f.next<f.extra[2] and f.next*28.+9.<=head:
			var p = f.p+dir*(9.+f.next*28.)
			if world.wet(p): fx("steam",p,ICE,.6)
			else: grove.affect(self,p,43.,"fire")
			f.next += 1
	for m in mobs:
		if m.hp<=0 or m in f.struck: continue
		var point = Geometry2D.get_closest_point_to_segment(m.p,start,end)
		if m.p.distance_to(point)>(64. if m.k==3 else 44.): continue
		if not world.clear_line(f.p,m.p): continue
		if f.struck.is_empty():
			shake = 2.8
		f.struck.append(m)
		hit(m,f.damage,185.,f.c)
		m.push = dir*(44. if m.k==3 else 185.)
		illuminate(m.p-Vector2(0,49),f.c,.9)
	f.previous = head
	f.done = head>=f.extra[1]


# Use the very same pose, projection and grip angle as draw_hero(). Sample
# intermediate angles too, so a dropped frame cannot skip a narrow target.
func blade_at(t):
	var held = Arms.pose(self,attack_item,clip,t,face)
	var body = upper_pose(clip,t)
	var tip = held.tip
	if attack_item==Arms.SABER: tip += Arms.project(held.model.x*Arms.CURVE,face)
	return [body*Arms.xy(held.grip),body*Arms.xy(tip),tip.z*.5*feet.stature]

func sweep_melee(previous_root,dt):
	var end = minf(.55,progress())
	if end<=previous_cut: return
	var start = previous_cut
	# Split at contact so low frame rates never skip the central pose.
	var split = clampf(CONTACT,start,end)
	var windup = ceili((split-start)*48.)
	var follow_through = ceili((end-split)*48.)
	var thrust = clip=="drive"
	var heavy = attack_weapon==3 or combo==0
	var tint = [Color("ffdaa2"),ICE,Color("fff3dc"),Color("ffb778"),VIOLET,GOLD,
		Color("ff90aa"),Color("ff9c5e"),Color("85ebff"),Color("d4a1ff"),ICE,GOLD,
		Color("ffadc9"),Color("ffcb86")][attack_item]
	for j in windup+follow_through:
		var t = split
		if j+1<windup: t = lerpf(start,split,float(j+1)/windup)
		if j>=windup: t = lerpf(split,end,float(j+1-windup)/follow_through)
		var blade = blade_at(t)
		# Interpolate displacement between simulation samples. Without it
		# every point of a low-frame-rate lunge inherits the last root.
		var fraction = (t-start)/(end-start)
		var root = previous_root.lerp(hero+feet.weight,fraction)
		var delta = root-(hero+feet.weight)
		var hand = blade[0]+delta
		var tip = blade[1]+delta
		var depth = Vector2(tip.x,root.y+blade[2])
		var height = depth.y-tip.y
		if not world.clear_line(hero,depth):
			var distance = hero.distance_to(depth)
			while distance>0.:
				distance = maxf(0.,distance-6.)
				depth = hero+hero.direction_to(depth)*distance
				if world.clear_line(hero,depth): break
			tip = depth-Vector2.DOWN*height
		var strength = smoothstep(.18,.29,t)*(1.-smoothstep(.36,.43 if thrust else .55,t))
		var travel = tip-cut_path.back().b if cut_path and (j>0 or start>.18) else tip-hand
		cut_path.append({"p":depth,"a":hand.lerp(tip,.42),"b":tip,"t":clock-(1.-fraction)*dt,
			"c":tint,"strength":strength,"thrust":thrust,"start":previous_cut==.18 and j==0})
		var cleave = stroke and stroke.crossing
		if cleave and t>=.25 and t<CONTACT:
			cut_path.back().grip = hand
		if pending or t<CONTACT: continue
		strike_edge(hand,tip,tint,heavy,travel)
		# The leading half of a crossing cut has already passed through
		# the near shoulder. Resolve its visible trail on release, never
		# during anticipation. A thrust or overhead keeps its direct line.
		if cleave and t==CONTACT:
			for i in range(cut_path.size()-2,0,-1):
				var edge = cut_path[i]
				if not edge.has("grip"): break
				strike_edge(edge.grip,edge.b,tint,heavy,edge.b-cut_path[i-1].b)
	previous_cut = end

func strike_edge(hand,tip,tint,heavy,travel):
	var forward = Vector2.from_angle(attack_dir)
	for m in mobs:
		if m.hp<=0 or hero.distance_squared_to(m.p)>190.*190. or m in touched: continue
		if forward.dot(hero.direction_to(m.p))<.04: continue
		var center = m.p-Vector2.DOWN*CHEST[m.k]
		var spine = Vector2.DOWN*SPINE[m.k]
		var pair = Geometry2D.get_closest_points_between_segments(hand,tip,center-spine,center+spine)
		var nearest = pair[0]
		var radius = RADIUS[m.k]+(4. if heavy else 0.)
		if nearest.distance_squared_to(pair[1])>radius*radius: continue
		if not world.clear_line(hero,m.p): continue
		if touched.is_empty():
			impact_time = clock
			impact_load = 1.24 if heavy else .84
			shake = 1.95 if heavy else 1.05
			illuminate(nearest,tint,.35)
		touched.append(m)
		hit(m,power*POWER[attack_weapon]*(1.55 if combo==0 else 1.),132. if heavy else 88.,tint,nearest,attack_item,heavy,travel)

func relic_skill(dir):
	var point = hero+dir*minf(168.,hero.distance_to(target.p) if target!=null else 168.)
	invul = maxf(invul,.38)
	shake = 2.
	match attack_item:
		Gear.Weapon.NIGHTGLASS:
			# Restore a little health per target caught in the crescent.
			fx("slash",hero-Vector2(0,49),RED,.39,[attack_dir,199.,1])
			var heal = 0
			for m in mobs:
				if m.hp>0 and hero.distance_to(m.p)<205. and dir.dot(hero.direction_to(m.p))>-.2 and world.clear_line(hero,m.p):
					hit(m,power*3.1,130.,RED)
					heal += 7
					fx("drain",m.p,RED,.48,hero)
			heal = mini(gear.max_hp()-hp,mini(28,heal))
			hp += heal
			if heal: fx("text",hero-Vector2(0,112),ICE,.58,"+"+str(heal),Vector2.UP*33.)
		Gear.Weapon.EMBERFANG, Gear.Weapon.STARFALL:
			var gravity = attack_item==Gear.Weapon.STARFALL
			var radius = 158. if gravity else 111.
			var duration_s = .52 if gravity else .33
			var color = VIOLET if gravity else Color("ff7636")
			fields.append({"p":point,"radius":radius,"t":duration_s,"gravity":gravity,"damage":power*(4.2 if gravity else 3.8),"c":color})
			fx("well" if gravity else "fuse",point,color,duration_s,radius)
			if not gravity:
				for m in mobs:
					if m.hp>0 and m.p.distance_to(point)<radius and world.clear_line(point,m.p):
						hit(m,power*1.25,28.,color)
		Gear.Weapon.STORMSPIRE:
			var origin = hero
			var struck = []
			for jump in 5:
				var nearest = null
				var distance = 216. if jump else 295.
				for m in mobs:
					var d = origin.distance_to(m.p)
					if d<distance and m.hp>0 and not m in struck and world.clear_line(origin,m.p):
						nearest = m
						distance = d
				if nearest==null: break
				struck.append(nearest)
				fx("arc",origin,ICE,.38+jump*.04,nearest.p)
				fx("thunder",nearest.p,ICE,.31)
				hit(nearest,power*(3.25-.36*jump),64.,ICE)
				origin = nearest.p
			if struck.is_empty(): fx("arc",hero,ICE,.29,point)
		Gear.Weapon.WINTERBLOOM:
			launch(dir,490.,power*2.35,ICE,0,attack_item)
		Gear.Weapon.DAWNSTRING:
			for lane in [-1,0,1]:
				launch(dir,720.,power*2.1,GOLD,lane,attack_item)

		Gear.Weapon.POMMEL:
			var blush = Gear.BLOSSOM
			var caught = 0
			fx("petals",hero,blush,.62,attack_dir)
			for m in mobs:
				if m.hp<=0 or hero.distance_to(m.p)>208. or dir.dot(hero.direction_to(m.p))<.25: continue
				if not world.clear_line(hero,m.p): continue
				hit(m,power*2.85,90.,blush)
				caught += 1
			var saved = minf(cooldown[2],minf(3.,1.5*caught))
			if saved>0.:
				cooldown[2] -= saved
				fx("text",hero-Vector2(0,110),blush,.72,"Cape -%.1fs"%saved,Vector2.UP*29.)
		Gear.Weapon.BELL:
			var copper = Gear.COPPER
			var radius = 182.
			fx("vespers",hero,copper,.75,radius)
			for m in mobs:
				if m.hp>0 and hero.distance_to(m.p)<radius and world.clear_line(hero,m.p):
					hit(m,power*2.65,250.,copper)
			for shot in shots.duplicate():
				if shot.enemy and shot.p.distance_to(hero)<radius and world.clear_line(hero,shot.p):
					sparks(shot.p+Vector2.UP*shot.lift,copper,6)
					shots.erase(shot)

func update_fields(dt):
	var index := 0
	while index<fields.size():
		var field: Dictionary = fields[index]
		field.t -= dt
		# A fuse has no continuous pull or damage. Only query enemies
		# on detonation. Gravity still resolves on every simulation step.
		if field.gravity or field.t<=0.:
			var radius_sq: float = field.radius*field.radius
			for m in mobs:
				if m.hp<=0 or m.p.distance_squared_to(field.p)>radius_sq or not world.clear_line(field.p,m.p): continue
				if field.gravity:
					m.p = world.move(m.p,(field.p-m.p).limit_length(dt*(65. if m.k==3 else 228.)))
				if field.t<=0.: hit(m,field.damage,190.,field.c)
		if field.t<=0.:
			fields.remove_at(index)
			fx("collapse" if field.gravity else "eruption",field.p,field.c,.49,field.radius)
			illuminate(field.p,field.c,.96)
			shake = 4.
		else: index+=1

func illuminate(at,hue,intensity):
	if pulse>intensity: return
	flash_at = at
	flash_color = hue
	pulse = intensity

# Keep the approach legible at melee range. The inward component stops at
# contact while sideways motion slides around the foe. Ordinary enemies can
# give way when running through a pack, and rushes bypass this constraint.
func close_quarters(start,dt):
	for m in mobs:
		if m.hp<=0: continue
		var radius = [51.,57.,48.,65.][m.k]
		var delta = hero-m.p
		if delta.length_squared()>=radius*radius: continue
		var previous = start-m.p
		var normal = previous.normalized()
		if normal.is_zero_approx(): continue
		var approach = maxf(0.,(start-hero).dot(normal))
		if approach<=0.: continue
		if m.k!=3 and swing<=0 and velocity.length()>80.:
			var side = normal.orthogonal()
			if side.dot(velocity)>0.: side = -side
			m.p = world.move(m.p,(side-normal*.36)*minf(108.*dt,approach))
			delta = hero-m.p
		var overlap = minf(approach,maxf(0.,radius-delta.length()))
		hero = world.move(hero,normal*overlap)

# Keep boots outside the oak case, even after the lid settles. A rounded
# footprint lets a straight joystick input carry the hero past either end.
# Never pull an old save back into a box or move an idle character.
func skirt_caches(start):
	if start==hero: return
	var axis = world.EAST*12.
	for p in world.data.caches:
		if hero.distance_squared_to(p)>2500.: continue
		var foot = Geometry2D.get_closest_point_to_segment(hero,p-axis,p+axis)
		var offset = hero-foot
		if offset.length_squared()>=35.*35.: continue
		var old = start-Geometry2D.get_closest_point_to_segment(start,p-axis,p+axis)
		var normal = old.normalized()
		var inward = (start-hero).dot(normal)
		if inward<=0.: continue
		var tangent = normal.orthogonal()
		if tangent.dot(hero-start)<0.: tangent = -tangent
		var slide = maxf(0.,inward*.6-absf(tangent.dot(hero-start)))
		var lift = minf(inward,35.-offset.length())
		hero = world.move(start,(hero-start)+normal*lift+tangent*slide)

func advance_carry(dt):
	var item = gear.equipped[0]
	var danger = swing>0. or dash_time>0. or combat_view>.05 or chain_left>0. or clock<carriage.alert_until
	carriage.advance(item,feet,dt,danger,wading.depth>.2,gear.reduced_motion)
	if item%Gear.FAMILIES!=0 or carriage.wrist.x<=.5 or swing>0.:
		carriage.grit = 0.
		return
	var body = upper_pose(stride_name(),feet.phase)
	carriage.floor_frame(body,hero,feet.stature,face)
	if danger or gear.reduced_motion or carriage.wrist.x<.985 or feet.speed<18. or absf(feet.turn_lag)>3.:
		carriage.grit = 0.
		return
	# Meter by distance, not frames. Resolve the actual curved point only
	# when a fleck is due. A paused or turning sword leaves no scatter.
	carriage.grit += feet.speed*dt
	if carriage.grit<15.: return
	carriage.grit -= 15.
	var held = current_pose(item)
	var point = held.tip
	if item==Arms.SABER: point += Arms.project(held.model.x*Arms.CURVE,face)
	var p = body*Arms.xy(point)
	if not world.clear_line(hero,p): return
	if world.wet(p):
		fx("ripple",p,ICE,.38)
	else:
		var stone = sound.paving(self,p)
		var rear = -Vector2.from_angle(face)
		var flick = rear*(43. if stone else 19.)+Vector2.UP*(19.+7.*sin(clock*18.))
		fx("spark",p,Color("ffd685") if stone else Color("be9c72"),.14,1.3,flick)

func advance_hero(input,dt):
	var speed = gear.movement_speed(wading.depth/wading.MAX_DEPTH)
	if potions.remaining[potions.HASTE]>0.: speed *= 1.25
	# Integrate the ramp, including a partial frame at the target speed.
	var acceleration = 2350. if input.is_zero_approx() else 1940.
	if velocity.dot(input)<0.: acceleration = 2760.
	var before = velocity
	var ramp = minf(dt,before.distance_to(input*speed)/acceleration)
	velocity = before.move_toward(input*speed,acceleration*dt)
	var displacement = velocity*dt + (before-velocity)*(.5*ramp)
	var dashing = dash_time>0.
	var start = hero
	var previous_root = hero+feet.weight
	if dash_time>0:
		if echo_timer<=0.:
			var held = current_pose(gear.equipped[0])
			fx("echo",hero,ICE,.155,[face,held,upper_pose(clip,progress())])
			echo_timer=.022
		hero = world.move(hero,dash*minf(dt,dash_time))
		dash_time -= dt
	else:
		hero = world.move(hero,displacement)
		if pending:
			# The stick can reverse on the same frame as the press, before
			# velocity catches up. Give up the rest of the automatic step.
			if step.dot(input)<-.2*step.length(): step = Vector2.ZERO
			var phase = 1.-swing/duration
			var move = smoothstep(0.,release_phase,phase)-smoothstep(0.,release_phase,phase-dt/duration)
			hero = world.move(hero,step*move)
		close_quarters(start,dt)
		skirt_caches(start)
	var repeating = (touches.find_key(0)!=null or Input.is_key_pressed(KEY_J) or buffered==0) and cooldown[0]<.16
	var distance = start.distance_to(hero)
	moving = distance>.02
	if moving:
		var gait = hero-start
		travel_face = rotate_toward(travel_face,gait.angle(),dt*23.)
		if swing<=0 and not repeating: face = rotate_toward(face,travel_face,dt*25.)
	if swing>0:
		# Follow a moving target during the windup, then commit to the strike.
		if action==0 and pending and stroke and stroke.crossing:
			follow_sword(dt)
		elif pending and target!=null and target.hp>0 and hero.distance_squared_to(target.p)>64.:
			attack_dir = rotate_toward(attack_dir,hero.angle_to_point(target.p),dt*8.)
		var returning = moving and progress()>.73 and not repeating
		# Ease back into the travel bearing. A full reversal still has enough
		# time to line up before contact, including at the lowest frame rate.
		var turn_rate = 13. if returning else maxf(19.,PI/(duration*release_phase))
		face = rotate_toward(face,travel_face if returning else attack_dir,dt*turn_rate)
		if stroke: stroke.facing = face
	# The hips load before the hands move. Keep vertical knee flexion
	# separate from the shift across the floor, including when strafing.
	var melee = swing>0 and action==0 and attack_weapon<4
	var weight = Vector2.ZERO
	var twist = 0.
	var bend = 0.
	var pivot = 0.
	var plant = 0.
	if swing>0. and stroke:
		var t = progress()
		var front = Vector2.from_angle(face)
		var load = SwordRig.transfer(stroke,t)
		weight = front*load.y+front.orthogonal()*load.x
		twist = load.w
		bend = load.z
		pivot = .31*stroke.weight*SwordRig.pulse(t,.171,.39,.723)
		if t<.24: plant = duration*release_phase*.84
		if impact_load>0.:
			var age = clock-impact_time
			var response = impact_load*sin(age*45.)*exp(-age*23.)
			weight -= front*response*3.
			bend += 1.65*response
	elif swing>0:
		var t = progress()
		var front = Vector2.from_angle(attack_dir)
		var load = smoothstep(0.,.12,t)*(1.-smoothstep(.12,.30,t))
		var drive = smoothstep(.105,.32,t)*(1.-smoothstep(.43,.88,t))
		var settle = smoothstep(.31,.47,t)*(1.-smoothstep(.47,.86,t))
		var heavy = clip in ["hew","sweep"]
		var force = 1.18 if heavy else (1. if attack_weapon<4 else .62)
		var side = -1. if clip=="return" else 1.
		var reach = 8.6 if clip=="drive" else 6.1
		weight = front*(reach*drive-4.*load)*force
		weight += front.orthogonal()*(2.3*load-2.8*settle)*side*force
		# The pelvis leads the chest, then brakes while the arms continue.
		var uncoil = smoothstep(.08,.30,t)*(1.-smoothstep(.42,.91,t))
		twist = side*force*(.43*uncoil-.29*load+.13*settle)
		if clip=="return": twist += .23*drive
		bend = force*(2.8*load+1.5*drive+3.1*settle)
		if clip=="hew": bend = 2.*drive+5.4*settle
		if clip=="draw":
			twist = .38*drive
			weight = front*(load-2.*drive)
	var closing = (swing>0. or chain_left>.27) and velocity.length()<30.
	feet.advance(hero,hero-start,face,dt,dashing,weight,closing,twist,bend,pivot,plant)
	tracks.advance(world,feet,dt)
	wading.advance(world.water_depth(hero),hero-start,gear.equipped[2],dt)
	advance_carry(dt)
	if pending and progress()>=CONTACT:
		release_attack()
		if melee and not world.wet(hero):
			# Brief grit at the supporting foot tracks the transfer of weight.
			var support = 1 if feet.lift[0]>feet.lift[1] else 0
			if feet.lift[support]<1.:
				for side in [-1,1]:
					fx("spark",feet.sole[support],Color("c9ac85"),.16,2.,
						-Vector2.from_angle(attack_dir+side*.56)*61.+Vector2.UP*29.)
	while cut_path and clock-cut_path[0].t>TRAIL_TIME: cut_path.pop_front()
	if melee: sweep_melee(previous_root,dt)
	if feet.landed>=0 and feet.speed>30.:
		var foot = feet.sole[feet.landed]
		var splash = world.wet(foot)
		if splash and not gear.reduced_motion:
			fx("ripple",foot,ICE,.56)
			for i in 4:
				fx("spark",foot,ICE,.18,2.,Vector2(randf_range(-48.,48.),randf_range(-81.,-28.)))
		sound.step(feet.landed,feet.speed,splash)

# Present the contact drawing on the first frame that crosses release.
# Distribute the fractional overshoot across recovery without extending
# the attack, its cooldown or the buffered input window.
func progress():
	var phase = clampf(1.-swing/duration,0.,1.)
	if phase>=1.: return 1.
	var slash = clip in ["cut","return","sweep"]
	if phase<release_phase:
		var u = phase/release_phase
		# The middle key already has the elbow extended. Give the last
		# quarter of the motion more samples than the change of guard.
		var bias = .04 if stroke else (.29 if slash else (.16 if clip=="draw" else .42))
		u += bias*u*(1.-u)
		return u*CONTACT
	var recovery_time = maxf(0.,phase-contact_frame)/(1.-contact_frame)
	if stroke:
		# Match angular velocity on either side of the impact frame.
		var rate = (1.-contact_frame)*CONTACT*.96/((1.-CONTACT)*release_phase)
		recovery_time *= lerpf(rate,1.,recovery_time)
	elif slash:
		# Spend more frames carrying momentum through the target, then
		# gather for the next guard without extending the cooldown.
		var drag = .55 if clip=="return" else .34
		recovery_time *= 1.-drag*(1.-recovery_time)
	return lerpf(CONTACT,1.,recovery_time)

# Keep close attacks a readable beat apart. The first attacker commits
# to a point, giving the player the option to move or time a guard.
func can_telegraph(m):
	for other in mobs:
		if is_same(m,other) or other.hp<=0: continue
		if other.surge>0.: return false
		if other.wind<=0.: continue
		if m.k==3 or other.k==3: return false
		if (m.k==2)==(other.k==2) and other.wind>.20: return false
	return true

func surge_duration():
	return .9 if area==world.CITY else SURGE_WIND

# The warning and the actual projectiles sample the same locked angles.
# The Regent alternates his open flank. At half life, two outer rays
# unfold without changing the speed or spacing of the inner five.
func surge_angles(m):
	var angles = PackedFloat32Array()
	if area==world.CITY:
		for i in m.rays: angles.append(m.surge_angle+(i-(m.rays-1)*.5)*.51)
	else:
		for i in 8: angles.append(m.surge_angle+i*PI/4.)
	return angles

func surge_turn(m,dt):
	var city = area==world.CITY
	if m.surge>0.:
		m.surge -= dt
		if m.surge<=.00001:
			m.surge = 0.
			sound.emit_at("pulse",m.p,0.,1.21 if city else .72)
			if city:
				illuminate(m.p-Vector2(0,59),GOLD,.92)
				m.rest_until = clock+.59
			for angle in surge_angles(m):
				var speed = 165. if city else 98.
				var power = 14+gear.cycle*2 if city else 10
				projectile(m.p,Vector2.from_angle(angle),speed,power,GOLD if city else VIOLET,true)
			m.wait = maxf(m.wait,.92 if city else .48)
		return true
	if clock<m.rest_until: return true
	if clock<m.phase or not can_telegraph(m) or not world.clear_line(m.p,hero): return false
	m.surge = surge_duration()
	m.surge_angle = m.p.angle_to_point(hero)
	if city:
		m.rays = 5 if m.hp*2>m.max else 7
		m.surge_angle += m.turn*.51
		m.turn *= -1
		m.phase = clock+4.35
		sound.emit_at("warn_regent",m.p,-3.,1.,.12,2)
	else:
		m.phase = clock+3.4
		sound.emit_at("warn3",m.p,-3.,1.33,.12,2)
	return true

func enemy_turn(m,dt):
	var distance = hero.distance_to(m.p)
	var patrol = m.patrol
	m.flash = maxf(0.,m.flash-dt)
	if distance>640. and m.awake:
		m.awake = false
		m.surge = 0.
		m.wind = 0.
		m.recover = 0.
		m.flash = 0.
		m.push = Vector2.ZERO
		m.repath = 0.
		m.running = false
		patrol.rest(m.p,m.k)
	if distance>800. and not get_viewport_rect().grow(160.).has_point(m.p+position):
		m.running = false
		if m.p.distance_to(m.home)>Patrol.RANGE[m.k] and hero.distance_to(m.home)>800. and not get_viewport_rect().grow(160.).has_point(m.home+position):
			m.p = m.home
			patrol.rest(m.p,m.k)
		return
	var from_home = m.p.distance_to(m.home)
	var leash = from_home>530. and distance>180.
	if not m.awake and not leash and started and distance<=(355 if m.k==3 else 263) and world.clear_line(m.p,hero):
		m.awake = true
		m.repath = 0.
	if leash or (not m.awake and from_home>Patrol.RANGE[m.k]+2.):
		if m.awake:
			m.surge = 0.
			m.wind = 0.
			m.recover = 0.
			m.repath = 0.
			m.awake = false
		m.repath -= dt
		if m.repath<=0 or m.p.distance_to(m.via)<7:
			m.via = world.waypoint(m.p,world.path(m.p,m.home),8)
			m.repath = .4
		var step = (m.via-m.p).limit_length(dt*86.)
		var next = world.move(m.p,step)
		m.dir = rotate_toward(m.dir,(step/Patrol.PLANE).angle(),dt*6.)
		m.running = next!=m.p
		m.stride += ((next-m.p)/Patrol.PLANE).length()/(56.*Patrol.SCALE[m.k])
		m.p = next
		patrol.alert(dt)
		patrol.goal = next
		return
	if not m.awake:
		patrol.tick(self,m,dt)
		return
	if distance<225.: carriage.alert_until = clock+.4
	patrol.alert(dt)
	m.repath -= dt
	m.slow -= dt
	m.wait -= dt
	m.recover -= dt
	m.running = false
	if m.wind<=0 and m.recover<=0 and clock>=m.rest_until:
		# The Regent turns into the locked fan and holds his finish. A dodge
		# during the warning should never make him appear to re-aim.
		var facing = m.surge_angle if m.surge>0. and area==world.CITY else m.p.angle_to_point(hero)
		m.dir = rotate_toward(m.dir,facing,11.*dt)
	# Integrate the decelerating impulse only up to the stop. A recoil
	# or moth dive should cover the same distance at 20 and 120 Hz.
	if not m.push.is_zero_approx():
		var coast = minf(dt,m.push.length()/1200.)
		var after = m.push.move_toward(Vector2.ZERO,1200.*dt)
		m.p = world.move(m.p,(m.push+after)*(.5*coast))
		m.push = after
	if m.wind>0:
		m.wind -= dt
		if m.wind<=.00001:
			m.wind = 0.
			m.recover = .29 if m.k==3 else .22
			sound.emit_at("attack"+str(m.k),m.p,0.,1.,.07,2)
			if m.has("species"):
				Bestiary.release(self,m)
				return
			var damage = [10,8,13,22][m.k]+(5 if area==world.CITY else area*3)+gear.cycle*2
			if area==world.PROLOGUE: damage = [5,5,8][m.k]
			if m.k==2:
				var socket = oracle_socket(m)
				var base = Vector2(socket.x,m.p.y+sin(m.dir)*40.)
				# Aim from the actual crystal at the locked mark. If the
				# staff crossed the mark, the launch sweep already covered it.
				var heading = Vector2.from_angle(m.dir)
				if (m.aim-base).dot(heading)>0.: heading = base.direction_to(m.aim)
				projectile(m.p,heading,176,damage,RED,true,0,-1,base,socket)
				patrol.flank(self,m)
			else:
				var radius = [46,42,0,93][m.k]
				fx("rupture",m.aim,RED,.38,radius)
				if m.k==3:
					fx("slash",m.p-Vector2(0,51),RED,.29,[m.dir,114,1])
					illuminate(m.aim,RED,.68)
				else:
					fx("claw",m.aim-Vector2(0,41),RED,.19,m.dir)
				if hero.distance_to(m.aim)<radius and world.clear_line(m.p,hero):
					incoming(damage,Vector2.from_angle(m.dir),m)
				if m.k==3 and area!=world.CITY:
					for i in 10: projectile(m.p,Vector2.from_angle(i*TAU/10+clock),126,12,VIOLET,true)
			m.wait = 1.15 if m.k!=3 else .88
		return
	if m.recover>0: return
	if m.k==3 and area in [1,world.CITY] and surge_turn(m,dt): return
	if m.k==2 and patrol.sidestep(self,m,dt): return
	var delta = hero-m.p
	distance = delta.length()
	var visible = distance<285. and world.clear_line(m.p,hero)
	if m.repath<=0 or m.p.distance_to(m.via)<7:
		m.repath = .32
		m.via = hero if visible or (distance>=285. and world.clear_line(m.p,hero)) else world.waypoint(m.p,world.path(m.p,hero),6)
		m.slot = formation.flank(self,m) if m.k<2 and visible and distance<176. else Vector2.ZERO
	var reach = Bestiary.reach(m) if m.has("species") else formation.REACH[m.k]
	var ready = distance<=reach and visible
	if m.k<2 and m.slot!=Vector2.ZERO:
		# A foe already in contact can commit immediately. Give arrivals
		# a beat to finish moving around the knight to their chosen side.
		var aligned = m.p.distance_to(hero+m.slot)<22. or (m.wait<-.55 and absf(delta.x)>42.)
		ready = ready and (aligned or (distance<39. and m.wait<=0.))
	if ready:
		if m.wait <= 0 and can_telegraph(m):
			m.aim = hero
			m.dir = m.p.angle_to_point(m.aim)
			if m.has("species"): Bestiary.commit(self,m)
			else: m.wind = .74 if m.k==3 else .51
			sound.emit_at("warn"+str(m.k),m.p,-5.,1.,.12)
		return
	var speed = [45,79,38,56][m.k]*(.28 if m.slow>0 else 1.)
	var destination = hero+m.slot if visible else m.via
	var heading = formation.course(m,hero) if visible else m.p.direction_to(destination)
	var v = heading*speed
	# Nightwings bank around the outside of an open approach. Collapse
	# to the navigation route on a bridge or around a blind corner.
	if m.k==1 and distance>95. and visible:
		var bend = smoothstep(95.,185.,distance)*.48*(1. if m.seed>2.5 else -1.)
		var curved = v.rotated(bend)
		if world.clear_line(m.p,m.p+curved*.36): v = curved
	var widths = formation.SIZE
	var width = widths[m.k].x
	var point: Vector2 = m.p
	for other in mobs:
		if is_same(other,m) or other.hp<=0: continue
		var diff: Vector2 = point-other.p
		var gap = width+widths[other.k].x
		if diff.length_squared()<gap*gap:
			# Deflect a head-on approach along the open shoulder instead of
			# cancelling all forward motion behind a stationary ally.
			var away = diff.normalized()
			if away.dot(heading)<-.9:
				away = away.rotated(.68 if away.cross(heading)>0. else -.68)
			v += away*speed*(1.-smoothstep(gap*.42,gap,diff.length()))
	# Keep some forward travel when more than one ally is in the way.
	v += heading*maxf(0.,speed*.42-v.dot(heading))
	var travel = (v*dt).limit_length(m.p.distance_to(destination))
	if visible and m.slot!=Vector2.ZERO and distance<reach+8.:
		# A second foe may deflect the tangent. Remove just the inward
		# motion at contact, keeping the lateral step around the knight.
		var inward = delta.normalized()
		travel -= inward*maxf(0.,travel.dot(inward)-maxf(0.,distance-(reach-10.)))
	var next = world.move(m.p,travel)
	m.running = next.distance_to(m.p)>.01
	var ground_delta = (next-m.p)/Patrol.PLANE
	m.stride += ground_delta.length()/(56.*Patrol.SCALE[m.k])
	m.p = next

# Follow committed attacks, not aggro. A short hold bridges combo gaps
# and hit stop. Chase and patrol never start a reveal.
func advance_mobs(dt):
	move_enemies(dt)
	combat_visibility(dt)

func move_enemies(dt):
	for m in mobs:
		if m.hp<=0: continue
		var stride = m.stride
		enemy_turn(m,dt)
		sound.motion(m,stride,dt)
		if screen!="": return

func combat_visibility(dt):
	var engaged = swing>0.
	for m in mobs:
		if m.hp<=0: continue
		var attacking = m.wind>0. or m.surge>0. or m.recover>0.
		engaged = engaged or attacking
		# A ranged hit can precede aggro. Reveal that recoil locally
		# without opening a second window on the distant knight.
		var reacting = m.flash>0. or (swing>0. and m.awake and m.p.distance_squared_to(hero)<148.*148.)
		if attacking or reacting or m.exposure>0.:
			var fade = .055 if reacting else (.11 if attacking else .29)
			m.exposure = move_toward(m.exposure,float(attacking or reacting),dt/fade)
	if engaged: reveal_until = maxf(reveal_until,clock+.13)
	var open = clock<reveal_until
	combat_view = move_toward(combat_view,float(open),dt/(.09 if open else .38))

# Choose the first surface hit by the swept flight segment, independent
# of camp spawn order. This also covers a target inside the launch socket.
func first_contact(s,start,end):
	var best = INF
	var victim = null
	var segment = start.distance_to(end)
	var limit = (segment+44.)*(segment+44.)
	for m in mobs:
		if m.hp<=0 or m.p.distance_squared_to(start)>limit: continue
		if m in s.struck: continue
		var radius = 44. if m.k==3 else 24.
		var t = 0.
		if start.distance_squared_to(m.p)>radius*radius:
			if segment<=.001: continue
			t = Geometry2D.segment_intersects_circle(start,end,m.p,radius)
		if t<0. or t>=best or not world.clear_line(start,m.p): continue
		best = t
		victim = m
	if victim==null: return null
	return [victim,best]

# Follow the visible missile to its entry point. For socket sweeps,
# large foes or a grazing shot, keep the flash on the torso silhouette.
func shot_impact(m,s,entry,age):
	var lift = lerpf(s.lift,40.,smoothstep(0.,.16,age))
	var point = entry-Vector2.DOWN*lift
	var center = m.p-Vector2.DOWN*CHEST[m.k]
	var spine = Vector2.DOWN*SPINE[m.k]
	var axis = Geometry2D.get_closest_point_to_segment(point,center-spine,center+spine)
	return axis+(point-axis).limit_length(RADIUS[m.k])

func advance_shot(s,dt):
	var start = s.source if s.launching else s.p
	var end = s.p if s.launching else s.p+s.v*dt
	var blocked = not world.clear_line(start,end)
	if blocked:
		# A final frame can cross the target and then enter a wall. Resolve
		# contacts up to its lip before deciding whether to ricochet.
		var safe = start
		for i in 6:
			var mid = safe.lerp(end,.5)
			if world.clear_line(safe,mid): safe = mid
			else: end = mid
		end = safe
	s.p = end
	if not s.launching: s.t -= dt
	s.launching = false
	if s.enemy:
		# Keep the landing visible for a distant shot after its caster
		# has recovered. Ignore passing shots and those behind walls.
		var gap = hero-end
		if not blocked and gap.length_squared()<11664. and gap.dot(s.v)>0.:
			var closest = Geometry2D.get_closest_point_to_segment(hero,end,end+s.v*minf(s.t,.6))
			if closest.distance_squared_to(hero)<42.*42. and world.clear_line(end,hero):
				reveal_until = maxf(reveal_until,clock+.14)
		var near = Geometry2D.get_closest_point_to_segment(hero,start,end)
		if near.distance_squared_to(hero)<441. and world.clear_line(start,hero):
			if invul<=0.: sparks(hero-Vector2(0,43),s.c,6)
			incoming(s.dmg,s.v.normalized())
			s.t = 0.
			return
	else:
		while true:
			var contact = first_contact(s,start,end)
			if contact==null: break
			var m = contact[0]
			var age = maxf(0.,2.1-s.t-(1.-contact[1])*dt)
			var point = shot_impact(m,s,start.lerp(end,contact[1]),age)
			hit(m,s.dmg,63,s.c,point,s.item,false,s.v)
			if s.relic==Gear.Weapon.DAWNSTRING:
				s.struck.append(m)
				fx("solar_spark",m.p,GOLD,.25)
				continue
			if s.relic==Gear.Weapon.WINTERBLOOM:
				fx("bloom",m.p,ICE,.79,s.v.angle())
				for other in mobs:
					if m.p.distance_to(other.p)<143. and world.clear_line(m.p,other.p):
						if other.slow<3.2:
							other.slow = 3.2
							other.bound = false
						hit(other,s.dmg*.78,46.,ICE)
			illuminate(point,s.c,.62)
			s.t = 0.
			return
	if blocked:
		fx("impact",end-Vector2(0,37),s.c,.15,[s.v.angle(),false,37.])
		sound.emit_at("ricochet",end,-4.)
		s.t = 0.

# Compact in drawing order. A rush can append sparks while the wave
# advances. Keep them after the survivors at full lifetime until next tick.
func advance_effects(dt: float):
	var count: int = effects.size()
	var kept := 0
	for i: int in count:
		var f: Dictionary = effects[i]
		var remaining: float = f.t-dt
		f.t = remaining
		var kind: String = f.kind
		if kind=="rush" or kind=="spear": advance_rush(f,1.-remaining/f.life)
		var drift: Vector2 = f.v
		if drift!=Vector2.ZERO: f.p += drift*dt
		if remaining<=0.:
			if kind=="spark" and spare_sparks.size()<192: spare_sparks.append(f)
			continue
		if kept<i: effects[kept] = f
		kept += 1
	if kept==count: return
	for i in range(count,effects.size()):
		effects[kept] = effects[i]
		kept += 1
	effects.resize(kept)

func _process(elapsed):
	if doors.tick(self,minf(elapsed,.08)): return
	if screen!="": return
	queue_redraw()
	if potions.hud.advance(self,elapsed): return
	var dt = minf(elapsed,.05)
	# Recoil, hit flashes and guard reactions run on the participants.
	# Contacts must never consume the next camera/input frame.
	clock += dt
	if gear.detail:
		roosts.advance(self,dt)
		fauna.advance(self,dt)
		shoal.advance(self,dt)
	arrival = maxf(0.,arrival-dt)
	var v = Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
	if stick.length()>.09: v = stick.normalized()*clampf((stick.length()-.09)*1.18,0.,1.)
	if v.length()>.1: started = true
	if not started:
		advance_carry(dt)
		advance_mobs(dt)
		return
	shake = maxf(0,shake-21*dt)
	var previous_swing = swing
	swing -= dt
	if previous_swing>0. and swing<=0.:
		recovery = Arms.pose(self,attack_item,clip,1.,face).local
		entry_pose = null
	elif swing<=-.14:
		recovery = null
	var whoosh = duration*(1.-release_phase*.48)
	if pending and action!=2 and previous_swing>whoosh and swing<=whoosh:
		sound.swing(attack_item,combo,attack_dir)
	if pending and swing>0. and 1.-swing/duration>=release_phase:
		contact_frame = 1.-swing/duration
	invul -= dt
	guard_flash = maxf(0.,guard_flash-dt)
	ward_time = maxf(0.,ward_time-dt)
	notice -= dt
	chain_left -= dt
	pulse = maxf(0.,pulse-dt*3.4)
	for i in 3: cooldown[i] -= dt
	advance_hero(v,dt)
	follow(dt)
	if buffered>=0:
		# Compare the recovery boundary inside this frame with the queue
		# deadline. A 20 Hz frame can cross both in a single simulation step.
		buffer_left -= dt
		var ready = maxf(cooldown[buffered],swing-duration*.53)
		if ready<=.00001 and ready<=buffer_left+.00001 and dash_time<=0. and not pending:
			cooldown[buffered] = 0.
			cast(buffered,false,BUFFER-buffer_left)
			buffered = -1
		elif buffer_left<=0.: buffered = -1
	for i in [2,1,0]:
		if touches.find_key(i)!=null or Input.is_key_pressed(KEYS[i]): cast(i)
	if storm>0:
		storm -= dt
		storm_tick -= dt
		if storm_tick<=0:
			storm_tick = .5
			fx("storm",hero,VIOLET,.44,185)
			for m in mobs:
				if hero.distance_to(m.p)<185 and world.clear_line(hero,m.p):
					hit(m,15,0.,VIOLET)
					fx("thunder",m.p,VIOLET,.29)
	if fields: update_fields(dt)
	grove.tick(self)
	move_enemies(dt)
	if screen!="": return
	# Preserve launch order and process each shot once. Death can change
	# screens mid-flight, so leave unvisited projectiles intact in that case.
	var shot_index := 0
	var pending_shots := shots.size()
	for i in pending_shots:
		var s: Dictionary = shots[shot_index]
		advance_shot(s,dt)
		if s.t<=0.: shots.remove_at(shot_index)
		else: shot_index+=1
		if screen!="": return
	echo_timer -= dt
	advance_effects(dt)
	# Include projectile and rush contacts in the frame that draws them.
	combat_visibility(dt)
	if drops or chest_openings: advance_drops(dt)
	potions.advance(self,dt)
	for i in range(mobs.size()-1,-1,-1):
		if mobs[i].hp<=0: mobs.remove_at(i)
	if exploring: travel()
