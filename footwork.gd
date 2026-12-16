extends RefCounted

# Contacts are locked in world space. At a run the trailing boot pushes
# off before the leading one lands, so both boots can be airborne.
# World pixels per rig unit. Keep foot plants in world coordinates
# while the knee solver works in the mesh's original bone lengths.
const WORLD_SCALE = .88
var stature: float
const FLOOR = Vector2(1.,.75)
const BONE = 20.25
const HIP_HEIGHT = 45.5
const ANKLE_HEIGHT = 6.
const TOE = 10.
const FLIGHT = .40
var pitch = [0.,0.]
var shift = Vector2.ZERO
var dip = 0.
var sole = [Vector2.ZERO,Vector2.ZERO]
var heading = [0.,0.]
var lift = [0.,0.]
var knee = [Vector2.ZERO,Vector2.ZERO]
var hip = [Vector2.ZERO,Vector2.ZERO]
var ankle = [Vector2.ZERO,Vector2.ZERO]
var spatial = [[],[]]
var active = -1
var next = 0
var u = 0.
var origin = Vector2.ZERO
var goal = Vector2.ZERO
var pace = .25
var phase = 0.
var speed = 0.
var facing = 0.
var weight = Vector2.ZERO
var stride_height = 0.
var landed = -1
var run_mix = 0.
var start_lift = 0.
var start_pitch = 0.
var push = 0.
var start_velocity = Vector2.ZERO
var launch_mix = 0.
var launch_pitch = 0.
var first_step = true
var brace = 0.
var hip_turn = 0.
var heel = 0.
var flex = 0.
var momentum = Vector2.ZERO
var bank = Vector2.ZERO
var direction = 1.
# One damped response for the loaded shoulder and a slower one for the
# free hem. Keep all inertia in simulation time, independent of rendering.
var last_face = 0.
var turn_lag = 0.
var drape = Vector3.ZERO
var drape_rate = Vector3.ZERO

func _init(size_factor=WORLD_SCALE):
	stature = size_factor

func stance(i):
	var front = Vector2.from_angle(facing)
	var side = 1. if i==0 else -1.
	var spread = smoothstep(5.,92.,speed)
	return (front.orthogonal()*(8.5-3.6*spread-.7*run_mix)+front*(5.5+brace*6.)*(1.-smoothstep(5.,65.,speed)))*FLOOR*side*stature

func reset(point,angle,keep_drag=false):
	active = -1
	landed = -1
	next = 0
	speed = 0.
	phase = 0.
	facing = angle
	weight = Vector2.ZERO
	shift = Vector2.ZERO
	dip = 0.
	run_mix = 0.
	push = 0.
	start_velocity = Vector2.ZERO
	first_step = true
	brace = 0.
	hip_turn = 0.
	heel = 0.
	flex = 0.
	momentum = Vector2.ZERO
	bank = Vector2.ZERO
	direction = 1.
	if not keep_drag:
		last_face = angle
		turn_lag = 0.
		drape = Vector3.ZERO
		drape_rate = Vector3.ZERO
	u = 0.
	for i in 2:
		sole[i] = point+stance(i)
		lift[i] = 0.
		heading[i] = facing
		pitch[i] = 0.
	solve(point)

func secondary_motion(angle,velocity,dt):
	# Derive turn velocity along the shortest arc across +/- PI.
	var yaw = clampf(angle_difference(last_face,angle)/dt,-15.,15.)
	last_face = angle
	turn_lag = lerpf(turn_lag,yaw,1.-exp(-dt*17.))
	var front = Vector2.from_angle(angle)
	var side = front.orthogonal()
	var lateral = velocity.dot(side)/170.
	# Side loading curls the hem outside the turn. Backpedalling reduces
	# the lift. The two signals continue settling after the boots stop.
	var target = Vector3(
		clampf(-lateral-yaw*.067-hip_turn*.82,-1.,1.),
		clampf((velocity.dot(front)+.4*absf(velocity.dot(side)))/165.,0.,1.),
		clampf(-bank.dot(front),-.7,.7))
	# Closed form of x'' + 2*b*x' + (b^2+w^2)*(x-target) = 0.
	# It remains stable even when several frames are skipped.
	const B = 12.
	const W = 15.
	var offset = drape-target
	var fade = exp(-B*dt)
	var c = cos(W*dt)
	var s = sin(W*dt)/W
	drape = target+(offset*(c+B*s)+drape_rate*s)*fade
	drape_rate = (drape_rate*(c-B*s)-offset*((B*B+W*W)*s))*fade

func step_height(rate):
	return 2.2+3.4*smoothstep(5.,95.,rate)+10.*run_mix

