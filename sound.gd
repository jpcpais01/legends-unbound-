extends Node2D
# World voices inherit the arena's camera transform. UI and the stereo score
# bypass distance attenuation and the regional room.
const Song = preload("res://song.gd")
const TRACKS = ["dawn","vault","king","hollow","sunmeads","aurelis","regent","strand"]
const EXPLORATION = [0,1,4,5,7,4]
const CONFRONTATION = [2,3,4,6,7,6]
const BEDS = ["leaves","wind","river","embers","rye","cloister","prism","surf"]
const BOOTS = ["dirt","stone","splash","bridge"]
# Match the energy of the three recordings per surface. The longer
# splashes in particular should never be louder than a planted boot.
const STEP_TRIM = [[-.5,.5,-1.],[1.,1.,0.],[-2.,-4.,-.5],[-1.,-1.5,-1.5]]
const POOL = 24
const BED_DB = [-9.,-10.,-5.,-6.,-9.,-7.,-4.,-7.]
const FLOW_RANGE = 310.
const FLAME_RANGE = 375.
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
var threat = 0.
var respite = 0.
var flow = 0.
var heat = 0.
var mills = PackedVector2Array()
var towers = PackedVector2Array()
var mill = Vector2.INF
var sail_phase = 0
var cue_hold = 0.
var age = 0.
var scan = 0.
var chorus_at = 0.
var songs = {}
var river = Vector2.INF
var flame = Vector2.INF
var prism = Vector2.INF
var muted = false:
	set(value):
		muted = value
		if is_inside_tree():
			AudioServer.set_bus_mute(0,value)
			if value:
				for v in voices+interface: v.stop()
			suspend(value or get_parent().on_title)

func sample(id):
	if songs.has(id): return songs[id][variation.randi_range(0,1)]
	if not bank.has(id):
		bank[id] = load("res://audio/"+id+".ogg")
	return bank[id]

func spatial():
	var v = AudioStreamPlayer2D.new()
	v.bus = &"Effects"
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
	for i in 2: voices[i].bus = &"Footsteps"
	boots = voices[0]
	for i in 5:
		var player = AudioStreamPlayer.new()
		player.bus = &"Interface"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		interface.append(player)
		add_child(player)
	for id in BEDS:
		var v = spatial()
		v.bus = &"Ambience"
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
	# The open stone galleries in Aurelis return a bright, diffuse echo.
	room.room_size = [.42,.8,.42,.71,.37,.57][area]
	room.wet = [.09,.22,.09,.16,.065,.13][area]
	room.damping = [.73,.53,.73,.38,.78,.62][area]
	room.predelay_msec = 36. if area==3 else 24.
	scan = 0.
	threat = 0.
	pressure = 0.
	respite = 0.
	duck = 0.
	cue_hold = 0.
	mill = Vector2.INF
	# Cache the four axle locations once instead of searching every
	# nearby sheaf of wheat during a walk through the fields.
	var w = get_parent().world
	if area==w.MEADOW and mills.is_empty():
		for prop in w.data.props:
			if prop[0]=="mill": mills.append(w.PLANE*Vector2(prop[1],prop[2]))
	if area==w.RILL and towers.is_empty():
		for prop in w.data.props:
			if prop[0] in ["lantern","priory"]:
				towers.append(w.PLANE*Vector2(prop[1],prop[2]))
	next.clear()
	for v in voices: v.stop()
	chorus_at = age+1.6
	change_track(EXPLORATION[area])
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

func scan_water(a):
	# A bridge is solid to navigation. Its river still sounds through the
	# arches, even at midspan where neither bank has a shallow cell.
	var w = a.world
	var total = 0.
	var center = Vector2.ZERO
	flow = 0.
	for span in w.data.bridges:
		var mid = w.PLANE*Vector2((span[0]+span[1])*.5,span[2])
		var half = w.SOUTH*125.
		var at = Geometry2D.get_closest_point_to_segment(a.hero,mid-half,mid+half)
		var gain = 1.-smoothstep(70.,FLOW_RANGE,a.hero.distance_to(at))
		center += at*gain*5.
		total += gain*5.
		flow = maxf(flow,gain)
	# Sample a stable lattice in plan space. Weight shores by proximity
	# so a bend in the road doesn't snap the stereo image between banks.
	var id = w.cell(a.hero)
	var x0 = maxi(0,id.x-id.x%3-18)
	var y0 = maxi(0,id.y-id.y%3-18)
	for y in range(y0,mini(w.SIZE.y,id.y+19),3):
		var row = w.data.surface[y] if a.area==w.RILL else w.data.grid[y]
		for x in range(x0,mini(w.SIZE.x,id.x+19),3):
			if row[x]!="2" and row[x]!="w": continue
			var at = w.PLANE*(w.ORIGIN+(Vector2(x,y)+Vector2(.5,.5))*w.TILE)
			var gain = 1.-smoothstep(32.,FLOW_RANGE,a.hero.distance_to(at))
			center += at*gain*gain
			total += gain*gain
			flow = maxf(flow,gain)
	river = center/total if total>.0001 else Vector2.INF

