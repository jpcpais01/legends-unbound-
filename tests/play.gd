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
	e.position = pos+a.extra
	e.pressed = pressed
	a._input(e)

# Verify contact in world coordinates, including forward and diagonal travel,
# and the hand-off from one supporting leg to the other.
func check_feet(fps):
	var dt = 1./fps
	var planted = true
	var cadence = true
	var stops = true
	var flat = true
	var smooth = true
	var gait = preload("res://footwork.gd").new()
	for row in 16:
		var theta = row*TAU/16.
		var step_counts = []
		var heights = []
		for speed in [65.,165.]:
			var point = Vector2.ZERO
			gait.reset(point,theta)
			var steps = 0
			var height = 0.
			var last = -1
			for i in fps*2:
				var prior = gait.sole.duplicate()
				var weight = gait.weight
				var delta = Vector2.from_angle(theta)*speed*dt
				point += delta
				gait.advance(point,delta,theta,dt,false)
				var foot = gait.active if gait.active>=0 else gait.landed
				if foot<0 or prior[1-foot]!=gait.sole[1-foot] or gait.lift[1-foot]!=0.: planted=false
				if gait.pitch[1-foot]!=0.: flat=false
				if absf(gait.weight.y-weight.y)>80.*dt: smooth=false
				if gait.landed>=0:
					if gait.pitch[gait.landed]!=0.: flat=false
					if last==gait.landed: cadence=false
					last=gait.landed
					steps+=1
				height=maxf(height,maxf(gait.lift[0],gait.lift[1]))
			step_counts.append(steps)
			heights.append(height)
			for i in fps: gait.advance(point,Vector2.ZERO,theta,dt,false)
			if gait.active>=0 or gait.speed!=0. or gait.lift!=[0.,0.]: stops=false
		if step_counts[1]<=step_counts[0] or heights[1]<heights[0]+3.: cadence=false
		# A sudden corner followed by a reversal must not yank the torso
		# down or leave the feet facing backward after the hero settles.
		var p = Vector2.ZERO
		gait.reset(p,theta)
		for turn in [0.,PI*.5,-PI*.5]:
			var angle = theta+turn
			var motion = Vector2.from_angle(angle)*165.*dt
			for i in int(fps*.5):
				p += motion
				gait.advance(p,motion,angle,dt,false)
				if gait.dip>4.5: smooth=false
		for i in fps: gait.advance(p,Vector2.ZERO,theta-PI*.5,dt,false)
		for i in 2:
			if absf(angle_difference(gait.heading[i],theta-PI*.5))>.29: stops=false
			if gait.sole[i].distance_to(p+gait.stance(i))>2.1: stops=false
	check(flat,"boot soles are level at contact and through support at %d FPS"%fps)
	check(smooth,"pelvis stays stable through strides and sharp turns at %d FPS"%fps)
	check(planted,"support boot remains planted in all 16 directions at %d FPS"%fps)
	check(cadence,"faster travel alternates longer, higher strides at %d FPS"%fps)
	check(stops,"both boots settle after release at %d FPS"%fps)

func check_combo(fps):
	a.gear.equipped[0] = 0
	a.reset()
	a.face = 0.
	a.feet.reset(a.hero,0.)
	var victim = a.dict_mob(a.hero+Vector2(50,0),0,10000)
	victim.wait = 10.
	a.mobs = [victim]
	a.stick = Vector2.LEFT*.34
	touch(1,a.BUTTONS[0]+a.bottom_right)
	var clips = []
	var facing = true
	var arc = true
	var last = a.weapon_rotation(0)
	for i in fps:
		a._process(1./fps)
		if a.clip not in clips: clips.append(a.clip)
		if absf(angle_difference(0.,a.face))>.04: facing=false
		var angle = a.weapon_rotation(0)
		if absf(angle_difference(last,angle))>32./fps: arc=false
		last=angle
	touch(1,a.BUTTONS[0]+a.bottom_right,false)
	check(facing and clips==["cut","return","drive"],"retreating combo stays on target at %d FPS"%fps)
	check(arc,"blade follows through between strikes at %d FPS"%fps)

