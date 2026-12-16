extends SceneTree
# XDG_DATA_HOME="$(mktemp -d)" godot --headless --audio-driver Dummy -s tests/swords.gd
const Gear = preload("res://gear.gd")
const SWORDS = [Gear.Weapon.SUNSTEEL, Gear.Weapon.FROSTBRAND, Gear.Weapon.NIGHTGLASS,
	Gear.Weapon.EMBERFANG, Gear.Weapon.POMMEL]
const HEAVY = [Gear.Weapon.FROSTBRAND,Gear.Weapon.EMBERFANG]
var a
var failures = 0
var paths = {}

func check(ok,msg):
	if not ok:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists(Gear.PATH):
		printerr("Use a fresh temporary XDG_DATA_HOME.")
		quit(2)
		return
	seed(75)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	a.started = true
	for item in SWORDS:
		a.gear.equipped[0] = item
		chain(item)
		for fps in [20,60]:
			for row in 8:
				for distance in [39.,a.REACH[item%Gear.FAMILIES]*.95]:
					targets(item,row*TAU/8.,distance,fps)
		running_exit(item)
		interrupt(item)
	if not failures: print("PASS: 15 distinct sword strokes, continuous grips, recovery and contact at two ranges")
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)

func stage(face):
	a.mobs.clear()
	a.hero = a.CENTER
	a.face = face
	a.feet.reset(a.hero,face)
	a.chain_left = 0.

func chain(item):
	stage(0.)
	a.clock = 0.
	var duration = 0.
	# Include the handoff from the finisher back to the opening strike.
	for beat in 4:
		var label = "%s #%d"%[Gear.NAMES[0][item],beat+1]
		var prior = a.current_pose(item)
		a.cast(0)
		check(a.combo==(beat+1)%3 and is_equal_approx(a.cooldown[0],a.duration),
			label+" combo order and cooldown")
		var entry = a.current_pose(item)
		check(entry.grip.is_equal_approx(prior.grip) and entry.model.is_equal_approx(prior.model),
			label+" picks up the outgoing pose")
		if beat<3:
			duration += a.cooldown[0]
			trace_motion(item,label,entry)
		for i in 120:
			a._process(1./120.)
			if a.swing<=0.: break
		check(a.swing<=0. and not a.pending,label+" completes")
	check(is_equal_approx(duration,1.35 if item in HEAVY else .96),Gear.NAMES[0][item]+" total combo cooldown")
	for i in 20: a._process(1./120.)
	check(not a.recovery and a.cut_path.is_empty(),Gear.NAMES[0][item]+" clears recovery and trails")

func trace_motion(item,label,prior):
	var path = PackedVector3Array()
	var locked = true
	var step = 0.
	var angle = 0.
	for i in range(1,241):
		var pose = a.Arms.pose(a,item,a.clip,i/240.,a.face)
		step = maxf(step,pose.grip.distance_to(prior.grip))
		angle = maxf(angle,pose.model.y.angle_to(prior.model.y))
		prior = pose
		if item in HEAVY:
			var span = pose.rig[0][2]-pose.rig[1][2]
			if pose.spacing<8. or span.distance_to(pose.shaft*pose.spacing)>.001: locked = false
		# Compare only the stroke, with a common length so model differences
		# and the choice of resting guard cannot masquerade as animation.
		if i>=36 and i<=144 and i%3==0:
			var grip = a.stage3d.unproject(pose.grip)
			var axis = a.stage3d.unproject(pose.shaft).normalized()
			path.append(grip+axis*70.)
	check(locked,label+" keeps both palms on the grip")
	check(step<4. and angle<.16,"%s discontinuity (%.1f px, %.2f rad)"%[label,step,angle])
	for other in paths:
		var total = 0.
		for i in path.size(): total += path[i].distance_to(paths[other][i])
		var difference = total/path.size()
		check(difference>6.,"%s and %s need distinct strokes (%.1f px)"%[label,other,difference])
	paths[label] = path

func targets(item,face,distance,fps):
	stage(face)
	for beat in 3:
		a.hero = a.CENTER
		a.feet.reset(a.hero,face)
		var foe = a.dict_mob(a.hero+Vector2.from_angle(face)*distance,0,5000)
		foe.wait = 10.
		a.mobs = [foe]
		a.cast(0)
		var hits = 0
		var label = "%s #%d, %.1f px at %.0f degrees, %d Hz"%[Gear.NAMES[0][item],beat+1,distance,rad_to_deg(face),fps]
		check(a.target==foe and a.combo==(beat+1)%3,label+" targets the foe")
		var smooth = true
		for i in fps:
			var hp = foe.hp
			var prior = a.current_pose(item) if a.swing<=1./fps else null
			a._process(1./fps)
			if foe.hp<hp:
				hits += 1
				check(not a.pending,label+" waits for contact")
			if prior:
				var pose = a.current_pose(item)
				if pose.grip.distance_to(prior.grip)>500./fps or pose.model.y.angle_to(prior.model.y)>24./fps:
					smooth = false
			if a.swing<=-.15: break
		check(hits==1,label+" expected one hit, got %d"%hits)
		check(smooth and not a.recovery,label+" returns smoothly to idle")

func running_exit(item):
	stage(0.)
	a.stick = Vector2.RIGHT
	for i in 30: a._process(1./120.)
	a.cast(0)
	for i in 120:
		if a.swing<=1./120.: break
		a._process(1./120.)
	var prior = a.current_pose(item)
	a._process(1./120.)
	var pose = a.current_pose(item)
	var jump = prior.rig[0][0].distance_to(pose.rig[0][0])
	check(a.swing<=0. and a.stride_name()=="run" and jump<2.,
		"%s running recovery shoulder movement %.1f px"%[Gear.NAMES[0][item],jump])
	a.stick = Vector2.ZERO
	for i in 60: a._process(1./120.)

func interrupt(item):
	var ok = true
	for beat in 3:
		stage(.47)
		a.chain_left = .4
		a.combo = beat
		a.cast(0)
		while a.swing>a.duration*.4: a._process(1./120.)
		var prior = a.current_pose(item)
		a.cast(1)
		var art = a.current_pose(item)
		if a.action!=1 or not art.skeleton or not art.skeleton.torso.is_equal_approx(prior.skeleton.torso):
			ok = false
		for i in 2:
			for j in 3:
				if prior.rig[i][j].distance_to(art.rig[i][j])>.001: ok = false
		for i in 60: a._process(1./120.)
		a.cooldown.fill(0.)
	check(ok,Gear.NAMES[0][item]+" weapon art inherits both arms and torso mid-strike")
