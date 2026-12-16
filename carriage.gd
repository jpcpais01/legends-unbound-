extends RefCounted

# Guard is the original locomotion track. X transfers its weight to the
# relaxed pose, Y to the traveling pose. All coordinates are body local.
const READY = Vector2.ZERO
const EASY = Vector2.RIGHT
const TRAVEL = Vector2.DOWN
# Sword, heavy, pike, axe, staff, bow. Put the mass outside the elbow
# when lowering a long weapon, and tuck it closer on the run.
const LOW_HAND = [
	Vector3(23,-6,44), Vector3(9,20,50), Vector3(15,21,52),
	Vector3(12,18,51), Vector3(24,7,48), Vector3(24,1,46)]
const HIGH_HAND = [
	Vector3(19,15,68), Vector3(13,13,72), Vector3(12,21,66),
	Vector3(15,11,69), Vector3(22,9,59), Vector3(10,25,57)]
const LOW_AXIS = [
	Vector3(2.96,-.43,-1.16), Vector3(.91,-.36,-.28), Vector3(1.51,-.14,-.78),
	Vector3(1.24,-.26,-.78), Vector3(.29,.54,.81), Vector3(-.20,.15,2.52)]
const HIGH_AXIS = [
	Vector3(2.99,.40,-1.21), Vector3(2.96,.52,-1.28), Vector3(.68,1.12,-1.18),
	Vector3(2.81,.63,-.58), Vector3(2.97,.65,-.81), Vector3(-1.04,.45,.86)]
const WEIGHT = [1.,1.24,1.14,1.19,1.07,.92]

var item = -1
var target = READY
var impulse = READY
var palm = READY
var wrist = READY
var running = false
var raised = false
var wading = false
var quiet_time = 0.
var dwell = 0.
var interval = 0
var height = 0.
var normal = Vector3.BACK
var grit = 0.
var alert_until = 0.

func advance(equipped,feet,dt,danger,wet,reduced):
	if item!=equipped:
		item = equipped
		target = READY
		impulse = READY
		palm = READY
		wrist = READY
		quiet_time = 0.
		interval = 0
		dwell = 0.
		running = false
		raised = false
		wading = false
		grit = 0.
	running = feet.run_mix>(.35 if running else .68)
	var lift = running or wet
	if danger:
		quiet_time = 0.
		interval = 0
		target = READY
		dwell = 0.
	else:
		quiet_time += dt
		var delay = .45 if feet.speed>20. else 1.35
		if lift!=raised or (wet and not wading) or (dwell==0. and quiet_time>delay):
			target = TRAVEL if lift else EASY
			dwell = 6.4+.41*(item%6)
		# Let a pose settle for several strides. No random calls, so cosmetic
		# decisions cannot change combat or loot.
		if dwell>0. and not reduced and not wet:
			dwell -= dt
			if dwell<=0.:
				interval += 1
				dwell = 6.8+.61*((item+3*interval)%7)
				if running and item%6==0 and target==TRAVEL:
					# Full-stick and keyboard travel get a brief trailing pass too.
					target = EASY
					dwell = 2.45
				elif running:
					target = TRAVEL if target==READY else READY
				else:
					target = EASY if target==TRAVEL else TRAVEL
	raised = lift
	wading = wet
	# Exact response of three cascaded low-pass filters to a held target.
	# Reversing mid-lift keeps the wrist moving while the hand changes course.
	var x = dt*(17. if danger else (12. if lift else 9.4))/WEIGHT[item%6]
	var decay = exp(-x)
	wrist = target+((wrist-target)+(palm-target)*x+(impulse-target)*(.5*x*x))*decay
	palm = target+((palm-target)+(impulse-target)*x)*decay
	impulse = target+(impulse-target)*decay

func apply(local,k,rest,guard):
	# Keep the original step, turn lag and breathing as secondary motion.
	var swing = local.lead-rest
	var lag = local.angles-guard
	var lift = palm.distance_to(wrist)
	local.lead += (LOW_HAND[k]-rest)*palm.x+(HIGH_HAND[k]-rest)*palm.y
	local.lead -= swing*(.56*palm.x+.66*palm.y)
	local.lead += Vector3(6.,5.,11.)*lift
	local.angles += (LOW_AXIS[k]-guard)*wrist.x+(HIGH_AXIS[k]-guard)*wrist.y
	local.angles -= lag*(.54*wrist.x+.67*wrist.y)
	local.angles.z += .63*(palm.y-wrist.y-palm.x+wrist.x)
	# Follow the load with the collarbone. The back hand comes forward
	# under a high two-handed grip, opening the near shoulder.
	var brace = k in [1,2,3]
	local.balance = Vector2(-.15 if not brace else .08,-.85)*palm.x
	local.balance += Vector2(-.21 if brace else .09,1.)*palm.y
	local.balance.y += 1.7*lift
	if k==0:
		local.trail = wrist.x
		# Keep the point outside the boot on the way down.
		local.angles.y += lift*.49
	elif k==4:
		local.angles.y += 1.6*lift
	elif brace:
		local.spread = (3. if k==2 else 1.6)*palm.x-.6*palm.y

# Signed world height at a local point P is height + normal.dot(P).
# Include the projected body roll and the bounce of the planted foot.
func floor_frame(body,hero,scale,face):
	height = (hero.y-body.origin.y)/scale
	var tilt = body.get_rotation()
	var x = -sin(tilt)
	var y = .5*(1.-cos(tilt))
	normal = Vector3(x*sin(face)-y*cos(face),x*cos(face)+y*sin(face),cos(tilt))

func pitch(hand,forward,side,bank,length,curve):
	# The saber ends off-axis. Its offset rotates with the crossguard.
	# Solve A sin(pitch) + B cos(pitch) = -h for the actual point.
	var h = height+normal.dot(hand)+curve*cos(bank)*normal.dot(side)
	var along = normal.dot(forward)
	var a = length*normal.z-curve*sin(bank)*along
	var b = length*along+curve*sin(bank)*normal.z
	return asin(clampf(-h/sqrt(a*a+b*b),-1.,1.))-atan2(b,a)
