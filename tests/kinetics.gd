extends SceneTree
# Geometry and inertia checks with no frame readback or saved progress.
const Feet = preload("res://footwork.gd")
const Cast = preload("res://cast.gd")
var failures = 0

class Probe extends "res://cast.gd":
	var parts = {}
	func tile(_a):
		parts.clear()
		return Rect2(Vector2.ZERO,Vector2.ONE*TILE)
	func put(key,pose):
		if not parts.has(key): parts[key] = []
		parts[key].append(pose)

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func stride(fps):
	var gait = Feet.new()
	var dt = 1./fps
	var p = Vector2.ZERO
	var facing = PI-.5
	gait.reset(p,facing)
	var clear = true
	var wrapped = true
	var turn = 0.
	for i in 2*fps:
		# Cross the +/- PI boundary at walking speed, brake through a run
		# and stop. Check both ends of each rolling boot against the floor.
		facing = wrapf(PI-.5+minf(i*dt,1.),-PI,PI)
		var velocity = 55. if i<fps else 171.
		var step = Vector2.from_angle(facing)*velocity*dt
		p += step
		gait.advance(p,step,facing,dt,false)
		turn = maxf(turn,gait.turn_lag)
		wrapped = wrapped and gait.turn_lag>=0. and gait.turn_lag<1.01
		for leg in 2:
			var z = gait.spatial[leg][2].z
			var pitch = gait.pitch[leg]
			for end in [-5.,10.]:
				var level = z-Feet.ANKLE_HEIGHT*cos(pitch)-end*sin(pitch)
				if level<-.001: clear = false
	check(clear,"heel and toe stay clear of ground at %d FPS"%fps)
	check(wrapped and turn>.98,"turn follows short arc across PI at %d FPS"%fps)
	gait.advance(p,Vector2.ZERO,facing,dt,false)
	var trails = gait.drape.y>.62
	for i in fps: gait.advance(p,Vector2.ZERO,facing,dt,false)
	check(trails and gait.drape.length()<.001,"mantle coasts then settles at %d FPS"%fps)
	gait.reset(p,0.)
	gait.advance(p,Vector2.ZERO,.42,dt,false)
	check(gait.drape.x<0. and gait.turn_lag>0.,"hem trails a pivot at %d FPS"%fps)
	for i in ceili(fps*.14):
		var burst = Vector2.RIGHT*750.*dt
		p += burst
		gait.advance(p,burst,0.,dt,true)
	check(gait.drape.y>.72,"mantle streams behind a rush at %d FPS"%fps)
	gait.reset(p,0.)
	check(gait.drape.is_zero_approx() and gait.drape_rate.is_zero_approx() and gait.turn_lag==0.,
		"no inherited inertia after a teleport at %d FPS"%fps)

func check_knight(probe):
	var gait = Feet.new()
	var a = {"hero":Vector2(350,200),"feet":gait,"gear":{"equipped":[0,0,0,0,0]},"clock":0.}
	var held = preload("res://arms.gd").Pose.new()
	held.model = Basis.IDENTITY
	held.rig = [[Vector3.RIGHT,Vector3.UP,Vector3.BACK],[Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD],0.]
	var grounded = true
	var scaled = true
	for row in 16:
		var angle = row*TAU/16.
		gait.reset(a.hero,angle)
		for frame in 48:
			var step = Vector2.from_angle(angle)*(1. if frame<24 else 2.85)
			a.hero += step
			gait.advance(a.hero,step,angle,1./60.,false)
			probe.knight(a,held,Transform2D(0.,a.hero+gait.weight),angle)
			for leg in 2:
				var p = probe.parts.boot0[leg].origin
				var ankle = a.hero+Vector2(p.x,-p.y)-Cast.PIVOT
				var ground = ankle+Vector2.DOWN*(Feet.ANKLE_HEIGHT+gait.lift[leg])*.88
				if ground.distance_to(gait.sole[leg])>.001: grounded = false
			var width = probe.parts.chest0[0].basis.x
			if absf((Cast.PROJECTION.inverse()*width).length()-.88)>.001: scaled = false
	probe.knight(a,held,Transform2D.IDENTITY,0.,true)
	var full = (Cast.PROJECTION.inverse()*probe.parts.chest0[0].basis.x).length()
	check(grounded,"rendered boots stay on the world foot tracks in all 16 directions")
	check(scaled and is_equal_approx(full,1.),"world rig is 12% smaller and the inspection model stays full size")

func _initialize():
	for fps in [20,30,60,120]: stride(fps)
	var probe = Probe.new()
	check_knight(probe)
	var stable = true
	var anchored = true
	for k in [0,2,3]:
		var scale_factor = preload("res://patrol.gd").SCALE[k]
		for row in 16:
			var face = TAU*row/16.
			for i in 41:
				var u = i/40.
				probe.creature(null,k,face,1.3,"strike",u,scale_factor)
				var arms = probe.parts.arm
				var wrists = probe.parts["fist" if k==2 else "claw"]
				for j in 2:
					# The Oracle's right hand follows the staff socket.
					if k==2 and j==1:
						var staff = probe.parts.staff[0]
						anchored = anchored and staff.origin.distance_to(wrists[j].origin)<.001
						if i==25:
							var gem = staff*Vector3(0,0,36)
							var screen = Vector2(gem.x,-gem.y)-Cast.PIVOT
							anchored = anchored and screen.distance_to(Cast.oracle_gem(face))<.001
					var elbow = arms[j]*Vector3(0,0,15.6)
					var length = 18.*scale_factor*(1.53 if k==3 else 1.)
					for joint in [arms[j].origin,wrists[j].origin]:
						var bone = Cast.PROJECTION.inverse()*(elbow-joint)
						if absf(bone.length()-length)>.001: stable = false
	check(stable,"enemy strike arm lengths stay fixed across all attack phases")
	check(anchored,"Oracle hand, crystal and projectile socket coincide in sixteen directions")
	probe.lens.free() # The probe never enters the tree to attach its camera.
	probe.free()
	quit(1 if failures else 0)