func scan_fire(a):
	var center = Vector2.ZERO
	var total = 0.
	for p in a.grove.braziers:
		var gain = 1.-smoothstep(42.,FLAME_RANGE,p.distance_to(a.hero))
		center += p*gain*gain
		total += gain*gain
	for patch in a.grove.burning:
		var gain = 1.-smoothstep(42.,FLAME_RANGE,patch.p.distance_to(a.hero))
		gain *= a.grove.intensity(a.clock-patch.lit_at)
		center += patch.p*gain*gain
		total += gain*gain
	flame = center/total if total>.0001 else Vector2.INF
	# A line of burning grass broadens the fire without adding a stream
	# for each blade. Saturate gently before hitting the master limiter.
	heat = minf(1.38,sqrt(total))

func country(a):
	if a.screen!="": return
	# Follow the four canvas sails through the low point of their arc.
	# Switching mills or resuming after a pause never queues missed beats.
	var nearest = Vector2.INF
	var best = 360.*360.
	for p in mills:
		var d = p.distance_squared_to(a.hero)
		if d<best:
			best = d
			nearest = p
	if nearest!=Vector2.INF:
		var phase = floori((.42*a.clock+.087*sin(a.clock*1.6)+nearest.x*.023)/(PI*.5))
		if nearest==mill and phase==sail_phase+1:
			emit_at("move1",nearest-Vector2(115,76),-12.,.56,.5,0,"",&"Ambience")
			emit_at("move0",nearest,-18.,.53,.5,0,"",&"Ambience")
		sail_phase = phase
	mill = nearest

func environment(a):
	var score_index = EXPLORATION[a.area]
	var intensity = 0.
	for m in a.mobs:
		if not m.awake or m.hp<=0: continue
		if m.k==3:
			score_index = CONFRONTATION[a.area]
			if a.area==a.world.RILL and m.get("species",-1)==preload("res://bestiary.gd").KEEPER:
				score_index = CONFRONTATION[0]
		var distance = m.p.distance_to(a.hero)
		intensity += (1.-smoothstep(85.,345.,distance))*(.67 if m.k!=3 else 1.)
	# Let the score breathe through a short retreat instead of pumping
	# at the edge of the encounter.
	if intensity>0.:
		threat = minf(1.,intensity)
		respite = age+.85
	elif age>=respite:
		threat = 0.
	change_track(score_index)
	if a.area==a.world.MEADOW: country(a)
	# Follow one unawakened Mirror. Once lit, its peal takes over and
	# the guide tone falls away, even if the player stands still.
	prism = Vector2.INF
	if a.area==a.world.CITY:
		var closest = 325.*325.
		for p in a.world.data.shrines:
			var d = p.distance_squared_to(a.hero)
			if d<closest and p not in a.world.lit:
				closest = d
				prism = p
	scan_fire(a)
	scan_water(a)
	if age>=chorus_at and quiet(a): chorus(a)

func quiet(a):
	if muted or a.on_title or a.screen!="" or AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Ambience")): return false
	return threat==0. and pressure<.12 and cue_hold==0. and track==EXPLORATION[a.area]

# Local calls come from individual birds. Share a cooldown across the flock
# but let a single rush of wings follow a song when the player approaches.
func bird_call(p:Vector2,flutter:bool):
	var a = get_parent()
	if not quiet(a): return
	if flutter:
		emit_at("wild/wings",p,-10.,.79 if a.area in [1,a.world.CITY] else 1.,.52,0,"wings",&"Ambience")
	else:
		var db = [-18.,-13.,-18.,-14.,-18.,-18.][a.area]
		emit_at("wild/"+Song.CALLS[a.area],p,db,1.,1.4,0,"bird",&"Ambience")

