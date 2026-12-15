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
var takeoff = 0.
var launch_mix = 0.
var launch_pitch = 0.
var first_step = true
var brace = 0.
var hip_turn = 0.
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
	takeoff = 0.
	first_step = true
	brace = 0.
	hip_turn = 0.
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
		clampf(-lateral-yaw*.067,-1.,1.),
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
	return 2.2+3.4*smoothstep(5.,95.,rate)+10.5*run_mix

func advance(point,delta,angle,dt,dashing,attack=Vector2.ZERO,closing=false,turn=0.,bend=0.):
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
	brace = move_toward(brace,1. if closing else 0.,dt*9.)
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
	var cadence = lerpf(.52,.295,smoothstep(15.,143.,rate))
	var flight = run_mix*.38
	cadence = minf(cadence,33./((1.-flight)*maxf(ground_rate,1.)))
	cadence = maxf(dt,roundf(cadence/dt)*dt)
	if closing and speed<120.: cadence = .172
	if active<0:
		var offset = point+stance(next)-sole[next]
		var other = point+stance(1-next)-sole[1-next]
		var toe_error = absf(angle_difference(heading[next],facing))
		var other_error = absf(angle_difference(heading[1-next],facing))
		if rate>4. or lift[next]>0. or maxf(offset.length(),other.length())>2. or maxf(toe_error,other_error)>.28:
			if first_step and rate>4.:
				next = 0 if (sole[0]-sole[1]).dot(velocity)<0. else 1
			elif rate<4. and lift[next]==0. and other.length()+other_error*4.>offset.length()+toe_error*4.:
				next = 1-next
			active = next
			origin = sole[active]
			start_lift = lift[active]
			start_pitch = pitch[active]
			takeoff = 0.
			u = 0.
			# Start with a half step from rest.
			pace = cadence*(.5 if first_step else 1.)
			if rate<4.: pace = .135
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
		if takeoff==0. and support.dot(velocity/FLOOR)>0.:
			var remaining = (19.-support.length())/maxf(1.,ground_rate)
			step = maxf(step,(1.-flight-u)*dt/maxf(dt,remaining+dt))
		var starting = u==0.
		u = minf(1.,u+step)
		if u>.999: u = 1.
		# Center the planted interval around the hip passing over the boot.
		# Include only whole remaining frames and keep the target fixed at
		# constant velocity, including when a short first step leads off.
		var until_contact = roundf((1.-u)*duration/dt)*dt
		var ahead = (velocity/FLOOR*cadence*(1.-flight)*.46).limit_length(16.)*FLOOR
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
		# Let the heel peel up before the knee carries the boot past the
		# planted leg. Ease into extension before the next heel strike.
		# Fold the trailing leg under the hip before the shin reaches out.
		# This delays the passing boot at speed while keeping both endpoints.
		var passage = u-.078*run_mix*sin(PI*u)
		var swing = origin.lerp(landing,smoothstep(.07*(1.-run_mix),.96,passage))
		# The shin unfolds before contact. Sweep the leading boot slightly
		# ahead, then draw it back toward its fixed mark in late flight.
		var gather = smoothstep(.49,.81,u)*(1.-smoothstep(.81,1.,u))
		swing += velocity.limit_length(176.)*(.018*run_mix*gather)
		var gap = (swing-sole[1-i])/FLOOR
		var outside = hip_offset(i).normalized()
		var clearance = maxf(0.,9.-gap.dot(outside))
		swing += outside*minf(8.,clearance)*arc*FLOOR
		# Heel rises first, toe clears the ground, then heel leads into contact.
		var forward = clampf(velocity.dot(Vector2.from_angle(facing))/95.,-1.,1.)
		var roll = arc*(1.-smoothstep(.23,.66,u))-.42*arc*smoothstep(.46,.79,u)
		# Lift the toe just before a walking heel strike and straighten
		# into a flatter running contact.
		roll -= .24*(1.-run_mix)*gather
		# Continue the rear heel's arc through the change of support.
		var recover = 1.-smoothstep(0.,.42,u)
		pitch[i] = forward*roll*lerpf(.43,1.14,intensity)
		if start_lift>0.: pitch[i] = lerpf(pitch[i],start_pitch,recover)
		lift[i] = start_lift*recover + stride_height*arc*(1.+.32*sin(TAU*u))
		# Transfer the trailing boot from its fixed contact into recovery.
		# Never replant it mid-flight if the stick is released.
		if takeoff>0. or (not fast and u>1.-flight and rate>80.):
			var rear = 1-i
			if takeoff==0.:
				launch_mix = run_mix
				launch_pitch = forward*run_mix
			takeoff = 1.-(1.-u)/(.38*launch_mix)
			sole[rear] += delta*smoothstep(0.,.90,takeoff)
			lift[rear] = 15.*launch_mix*smoothstep(0.,1.,takeoff)
			pitch[rear] = launch_pitch*smoothstep(0.,.82,takeoff)
			clear_floor(rear)
		clear_floor(i)
		sole[i] = swing
		heading[i] = rotate_toward(heading[i],facing,dt*23.)
		phase = fposmod((u+i)*.5-.25,1.)
		if u>=1.:
			lift[i]=0.
			pitch[i]=0.
			first_step=false
			landed=i
			next=1-i
			active=-1
	# Lateral weight transfer is independent of vertical compression.
	# Treating a dip as a move across the floor used to twist both knees.
	var side = Vector2.from_angle(facing).orthogonal()
	var bias = attack+bank*1.35
	if active>=0:
		var support = (sole[1-active]-point)/FLOOR
		bias += side*clampf(support.dot(side),-8.,8.)*lerpf(.40,.16,run_mix)*sin(PI*u)
	shift = shift.lerp(bias,1.-exp(-dt*32.))
	solve(point,dt)