# When the heel rises, rotate about the planted toe. In the boot's local
# coordinates its forward reach from the ankle is TOE*cos(p)-h*sin(p).
func toe_shift(angle):
	return TOE*(1.-cos(angle))+ANKLE_HEIGHT*sin(angle)

func push_off(rear,velocity,dt,previous,fast):
	# Lock the timing once the heel starts lifting, even on a sudden stop.
	if push==0.:
		if fast or run_mix<.01 or u<=(1.-FLIGHT*run_mix)*.84: return
		launch_mix = run_mix
		launch_pitch = clampf(velocity.dot(Vector2.from_angle(heading[rear]))/105.,-1.,1.)*launch_mix
	var release = 1.-FLIGHT*launch_mix
	push = smoothstep(.84*release,release,u)
	var air = smoothstep(release,1.,u)
	var roll = .41*maxf(0.,launch_pitch)
	var axis = Vector2.from_angle(heading[rear])*FLOOR
	if previous<release:
		sole[rear] += axis*(toe_shift(roll*push)-toe_shift(pitch[rear]))*stature
	pitch[rear] = lerpf(roll*push,1.08*launch_pitch,air)
	lift[rear] = 0.
	clear_floor(rear)
	if u>release:
		# Integrate the fraction of this frame actually in flight. At the
		# handoff the ankle is already following the body at travel speed.
		var a = maxf(0.,(previous-release)/(1.-release))
		var b = (u-release)/(1.-release)
		var fraction = (u-maxf(previous,release))/(u-previous)
		sole[rear] += velocity*dt*fraction*(a+b)*.5*launch_mix
		lift[rear] = lerpf(lift[rear],19.*launch_mix,air)
		clear_floor(rear)