func chorus(a):
	match a.area:
		0:
			# Choose a real trunk in earshot. Leave clearings quiet.
			chorus_at = age+variation.randf_range(12.,26.)
			var nearby = []
			for tree in a.grove.trees:
				var d = tree.p.distance_squared_to(a.hero)
				if d>120.*120. and d<385.*385.: nearby.append(tree.p)
			if not nearby.is_empty():
				var p = nearby[variation.randi_range(0,nearby.size()-1)]
				emit_at("wild/drum",p,-12.,1.,.4,0,"",&"Ambience")
		1:
			# Two choruses overlap at slightly different pitches and tempos.
			var angle = variation.randf_range(-.8,.8)
			for side in [-1,1]:
				var offset = Vector2(side*variation.randf_range(112.,264.),42.).rotated(angle)
				emit_at("wild/crickets",a.hero+offset,-23.,1.+.081*side,0.,0,"",&"Ambience")
			chorus_at = age+variation.randf_range(3.2,8.4)
		a.world.MEADOW:
			if a.world.threshold(a.hero)>=.22: return
			var offset = Vector2(variation.randf_range(145.,290.)*(1 if variation.randi_range(0,1) else -1),-155.)
			emit_at("lark"+str(variation.randi_range(0,2)),a.hero+offset,-11.,1.,.045,0,"",&"Ambience")
			chorus_at = age+variation.randf_range(5.5,10.)
		a.world.PROLOGUE:
			var offshore = (river-a.hero).normalized() if river!=Vector2.INF else Vector2.DOWN
			var offset = offshore.rotated(variation.randf_range(-.95,.95))*variation.randf_range(145.,280.)
			emit_at("gull"+str(variation.randi_range(0,1)),a.hero+offset,-9.,1.,.4,0,"",&"Ambience")
			chorus_at = age+variation.randf_range(9.,17.)
		a.world.RILL:
			# The foundry and abbey bells carry across the water. Stay
			# silent out of earshot, and never interrupt a combat warning.
			chorus_at = age+1.
			var nearest = Vector2.INF
			var distance = 520.
			for tower in towers:
				var d = tower.distance_to(a.hero)
				if d<distance:
					nearest = tower
					distance = d
			if nearest.is_finite():
				emit_at("wild/bell",nearest,-11.,1.,.5,0,"",&"Ambience")
				chorus_at = age+variation.randf_range(14.,21.)
		a.world.CITY:
			chorus_at = INF # Bells are already part of the cloister bed.

func accent(amount,hold):
	duck = maxf(duck,amount)
	cue_hold = maxf(cue_hold,hold)

func _process(dt):
	age += dt
	var a = get_parent()
	if muted or a.on_title: return
	scan -= dt
	if scan<=0.:
		scan = .12
		environment(a)
	# Keep the opening of a Mirror or spell clear.
	cue_hold = maxf(0.,cue_hold-dt)
	if cue_hold==0.: duck = move_toward(duck,0.,dt*6.)
	fade = minf(1.,fade+dt*(.85 if track>=2 else .54))
	var menu = a.screen!=""
	menu_duck = move_toward(menu_duck,7. if menu else 0.,dt*26.)
	pressure = move_toward(pressure,threat,dt*(1.15 if pressure<threat else .49))
	var db = -5.-duck-menu_duck+pressure*(1.5 if track<2 else .5)
	music.volume_db = db+linear_to_db(maxf(.0001,sin(fade*PI*.5)))
	if fade<1.:
		outgoing.volume_db = db+linear_to_db(maxf(.0001,cos(fade*PI*.5)))
	elif outgoing.playing: outgoing.stop()
	var approach = a.world.threshold(a.hero)
	# Approach the cloister across Abbey Bridge in plan space. The
	# valley remains audible through the arches under the wind in the rye.
	var rill = a.area==a.world.RILL
	var east = (a.world.inverse*a.hero).x if rill else 0.
	var abbey = smoothstep(2410.,2980.,east) if rill else 0.
	for i in beds.size():
		var v = beds[i]
		var point = a.hero
		var gain = 0.
		match i:
			0:
				if a.area==0: gain = 1.
				elif rill: gain = .86-.65*smoothstep(730.,1480.,east)-.21*abbey
			1: gain = 1. if a.area==1 else 0.
			2:
				point = river
				gain = 0. if a.area==a.world.PROLOGUE else flow
			3:
				point = flame
				gain = heat
			4:
				if a.area==a.world.MEADOW or rill:
					# Gusts follow the same wave that bends the grain.
					var gust = sin(a.clock*2.35-a.hero.x*.014+a.hero.y*.026)
					gain = (1.-.45*approach)*(1.+.17*gust)
					if rill: gain *= (.32+.46*smoothstep(730.,1480.,east))*(1.-abbey)
			5:
				gain = 1. if a.area==a.world.CITY else .8*abbey
			6:
				point = prism
				if point!=Vector2.INF:
					gain = 1.-smoothstep(80.,325.,a.hero.distance_to(point))
			7:
				if a.area==a.world.PROLOGUE:
					# Keep the distant wash underneath the journey. Close to
					# the sea, let breakers follow the nearest stretch of shore.
					gain = .46+.67*flow
					if river!=Vector2.INF:
						point = a.hero.lerp(river,.62*flow)
		var audible = gain>.01 and point!=Vector2.INF
		if audible:
			v.position = v.position.lerp(point,1.-exp(-dt*12.)) if v.volume_db>-55. else point
			if not v.playing: v.play(variation.randf()*v.stream.get_length())
		elif v.volume_db<=-65.:
			if v.playing: v.stop()
			continue
		# Fade in amplitude so quiet sources become audible within a step.
		var level = BED_DB[i]-pressure*3.-duck*.55-(9. if menu else 0.)
		var target = db_to_linear(level)*gain if audible else 0.
		var current = db_to_linear(v.volume_db)
		var rate = 7.5 if target>current else 4.5
		v.volume_db = linear_to_db(maxf(.0001,lerpf(current,target,1.-exp(-dt*rate))))

