extends RefCounted

# A planted foot stores its world position. Only the swinging foot is
# allowed to chase a new landing point, including while turning in place.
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
var running = false
var first_step = true
var brace = 0.

func stance(i):
	var front = Vector2.from_angle(facing)
	var side = 1. if i==0 else -1.
	var spread = smoothstep(12.,130.,speed)
	return (front.orthogonal()*(8.5-2.6*spread)+front*(5.5+brace*4.)*(1.-smoothstep(5.,65.,speed)))*FLOOR*side

func reset(point,angle):
	active = -1
	landed = -1
	next = 0
	speed = 0.
	phase = 0.
	facing = angle
	weight = Vector2.ZERO
	shift = Vector2.ZERO
	dip = 0.
	running = false
	first_step = true
	brace = 0.
	u = 0.
	for i in 2:
		sole[i] = point+stance(i)
		lift[i] = 0.
		heading[i] = facing
		pitch[i] = 0.
	solve(point)

func advance(point,delta,angle,dt,dashing,attack=Vector2.ZERO,closing=false):
	landed = -1
	var velocity = delta/dt
	var rate = velocity.length()
	# Short teleports in scripted scenes and airborne rushes move both feet.
	if dashing or minf(sole[0].distance_to(point),sole[1].distance_to(point))>52.:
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
	speed = move_toward(speed,minf(210.,rate),dt*1190.)
	running = speed>(94. if running else 112.)
	var intensity = smoothstep(0.,172.,speed)
	# Keep the distance between contacts consistent in ground space. The
	# vertical component of travel is foreshortened in the camera view.
	var cadence = lerpf(.325,.177,smoothstep(18.,183.,rate))
	var ground_rate = (velocity/FLOOR).length()
	cadence = minf(cadence, 30./maxf(ground_rate,1.))
	cadence = maxf(dt,roundf(cadence/dt)*dt)
	if closing and speed<120.: cadence = .172
	if active<0:
		var offset = point+stance(next)-sole[next]
		var other = point+stance(1-next)-sole[1-next]
		var toe_error = absf(angle_difference(heading[next],facing))
		var other_error = absf(angle_difference(heading[1-next],facing))
		if rate>4. or maxf(offset.length(),other.length())>2. or maxf(toe_error,other_error)>.28:
			if first_step and rate>4.:
				next = 0 if (sole[0]-sole[1]).dot(velocity)<0. else 1
			elif rate<4. and other.length()+other_error*4.>offset.length()+toe_error*4.:
				next = 1-next
			active = next
			origin = sole[active]
			u = 0.
			# Start with a half step from rest.
			pace = cadence*(.5 if first_step else 1.)
			if rate<4.: pace = .135
			stride_height = 2.8+8.5*smoothstep(70.,172.,rate)
		elif speed<1.:
			first_step=true
	if active>=0:
		var i = active
		var fast = rate<8. or (u>0. and velocity.dot(goal-origin)<0.)
		# Finish the swing before the supporting leg runs out of reach.
		var support = (point-sole[1-i])/FLOOR+hip_offset(1-i)
		if not fast and u<.7:
			pace = lerpf(pace,cadence*(.5 if first_step else 1.),1.-exp(-dt*31.))
			stride_height = move_toward(stride_height,2.8+8.5*smoothstep(70.,172.,speed),dt*65.)
		var duration = minf(.126,pace) if fast else pace
		var step = dt/duration
		if support.dot(velocity/FLOOR)>0.:
			var remaining = (19.-support.length())/maxf(1.,ground_rate)
			step = maxf(step,(1.-u)*dt/maxf(dt,remaining+dt))
		var starting = u==0.
		u = minf(1.,u+step)
		if u>.999: u = 1.
		# Predict the landing at half of the *next* step past contact.
		# Include only whole remaining frames and keep the target fixed at
		# constant velocity, including when a short first step leads off.
		var until_contact = roundf((1.-u)*duration/dt)*dt
		var ahead = (velocity/FLOOR*cadence*.5).limit_length(16.)*FLOOR
		var prediction = point+stance(i)+velocity*until_contact+ahead
		if starting:
			goal = prediction
		elif u<.94 or fast:
			goal = goal.lerp(prediction,1.-exp(-dt*38.))
		var root = point+hip_offset(i)*FLOOR
		var reach = 17.+until_contact*ground_rate
		var landing = root+((goal-root)/FLOOR).limit_length(reach)*FLOOR
		# Swing around the support boot on sharp changes of direction.
		var arc = sin(PI*u)
		var swing = origin.lerp(landing,smoothstep(0.,1.,u))
		var gap = (swing-sole[1-i])/FLOOR
		var outside = hip_offset(i).normalized()
		var clearance = maxf(0.,9.-gap.dot(outside))
		swing += outside*minf(8.,clearance)*arc*FLOOR
		# Heel rises first, toe clears the ground, then heel leads into contact.
		var forward = clampf(velocity.dot(Vector2.from_angle(facing))/95.,-1.,1.)
		var roll = arc*(1.-smoothstep(.2,.8,u))-.24*arc*smoothstep(.55,.93,u)
		pitch[i] = forward*roll*lerpf(.43,.92,intensity)
		lift[i] = stride_height*arc*(1.+.24*sin(TAU*u))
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
	var bias = attack
	if active>=0:
		var support = (sole[1-active]-point)/FLOOR
		bias += side*clampf(support.dot(side),-8.,8.)*.22*sin(PI*u)
	shift = shift.lerp(bias,1.-exp(-dt*32.))
	solve(point,dt)

func hip_offset(i):
	return Vector2.from_angle(facing).orthogonal()*(5.5 if i==0 else -5.5)

# Lower the pelvis at long strides, then rise over the supporting boot.
# Solve both legs from that same pelvis before projecting the joints.
func solve(point,dt=0.):
	var compression = 0.
	for i in 2:
		var span = (sole[i]-point)/FLOOR-shift-hip_offset(i)
		var vertical = sqrt(maxf(0.,4.*BONE*BONE-span.length_squared()))
		compression = maxf(compression,HIP_HEIGHT-ANKLE_HEIGHT-lift[i]-vertical+.55)
	dip = lerpf(dip,minf(compression,4.2),1.-exp(-dt*24.) if dt else 1.)
	weight = shift*FLOOR+Vector2.DOWN*dip
	for i in 2:
		var front = Vector2.from_angle(lerp_angle(facing,heading[i],.35))
		var lateral = hip_offset(i)
		front = (front+lateral*.023).normalized()
		var root = Vector3(lateral.x,lateral.y,HIP_HEIGHT-dip)
		var foot = (sole[i]-point)/FLOOR-shift
		var end = Vector3(foot.x,foot.y,ANKLE_HEIGHT+lift[i])
		var axis = end-root
		var bend = Vector3(front.x,front.y,0.).slide(axis.normalized()).normalized()
		var height = sqrt(maxf(4.,BONE*BONE-axis.length_squared()*.25))
		var mid = root.lerp(end,.5)+bend*height
		hip[i] = point+shift*FLOOR+Vector2(root.x,root.y*FLOOR.y-root.z)
		knee[i] = point+shift*FLOOR+Vector2(mid.x,mid.y*FLOOR.y-mid.z)
		ankle[i] = sole[i]-Vector2(0,ANKLE_HEIGHT+lift[i])
