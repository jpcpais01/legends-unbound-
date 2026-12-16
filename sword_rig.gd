extends RefCounted

# Character coordinates: local right, forward, up. The leg solver owns the
# pelvis translation. Build the spine from that joint, then place clavicles,
# head and cloth sockets on the rib cage. No camera-space attack rotations.
const UP = Vector3.BACK
const WAIST = Vector3(0,0,45)
const SHOULDER = Vector3(0,0,70)
const ARM = 15.6

var torso: Transform3D
var neck: Transform3D
var clasp: Transform3D
var right: Vector3
var left: Vector3
var elbow_turn: float
var influence: float

# Separate channels lead and settle in sequence. These are functions of
# the clip clock, so a replay and the subframe contact solver agree.
static func pulse(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))

static func transfer(form,t: float) -> Vector4:
	var push = pulse(t,.084,.307,.83)
	var load = pulse(t,0.,.111,.264)
	var brake = pulse(t,.292,.46,.85)
	var check = pulse(t,.505,.72,.968)
	var low = form.low
	var hew = form.clip=="hew"
	var reach = 9. if form.clip=="drive" else 6.4
	# Weight crosses the support polygon before the hands pass center.
	var side = form.side*(3.25*load-3.1*brake+1.05*check)
	var forward = reach*push+2.25*brake-4.2*load-1.6*check
	var dip = (4.6 if low else (1.25 if hew else 3.1))*load
	dip += (5.65 if hew else (1.75 if low else 3.65))*brake+1.3*push+.8*check
	var turn = .54*form.chest[0].x*load+.58*form.chest[3].x*push
	turn += .19*form.chest[4].x*brake-.095*form.side*check
	return Vector4(side*form.weight,forward*form.weight,dip*form.weight,turn)

func solve(form,t: float,twist: float,lean: float,run: float,turn_lag: float,clock: float,dip: float):
	influence = smoothstep(0.,.142,t)*(1.-smoothstep(.72,1.,t))
	var load = pulse(t,0.,.146,.274)
	var extend = pulse(t,.163,.327,.61)
	var arc = pulse(t,.26,.471,.784)
	var brake = pulse(t,.48,.665,.966)
	var high = form.clip=="hew"
	var s = form.side
	var weight = form.weight
	var bank = s*(.102*load-.166*arc+.052*brake)*weight
	if high: bank *= .5
	if form.low: bank *= 1.18
	var roll = Basis(Vector3.UP,bank)
	var turn = Basis(UP,twist)
	var pitch = -asin(clampf(lean/25.,-.69,.69))
	var basis = roll*Basis(Vector3.RIGHT,pitch)*turn
	# Blend into the existing walking pose at the two clip boundaries.
	var neutral = turn*Basis(Vector3.RIGHT,-lean/28.)
	basis = neutral.slerp(basis,influence)
	var origin = Vector3(0,lean*1.03,70)-neutral*SHOULDER
	torso = Transform3D(basis,origin.lerp(WAIST-basis*WAIST,influence))
	var line = Vector3(0,lean,70).lerp(torso*SHOULDER,influence)
	var lift = (4.2 if high else 1.8)*load+(2. if form.low else -1.)*arc
	# Shoulder blade slides around the ribs under extension. Move the
	# socket and sleeve together, including the off-side return.
	right = line+basis.x*13.+Vector3(0,2.7*extend,lift)
	left = line-basis.x*13.+Vector3(0,-1.7*extend,-lift*.46)
	elbow_turn = (.36*load+.22*extend-.25*arc)*weight
	var follow = lerpf(.16,.085,run)*twist+.085*s*(load-arc)+turn_lag*.006
	var nod = .018*sin(clock*2.7-.64)+.009*dip
	var head = line+Vector3(bank*4.,lean*.24,14.+.29*run*(dip-1.35)-1.48*arc)
	neck = Transform3D(Basis(UP,follow)*Basis(Vector3.RIGHT,lean*.011-nod-.043*brake),head)
	var crest = line+Vector3(0,0,3.)
	clasp = Transform3D(Basis(UP,twist*.63-.13*s*(extend-brake))*Basis(Vector3.UP,bank*.72),crest)

# A weapon art can interrupt the last half of a strike. Interpolate
# the whole pose at that boundary, including the two arm pole targets.
func inherit_pose(previous,t: float):
	var mix = 1.-smoothstep(0.,.155,t)
	torso = torso.interpolate_with(previous.torso,mix)
	neck = neck.interpolate_with(previous.neck,mix)
	clasp = clasp.interpolate_with(previous.clasp,mix)
	right = right.lerp(previous.right,mix)
	left = left.lerp(previous.left,mix)
	elbow_turn = lerpf(elbow_turn,previous.elbow_turn,mix)
	influence = lerpf(influence,previous.influence,mix)

# Two links of fixed length. Construct the pole from the body's axes,
# rotating the outside elbow up during the gather, then letting it drop.
# A cross-body return must never flip to the opposite elbow solution.
func elbow(root: Vector3,hand: Vector3,side: float,pump: float) -> Vector3:
	var axis = root.direction_to(hand)
	var rest = Vector3(side*lerpf(.85,.42,pump),-1.-.24*pump,-.64-clampf(axis.y,0.,1.))
	# Transport a bent elbow from a forward reach to the hand axis.
	# Projecting a fixed down vector alone flips when the arm crosses it.
	var pole = Vector3(side*(1.12+elbow_turn),0.,-1.42+elbow_turn)
	var swing = Quaternion(Vector3.UP,axis)
	var plane = rest.slide(axis).normalized().lerp(swing*pole.normalized(),influence)
	return root.lerp(hand,.5)+plane.normalized()*sqrt(maxf(0.,ARM*ARM-root.distance_squared_to(hand)*.25))
