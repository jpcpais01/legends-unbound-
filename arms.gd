extends RefCounted

# Local right, forward, up. The axes channel is yaw, elevation, then
# bank around the shaft. Never interpolate projected angles through a thrust.
const SwordRig = preload("res://sword_rig.gd")
const REST = [
	Vector3(20,14,47), Vector3(7,19,58), Vector3(12,22,57),
	Vector3(10,18,56), Vector3(23,13,57), Vector3(17,26,54)
]
const TRAVEL = [
	Vector3(19,15,54), Vector3(9,20,61), Vector3(13,23,59),
	Vector3(11,19,59), Vector3(23,16,60), Vector3(16,28,58)
]
const GUARD = [
	Vector3(.57,.96,-.54), Vector3(.43,1.14,-.85), Vector3(.45,.28,-.45),
	Vector3(.53,1.05,-.90), Vector3(1.03,1.26,.16), Vector3(.55,1.27,1.22)
]
const SWING = [11.6,4.6,3.8,5.2,7.6,5.8]
const SIZE = [.94,.98,1.06,.96,.93,.91]
const REACH = 31.
# Lateral position of the point in the Orchard Saber mesh.
const SABER = preload("res://gear.gd").Weapon.POMMEL
const CURVE = 9.
const SPAN = [71.,74.,84.,76.,80.,0.,73.,77.,84.,72.,82.,0.,71.,74.]

class Local:
	var lead: Vector3
	var free: Vector3
	var angles: Vector3
	var trail = 0.
	var spread = 0.
	var balance = Vector2.ZERO
	var outgoing: SwordRig

	func blend(from,amount):
		lead = lead.lerp(from.lead,amount)
		free = free.lerp(from.free,amount)
		angles = angles.lerp(from.angles,amount)
		trail = lerpf(trail,from.trail,amount)
		spread = lerpf(spread,from.spread,amount)
		balance = balance.lerp(from.balance,amount)

class Pose:
	var skeleton: SwordRig
	var visiting := false
	var nod := 0.
	var local: Local
	var rig: Array
	var model: Basis
	var twist: float
	var lean: float
	var rotation: float
	var view: Vector3 # atlas roll, pitch, projected pixels per model unit
	var shaft: Vector3 # projected x, y and floor depth per model unit
	var grip: Vector3 # projected position relative to pelvis transform
	var tip: Vector3
	var spacing = 0.

static func xy(joint):
	return Vector2(joint.x,joint.y)

static func project(p,angle):
	var side = sin(angle)
	var forward = cos(angle)
	var depth = p.y*side-p.x*forward
	return Vector3(p.x*side+p.y*forward,.5*depth-p.z,depth)

static func solve(root,hand,side,facing,pump=0.):
	var axis = (hand-root).normalized()
	# Bring elbows closer to the ribs at speed, driving back underneath
	# the shoulder. The forearm folds as the palm comes up to the chest.
	var pole = Vector3(side*lerpf(.85,.42,pump),-1.-.24*pump,-.64-clampf(axis.y,0.,1.))
	var bend = pole.slide(axis).normalized()
	var elbow = (hand+root)*.5+bend*sqrt(maxf(0.,15.6*15.6-root.distance_squared_to(hand)*.25))
	return [project(root,facing),project(elbow,facing),project(hand,facing)]

# A two-handed grip is a rigid constraint. Translate the support shoulder
# by the palm spacing and intersect the two reaches in character space.
static func reachable(root,other,goal):
	var first = root+(goal-root).limit_length(REACH)
	if first.distance_to(other)<=REACH: return first
	var second = other+(goal-other).limit_length(REACH)
	if second.distance_to(root)<=REACH: return second
	var mid = (root+other)*.5
	var radius = sqrt(maxf(0.,REACH*REACH-root.distance_squared_to(mid)))
	return mid+(goal-mid).slide(root.direction_to(other)).limit_length(radius)

# Hands at rest in conversation. Use the same joint lengths as the
# field rig without reading or changing the frozen combat pose.
static func visitor(t:float,face:float) -> Pose:
	var held := Pose.new()
	held.visiting = true
	var inhale := sin(t*2.35)
	var sway := sin(t*1.17+.54)
	var listen := smoothstep(.44,.9,t)*(1.-smoothstep(.9,1.4,t))
	held.twist = .19+.069*sway
	held.lean = .9+.86*inhale+1.3*listen
	held.nod = .124*listen+.024*sin(t*2.35-.41)
	var socket := Vector3(13.*cos(held.twist),13.*sin(held.twist),0.)
	var center := Vector3(0,held.lean,70.)
	var lead := Vector3(16.,6.+2.3*sway,42.+inhale)
	var other := Vector3(-12.,14.-1.4*sway,51.+inhale)
	held.rig = [solve(center+socket,lead,1.,face),solve(center-socket,other,-1.,face),0.]
	return held