func advance(point,delta,angle,dt,dashing,attack=Vector2.ZERO,closing=false,turn=0.,bend=0.,pivot=0.,plant=0.):
	landed = -1
	var velocity = delta/dt
	var rate = velocity.length()
	# An airborne burst moves both feet together, but the cloth still
	# catches air and settles through the landing. Teleports clear both.
	if dashing:
		reset(point,angle,true)
		secondary_motion(angle,velocity,dt)
		return
	if minf(sole[0].distance_to(point),sole[1].distance_to(point))>52.:
		reset(point,angle)
		return
	# During a strafing attack the chest aims at the target, but the hips
	# turn into the step. Keep the feet facing forward when backpedaling.
	var travel = velocity.angle()
	var turning = absf(angle_difference(angle,travel))
	# Keep the same leading side when the stick hovers around a right angle.
	if turning>PI*.6 or (turning>PI*.4 and absf(angle_difference(facing,travel))>PI*.5):
		travel += PI
	var align = smoothstep(25.,95.,rate)*smoothstep(.24,1.3,turning)
	facing = rotate_toward(facing,lerp_angle(angle,travel,align),dt*17.)
	brace = move_toward(brace,1. if closing else 0.,dt*(17. if plant>0. else 9.))
	heel = move_toward(heel,pivot*(1.-smoothstep(5.,50.,maxf(speed,rate))),dt*10.)
	hip_turn = lerpf(hip_turn,turn,1.-exp(-dt*39.))
	flex = lerpf(flex,bend,1.-exp(-dt*40.))
	speed = move_toward(speed,minf(210.,rate),dt*1190.)
	# Keep the current stride and its phase through both gait changes.
	var effort = smoothstep(86.,150.,speed)
	run_mix = move_toward(run_mix,effort,dt*4.5)
	# Feet respond immediately, while mass above the hips takes time to
	# change direction. Keep this in floor coordinates through a pivot.
	var heading_axis = Vector2.from_angle(facing)
	var target = velocity.limit_length(172.)/172.
	var impulse = target-momentum
	momentum = momentum.lerp(target,1.-exp(-dt*11.))
	bank = bank.lerp(impulse.limit_length(1.),1.-exp(-dt*15.))
	secondary_motion(angle,velocity,dt)
	direction = lerpf(direction,clampf(heading_axis.dot(velocity)/58.,-1.,1.) if rate>5. else 1.,1.-exp(-dt*15.))
	var intensity = smoothstep(0.,172.,speed)
	# A longer flight allows a longer step without stretching the planted leg.
	var ground_rate = (velocity/FLOOR).length()
	var cadence = lerpf(.52,.282,smoothstep(15.,155.,rate))
	var flight = FLIGHT*run_mix
	cadence = minf(cadence,31./((1.-flight)*maxf(ground_rate,1.)))
	cadence = maxf(dt,roundf(cadence/dt)*dt)
	if closing and speed<120.: cadence = .172
	# Keep the rear toe fixed until the weight has passed back. Player
	# movement and turns take priority over a stationary planted pose.
	var planted = heel>0. and rate<4. and lift[1]==0. and absf(angle_difference(heading[1],facing))<.28
	if active<0 and not planted:
		var offset = point+stance(next)-sole[next]
		var other = point+stance(1-next)-sole[1-next]
		var toe_error = absf(angle_difference(heading[next],facing))
		var other_error = absf(angle_difference(heading[1-next],facing))
		if rate>4. or lift[next]>0. or maxf(offset.length(),other.length())>2. or maxf(toe_error,other_error)>.28:
			if plant>0. and first_step and rate<4.:
				next = 0
			elif first_step and rate>4.:
				next = 0 if (sole[0]-sole[1]).dot(velocity)<0. else 1
			elif rate<4. and lift[next]==0. and other.length()+other_error*4.>offset.length()+toe_error*4.:
				next = 1-next
			active = next
			origin = sole[active]
			start_lift = lift[active]
			start_pitch = pitch[active]
			push = 0.
			u = 0.
			# Start with a half step from rest.
			pace = cadence*(.5 if first_step else 1.)
			if rate<4.: pace = plant if plant>0. and active==0 else .135
			stride_height = step_height(rate)
		elif speed<1.:
			first_step=true
	if active>=0:
		var i = active
		var fast = rate<8. or (u>0. and velocity.dot(goal-origin)<0.)
		# Finish the swing before the supporting leg runs out of reach.
		var support = (point-sole[1-i])/FLOOR+hip_offset(1-i)*stature
		if not fast and u<.7:
			pace = lerpf(pace,cadence*(.5 if first_step else 1.),1.-exp(-dt*31.))
			stride_height = move_toward(stride_height,step_height(speed),dt*65.)
		var duration = minf(.126,pace) if fast else pace
		var step = dt/duration
		if push==0. and support.dot(velocity/FLOOR)>0.:
			var remaining = (19.-support.length())/maxf(1.,ground_rate)
			step = maxf(step,(1.-flight-u)*dt/maxf(dt,remaining+dt))
		var previous = u
		var starting = u==0.
		u = minf(1.,u+step)
		if u>.999: u = 1.
		# Center the planted interval around the hip passing over the boot.
		# Include only whole remaining frames and keep the target fixed at
		# constant velocity, including when a short first step leads off.
		var until_contact = roundf((1.-u)*duration/dt)*dt
		var ahead = (velocity/FLOOR*cadence*(1.-flight)*.43).limit_length(13.5)*FLOOR
		var prediction = point+stance(i)+velocity*until_contact+ahead
		if starting:
			goal = prediction
		elif u<.94 or fast:
			goal = goal.lerp(prediction,1.-exp(-dt*38.))
		var root = point+hip_offset(i)*FLOOR*stature
		var reach = 17.+until_contact*ground_rate
		var landing = root+((goal-root)/FLOOR).limit_length(reach)*FLOOR
		# Swing around the support boot on sharp changes of direction.
		var arc = sin(PI*u)
		# A cubic swing leaves the rear arc at its incoming velocity and
		# arrives with zero world velocity. A planted walk starts at rest.
		var swing = origin.lerp(landing,smoothstep(0.,1.,u))
		swing += start_velocity*duration*u*(1.-u)*(1.-u)
		var gather = smoothstep(.49,.81,u)*(1.-smoothstep(.81,1.,u))
		var gap = (swing-sole[1-i])/FLOOR
		var outside = hip_offset(i).normalized()
		var separation = maxf(0.,9.-gap.dot(outside))
		swing += outside*minf(8.,separation)*arc*FLOOR
		# Fold the shin early, then carry the bent knee past the stance
		# leg before reaching for the ground. The walking toe leads up
		# into a heel strike, while the run lands closer to midfoot.
		var forward = clampf(velocity.dot(heading_axis)/95.,-1.,1.)
		var fold = arc*(1.-smoothstep(.22,.62,u))
		var roll = forward*fold*lerpf(.43,.88,intensity)
		pitch[i] = lerpf(roll,start_pitch,(1.-smoothstep(.04,.48,u))*smoothstep(0.,.55,absf(start_pitch)))
		pitch[i] -= forward*lerpf(.29,.095,run_mix)*gather
		var recovery = 1.-smoothstep(.04,.58,u)
		var drive = stride_height*arc*(1.+.15*sin(TAU*u))
		lift[i] = drive*(1.-recovery*smoothstep(0.,12.,start_lift))+start_lift*recovery
		push_off(1-i,velocity,dt,previous,fast)
		clear_floor(i)
		sole[i] = swing
		heading[i] = rotate_toward(heading[i],facing,dt*23.)
		phase = fposmod((u+i)*.5-.25,1.)
		if u>=1.:
			lift[i]=0.
			pitch[i]=0.
			start_velocity = velocity*launch_mix if push>0. else Vector2.ZERO
			first_step=false
			landed=i
			next=1-i
			active=-1
	# Lateral weight transfer is independent of vertical compression.
	# Treating a dip as a move across the floor used to twist both knees.
	var side = Vector2.from_angle(facing).orthogonal()
	var bias = attack+bank*1.35
	# Begin transferring weight before touchdown. At a run the pelvis
	# crosses back towards the next leg while the toe is pushing off.
	var transfer = sin(phase*TAU-lerpf(1.31,.69,run_mix))
	bias += side*transfer*lerpf(1.95,1.15,run_mix)*smoothstep(8.,65.,speed)
	shift = shift.lerp(bias,1.-exp(-dt*32.))
	solve(point,dt)

