extends Node2D
# World voices inherit the arena's camera transform. UI and the stereo score
# bypass distance attenuation and the regional room.
const TRACKS = ["dawn","vault","king","hollow","sunmeads"]
const BEDS = ["leaves","wind","river","embers","rye"]
const BOOTS = ["dirt","stone","splash","bridge"]
const POOL = 24
var voices = []
var interface = []
var bank = {}
var next = {}
var last = {}
var variation = RandomNumberGenerator.new()
var music = AudioStreamPlayer.new()
var outgoing = AudioStreamPlayer.new()
var beds = []
var boots
var track = -1
var fade = 1.
var duck = 0.
var menu_duck = 0.
var pressure = 0.
var engaged = false
var age = 0.
var scan = 0.
var lark_at = 0.
var river = Vector2.INF
var flame = Vector2.INF
var muted = false:
	set(value):
		muted = value
		if is_inside_tree():
			AudioServer.set_bus_mute(0,value)
			if value:
				for v in voices+interface: v.stop()
			suspend(value or get_parent().on_title)

func sample(id):
	if not bank.has(id):
		bank[id] = load("res://audio/"+id+".ogg")
	return bank[id]

func spatial():
	var v = AudioStreamPlayer2D.new()
	v.bus = &"World"
	v.max_distance = 660.
	v.attenuation = 1.45
	v.panning_strength = 1.4
	add_child(v)
	return v

func _ready():
	variation.seed = 8704
	for player in [music,outgoing]:
		add_child(player)
		player.bus = &"Score"
	for i in POOL: voices.append(spatial())
	boots = voices[0]
	for i in 5:
		var player = AudioStreamPlayer.new()
		player.bus = &"Interface"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		interface.append(player)
		add_child(player)
	for id in BEDS:
		var v = spatial()
		v.stream = sample(id)
		v.volume_db = -80.
		beds.append(v)
	AudioServer.set_bus_mute(0,muted)

func suspend(value):
	for player in [music,outgoing]:
		player.stream_paused = value
	if value:
		for v in voices: v.stop()
		for v in beds:
			v.stop()
			v.volume_db = -80.

func score(area):
	var room = AudioServer.get_bus_effect(AudioServer.get_bus_index(&"World"),0)
	room.room_size = .8 if area==1 else .42
	room.wet = .22 if area==1 else .09
	room.damping = .53 if area==1 else .73
	scan = 0.
	next.clear()
	for v in voices: v.stop()
	lark_at = age+1.6
	change_track(4 if area==2 else area)
	suspend(muted or get_parent().on_title)

func change_track(index):
	if track==index: return
	if track>=0:
		var old = music
		music = outgoing
		outgoing = old
		# A quick kill can reverse a crossfade before it has settled.
		if music.playing and music.stream==sample(TRACKS[index]):
			fade = 1.-fade
			track = index
			return
		fade = 0.
	track = index
	music.stream = sample(TRACKS[index])
	music.volume_db = -80. if fade==0. else -5.
	music.play()

func environment(a):
	var boss = false
	engaged = false
	for m in a.mobs:
		if not m.awake or m.hp<=0: continue
		if m.k==3:
			boss = true
			break
		if m.p.distance_squared_to(a.hero)<295.*295.: engaged = true
	change_track(4 if a.area==2 else a.area+(2 if boss else 0))
	if a.area==2 and age>=lark_at and a.screen=="" and a.world.frost(a.hero)<.22:
		var offset = Vector2(variation.randf_range(145.,290.)*(1 if variation.randi_range(0,1) else -1),-155.)
		emit_at("lark"+str(variation.randi_range(0,2)),a.hero+offset,-11.)
		lark_at = age+variation.randf_range(5.5,10.)
	flame = Vector2.INF
	var best = 375.*375.
	for p in a.grove.braziers:
		var d = p.distance_squared_to(a.hero)
		if d<best:
			flame = p
			best = d
	for patch in a.grove.burning:
		var d = patch.p.distance_squared_to(a.hero)
		if d<best and patch.lit_at<=a.clock:
			flame = patch.p
			best = d
	# Probe the same shallow banks as collision, including under bridges.
	river = Vector2.INF
	best = 260.*260.
	for x in range(-8,9):
		for y in range(-8,9):
			var p = a.hero+Vector2(x,y)*32.
			var d = p.distance_squared_to(a.hero)
			if d<best and a.world.wet(p):
				best = d
				river = p