static func carry(a,k,preview,item=-1):
	var stride = 0. if preview else smoothstep(4.,126.,a.feet.speed)
	var run = 0. if preview else a.feet.run_mix
	var beat = 0. if preview else a.feet.phase*TAU
	var breath = 0. if preview else sin(a.clock*2.7-.41)*(1.-stride)
	var turn = 0. if preview else a.feet.turn_lag/15.
	var local = Local.new()
	# Counter-swing on the opposite leg. The point lags the gauntlet and
	# rebounds a little on the second harmonic of the supporting foot.
	var arc = SWING[k]*stride*lerpf(.64,1.,run)
	var lag = [.76,1.08,.94,1.24,.88,.67][k]
	# At .25 the right boot lands. Its shoulder has turned away, but the
	# loaded palm finishes its backswing a fraction later. The free arm
	# crosses toward the sternum as the other knee comes through.
	var swing = -sin(beat-.09-.20*run*lag)*a.feet.direction
	var off = sin(beat-.12)*a.feet.direction
	var ahead = maxf(swing,0.)
	var effort = stride*run
	var neutral = REST[k].lerp(TRAVEL[k],run)
	var hand = neutral
	hand.y += arc*swing+breath*1.1
	# Trace an arc, passing low beside the hip. The load lags the
	# reversal through the wrist instead of mirroring the foot exactly.
	hand.z += arc*(.42*swing+.28*swing*swing-.16*cos(beat-.34)*a.feet.direction)
	hand.z += stride*.85*sin(2.*beat-.64)+breath*1.65
	hand.x += stride*1.25*cos(beat+.35)+breath*.6-arc*.28*ahead
	# Inertia on stops and direction changes, in the moving shoulder frame.
	var front = Vector2.from_angle(a.feet.facing)
	if not preview:
		hand.y -= a.feet.bank.dot(front)*3.1
		hand.x -= a.feet.bank.dot(front.orthogonal())*2.7
		# A carried mass follows the torso through a pivot. The wrist
		# folds in and the tip catches up last, with longer lag for poles.
		hand.x += 3.4*turn
		hand.y -= 2.2*turn
		hand.z += absf(turn)*2.1
	local.lead = hand
	local.free = Vector3(-17,6,45).lerp(Vector3(-16,9,53),run)
	local.free.y += stride*(6.+10.5*run)*off
	local.free.z += stride*(2.5+6.6*run)*off-breath*.8
	local.free.z += effort*(5.2*off*off-1.6*cos(beat)*a.feet.direction)
	local.free.x += effort*(6.3*maxf(0.,off)-1.4*cos(beat))-2.4*absf(turn)
	local.free.y += 3.3*turn
	local.angles = GUARD[k]
	local.angles.x += .018*arc*cos(beat-lag)+.036*breath+.22*turn*lag
	# Keep the point in front of the runner on the backswing. A high
	# guard here would sweep across the face in profile every other step.
	local.angles.y -= [.29,.18,.09,.16,.22,.11][k]*run
	local.angles.y += arc*(.015-.004*run)*sin(beat-lag)*a.feet.direction+.04*breath+.04*stride*sin(beat*2.-lag)
	local.angles.z += .14*stride*sin(beat-.61)+.055*breath-.17*turn
	if not preview and item>=0 and "carriage" in a and a.carriage.item==item:
		a.carriage.apply(local,k,neutral,GUARD[k])
	return local

static func channel(frame,offset):
	return Vector3(frame[offset],frame[offset+1],frame[offset+2])

static func sword_motion(a,form,t,twist,rest):
	var local = Local.new()
	local.lead = form.sample(form.palm,t,form.PALM)
	local.angles = form.wrist(t)
	var reach = SwordRig.pulse(t,.11,.32,.61)
	var follow = SwordRig.pulse(t,.325,.51,.85)
	var lift = SwordRig.pulse(t,0.,.162,.45)
	var counter = Vector3(-16.-7.*twist-6.*reach,9.-20.*twist-7.*reach+8.*follow,
			55.+10.*lift-6.*reach+5.*follow)
	local.free = rest.free.lerp(counter,1.-smoothstep(.6,1.,t))
	if t<.162:
		var start = a.entry_pose if a.entry_pose else rest
		# The hand leaves the carry first. The wrist follows it instead of
		# snapping from a hanging or trailing pose to the full windup.
		var palm = local.lead
		local.blend(start,1.-smoothstep(0.,.162,t))
		var gather = smoothstep(0.,.135,t)
		local.lead = start.lead.lerp(palm,gather)
		# Route the change of guard around the rib cage.
		local.lead.y += 4.*gather*(1.-gather)*minf(10.,start.lead.distance_to(palm)*.27)
	return local

