extends SceneTree
# Isolated gameplay mix checks. Drive the real sound node on a fixed clock.
var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func _initialize():
	run.call_deferred()

func footsteps(a):
	var s = a.sound
	var quiet = true
	var accents = 0
	for surface in ["dirt","stone","splash","bridge"]:
		var contacts = true
		a.area = 1 if surface=="stone" else 0
		a.reset()
		if surface=="bridge":
			var b = a.world.data.bridges[0]
			a.hero = a.world.PLANE*Vector2((b[0]+b[1])*.5,b[2])
			a.feet.reset(a.hero,0.)
		var previous = null
		for i in 48:
			var side = i%2
			var walk = i<8
			var mail = s.next.get("mail",0.)
			s.age += .45 if walk else .27
			s.step(side,75. if walk else 180.,surface=="splash")
			var v = s.boots
			contacts = contacts and v==s.voices[side] and v.playing and v.position==a.feet.sole[side] and v.stream!=previous
			contacts = contacts and v.stream.resource_path.begins_with("res://audio/"+surface)
			previous = v.stream
			quiet = quiet and v.volume_db<=(-18. if walk else -15.)
			if mail!=s.next.get("mail",0.):
				quiet = quiet and not walk and surface!="splash"
				accents += 1
		check(contacts,"alternating contacts at the planted soles on "+surface)
	print("Armor accents over 120 dry running contacts: ",accents)
	check(quiet and accents>=15 and accents<=30,"armor settles between contacts and stays silent at a walk or in water")

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.exploring = false
	var s = a.sound
	s.set_process(false)
	var w = a.world
	footsteps(a)
	for region in [0,1,w.CITY,w.MEADOW]:
		a.area = region
		a.reset()
		var flowing = true
		var spatial = true
		var crossings = []
		for span in w.data.bridges:
			crossings.append(Vector2((span[0]+span[1])*.5,span[2]))
		if region==w.MEADOW:
			crossings = [Vector2(1120,656),Vector2(2220,1460)]
		for crossing in crossings:
			var center = w.PLANE*crossing
			a.hero = center
			s._process(.25)
			flowing = flowing and w.wet(center)==(region==w.MEADOW) and s.flow>.95 and s.beds[2].playing
			for side in [-1,1]:
				a.hero = center+w.EAST*side*(150. if region==w.MEADOW else 90.)
				s.scan_water(a)
				spatial = spatial and is_finite(s.river.x) and (s.river.x-a.hero.x)*side<0.
		check(not crossings.is_empty() and flowing and spatial,"river remains audible and changes sides at the crossings in region "+str(region))
	a.hero = s.mills[0]
	s.next.clear()
	for i in 45:
		a.clock = i*.1
		s._process(.1)
	check(s.next.has("move1") and s.next.has("move0"),"sails and timbers follow the mill's rotation")
	a.hero = w.trailhead
	for i in 30: s._process(.1)
	check(s.duck==0. and not s.beds[2].playing and not s.beds[5].playing,"the river fades before Saffron Pass and the meadow stays clear of bells")
	a.area = w.CITY
	a.reset()
	for i in w.data.shrines.size():
		var point = w.data.shrines[i]
		a.hero = point+Vector2(105.,0.)
		s._process(.2)
		check(s.prism==point and s.beds[6].playing,"glass chimes locate Mirror "+str(i+1))
		w.lit.append(point)
		s.mirror(point,i)
		s._process(.2)
		check(s.prism!=point and s.next.has("mirror"+str(i)) and s.duck>=4.,"an awakened Mirror plays above the score "+str(i+1))
	s.emit_at("warn_regent",a.hero,-3.,1.,.12,2)
	check(s.voices.any(func(v):return v.stream==s.sample("warn_regent") and v.pitch_scale==1. and absf(v.stream.get_length()-.9)<.02),"solar fan warning matches its attack window")
	a.area = w.PROLOGUE
	a.reset()
	a.screen = ""
	a.mobs = []
	for i in 24: s._process(.1)
	check(s.track==7 and s.beds[7].playing and not s.beds[2].playing,"Strand score and surf replace river ambience")
	check(s.next.has("gull0") or s.next.has("gull1"),"gulls call on the quiet shore")
	var discoveries = true
	for i in 10:
		s.lesson(i)
		var tone = s.interface.back()
		if not tone.playing or tone.stream!=s.sample("lesson_end" if i==9 else "lesson"): discoveries = false
	check(discoveries and s.duck==2.,"lesson chimes resolve on the last discovery")
	a.area = 0
	a.reset()
	var mob = a.dict_mob(a.hero+Vector2.RIGHT*72.,0,80)
	mob.awake = true
	a.mobs = [mob]
	s._process(.8)
	var pressure = s.pressure
	mob.awake = false
	s._process(.4)
	check(pressure>.5 and is_equal_approx(pressure,s.pressure),"short combat gaps retain the score's intensity")
	for i in 30: s._process(.1)
	check(s.pressure==0.,"music settles after the encounter")
	s.emit_at("warn0",mob.p)
	s.emit_at("warn0",a.hero-Vector2.RIGHT*72.)
	for i in 45: s.emit_at("move0",a.hero,-10.,1.,0.,0)
	await create_timer(.05).timeout
	var warnings = s.voices.filter(func(v):return v.playing and v.stream==s.sample("warn0"))
	check(warnings.size()==2 and warnings[0].position.x!=warnings[1].position.x,"warnings on opposite sides survive a full pool of movement sounds")
	s.emit_at("crit",mob.p)
	s.emit_at("resonate",a.hero)
	s.perfect_guard(a.hero)
	check(s.next.has("catch") and s.next.has("parry") and s.next.has("overtone") and s.duck>3.,"guard accent survives simultaneous critical hit and cape cues")
	s.muted = true
	check(s.beds.all(func(v):return not v.playing) and s.voices.all(func(v):return not v.playing),"mute stops all active world layers")
	a.queue_free()
	await create_timer(.25).timeout
	quit(failures)