func boot_pitch(i):
	# A planted back foot rolls around its toe. Hand it back to the
	# walking cycle as soon as the heel lifts into a moving stride.
	return pitch[i]+(heel*(1.-smoothstep(0.,3.,lift[i])) if i==1 else 0.)

func sole_depth(i):
	# The ankle sits six pixels above a sole extending ten forward and
	# five back. A rolling boot must not sink through the floor at toe-off.
	var extent = TOE if pitch[i]>0. else 5.
	return extent*absf(sin(pitch[i]))-ANKLE_HEIGHT*(1.-cos(pitch[i]))

func clear_floor(i):
	lift[i] = maxf(lift[i],sole_depth(i))

func clearance(i):
	return lift[i]-sole_depth(i)

func hip_angle():
	# Rotate into the advancing knee just before the foot lands.
	var twist = lerpf(.125,.21,run_mix)*sin(phase*TAU+.35*run_mix)
	return facing+hip_turn+twist*smoothstep(8.,70.,speed)*direction

func hip_offset(i):
	return Vector2.from_angle(hip_angle()).orthogonal()*(5.5 if i==0 else -5.5)

# Lower the pelvis at long strides, then rise over the supporting boot.
# Solve both legs from that same pelvis before projecting the joints.
func solve(point,dt=0.):
	# Flex on weight acceptance, then straighten through mid-stance.
	var walk = 1.+cos(TAU*(u-.09))
	# Precede the low point by the damping lag. Rise into the flight
	# arc, then descend again *before* the opposite foot touches down.
	var run = 1.2+3.6*cos(TAU*(u-.16))
	var compression = lerpf(walk,run,run_mix)*smoothstep(8.,65.,speed)+flex
	for i in 2:
		var span = ((sole[i]-point)/FLOOR-shift)/stature-hip_offset(i)
		var vertical = sqrt(maxf(0.,4.*BONE*BONE-span.length_squared()))
		compression = maxf(compression,HIP_HEIGHT-ANKLE_HEIGHT-lift[i]-vertical+.55)
	var depth = minf(compression,4.2+flex*.7)
	var response = lerpf(dip,depth,1.-exp(-dt*29.))
	dip = move_toward(dip,response,dt*(64.+flex*10.)) if dt else depth
	weight = shift*FLOOR+Vector2.DOWN*dip*stature
	for i in 2:
		var front = Vector2.from_angle(lerp_angle(facing,heading[i],.35))
		var lateral = hip_offset(i)
		front = (front+lateral*.023).normalized()
		var root = Vector3(lateral.x,lateral.y,HIP_HEIGHT-dip)
		var foot = ((sole[i]-point)/FLOOR-shift)/stature
		var roll = boot_pitch(i)-pitch[i]
		var rise = TOE*sin(roll)-ANKLE_HEIGHT*(1.-cos(roll))
		foot += Vector2.from_angle(heading[i])*toe_shift(roll)
		var end = Vector3(foot.x,foot.y,ANKLE_HEIGHT+lift[i]+rise)
		var axis = end-root
		var bend = Vector3(front.x,front.y,0.).slide(axis.normalized()).normalized()
		var height = sqrt(maxf(4.,BONE*BONE-axis.length_squared()*.25))
		var mid = root.lerp(end,.5)+bend*height
		spatial[i] = [root,mid,end]
		hip[i] = point+shift*FLOOR+Vector2(root.x,root.y*FLOOR.y-root.z)*stature
		knee[i] = point+shift*FLOOR+Vector2(mid.x,mid.y*FLOOR.y-mid.z)*stature
		ankle[i] = point+shift*FLOOR+Vector2(end.x,end.y*FLOOR.y-end.z)*stature
