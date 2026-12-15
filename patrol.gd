extends RefCounted

# Local distances are measured on the ground, before the camera halves Y.
const PLANE = Vector2(1.,.5)
const RANGE = [82.,105.,66.,78.]
const SPEED = [31.,52.,23.,32.]
const REST = [2.4,.74,2.95,3.55]
const TURN = [2.6,4.1,2.1,1.65]
const SCALE = [.92,.77,.94,1.27]
const CYCLE = 40.

var rng = RandomNumberGenerator.new()
var goal: Vector2
var flank_point = Vector2.INF
var remaining = 0.
var pace = 0.
var velocity = 0.
var curve = 0.
var look = 0.
var bank = 0.
var pivot = 0.
var pivot_phase = 0.
var walk = 0.
var attention = 1.
var glance = 0.
var gaze_time = 0.

func _init(p,k,offset):
	# Idle choices never advance the loot or encounter random stream.
	rng.seed = int(offset*10000000.)
	goal = p
	rest(p,k)
	remaining = rng.randf_range(.08,REST[k])

func rest(p,k):
	flank_point = Vector2.INF
	goal = p
	velocity = 0.
	remaining = REST[k]*rng.randf_range(.58,1.42)
	glance = rng.randf_range(.38,.93)*(-1 if rng.randi()%2 else 1)
	gaze_time = remaining

func free_route(a,m,end):
	if not a.world.clear_line(m.p,end): return false
	# Allow a stranded patrol to step back out from behind scenery.
	var cover = a.formation.scenery(m.p,m.k)
	if a.formation.scenery(end,m.k)>cover or a.formation.scenery(m.p.lerp(end,.5),m.k)>cover: return false
	# Leave room for adjacent patrols, including their planned destinations.
	for other in a.mobs:
		if other.hp<=0 or is_same(other,m) or m.p.distance_squared_to(other.p)>62500.: continue
		var gap = 45. if m.k==3 or other.k==3 else 32.
		var nearest = Geometry2D.get_closest_point_to_segment(other.p,m.p,end)
		if end.distance_to(other.p)<gap or nearest.distance_to(other.p)<minf(gap,m.p.distance_to(other.p)-.1): return false
		if not other.awake and end.distance_to(other.patrol.goal)<gap: return false
	return true

func choose(a,m):
	var radius = RANGE[m.k]
	for i in 10:
		var dir = Vector2.from_angle(rng.randf_range(-PI,PI))
		var end = m.home+dir*PLANE*radius*rng.randf_range(.38,1.)
		var d = (end-m.p)/PLANE
		if d.length()<radius*.5 or not free_route(a,m,end): continue
		goal = end
		pace = SPEED[m.k]*rng.randf_range(.85,1.14)
		curve = rng.randf_range(-.65,.65) if m.k==1 else 0.
		return
	rest(m.p,m.k)
	remaining = .46

func alert(dt):
	attention = move_toward(attention,0.,dt*5.)
	pivot = move_toward(pivot,0.,dt*6.)
	walk = move_toward(walk,0.,dt*6.)
	look = move_toward(look,0.,dt*4.)
	bank = move_toward(bank,0.,dt*4.)

func tick(a,m,dt):
	var k = m.k
	m.running = false
	attention = move_toward(attention,1.,dt*3.)
	remaining -= dt
	if remaining>0.:
		var progress = 1.-remaining/gaze_time
		var glance_weight = smoothstep(.04,.31,progress)*(1.-smoothstep(.65,.97,progress))
		look = move_toward(look,glance*glance_weight,dt*2.35)
		walk = move_toward(walk,0.,dt*5.)
		pivot = move_toward(pivot,0.,dt*6.)
		bank = move_toward(bank,0.,dt*3.)
		return
	if goal==m.p:
		choose(a,m)
		if remaining>0.: return
	var delta = (goal-m.p)/PLANE
	var distance = delta.length()
	var arc = curve*smoothstep(0.,75.,distance)
	var face = delta.angle()+arc
	var turn = angle_difference(m.dir,face)
	look = move_toward(look,clampf(turn,-.78,.78),dt*4.)
	bank = move_toward(bank,clampf(turn,-.56,.56),dt*3.)
	var rate = TURN[k]
	m.dir = rotate_toward(m.dir,face,dt*rate)
	# Look, pivot, then take weight on the leading foot.
	var aligned = 1.-smoothstep(.15,.83,absf(turn))
	var speed = minf(pace,sqrt(2.*pace*3.*distance))*aligned
	velocity = move_toward(velocity,speed,pace*dt*3.)
	walk = move_toward(walk,velocity/pace,dt*5.)
	pivot = move_toward(pivot,1.-aligned,dt*6.)
	pivot_phase += minf(absf(turn),rate*dt)*3.1
	if velocity<=.01: return
	var step = Vector2.from_angle(face)*minf(distance,velocity*dt)*PLANE
	var to = a.world.move(m.p,step)
	var travel = ((to-m.p)/PLANE).length()
	if travel<step.length()*.45:
		rest(m.p,k)
		return
	m.p = to
	m.running = true
	m.stride += travel/(CYCLE*SCALE[k])
	if distance-travel<.45: rest(m.p,k)

# Oracles drift into a fresh firing lane after recovery. Commit to one
# open side instead of flipping direction as nearby enemies move.
func flank(a,m):
	flank_point = Vector2.INF
	var away = a.hero.direction_to(m.p)
	var retreat = 1.-smoothstep(75.,149.,a.hero.distance_to(m.p))
	var side = 1. if rng.randi()%2 else -1.
	for sign in [side,-side]:
		var move = away.orthogonal()*sign*36.+away*(retreat*23.-6.)
		var point = m.p+move
		if not free_route(a,m,point) or not a.world.clear_line(point,a.hero): continue
		flank_point = point
		break

func sidestep(a,m,dt):
	if flank_point==Vector2.INF: return false
	if m.wait<.18 or m.p.distance_to(flank_point)<2. or not a.world.clear_line(m.p,a.hero):
		flank_point = Vector2.INF
		return false
	var speed = 67.*(.28 if m.slow>0 else 1.)
	var step = (flank_point-m.p).limit_length(speed*dt)
	var next = a.world.move(m.p,step)
	var delta = next-m.p
	if delta.length_squared()<.25*step.length_squared():
		flank_point = Vector2.INF
		return false
	m.p = next
	m.running = true
	m.stride += (delta/PLANE).length()/(56.*SCALE[m.k])
	return true