static func motion(a,item,state,t,active,preview,first,next,mix):
	var k = item%6
	var rest = carry(a,k,preview,item)
	if not active:
		if not preview and a.recovery and a.attack_item==item and a.swing<=0.:
			rest.blend(a.recovery,1.-smoothstep(0.,.14,-a.swing))
		return rest
	var local = Local.new()
	local.lead = channel(first,2).lerp(channel(next,2),mix)
	local.free = channel(first,5).lerp(channel(next,5),mix)
	local.angles = channel(first,8).lerp(channel(next,8),mix)
	# A long haft cannot be wound as far behind the back as a sword.
	if k==2:
		local.angles.x *= .68
		local.angles.y *= .55
	if k==3 and state in ["sweep","return"]:
		local.angles.y *= .82
	if k==5 and state!="draw": local.angles = rest.angles
	if state in ["cast","draw"]:
		var kick = a.release_kick(t)
		local.angles.x -= kick*(.20 if state=="cast" else .52)
		local.angles.y += kick*(.32 if state=="cast" else .38)
	if t<.18:
		var entry = a.entry_pose if a.entry_pose and item==a.attack_item else rest
		local.blend(entry,1.-smoothstep(0.,.18,t))
	elif t>.61:
		# Finish a cut in the guard that starts the reverse stroke. If the
		# player stops there, unwind into the current gait over 140 ms.
		if a.action==0 and state in ["cut","sweep","return"]:
			if state=="return":
				rest.lead = Vector3(21,8,56)
				rest.angles = Vector3(.44,.32,-.36)
			else:
				rest.lead = Vector3(-6,21,45)
				rest.angles = Vector3(-.72,-.16,-.4)
			local.lead = local.lead.lerp(rest.lead,smoothstep(.61,.90,t))
		local.blend(rest,smoothstep(.70,1.,t))
	return local

