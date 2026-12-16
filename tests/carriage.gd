extends SceneTree
# Offline joint and projection checks. No world, input or rendering loop.
const Carry = preload("res://carriage.gd")
const Feet = preload("res://footwork.gd")
const Arms = preload("res://arms.gd")
const Forms = preload("res://sword_forms.gd")

class Actor:
	const CONTACT = 1./3.
	var feet = Feet.new()
	var carriage = Carry.new()
	var clock = 0.
	var frames = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig.json"))
	var hero_start = {}
	var recovery
	var entry_pose
	var stroke
	var attack_item = -1
	var swing = 0.
	var close_grip = 0.
	var clip = ""
	func _init():
		var start = 0
		for state in frames.hero_clips:
			hero_start[state] = start
			start += int(frames.hero_clips[state])
	func release_kick(_t):
		return 0.

var failures = 0
func check(ok,label):
	if not ok:
		failures += 1
		printerr("FAIL ",label)
	else: print("PASS ",label)

func check_grips(a):
	var forms = Forms.build()
	var c = a.carriage
	for item in Arms.SPAN.size():
		var k = item%6
		a.attack_item = item
		a.stroke = forms[item][0] if forms.has(item) else null
		a.clip = a.stroke.clip if a.stroke else ["cut","sweep","drive","sweep","cast","draw"][k]
		var locked = true
		var continuous = true
		var distinct = true
		var grounded = true
		var display = true
		for i in 16:
			var face = i*TAU/16.
			var f = a.feet
			f.reset(Vector2.ZERO,face)
			f.phase = float(i)/16.
			f.speed = 76.
			c.item = item
			var shift = Vector2(2.,3.*sin(2.*face))
			var body = Transform2D(.09*sin(3.*face),Vector2.ONE*f.stature,0.,shift)
			c.floor_frame(body,Vector2.ZERO,f.stature,face)
			var axes = []
			for weight in [Carry.READY,Carry.EASY,Carry.TRAVEL,Vector2(.48,.27)]:
				c.palm = weight
				c.wrist = weight
				a.swing = 0.
				var h = Arms.pose(a,item,"walk",f.phase,face)
				if weight in [Carry.READY,Carry.EASY,Carry.TRAVEL]:
					for axis in axes:
						if h.model.y.angle_to(axis)<.28: distinct = false
					axes.append(h.model.y)
				var pose = Arms.pose(a,item,"idle",0.,face,true)
				if pose.local.angles!=Arms.GUARD[k]: display = false
				if h.rig[2]:
					var separation = h.rig[0][2]-h.rig[1][2]
					if separation.distance_to(h.shaft*h.spacing)>.001: locked = false
				if k==0 and weight==Carry.EASY:
					var tip = h.tip
					if item==Arms.SABER: tip += Arms.project(h.model.x*9.,face)
					if absf((body*Arms.xy(tip)).y-.5*tip.z*f.stature)>.001: grounded = false
				a.entry_pose = h.local
				a.swing = 1.
				var first = Arms.pose(a,item,a.clip,0.,face)
				if first.model.y.distance_to(h.model.y)>.001: continuous = false
				for arm in 2:
					for joint in 3:
						if first.rig[arm][joint].distance_to(h.rig[arm][joint])>.001: continuous = false
		check(distinct and display,"three silhouettes, stable preview for item %d"%item)
		check(locked and continuous,"both hands and elbows match attack entry for item %d"%item)
		if k==0: check(grounded,"blade touches the tilted stride floor for item %d"%item)

func check_changes():
	var f = Feet.new()
	var reference = []
	for hz in [30,60,120]:
		var c = Carry.new()
		var path = []
		var smooth = true
		for frame in 4*hz:
			var t = float(frame)/hz
			f.run_mix = float(t<.2 or (t>=.4 and t<1.6))
			var last = c.wrist
			c.advance(2,f,1./hz,t>=3.,t>=2.6,false)
			if c.wrist.distance_to(last)*hz>5.: smooth = false
			if (frame+1)%(hz/30)==0: path.append(c.wrist)
		if not reference: reference = path
		for i in path.size():
			if path[i].distance_to(reference[i])>.001: smooth = false
		check(smooth and c.wrist.length()<.001,"interrupted lifts, wading and guard at %d Hz"%hz)
	var c = Carry.new()
	f.run_mix = 1.
	for j in 450: c.advance(0,f,1./60.,false,false,false)
	check(c.wrist.x>.985,"sustained full-speed travel includes a brief sword trail")
	for j in 70: c.advance(0,f,1./60.,false,true,false)
	check(c.wrist.y>.985,"water interrupts a trailing blade")
	c.advance(4,f,1./60.,true,false,false)
	check(c.wrist==Carry.READY and c.grit==0.,"equipment swap discards prior contact and grip")
	f.run_mix = 0.
	for j in 900: c.advance(4,f,1./60.,false,false,true)
	check(c.wrist.x>.99,"reduced motion skips idle cycling")

func _initialize():
	check_grips(Actor.new())
	check_changes()
	quit(failures)
