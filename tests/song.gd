extends SceneTree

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
	var s = a.sound
	s.set_process(false)
	var distinct = {}
	for kind in s.songs:
		for variant in 2:
			var clip = s.songs[kind][variant]
			var data = clip.data
			var peak = 0.
			var power = 0.
			for i in range(0,data.size(),2):
				var frame = data.decode_s16(i)/32768.
				power += frame*frame
				peak = maxf(peak,absf(frame))
			var rms = linear_to_db(sqrt(power*2./data.size()))
			print("%s %d: %.1f dBFS RMS, %.1f dBFS peak"%[kind,variant,rms,linear_to_db(peak)])
			distinct[hash(data)] = true
			check(clip.get_length()<1.2 and peak<.95 and rms>-35. and rms<-8.,"cached, bounded "+kind)
	check(distinct.size()==20,"20 distinct phrases")
	var calls = []
	for area in a.world.regions.size():
		a.area = area
		a.reset()
		a.mobs = []
		a.screen = ""
		check(s.voices.all(func(v):return not v.playing),"old voices cleared in region "+str(area))
		var p = a.hero+Vector2(122,-55)
		s.bird_call(p,false)
		s.bird_call(p,false)
		s.bird_call(p,true)
		var playing = s.voices.filter(func(v):return v.playing)
		check(playing.size()==2 and playing.all(func(v):return v.bus==&"Ambience" and v.position==p and v.get_meta("priority")==0),"one call and one flutter at bird position in region "+str(area))
		if playing.size()==2: calls.append(playing[0].stream)
		s._process(2.)
		if area==0:
			check(s.next.has("wild/drum"),"a tree in earshot carries the taps")
		if area==1:
			check(s.next.has("wild/crickets"),"crickets sing in Nightfall")
		if area==a.world.RILL:
			check(s.track==4 and s.beds[0].playing and s.beds[4].playing,"orchard leaves and rye at Cider Green")
			check(s.paving(a,a.hero) and not s.paving(a,a.world.PLANE*Vector2(425,480)),"stone gives way to earth on leaving the green")
			a.hero = a.world.PLANE*Vector2(599,204)
			s.scan_water(a)
			check(s.flow>.15 and s.river.is_finite(),"current audible on the first bank away from bridges")
			a.hero = a.world.data.nodes[a.world.data.names.find("The Cloister")]
			s._process(2.)
			check(s.next.has("wild/bell") and s.beds[5].playing,"directional bell and cloister at Water Abbey")
			var boss = a.dict_mob(a.hero,3,200)
			boss.awake = true
			a.mobs = [boss]
			a.Bestiary.configure(boss)
			s.environment(a)
			check(s.track==2,"Graftkeeper score")
			a.Bestiary.configure(boss,true)
			s.environment(a)
			check(s.track==6,"Abbess score")
			a.mobs.clear()
			a.hero = a.world.START
			s.environment(a)
			s.threat = 0.
	check(calls.size()==a.world.regions.size() and calls.all(func(c):return calls.count(c)==1),"all regions sound different")
	s.muted = true
	s.next.clear()
	s.bird_call(a.hero,false)
	check(s.next.is_empty() and s.voices.all(func(v):return not v.playing),"mute stops and suppresses wildlife")
	s.muted = false
	a.gear.volumes[2] = 0
	a.gear.apply_level(2)
	s.bird_call(a.hero,false)
	check(s.next.is_empty(),"Ambience slider silences calls independently")
	a.gear.volumes[2] = 100
	a.gear.apply_level(2)
	a.on_title = true
	s.bird_call(a.hero,true)
	a.on_title = false
	a.screen = "pause"
	s.bird_call(a.hero,false)
	a.screen = ""
	s.bird_call(a.hero+Vector2(700.,0.),false)
	s.threat = .5
	s.bird_call(a.hero,true)
	s.threat = 0.
	s.accent(3.,.15)
	s.bird_call(a.hero,false)
	check(s.next.is_empty(),"no new wildlife at home, paused, far away, under threat or during an accent")
	# Measure the wildlife channel after the actual spatial mixer. The
	# silent beds stay stopped after mute until sound resumes processing.
	s.cue_hold = 0.
	var bus = AudioServer.get_bus_index(&"Ambience")
	var tap = AudioEffectCapture.new()
	tap.buffer_length = 1.
	AudioServer.add_bus_effect(bus,tap,0)
	await create_timer(.14).timeout
	for side in [-1,1]:
		tap.clear_buffer()
		s.age += 2.
		s.bird_call(a.hero+Vector2(side*193.,0.),side>0)
		await create_timer(.73).timeout
		var energy = Vector2.ZERO
		var frames = tap.get_buffer(tap.get_frames_available())
		for stereo in frames: energy += stereo*stereo
		var level = linear_to_db(sqrt((energy.x+energy.y)/maxi(1,2*frames.size())))
		print("Wildlife at x=%d: %.1f dBFS RMS"%[side*193,level])
		check((energy.y-energy.x)*side>.001 and level>-60. and level<-31.,"soft directional "+("call" if side<0 else "flutter"))
	AudioServer.remove_bus_effect(bus,0)
	check(s.bank.size()==171,"imported bank intact after playback")
	a.queue_free()
	await create_timer(.25).timeout
	quit(failures)