# Reserve one voice per foot so the next plant never cuts a splash short.
func emit_at(id,p,db=0.,pitch=1.,gap=.045,priority=1,group="",bus=&"Effects"):
	if muted or get_parent().on_title: return
	if p.distance_squared_to(get_parent().hero)>660.*660.: return
	# Reused samples have independent cooldowns. A guard must still
	# sound immediately after a critical hit or a cape invocation.
	var cue = id if group=="" else group
	var warning = id.begins_with("warn")
	if warning:
		# Two monsters flanking the player can warn in the same frame.
		if p.x<get_parent().hero.x: cue += "_left"
		priority = 4
	if age<next.get(cue,-1.): return
	var chosen = null
	var lowest = priority
	var oldest = INF
	for i in range(2,voices.size()):
		var v = voices[i]
		if not v.playing:
			chosen = v
			break
		var rank = v.get_meta("priority",0)
		if rank<lowest or (rank==lowest and v.get_meta("start",0.)<oldest):
			chosen = v
			lowest = rank
			oldest = v.get_meta("start",0.)
	if not chosen: return
	if warning: accent(1.65,.14)
	elif id=="pain": accent(2.,.09)
	next[cue] = age+gap
	chosen.set_meta("priority",priority)
	chosen.set_meta("start",age)
	chosen.bus = bus
	chosen.position = p
	chosen.stream = sample(id)
	chosen.volume_db = db+variation.randf_range(-1.,.6)
	# Preserve the chord progression and the timed buildup before the
	# Regent's solar fan. Random detuning remains on ordinary foley.
	var tuned = id.begins_with("mirror") or id=="warn_regent" or id=="wild/bell"
	chosen.pitch_scale = pitch if tuned else pitch*variation.randf_range(.94,1.055)
	chosen.play()

func ui(id,pitch=1.,db=-5.):
	if muted: return
	var v = interface.pop_front()
	interface.append(v)
	v.stream = sample(id)
	v.volume_db = db
	v.pitch_scale = pitch
	v.play()

func paving(a,p):
	if a.area==a.world.RILL:
		return preload("res://tracks.gd").surface(a.world,p)=="p"
	return a.area in [1,a.world.CITY]

func preview_step():
	# Audition the movement channel without advancing the footstep sequence.
	var a = get_parent()
	var v = voices[0]
	v.stream = sample("stone0" if paving(a,a.hero) else "dirt0")
	v.position = a.hero
	v.volume_db = -15.
	v.pitch_scale = 1.
	v.play()