func check_spacing():
	a.reset()
	a.started = true
	a.face = 0.
	a.feet.reset(a.hero,0.)
	var foe = a.dict_mob(a.hero+Vector2(75,0),0,1000)
	foe.wait=10.
	a.mobs=[foe]
	a.stick=Vector2.RIGHT
	touch(1,a.BUTTONS[0]+a.bottom_right)
	var closest = INF
	for i in 60:
		a._process(1./60.)
		closest = minf(closest,a.hero.distance_to(foe.p))
	check(closest>34. and foe.hp<1000,"moving melee connects without passing through the target")
	a.reset()
	a.started = true
	var start = a.hero
	a.mobs.clear()
	for i in [-1,0,1]:
		var m = a.dict_mob(start+Vector2(67,i*49),0,1000)
		m.wait = 10.
		a.mobs.append(m)
	a.stick=Vector2.RIGHT
	for i in 80: a._process(1./60.)
	check(a.hero.x>start.x+118.,"running can slip through a pack")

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
	# Shared thigh plus three sets of shin, directional knees and boots.
	var limbs = 1+3*(1+2*16)
	check(a.frames.views==16 and a.frames.hands.size()==16*139 and a.sources.size()==16*139*11+4*16*31+6+limbs,"every actor pose and weapon is present")
	var valid = true
	for i in a.sources.size():
		var bounds = Rect2(Vector2.ZERO,a.FIGURES[a.pages[i]].get_size())
		if not a.sources[i].has_area() or not bounds.encloses(a.sources[i]): valid = false
	check(valid,"all sprite regions lie within their packed textures")
	valid = true
	for i in 16:
		var theta = PI/2-i*PI/8
		for delta in [-.19,0.,.19]:
			if a.direction_index(theta+delta)!=i: valid=false
		for k in 4:
			var first = a.mob_piece(k,i,"run",0.)
			if first!=int(a.frames.enemies)+(k*16+i)*31: valid=false
		if a.hero_pose(i,"cut",a.CONTACT)!=i*139+50: valid=false
	check(valid,"nearest facing and clip offsets over all sixteen sectors")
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
	for region in 2:
		var w = a.world
		var reachable = true
		for point in w.data.caches+w.data.packs+w.data.shrines+[w.data.boss,w.data.exit]:
			reachable = reachable and w.path(a.hero,point).size()>0
		check(reachable,"all objectives reachable in region %d"%region)
		var shore = Vector2(1060,320)
		check(not w.clear_line(shore,shore+Vector2.UP*200) and w.walkable(w.move(shore,Vector2.UP*200)),"deep water blocks attacks and dashes")
		touch(0,Vector2(798,45)+a.top_right)
		check(a.screen=="map" and w.route.size()>12,"overview with navigable route")
		touch(0,Vector2(480,335))
		var check_retry = false
		var treasure = false
		var walked = 0.
		# Follow the navigation field using the same continuous stick and combat
		# simulation as the player. Visit a side chest, then clear both shrines.
		for tick in 10800:
			if a.area!=region or a.screen!="": break
			if treasure and not w.lit.is_empty() and not check_retry:
				a.invul = 0.
				a.hurt(999)
				touch(0,Vector2(480,335))
				check_retry = a.hero==w.checkpoint and w.lit.size()==1 and w.opened.size()==1
				check(check_retry,"shrine checkpoint and chest persist through death")
				if not check_retry: break
			a.started = true
			var prev = a.hero
			var goal = w.data.caches[0] if not treasure else w.destination
			var nearest = INF
			var foe
			for m in a.mobs:
				var d = m.p.distance_to(a.hero)
				if d<nearest and d<227 and w.clear_line(a.hero,m.p):
					nearest = d
					foe = m
			if nearest<227:
				a.stick = a.hero.direction_to(foe.p) if nearest>56 else Vector2.ZERO
				if nearest<169: a.cast(1)
				if nearest<130: a.cast(2)
				if nearest<92: a.cast(0)
				if foe.k==3 and foe.wind>0 and foe.wind<.6: a.stick = foe.p.direction_to(a.hero)
			else:
				var steps = w.path(a.hero,goal) if not treasure else w.route
				a.stick = a.hero.direction_to(w.waypoint(a.hero,steps,8))
			a._process(1./30.)
			if a.area!=region: break
			walked += prev.distance_to(a.hero)
			treasure = not w.opened.is_empty()
			if not w.walkable(a.hero):
				check(false,"hero remained on traversable cells")
				break
		print("Region ",region," travel ",walked," HP ",a.hp," kills ",a.gear.kills," result ",a.screen," at ",a.hero," goal ",w.destination)
		check(treasure and check_retry and walked>3000 and (a.area==1 if region==0 else a.screen=="won"),"explore, loot and clear region %d with starting gear"%region)
	touch(0,Vector2(480,335))
	a.exploring = false
	check(a.gear.cycle==1 and a.area==0,"cycle advance")
	touch(0,Vector2(860,45)+a.top_right)
	var idx = 1
	while idx<6 and a.gear.ranks[0][idx]==0: idx+=1
	touch(0,Vector2(600,172+idx*49))
	check(idx<6 and a.gear.equipped[0]==idx,"equip dropped weapon")
	var reader = a.Gear.new()
	reader.restore()
	check(reader.equipped==a.gear.equipped and reader.kills==a.gear.kills and reader.ranks==a.gear.ranks,"saved progress")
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
		for j in 11: a._process(.016)
		check(a.cooldown[1]>0 and a.cooldown[2]>0 and a.effects.size()>0,"skills "+str(k))
	a.gear.equipped[0] = 0
	for fps in [20,30,60,120]:
		a.reset()
		var victim = a.dict_mob(a.hero+Vector2(74,0),0,1000)
		a.mobs = [victim]
		var button = a.BUTTONS[0]+a.bottom_right
		var initial = a.hero
		touch(1,button)
		touch(1,button,false)
		var timed = a.hero==initial and a.pending
		while a.pending:
			if victim.hp!=1000 or a.progress()>=a.CONTACT: timed=false
			a._process(1./fps)
		var after_hit = victim.hp
		check(timed and after_hit<1000 and a.progress()>=a.CONTACT and a.hero.x>initial.x,"contact timing at %d FPS" % fps)
		while a.cooldown[0]>.12: a._process(1./fps)
		touch(1,button)
		touch(1,button,false)
		check(a.buffered==0 and victim.hp==after_hit,"early tap queued once")
		for tick in ceili(fps*.7): a._process(1./fps)
		check(a.buffered==-1 and a.combo==2 and a.clip=="return" and victim.hp<after_hit and a.swing<=0,"buffered return swing finishes without repeating")
	a.reset()
	a.started = true
	a.cast(0)
	a.change_screen("bag")
	a.gear.ranks[0][1] = 1
	a.menu_click(Vector2(650,222))
	check(not a.pending and a.swing==0 and a.cooldown[0]==0,"swapping weapons clears a pending windup")
	a.change_screen("")
	for k in 6:
		a.gear.equipped[0] = k
		a.reset()
		a.started = true
		var victim = a.dict_mob(a.hero+Vector2(60,0),0,1000)
		a.mobs = [victim]
		a.stick = Vector2.UP
		a.cast(0)
		var start = a.hero
		for tick in 17: a._process(1./60.)
		check(a.hero.y<start.y and a.feet.speed>0 and victim.hp<1000,"moving basic attack with "+a.Gear.NAMES[0][k])
	for fps in [20,30,60,120]:
		check_feet(fps)
		check_combo(fps)
	check_spacing()
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await create_timer(.2).timeout
	quit(failures)
