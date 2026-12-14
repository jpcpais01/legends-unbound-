extends RefCounted

# Local right, forward and up, in the same coordinates as tools/draw.py.
# Short blades ride low, the heavy blade stays gathered close, and long
# hafts balance across both hands. The bow clears the thigh at a slight cant.
const REST = [
	Vector3(20,14,47), Vector3(7,19,58), Vector3(12,22,57),
	Vector3(10,18,56), Vector3(23,13,57), Vector3(17,26,54)
]
const TRAVEL = [
	Vector3(19,15,54), Vector3(9,20,61), Vector3(13,23,59),
	Vector3(11,19,59), Vector3(23,16,60), Vector3(16,28,58)
]
const SWING = [10.,4.,3.,5.,6.,5.]
const TILT = [.85,1.21,.63,1.02,2.33,0.]
const YAW = [.66,.47,.59,.56,1.02,0.]
const REACH = 31.
const FLOOR_SCALE = Vector2(1.,.89442719) # 1/sqrt(1 + .5²)
const SPAN = [71.,74.,84.,76.,80.,0.,73.,77.,84.,72.,82.,0.]

static func carry_angle(family,facing,run=0.):
	var view = PI*.5-facing
	if family==5: return (.48+.19*run)*sin(view+.23)+.24*cos(view)
	# Keep the point past the shoulder on the oblique views where
	# foreshortening would otherwise line it up with the face.
	var yaw = view+.589
	if family==4: yaw = view+1.0-.17*sin(2.*view)
	var side = sin(yaw)
	var spread = [1.65,2.4,1.36,2.5,1.12][family]
	side *= 1.+spread*pow(cos(yaw),6)
	var elevation = TILT[family]-run*[.29,.34,.15,.25,.68,0.][family]
	return atan2(side,elevation-.32*cos(yaw))

static func project(p,angle):
	var side = sin(angle)
	var forward = cos(angle)
	var depth = p.y*side-p.x*forward
	return Vector3(p.x*side+p.y*forward,.5*depth-p.z,depth)

# A projected joint holds screen x/y and depth together. Solve in 3D so
# bending into the camera shortens the drawing without changing bone length.
static func solve(root,target,side,facing):
	var axis = (target-root).normalized()
	var reach = minf(REACH,root.distance_to(target))
	var hand = root+axis*reach
	var pole = Vector3(side*.82,-.68,-1.)
	var bend = pole.slide(axis).normalized()
	var elbow = (hand+root)*.5+bend*sqrt(15.6*15.6-reach*reach*.25)
	return [project(root,facing),project(elbow,facing),project(hand,facing)]

# Recover a local target for the supporting palm from the actual projected
# shaft. Choose the closest depth along the view ray inside the reach sphere.
static func target_at(shoulder,delta,facing,preferred):
	var room = sqrt(maxf(0.,(REACH*REACH-delta.x*delta.x-.8*delta.y*delta.y)*.8))
	var z = clampf(preferred,.4*delta.y-room,.4*delta.y+room)
	return shoulder+Vector3(delta.x*sin(facing)-z*cos(facing),
		delta.x*cos(facing)+z*sin(facing),.5*z-delta.y)

# The projected reach of each arm is an ellipse. Move the grip only
# when the support palm would miss, projecting into their shared reach.
static func balance(lead,other,grip,offset):
	var center = (xy(other)-xy(lead)-offset)*FLOOR_SCALE
	var point = (xy(grip)-xy(lead))*FLOOR_SCALE
	for i in 4:
		if point.distance_squared_to(center)<=REACH*REACH: break
		point = (center+(point-center).limit_length(REACH)).limit_length(REACH)
	return point/FLOOR_SCALE

static func sample(a,item,state,t,facing,preview=false,angle=0.):
	var k = item%6
	var stride = 0. if preview else smoothstep(4.,126.,a.feet.speed)
	var run = 0. if preview else a.feet.run_mix
	var beat = 0. if preview else a.feet.phase*TAU
	var breath = 0. if preview else sin(a.clock*2.7-.41)*(1.-stride)
	var step = -sin(beat-.18)
	var hand = REST[k].lerp(TRAVEL[k],run)
	hand.y += stride*SWING[k]*step+breath*1.1
	hand.z += stride*(SWING[k]*.46*-sin(beat-.55)+1.55*sin(2.*beat-.7))+breath*1.65
	hand.x += stride*1.65*cos(beat+.35)+breath*.6
	var free = Vector3(-17,6,45).lerp(Vector3(-17,12,55),run)
	free.y += stride*(4.+12.*run)*sin(beat-.38)
	free.z += stride*(2.+7.*run)*sin(beat-.76)-breath*.8
	var active = state not in ["idle","walk","jog","run"]
	var count = int(a.frames.hero_clips[state])
	var cursor = clampf(t,0.,1.)*(count-1 if active else count)
	var i = int(cursor)
	var start = a.hero_start[state]
	var first = a.frames.skeleton[start+i%count]
	var next = a.frames.skeleton[start+(mini(count-1,i+1) if active else (i+1)%count)]
	var weight = cursor-i
	var twist = lerpf(first[0],next[0],weight)
	var lean = lerpf(first[1],next[1],weight)*.8
	var shoulder = Vector3(13.*cos(twist),13.*sin(twist)+lean,70.)
	var other = Vector3(-shoulder.x,2.*lean-shoulder.y,70.)
	var engaged = 0.
	if active:
		# Blend directly from the current stride into the authored motion
		# and back. The two targets keep moving between torso cels.
		engaged = smoothstep(0.,.125,t)*(1.-smoothstep(.72,1.,t))
		var lead = Vector3(first[2],first[3],first[4]).lerp(Vector3(next[2],next[3],next[4]),weight)
		var rear = Vector3(first[5],first[6],first[7]).lerp(Vector3(next[5],next[6],next[7]),weight)
		hand = hand.lerp(lead,engaged)
		free = free.lerp(rear,engaged)
	var lead_arm = solve(shoulder,hand,1.,facing)
	var brace = 0.
	if k in [1,2,3]:
		# Slide the second palm along the pole on extension. Release it
		# for a one-handed cut, then catch the haft on the way back.
		brace = 1.-engaged
		if state=="drive" and k==2: brace = 1.
		if state=="hew" and k in [1,3]: brace = 1.
		if brace==0.: return [lead_arm,solve(other,free,-1.,facing),brace]
		var spacing = (19.+6.*engaged) if k==2 else 9.
		if not preview:
			var grip = a.frames.grips[item*16+a.direction_index(facing)]
			var span = SPAN[item]
			var tail = 36. if k==2 else 13.
			spacing = minf(spacing,tail*grip[2]/span*a.carry_scale(item,state,t))
		var offset = Vector2.DOWN.rotated(angle)*spacing
		var root = lead_arm[0]
		var rear = project(other,facing)
		var delta = balance(root,rear,lead_arm[2],offset)
		if delta.distance_squared_to(xy(lead_arm[2]-root))>.0001:
			var adjusted = target_at(shoulder,delta,facing,lead_arm[2].z-root.z)
			lead_arm = solve(shoulder,hand.lerp(adjusted,brace),1.,facing)
		var depth = spacing*lerpf(sin(facing-YAW[k])*.62,sin(facing),engaged)
		var anchor = target_at(other,xy(lead_arm[2]-rear)+offset,facing,lead_arm[2].z-rear.z-depth)
		free = free.lerp(anchor,brace)
	return [lead_arm,solve(other,free,-1.,facing),brace]

static func xy(joint):
	return Vector2(joint.x,joint.y)