func step(side,speed,wet):
	if muted or get_parent().on_title: return
	var a = get_parent()
	var contact = a.feet.sole[side]
	var surface = 1 if paving(a,contact) else 0
	var foot = a.world.inverse*contact
	for bridge in a.world.data.bridges:
		if foot.x>=bridge[0] and foot.x<=bridge[1] and absf(foot.y-bridge[2])<68.: surface = 3
	if wet: surface = 2
	var id = BOOTS[surface]
	var pick = (last.get(id,0)+variation.randi_range(1,2))%3
	last[id] = pick
	var force = smoothstep(45.,195.,speed)
	boots = voices[side]
	boots.position = contact
	boots.stream = sample(id+str(pick))
	boots.pitch_scale = variation.randf_range(.89,.96)+.018*side+.045*force
	boots.volume_db = -20.+3.5*force+STEP_TRIM[surface][pick]-pressure*2.
	boots.play()
	# Let the armor settle between occasional heavier contacts. Vary the
	# interval in simulation time so it never locks to the running cadence.
	if speed>=118. and not wet and age>=next.get("mail",0.):
		var armor = a.gear.equipped[1]
		var level = [-32.,-28.,-29.,-29.,-27.,-29.][armor]+force-pressure*3.
		emit_at("mail",contact,level,1.-.055*armor,variation.randf_range(1.05,1.86),0,"",&"Footsteps")
	# Brush the same standing stalks the foot bends. Charred grass
	# remains quiet. Use the existing short foliage foley from move2.
	if surface!=0 or age<next.get("rustle",0.): return
	var low = Vector2i(((contact-Vector2(34.,24.))/a.grove.PATCH).floor())
	var high = Vector2i(((contact+Vector2(34.,24.))/a.grove.PATCH).floor())
	for x in range(low.x,high.x+1):
		for y in range(low.y,high.y+1):
			for stalk in a.grove.fuel.get(Vector2i(x,y),[]):
				if stalk.lit_at>-INF or stalk.blackened>a.clock: continue
				if ((stalk.p-contact)*Vector2(1.,1.43)).length_squared()<34.*34.:
					emit_at("move2",contact,-25.+force*2.-pressure*2.,.8+force*.14,.38,0,"rustle",&"Footsteps")
					return

# Layer existing steel, percussion and chime voices for the Rillhaven pair.
const Weapon = preload("res://gear.gd").Weapon

func weapon_voice(item):
	if item==Weapon.POMMEL: return 0
	if item==Weapon.BELL: return 3
	return item

func windup(item,action,cape,span):
	var p = get_parent().hero
	var id = "charge"+str(weapon_voice(item)) if action!=2 else "invoke"
	emit_at(id,p,-6. if action==0 else -2.,.12/span,.02,2)
	if action==2: emit_at("resonate",p,-9.,.8+.1*cape)

func swing(item,combo,dir):
	var p = get_parent().hero+Vector2.from_angle(dir)*39.
	emit_at("swing"+str(weapon_voice(item)),p,-6.,[.85,1.,1.12][combo],.025,2)

func release(item,action,cape,combo):
	var p = get_parent().hero
	if action==0:
		emit_at("release"+str(weapon_voice(item)),p,-2.,[.87,1.,1.09][combo],.025,2)
	else:
		accent(3.,.13)
		if action==1 and item==Weapon.POMMEL:
			emit_at("swing0",p,-2.,1.19,.03,3,"blossom")
			emit_at("skill15",p,-3.,1.37,.03,3,"petals")
		elif action==1 and item==Weapon.BELL:
			emit_at("hit3",p,-3.,.78,.03,3,"maul")
			emit_at("mirror1",p,1.,.69,.03,3,"vespers")
		else:
			emit_at("skill"+str(item if action==1 else 12+cape),p,1.,1.,.03,3)

func impact(m,damage,critical,item,heavy):
	var big = critical or heavy or damage>=36
	var pitch = .82 if big else 1.03
	emit_at("body"+str(m.k),m.p,-2. if big else -5.,pitch,.075,2)
	if item>=0: emit_at("hit"+str(weapon_voice(item)),m.p,0. if big else -2.,pitch,.063,2)
	if big: emit_at("weight",m.p,-2.,.87 if critical else 1.,.095,2)
	if critical: emit_at("crit",m.p,-4.,1.,.1,2)
	if m.hp<=0:
		emit_at("death"+str(m.k),m.p,1.,1.,.095,3)
		if m.k==3: accent(5.,.35)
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

func perfect_guard(at):
	# A hard catch, then a short rising interval. Keep the transient above
	# the incoming attack and let the existing regional reverb carry its tail.
	emit_at("ricochet",at,-3.,.78,.08,4,"catch")
	emit_at("crit",at,-2.,1.24,.08,4,"parry")
	emit_at("resonate",at,-5.,1.05,.08,4,"overtone")
	accent(3.8,.11)

func mirror(at,index):
	emit_at("mirror"+str(index),at,1.,1.,.1,4)
	accent(4.5,.57)

func lesson(index):
	if muted or get_parent().on_title: return
	# Resolve the discovery chimes in D major over the ten lessons.
	if index==9:
		ui("lesson_end",1.,-5.)
		accent(2.,.26)
	elif index>=0 and index<9:
		var semitones = [-5,-3,0,2,4,2,0,4,7][index]
		ui("lesson",pow(2.,semitones/12.),-7.)
