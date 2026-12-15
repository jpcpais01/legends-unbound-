extends SceneTree
# Run with a fresh XDG_DATA_HOME. Exercise the actual mixer, not a mock.
var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.exploring = false
	var s = a.sound
	var loops = s.TRACKS+s.BEDS+["choir","home"]
	var valid = true
	var hashes = {}
	for id in s.bank:
		var clip = s.bank[id]
		if not clip or clip.get_length()<.05 or clip.loop!=(id in loops) or id.begins_with("peal"): valid = false
		# The Android exporter packs imported streams in place of source Ogg files.
		var path = "res://audio/"+id+".ogg"
		if not FileAccess.file_exists(path):
			var remap = ConfigFile.new()
			if remap.load(path+".import")!=OK:
				valid = false
				continue
			path = remap.get_value("remap","path","")
		var digest = FileAccess.get_sha256(path)
		if digest.is_empty(): valid = false
		hashes[digest] = true
	check(valid and s.bank.size()==171 and hashes.size()==171,"171 distinct preloaded cues, with no retired meadow bells")
	check(AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter and AudioServer.get_bus_effect(1,0) is AudioEffectReverb,"limiter and room enabled")
	var initial_room = AudioServer.get_bus_effect(1,0).wet
	for fps in [20,30,60,120]:
		var aligned = true
		for i in a.Gear.SKILLS.size():
			var voice = str(s.weapon_voice(i))
			a.gear.equipped[0] = i
			a.reset()
			a.started = true
			a.cast(0)
			var before = s.next.get("release"+voice,-1.)
			if not a.pending or not s.next.has("charge"+voice): aligned = false
			for tick in fps:
				a._process(1./fps)
				var fired = s.next.get("release"+voice,-1.)>before
				if fired==a.pending: aligned = false
				if not a.pending: break
			if a.pending or not s.next.has("swing"+voice): aligned = false
			s.age += 1.
			for v in s.voices: v.stop()
		check(aligned,"14 windups and releases follow animation contact at %d FPS"%fps)
	var weapons = a.Gear.SKILLS.size()
	for i in weapons+a.Gear.SUPERS.size():
		a.gear.equipped[0] = i%weapons
		a.gear.equipped[2] = maxi(0,i-weapons)
		a.reset()
		a.started = true
		a.cast(1 if i<weapons else 2)
		for tick in 9: a._process(1./30.)
		var cue = "skill"+str(i if i<weapons else 12+i-weapons)
		if i==a.Gear.Weapon.POMMEL: cue = "blossom"
		if i==a.Gear.Weapon.BELL: cue = "vespers"
		check(s.next.has(cue),a.Gear.SKILLS[i] if i<weapons else a.Gear.SUPERS[i-weapons])
		s.age += 1.
		for v in s.voices: v.stop()
	for k in 4:
		var mob = a.dict_mob(a.hero+Vector2.RIGHT*84,k,80)
		a.hit(mob,7,0.,a.GOLD,Vector2.INF,k)
		a.hit(mob,100,0.,a.GOLD,Vector2.INF,k,true)
		check(s.next.has("body"+str(k)) and s.next.has("hurt"+str(k)) and s.next.has("death"+str(k)) and s.next.has("weight"),"contacts and death %d"%k)
		s.age += 1.
		for v in s.voices: v.stop()
	a.area = 1
	a.reset()
	var boss = a.dict_mob(a.hero+Vector2.RIGHT*85,3,200)
	a.mobs = [boss]
	s.environment(a)
	check(s.track==1 and AudioServer.get_bus_effect(1,0).wet>initial_room,"vault score and longer reflections before aggro")
	boss.awake = true
	s.environment(a)
	s._process(.4)
	check(s.track==3 and s.outgoing.playing and s.music.playing and s.fade>0. and s.fade<1.,"Hollow King overlap during crossfade")
	boss.hp = 0
	s.environment(a)
	check(s.track==1,"region resumes on boss death")
	a.area = 2
	a.reset()
	s._process(.8)
	check(s.track==4 and s.beds[4].playing and s.beds[4].volume_db>-25.,"Sunmeads score and wind in the rye")
	a.hero = a.world.trailhead
	for tick in 35: s._process(.1)
	check(not s.beds[5].playing and s.beds[4].playing,"rye carries to Saffron Pass without cathedral bells")
	a.area = a.world.CITY
	a.reset()
	s._process(.25)
	check(s.track==5 and s.beds[5].playing,"Aurelis score and cathedral air")
	var regent = a.dict_mob(a.hero+Vector2.RIGHT*88.,3,200)
	regent.awake = true
	a.mobs = [regent]
	s.environment(a)
	check(s.track==6 and s.outgoing.stream==s.sample("aurelis"),"the Regent enters over the city score")
	regent.hp = 0
	s.environment(a)
	check(s.track==5,"city score restored on a quick victory")
	a.area = 1
	a.reset()
	s._process(.1)
	s.muted = true
	check(AudioServer.is_bus_mute(0) and s.music.stream_paused and s.beds.all(func(v):return not v.playing),"mute includes ambience, tails and score")
	s.muted = false
	check(not AudioServer.is_bus_mute(0) and not s.music.stream_paused,"resume all buses")
	s.emit_at("attack3",a.hero+Vector2.RIGHT*1000)
	check(not s.next.has("attack3"),"distant events culled")
	# Capture the dry signal and compare actual stereo energy on either side.
	s.set_process(false)
	s.suspend(true)
	var tap = AudioEffectCapture.new()
	tap.buffer_length = 2.
	AudioServer.add_bus_effect(1,tap,0)
	await create_timer(.14).timeout
	for side in [-1,1]:
		tap.clear_buffer()
		s.age += 1.
		s.emit_at("body0",a.hero+Vector2.RIGHT*side*240.)
		# Drain the previous hit and allow for pitch variation and mixer latency.
		await create_timer(s.sample("body0").get_length()/.94+.25).timeout
		var energy = Vector2.ZERO
		for stereo in tap.get_buffer(tap.get_frames_available()): energy += stereo*stereo
		check((energy.y-energy.x)*side>.001,"stereo energy follows world position "+str(side))
	# Measure actual stone contacts through the spatial mixer, including
	# the heaviest armor. Keep this independent of the ambient beds.
	a.gear.equipped[1] = 4
	s.variation.seed = 892
	tap.clear_buffer()
	for i in 4:
		s.age += .27
		s.step(i%2,180.,false)
		await create_timer(.27).timeout
	await create_timer(.1).timeout
	var peak = 0.
	var power = 0.
	var frames = tap.get_buffer(tap.get_frames_available())
	for frame in frames:
		peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		power += frame.length_squared()
	var rms = linear_to_db(sqrt(power/maxi(1,2*frames.size())))
	print("Stone run at 180 px/s: %.1f dBFS RMS, %.1f dBFS peak" % [rms,linear_to_db(peak)])
	check(rms>-58. and rms<-39. and peak<.095,"running remains audible and leaves room for combat")
	AudioServer.remove_bus_effect(1,0)
	a.gear.equipped[1] = 5
	s.age += 2.
	s.step(0,180.,false)
	check(s.next.get("mail",0.)>s.age,"Copper Brigandine triggers a mail contact")
	var before = s.voices.size()
	for i in 80: s.emit_at("body0",a.hero,-10.,1.,0.)
	check(before==24 and before==s.voices.size(),"bounded voice allocation under burst load")
	a.queue_free()
	await create_timer(.35).timeout
	quit(failures)
