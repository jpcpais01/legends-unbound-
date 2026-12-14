extends SceneTree
# Run with an empty XDG_DATA_HOME to protect player saves.
var a
var failures = 0

func check(ok,msg):
	if not ok:
		printerr("FAIL: ",msg)
		failures += 1
	else: print("PASS: ",msg)

func touch(id,pos,pressed=true):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = pos+a.position
	e.pressed = pressed
	a._input(e)

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		printerr("Use a fresh temporary XDG_DATA_HOME.")
		quit(2)
		return
	seed(75)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	check(a.frames.hands.size()==8*19 and a.sources.size()==8*19*11+4*8*16+6,"every actor pose and weapon is present")
	var valid = true
	var bounds = Rect2(Vector2.ZERO,a.FIGURES.get_size())
	for src in a.sources:
		if not src.has_area() or not bounds.encloses(src): valid = false
	check(valid,"all sprite regions lie within the packed texture")
	for i in 8:
		var theta = PI/2-i*PI/4
		for delta in [-.38,0.,.38]:
			if a.direction_index(theta+delta)!=i: valid=false
	check(valid,"nearest facing over all eight sectors")
	var pos = a.hero
	touch(0,a.STICK+a.bottom_left+Vector2(45,12))
	touch(1,a.BUTTONS[0]+a.bottom_right)
	a._process(.03)
	check(a.hero.x>pos.x and a.hero.y>pos.y and a.swing>0,"analog movement while attacking")
	touch(1,a.BUTTONS[0]+a.bottom_right,false)
	touch(0,a.STICK+a.bottom_left,false)
	check(a.stick.is_zero_approx() and a.touches.is_empty(),"touch release")
	touch(0,Vector2(921,45)+a.top_right)
	pos = a.hero
	a._process(.05)
	check(a.screen=="pause" and a.hero==pos,"pause")
	touch(0,Vector2(480,335))
	a.reset()
	for room in 2:
		var waves = {}
		touch(1,a.BUTTONS[0]+a.bottom_right)
		for i in 7200:
			waves[a.wave] = true
			if a.screen!="": break
			var d = INF
			a.stick = Vector2.ZERO
			for m in a.mobs:
				var dist = a.hero.distance_to(m.p)
				if dist<d:
					d = dist
					a.stick = a.hero.direction_to(m.p) if dist>49 else Vector2.ZERO
			for m in a.mobs:
				if m.wind>0 and m.k!=2 and a.hero.distance_to(m.aim)<(104 if m.k==3 else 54):
					var away = m.p.direction_to(a.hero)
					if a.bounded(a.hero+away*82).distance_to(a.hero)<52:
						away = a.hero.direction_to(a.CENTER)
					a.stick = away
			if d<170: a.cast(1)
			if d<125: a.cast(2)
			a._process(1./60.)
		print("Room ",room," waves ",waves," HP ",a.hp," kills ",a.gear.kills," result ",a.screen)
		check(a.screen=="won" and waves.size()==3 and a.gear.kills==18*(room+1),"room cleared with default gear")
		touch(0,Vector2(480,335))
	check(a.gear.cycle==1 and a.area==0,"cycle advance")
	touch(0,Vector2(860,45)+a.top_right)
	var idx = 1
	while idx<6 and a.gear.ranks[0][idx]==0: idx+=1
	touch(0,Vector2(600,172+idx*49))
	check(idx<6 and a.gear.equipped[0]==idx,"equip dropped weapon")
	var reader = a.Gear.new()
	reader.restore()
	check(reader.equipped==a.gear.equipped and reader.kills==36 and reader.ranks==a.gear.ranks,"saved progress")
	a.reset()
	a.hurt(999)
	check(a.screen=="lost","defeat")
	touch(0,Vector2(480,335))
	check(a.screen=="" and a.hp==a.gear.max_hp() and a.gear.equipped[0]==idx,"retry retains equipment")
	for k in 6:
		a.gear.equipped[0] = k
		a.gear.equipped[2] = k%3
		a.reset()
		a.started = true
		a.cast(1)
		for j in 35: a._process(.016)
		a.cast(2)
		check(a.cooldown[1]>0 and a.cooldown[2]>0 and a.effects.size()>0,"skills "+str(k))
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await create_timer(.2).timeout
	quit(failures)