# Evaluate the local skeleton once. Roll is measured from the projected
# crossguard, so turning a blade edge-on cannot change the path of its tip.
static func pose(a,item,state,t,facing,preview=false):
	var k = item%6
	var active = state not in ["idle","walk","jog","run"]
	var sword = a.stroke if active and item==a.attack_item and state==a.clip else null
	var result = Pose.new()
	var twist: float
	var lean: float
	if sword:
		var chest = sword.sample(sword.chest,t,sword.SPINE)
		twist = chest.x
		lean = chest.y
		result.local = sword_motion(a,sword,t,twist,carry(a,k,preview,item))
	else:
		var count = int(a.frames.hero_clips[state])
		var cursor = clampf(t,0.,1.)*(count-1 if active else count)
		var i = int(cursor)
		var start = a.hero_start[state]
		var first = a.frames.skeleton[start+i%count]
		var next = a.frames.skeleton[start+(mini(count-1,i+1) if active else (i+1)%count)]
		var weight = cursor-i
		twist = lerpf(first[0],next[0],weight)
		lean = lerpf(first[1],next[1],weight)*.8
		result.local = motion(a,item,state,t,active,preview,first,next,weight)
	if active and state not in ["cast","draw"]:
		# Depth is foreshortened. Lift long weapons on the uphill pass
		# so the point reaches a high chest as the smaller knight steps
		# in. Rotate the shaft before solving both grips and the trail.
		var extension = smoothstep(.19,a.CONTACT,t)*(1.-smoothstep(.38,.56,t))
		var approach = sin(facing)
		var pitch_gain = .245
		if k==2: pitch_gain += .21 if approach<0. else .17
		elif k==1 and approach<0.: pitch_gain += .15
		result.local.lead.y -= 17.*a.close_grip*extension
		result.local.angles.y -= approach*pitch_gain*extension
	# Gait effort and phase are continuous. Blend in and out of the
	# authored torso track without switching shoulders at speed thresholds.
	if not preview:
		var effort = a.feet.run_mix
		var stride = smoothstep(0.,75.,a.feet.speed)
		var beat = TAU*a.feet.phase
		# Counter the pelvis. Both hands hold a heavy weapon, so its
		# shoulder line travels through a smaller arc than the free gait.
		var turn = -lerpf(.125,.295,effort)*sin(beat+.11*effort)*a.feet.direction
		if k in [1,2,3]: turn *= .68
		var gait_twist = lerpf(.028*sin(a.clock*2.7),turn,stride)-.009*a.feet.turn_lag
		var gait_lean = stride*(1.15+3.45*effort-.60*sin(beat*2.-.35))
		gait_lean += 2.6*a.feet.bank.dot(Vector2.from_angle(facing))
		gait_lean *= lerpf(.25,1.,maxf(a.feet.direction,0.))
		var blend = smoothstep(0.,.106 if sword else .155,t)*(1.-smoothstep(.72,1.,t)) if active else 0.
		lean = lerpf(gait_lean,lean,blend)
		twist = lerpf(gait_twist,twist,blend)
	twist += result.local.balance.x
	lean += result.local.balance.y
	var shoulder = Vector3(13.*cos(twist),13.*sin(twist)+lean,70.)
	var other = Vector3(-shoulder.x,2.*lean-shoulder.y,70.)
	if sword:
		var f = a.feet
		result.skeleton = SwordRig.new()
		result.skeleton.solve(sword,t,twist,lean,f.run_mix,f.turn_lag,a.clock,f.dip)
		if t<.155 and a.entry_pose and a.entry_pose.outgoing:
			if t==0.: result.skeleton = a.entry_pose.outgoing
			else: result.skeleton.inherit_pose(a.entry_pose.outgoing,t)
		shoulder = result.skeleton.right
		other = result.skeleton.left
	var local = result.local
	result.twist = twist
	result.lean = lean
	var yaw = local.angles.x
	var elevation = local.angles.y
	var bank = local.angles.z-PI if k==5 else local.angles.z
	var forward = Vector3(sin(yaw),cos(yaw),0.)
	var side = Vector3(forward.y,-forward.x,0.)
	# Keep melee reach in world units. The cross-section and palm
	# separation follow the smaller rig, including on two-handed grips.
	var reach_scale = a.feet.stature if k<4 and not preview else 1.
	var length_scale = SIZE[k]/reach_scale
	var hand = shoulder+(local.lead-shoulder).limit_length(REACH)
	if sword and elevation<0. and t>.125:
		# Ease the wrist above the floor as the knees compress. The point
		# of the curved blade projects beyond the central shaft.
		var arc = CURVE*SIZE[k]*sin(bank) if item==SABER else 0.
		var span = SPAN[item]*length_scale
		var knee = maxf(a.feet.dip,SwordRig.transfer(sword,t).z)
		var lower = asin(clampf((knee+3.-hand.z)/span,-.99,0.))-atan2(arc,span)
		var margin = maxf(0.,.08-absf(lower-elevation))
		var limit = maxf(lower,elevation)+margin*margin/.32
		elevation = lerpf(elevation,limit,smoothstep(.125,.19,t))
		local.angles.y = elevation
	if not active and local.trail>.5:
		var curve = CURVE*SIZE[k] if item==SABER else 0.
		var pitch_floor = a.carriage.pitch(hand,forward,side,bank,SPAN[item]*length_scale,curve)
		elevation = lerpf(elevation,pitch_floor,smoothstep(.5,.985,local.trail))
		local.angles.y = elevation
	var axis = forward*cos(elevation)+Vector3.BACK*sin(elevation)
	var edge = side*cos(bank)+side.cross(axis)*sin(bank)
	result.model = Basis(edge*SIZE[k],axis*length_scale,edge.cross(axis)*SIZE[k])
	var along = project(axis,facing)
	var across = project(edge,facing)
	var length = xy(along).length()
	var angle = atan2(along.x,-along.y)
	var pitch = atan2(.89442719*along.z+.4472136*axis.z,length)
	var depth = .89442719*across.z+.4472136*edge.z
	var crosswise = xy(across).rotated(-angle)
	var roll = atan2(-crosswise.y*sin(pitch)-depth*cos(pitch),crosswise.x)
	result.rotation = angle
	result.shaft = along*length_scale
	result.view = Vector3(roll,pitch,length*length_scale)
	var free = other+(local.free-other).limit_length(REACH)
	var brace = k in [1,2,3]
	if brace:
		var push = smoothstep(.12,.34,t)*(1.-smoothstep(.52,.9,t)) if active else 0.
		result.spacing = (19.+6.*push) if k==2 else (10. if k==3 else 9.)
		result.spacing = maxf(8.,(result.spacing+local.spread)*reach_scale)
		var offset = axis*(result.spacing*length_scale)
		hand = reachable(shoulder,other+offset,local.lead)
		free = hand-offset
	var pump = 0. if preview else a.feet.run_mix
	if sword: pump *= 1.-result.skeleton.influence
	elif active: pump *= 1.-smoothstep(0.,.16,t)*(1.-smoothstep(.72,1.,t))
	if brace: pump *= .3
	if sword:
		var bone = result.skeleton
		var elbow = bone.elbow(shoulder,hand,1.,pump)
		var support = bone.elbow(other,free,-1.,pump)
		result.rig = [[project(shoulder,facing),project(elbow,facing),project(hand,facing)],
			[project(other,facing),project(support,facing),project(free,facing)],float(brace)]
	else:
		result.rig = [solve(shoulder,hand,1.,facing,pump),solve(other,free,-1.,facing,pump),float(brace)]
	result.grip = result.rig[0][2]
	result.tip = result.grip+result.shaft*SPAN[item]
	return result