func _process(dt):
	age += dt
	var a = get_parent()
	if muted or a.on_title: return
	scan -= dt
	if scan<=0.:
		scan = .12
		environment(a)
	duck = move_toward(duck,0.,dt*6.)
	fade = minf(1.,fade+dt*(.85 if track>=2 else .54))
	var menu = a.screen!=""
	menu_duck = move_toward(menu_duck,7. if menu else 0.,dt*26.)
	pressure = move_toward(pressure,1. if engaged and track<2 else 0.,dt*.9)
	var db = -5.-duck-menu_duck+pressure*1.5
	music.volume_db = db+linear_to_db(maxf(.0001,sin(fade*PI*.5)))
	if fade<1.:
		outgoing.volume_db = db+linear_to_db(maxf(.0001,cos(fade*PI*.5)))
	elif outgoing.playing: outgoing.stop()
	var frost = a.world.frost(a.hero)
	for i in beds.size():
		var v = beds[i]
		var point = a.hero if i<2 or i==4 else (river if i==2 else flame)
		var audible = point!=Vector2.INF and (i in [2,3] or i==[0,1,4][a.area])
		var gain = 1.
		if a.area==2 and i in [1,4]:
			gain = frost if i==1 else 1.-frost
			audible = gain>.01
		if audible:
			v.position = v.position.lerp(point,1.-exp(-dt*12.)) if v.volume_db>-55. else point
			if not v.playing: v.play(variation.randf()*v.stream.get_length())
		elif v.volume_db<=-65.:
			if v.playing: v.stop()
			continue
		var goal = [-9.,-10.,-5.,-6.,-9.][i]+linear_to_db(gain)-(9. if menu else 0.) if audible else -75.
		v.volume_db = move_toward(v.volume_db,goal,dt*(90. if v.volume_db<-40. else 27.))

# Admission is based on simulation time, never wall time. Reserve the first
# channel for the player's planted boot and protect foreground transients.
func emit_at(id,p,db=0.,pitch=1.,gap=.045,priority=1):
	if muted or get_parent().on_title: return
	if p.distance_squared_to(get_parent().hero)>660.*660.: return
	if age<next.get(id,-1.): return
	var chosen = null
	var oldest = INF
	for i in range(1,voices.size()):
		var v = voices[i]
		if not v.playing:
			chosen = v
			break
		if v.get_meta("priority",0)<=priority and v.get_meta("start",0.)<oldest:
			chosen = v
			oldest = v.get_meta("start",0.)
	if not chosen: return
	next[id] = age+gap
	chosen.set_meta("priority",priority)
	chosen.set_meta("start",age)
	chosen.position = p
	chosen.stream = sample(id)
	chosen.volume_db = db+variation.randf_range(-1.,.6)
	chosen.pitch_scale = pitch*variation.randf_range(.94,1.055)
	chosen.play()

func ui(id,pitch=1.,db=-5.):
	if muted: return
	var v = interface.pop_front()
	interface.append(v)
	v.stream = sample(id)
	v.volume_db = db
	v.pitch_scale = pitch
	v.play()

func step(side,speed,wet):
	if muted or get_parent().on_title: return
	var a = get_parent()
	var surface = 1 if a.area==1 else 0
	var foot = a.world.inverse*a.hero
	for bridge in a.world.data.bridges:
		if foot.x>=bridge[0] and foot.x<=bridge[1] and absf(foot.y-bridge[2])<68.: surface = 3
	if wet: surface = 2
	var id = BOOTS[surface]
	var pick = (last.get(id,0)+variation.randi_range(1,2))%3
	last[id] = pick
	boots.position = a.feet.sole[side]
	boots.stream = sample(id+str(pick))
	boots.pitch_scale = variation.randf_range(.9,1.)+.04*side+minf(speed,200.)*.00055
	boots.volume_db = -13.+minf(speed,200.)*.033
	boots.play()
	emit_at("mail",boots.position,-17.+a.gear.equipped[1],1.1-.08*a.gear.equipped[1],.12,0)

func windup(item,action,cape,span):
	var p = get_parent().hero
	var id = "charge"+str(item) if action!=2 else "invoke"
	emit_at(id,p,-6. if action==0 else -2.,.12/span,.02,2)
	if action==2: emit_at("resonate",p,-9.,.8+.1*cape)

func swing(item,combo,dir):
	var p = get_parent().hero+Vector2.from_angle(dir)*39.
	emit_at("swing"+str(item),p,-6.,[.85,1.,1.12][combo],.025,2)

func release(item,action,cape,combo):
	var p = get_parent().hero
	if action==0:
		emit_at("release"+str(item),p,-2.,[.87,1.,1.09][combo],.025,2)
	else:
		duck = 3.
		emit_at("skill"+str(item if action==1 else 12+cape),p,1.,1.,.03,3)

func impact(m,damage,critical,item,heavy):
	var big = critical or heavy or damage>=36
	var pitch = .82 if big else 1.03
	emit_at("body"+str(m.k),m.p,-2. if big else -5.,pitch,.075,2)
	if item>=0: emit_at("hit"+str(item),m.p,0. if big else -2.,pitch,.063,2)
	if big: emit_at("weight",m.p,-2.,.87 if critical else 1.,.095,2)
	if critical: emit_at("crit",m.p,-4.,1.,.1,2)
	if m.hp<=0:
		emit_at("death"+str(m.k),m.p,1.,1.,.095,3)
		if m.k==3: duck = 5.
	else:
		emit_at("hurt"+str(m.k),m.p,-6.,pitch,.17)

func motion(m,old,dt):
	if m.wind>0 or m.recover>0 or m.flash>0: return
	if m.k==1:
		var t = get_parent().clock+m.seed
		if floor(t*2.35)==floor((t-dt)*2.35): return
	elif not m.running or floor(old*2.)==floor(m.stride*2.): return
	var db = -11. if m.k!=3 else -5.
	emit_at("move"+str(m.k),m.p,db if m.awake else db-5.,1.,.13,0)
