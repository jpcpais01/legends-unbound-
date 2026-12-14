extends RefCounted

# A planted foot stores its world position. Only the swinging foot is
# allowed to chase a new landing point, including while turning in place.
const FLOOR = Vector2(1.,.68)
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
	return (front.orthogonal()*(9.-3.*spread)+front*(4.+brace*5.)*(1.-spread))*FLOOR*side

func reset(point,angle):
	active = -1
	landed = -1
	next = 0
	speed = 0.
	phase = 0.
	facing = angle
	weight = Vector2.ZERO
	running = false
	first_step = true
	brace = 0.
	u = 0.
	for i in 2:
		sole[i] = point+stance(i)
		lift[i] = 0.
		heading[i] = facing
	solve(point)

func advance(point,delta,angle,dt,dashing,attack=Vector2.ZERO,closing=false):
	landed = -1
	var velocity = delta/dt
	var rate = velocity.length()
	# Short teleports in scripted scenes and airborne rushes move both feet.
	if dashing or minf(sole[0].distance_to(point),sole[1].distance_to(point))>52.:
		reset(point,angle)
		return
	facing = rotate_toward(facing,angle,dt*15.)
	brace = move_toward(brace,1. if closing else 0.,dt*9.)
	speed = move_toward(speed,minf(210.,rate),dt*1190.)
	running = speed>(94. if running else 112.)
	var intensity = smoothstep(0.,172.,speed)
	var cadence = lerpf(.327,.184,smoothstep(18.,183.,rate))
	cadence /= 1.+.23*absf(velocity.normalized().y)
	if closing and speed<120.: cadence = .172
	if active<0:
		var offset = point+stance(next)-sole[next]
		var other = point+stance(1-next)-sole[1-next]
		if rate>4. or maxf(offset.length(),other.length())>4.:
			if first_step and rate>4.:
				next = 0 if (sole[0]-sole[1]).dot(velocity)<0. else 1
			elif other.length()>offset.length()+4.:
				next = 1-next
			active = next
			origin = sole[active]
			u = 0.
			# Shorten steps toward the back of the scene to account for projection.
			pace = cadence*(.55 if first_step else 1.)
			if rate<4.: pace = .135
			goal = point+stance(active)+velocity.limit_length(193.)*pace*1.27
			stride_height = 3.5+8.*smoothstep(42.,172.,rate)
		elif speed<1.:
			first_step=true
	if active>=0:
		var i = active
		var fast = rate<8. or velocity.dot(goal-origin)<0.
		if not fast and u<.7:
			pace = lerpf(pace,cadence*(.55 if first_step else 1.),1.-exp(-dt*31.))
			stride_height = move_toward(stride_height,3.5+8.*intensity,dt*65.)
		u = minf(1.,u+dt/(minf(.126,pace) if fast else pace))
		if u<.94:
			var ahead = velocity.limit_length(193.)*pace*((1.85 if first_step else 1.54)-u)
			var prediction = point+stance(i)+ahead
			goal = goal.lerp(prediction,1.-exp(-dt*(30. if fast else 19.)))
		var landing = goal
		var arc = sin(PI*u)
		lift[i] = stride_height*arc*(1.+.15*sin(TAU*u))
		sole[i] = origin.lerp(landing,smoothstep(0.,1.,u))
		heading[i] = rotate_toward(heading[i],facing,dt*23.)
		phase = fposmod((u+i)*.5-.25,1.)
		if u>=1.:
			lift[i]=0.
			first_step=false
			landed=i
			next=1-i
			active=-1
	var bias = Vector2.ZERO
	if active>=0:
		var support = sole[1-active]-point
		var crest = sin(PI*u)
		bias = support.limit_length(10.)*.21*crest
		bias.y += lerpf(1.35,3.8,intensity)*(.52-crest)
	# Compress the stance at full extension. Move the belt, chest and
	# head together when transferring force into the leading leg.
	var reach = maxf(((sole[0]-point)/FLOOR).length(),((sole[1]-point)/FLOOR).length())
	bias.y += smoothstep(16.,32.,reach)*4.
	bias += attack*FLOOR
	weight = weight.lerp(bias,1.-exp(-dt*36.))
	solve(point)

# Solve the triangle in floor space before projecting the knee back into
# the sprite. Its bend follows the toe even when backing away from a target.
func solve(point):
	for i in 2:
		var front = Vector2.from_angle(heading[i])
		var lateral = Vector2.from_angle(facing).orthogonal()*(5. if i==0 else -5.)
		var root = Vector3(lateral.x,lateral.y,44.)
		var foot = (sole[i]-point-weight)/FLOOR
		var end = Vector3(foot.x,foot.y,6.+lift[i])
		var axis = end-root
		var bend = Vector3(front.x,front.y,0.).slide(axis.normalized()).normalized()
		var height = sqrt(maxf(6.,21.*21.-axis.length_squared()*.25))
		var mid = root.lerp(end,.5)+bend*height
		hip[i] = point+weight+Vector2(root.x,root.y*FLOOR.y-root.z)
		knee[i] = point+weight+Vector2(mid.x,mid.y*FLOOR.y-mid.z)
		ankle[i] = sole[i]-Vector2(0,6.+lift[i])