func clear_floor(i):
	# The ankle sits six pixels above a sole extending ten forward and
	# five back. A rolling boot must not sink through the floor at toe-off.
	var extent = 10. if pitch[i]>0. else 5.
	var clearance = extent*absf(sin(pitch[i]))-ANKLE_HEIGHT*(1.-cos(pitch[i]))
	lift[i] = maxf(lift[i],clearance)

func hip_angle():
	return facing+hip_turn+.18*sin(phase*TAU)*smoothstep(8.,70.,speed)*direction

func hip_offset(i):
	return Vector2.from_angle(hip_angle()).orthogonal()*(5.5 if i==0 else -5.5)

# Lower the pelvis at long strides, then rise over the supporting boot.
# Solve both legs from that same pelvis before projecting the joints.
func solve(point,dt=0.):
	# Flex on weight acceptance, then straighten through mid-stance.
	var walk = 1.+cos(TAU*(u-.09))
	var run = 1.65+2.9*cos(TAU*(u-.195))
	var compression = lerpf(walk,run,run_mix)*smoothstep(8.,65.,speed)+flex
	for i in 2:
		var span = ((sole[i]-point)/FLOOR-shift)/stature-hip_offset(i)
		var vertical = sqrt(maxf(0.,4.*BONE*BONE-span.length_squared()))
		compression = maxf(compression,HIP_HEIGHT-ANKLE_HEIGHT-lift[i]-vertical+.55)
	dip = lerpf(dip,minf(compression,4.2+flex*.7),1.-exp(-dt*24.) if dt else 1.)
	weight = shift*FLOOR+Vector2.DOWN*dip*stature
	for i in 2:
		var front = Vector2.from_angle(lerp_angle(facing,heading[i],.35))
		var lateral = hip_offset(i)
		front = (front+lateral*.023).normalized()
		var root = Vector3(lateral.x,lateral.y,HIP_HEIGHT-dip)
		var foot = ((sole[i]-point)/FLOOR-shift)/stature
		var end = Vector3(foot.x,foot.y,ANKLE_HEIGHT+lift[i])
		var axis = end-root
		var bend = Vector3(front.x,front.y,0.).slide(axis.normalized()).normalized()
		var height = sqrt(maxf(4.,BONE*BONE-axis.length_squared()*.25))
		var mid = root.lerp(end,.5)+bend*height
		spatial[i] = [root,mid,end]
		hip[i] = point+shift*FLOOR+Vector2(root.x,root.y*FLOOR.y-root.z)*stature
		knee[i] = point+shift*FLOOR+Vector2(mid.x,mid.y*FLOOR.y-mid.z)*stature
		ankle[i] = sole[i]-Vector2(0,ANKLE_HEIGHT+lift[i])*stature
