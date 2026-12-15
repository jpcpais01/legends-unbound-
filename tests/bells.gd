extends SceneTree

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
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
	var w = a.world
	var bells = s.bells
	var art = bells.SHEET.get_image()
	for small in [true,false]:
		var aligned = true
		var poses = {}
		for frame in 150:
			var image = art.get_region(Rect2i(bells.cell(frame,small)))
			aligned = aligned and image.get_pixel(40,7).a>.99 and image.get_used_rect().position.y>0 and image.get_used_rect().end.y<80
			poses[hash(image.get_data())] = true
		check(aligned and poses.size()>80,"casting stays on its axle throughout the swing, small "+str(small))
		# Godot expands RGB into fully transparent texels at import.
		# Compare the actual composited pixels at the two ends of the arc.
		var first = art.get_region(Rect2i(bells.cell(0,small)))
		var last = art.get_region(Rect2i(bells.cell(149,small)))
		first.premultiply_alpha()
		last.premultiply_alpha()
		check(first.get_data()==last.get_data(),"no jump at rest")
	var count = 0
	for region in [w.MEADOW,w.RILL,w.PROLOGUE]:
		a.area = region
		a.reset()
		a.mobs = []
		a.screen = ""
		check(bells.towers.size()=={w.MEADOW:0,w.RILL:4,w.PROLOGUE:1}[region],"towers in "+str(region))
		for p in bells.towers:
			var group = bells.towers[p]
			count += group.size()
			a.hero = p+w.SOUTH*42
			a.follow(0.)
			var lower = group[0].source.y-a.camera.y-(300.*1.55 if group.size()==2 else 229.*1.38)
			check(lower>=20 and a.hero.y-a.camera.y<435.,"lower bearing and boots within view at "+str(p))
			a.gear.reduced_motion = true
			a.follow(0.)
			check(absf(a.hero.y-a.camera.y-a.CENTER.y)*root.get_screen_transform().get_scale().y<=.51,"reduced motion holds view")
			a.gear.reduced_motion = false
	check(count==7,"two paired galleries and three single bells")
	for fps in [20,30,60,120]:
		a.reset()
		a.mobs = []
		var p = bells.towers.keys()[0]
		a.hero = p
		bells.ring(p)
		var contacts = []
		for i in 5*fps:
			s.age += 1./fps
			var before = s.next.get("wild/bell",0.)
			bells.advance(a,s,1./fps)
			if s.next.get("wild/bell",0.)!=before: contacts.append(bells.now)
		var timed = contacts.size()==2
		for i in contacts.size():
			var lag = contacts[i]-bells.PULL-i*bells.ANSWER
			timed = timed and lag>=-.00001 and lag<=(1./fps)+.00001
		check(timed and bells.active==null,"exactly two contacts on time at "+str(fps)+" FPS")
		var heard = s.voices.filter(func(v):return v.playing)
		check(heard.size()==2 and heard[0].stream==s.songs["wild/bell"][1] and heard[1].stream==s.songs["wild/bell"][0] and heard[0].position.x<heard[1].position.x,"deep left, bright right")
		bells.advance(a,s,5.)
		check(bells.active==null,"no repeated toll on the steps")
	a.reset()
	var base = bells.towers.keys()[0]
	a.hero = base
	bells.ring(base)
	a.screen = "pause"
	bells.advance(a,s,2.)
	check(bells.now==0.,"pause holds the swing")
	a.screen = ""
	s.threat = 1.
	bells.advance(a,s,bells.PULL+.01)
	check(not s.next.has("wild/bell"),"no ambient toll over combat")
	a.area = w.MEADOW
	a.reset()
	check(bells.active==null and bells.towers.is_empty(),"no peal survives travel to the fields")
	a.queue_free()
	await create_timer(.2).timeout
	quit(failures)
