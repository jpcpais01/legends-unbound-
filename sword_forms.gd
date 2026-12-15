extends RefCounted

const Weapon = preload("res://gear.gd").Weapon

# Each drawing is in the knight's own 3D frame. Right/forward/up locate
# the gauntlet, then yaw/lift/roll orient the steel, followed by chest
# twist and lean. These are targets for the arm solver, not screen points.
# Gather, acceleration, contact, carry-through, brake, linking guard.
const TIMES = [.15, .252, 1./3., .472, .65, 1.]
# Clip, seconds, time of contact as a fraction of the swing, hip travel,
# weight, then the six drawings. Each trio preserves its family's duration.
const FORMS = {
	# Sunsteel draws a cross and threads the opening with the point.
	Weapon.SUNSTEEL: [
		["cut",.32,.43,1.,1.,[
			[25, 4,75, 1.07,1.14,-.88, -.55,-3],
			[30,22,72, .79,.51,-.72, .05,3],
			[7,38,58, -.05,-.10,-.57, .61,7],
			[-17,26,44, -1.15,-.43,-.44, 1.02,9],
			[-14,14,44, -1.55,-.27,-.23, .79,4],
			[-7,19,49, -.94,-.18,-.56, 0,0]]],
		["return",.29,.40,-1.,.92,[
			[-12,14,43, -1.42,-.33,-.74, .7,-2],
			[-9,31,46, -.93,-.35,-.73, .63,3],
			[6,38,57, -.04,-.10,-.71, .31,7],
			[31,21,76, 1.01,.72,-.83, -.46,5],
			[30,6,79, 1.33,1.02,-.64, -.6,1],
			[21,8,59, .39,.23,-.52, 0,0]]],
		["drive",.35,.46,1.,1.16,[
			[16,-6,57, .18,.26,-.33, -.67,-5],
			[12,14,58, .08,.04,-.88, .04,3],
			[4,46,56, -.03,-.08,-1.12, .7,10],
			[3,48,54, -.08,-.13,-1.31, .87,11],
			[7,27,54, -.19,-.17,-.87, .43,5],
			[20,14,47, .57,.96,-.54, 0,0]]]],
	# Frostbrand falls from a high guard, lifts out low on the left,
	# then carries the shoulders through a broad, level clearing stroke.
	Weapon.FROSTBRAND: [
		["hew",.47,.5,1.,1.22,[
			[10,7,88, .38,1.88,-1.41, -.32,-4],
			[11,22,85, .24,1.13,-1.48, .07,3],
			[4,40,59, 0,-.12,-1.53, .47,8],
			[-4,33,45, -.25,-.54,-1.33, .71,10],
			[-8,25,46, -.56,-.44,-1.09, .6,6],
			[-6,21,51, -.91,-.17,-.95, 0,0]]],
		["return",.4,.425,-1.,1.08,[
			[-12,10,49, -1.37,-.25,-.49, .63,-3],
			[-10,25,55, -1.04,-.24,-.39, .66,3],
			[4,39,58, -.04,-.09,-.34, .18,8],
			[24,24,66, 1.33,.36,-.28, -.66,4],
			[22,6,69, 1.75,.65,-.42, -.85,2],
			[13,14,64, 1.08,.61,-.46, 0,0]]],
		["sweep",.48,.48,1.,1.34,[
			[19,1,63, 1.86,.28,-.16, -.9,-5],
			[22,24,64, 1.09,.16,-.14, -.13,2],
			[5,41,57, -.02,-.09,-.15, .64,8],
			[-19,24,53, -1.41,-.14,-.21, 1.12,9],
			[-16,10,51, -1.92,-.05,-.28, .98,6],
			[7,19,58, .43,1.14,-.85, 0,0]]]],
	# Nightglass opens point-first and folds across the chest before
	# the high reverse cut. Its final arc climbs from below the waist.
	Weapon.NIGHTGLASS: [
		["drive",.275,.39,1.,.93,[
			[23,3,68, .47,.34,-1.01, -.44,-2],
			[17,20,65, .14,.05,-1.21, .03,3],
			[4,43,59, -.04,-.11,-1.38, .56,8],
			[-2,40,58, -.33,-.02,-1.14, .75,8],
			[-8,26,66, -.83,.18,-.91, .8,3],
			[-5,18,70, -.93,.45,-.84, 0,0]]],
		["return",.31,.43,-1.,1.,[
			[-13,14,78, -1.27,.91,-.92, .78,-2],
			[-10,30,73, -.76,.57,-.77, .59,3],
			[6,39,59, -.04,-.09,-.58, .29,7],
			[32,20,46, 1.19,-.42,-.35, -.52,6],
			[31,4,43, 1.63,-.31,-.27, -.69,1],
			[22,5,45, 1.13,-.26,-.43, 0,0]]],
		["cut",.375,.47,1.,1.15,[
			[26,-4,45, 1.55,-.38,.46, -.77,-4],
			[30,22,47, .89,-.43,.57, -.07,2],
			[6,41,56, -.04,-.10,.7, .66,8],
			[-14,30,75, -1.06,.78,.85, .95,6],
			[-9,17,81, -1.31,1.28,1.01, .85,1],
			[20,14,47, .57,.96,-.54, 0,0]]]],
	# Emberfang swings low, then reverses over the opposite shoulder.
	# Let the last blow hang overhead before it drops and rebounds.
	Weapon.EMBERFANG: [
		["sweep",.405,.43,1.,1.11,[
			[17,3,49, 1.63,-.32,.21, -.83,-3],
			[22,20,48, 1.12,-.32,.39, -.13,2],
			[6,40,55, -.04,-.09,.45, .58,7],
			[-15,28,69, -1.16,.52,.67, 1.02,6],
			[-12,14,78, -1.47,.79,.51, .84,1],
			[-6,17,75, -.98,.98,.69, 0,0]]],
		["return",.425,.445,-1.,1.16,[
			[-13,10,81, -1.01,1.33,.96, .77,-5],
			[-8,26,78, -.57,.81,1.05, .72,2],
			[5,40,58, -.02,-.10,.96, .27,7],
			[23,18,45, .88,-.49,.89, -.41,8],
			[24,9,47, 1.23,-.55,.72, -.58,6],
			[14,17,64, .79,.45,-.34, 0,0]]],
		["hew",.52,.535,1.,1.36,[
			[17,1,85, .88,1.57,-1.17, -.63,-5],
			[19,17,88, .71,1.42,-1.36, -.16,1],
			[4,40,58, -.02,-.12,-1.28, .55,8],
			[-8,34,41, -.63,-.57,-1.12, .94,11],
			[-10,24,47, -.96,-.26,-.98, .83,7],
			[7,19,58, .43,1.14,-.85, 0,0]]]],
	# The saber traces a shallow ribbon, a tight rising flick and a
	# high curling finish. A loose wrist lets the point trail the hand.
	Weapon.POMMEL: [
		["sweep",.265,.385,1.,.89,[
			[31,7,57, 1.53,.14,-.19, -.46,-2],
			[29,26,58, 1.04,.04,-.08, .17,3],
			[8,38,57, -.07,-.09,-.1, .52,7],
			[-15,26,55, -1.31,-.16,-.02, .94,7],
			[-9,13,51, -1.64,.08,.23, .74,4],
			[-6,21,52, -1.09,-.05,-.3, 0,0]]],
		["return",.285,.38,-1.,.91,[
			[-9,18,48, -.82,-.67,-1.03, .57,-2],
			[-7,29,46, -.57,-.63,-1.1, .54,3],
			[5,38,57, -.04,-.10,-1., .26,7],
			[22,31,83, .54,1.11,-1.21, -.23,6],
			[24,18,86, .88,1.58,-1.42, -.42,1],
			[21,12,74, .92,1.1,-.94, 0,0]]],
		["cut",.41,.46,1.,1.12,[
			[25,4,83, 1.61,1.28,-1.48, -.76,-4],
			[32,18,78, 1.25,.78,-1.04, -.11,2],
			[6,41,58, -.05,-.10,-.61, .65,8],
			[-17,27,48, -1.3,-.36,-.48, 1.04,9],
			[-9,12,53, -1.62,.29,-.15, .79,5],
			[20,14,47, .57,.96,-.54, 0,0]]]]
}

# Prepack the channels once. Runtime sampling never allocates key arrays.
class Stroke:
	var clip: String
	var seconds: float
	var contact: float
	var side: float
	var crossing: bool
	var spread = 0.
	var facing = 0.
	var weight: float
	var palm = PackedVector3Array()
	var angles = PackedVector3Array()
	var chest = PackedVector3Array()

	func _init(row):
		clip = row[0]
		crossing = clip in ["cut","return","sweep"]
		seconds = row[1]
		contact = row[2]
		side = row[3]
		weight = row[4]
		for key in row[5]:
			palm.append(Vector3(key[0],key[1],key[2]))
			angles.append(Vector3(key[3],key[4],key[5]))
			chest.append(Vector3(key[6],key[7],0.))

	func sample(track: PackedVector3Array,t: float) -> Vector3:
		if t<=TIMES[0]: return track[0]
		if t>=1.: return track[-1]
		var i = 0
		while t>TIMES[i+1]: i += 1
		var span = TIMES[i+1]-TIMES[i]
		var u = (t-TIMES[i])/span
		# Nonuniform cubic Hermite. Brake into the guard and start at
		# rest at maximum load. No pause at the contact drawing.
		var a = track[i]
		var b = track[i+1]
		var m = Vector3.ZERO if i==0 else (b-track[i-1])*(span/(TIMES[i+1]-TIMES[i-1]))
		var n = Vector3.ZERO if i==TIMES.size()-2 else (track[i+2]-a)*(span/(TIMES[i+2]-TIMES[i]))
		var value = a.lerp(b,u*u*(3.-2.*u))+u*(1.-u)*((1.-u)*m-u*n)
		if spread>0. and is_same(track,angles):
			# Carry the edge across a row of shoulders. Correct for the
			# changing depth of the point as it passes either flank,
			# then return to this sword's authored finish and guard.
			var level = smoothstep(.17,.254,t)*(1.-smoothstep(.43,.56,t))
			var pitch = -.10+.45*(sin(facing)-sin(facing-value.x))
			value.y = lerpf(value.y,pitch,spread*level)
		return value

static func build():
	var library = {}
	for item in FORMS:
		library[item] = FORMS[item].map(func(row): return Stroke.new(row))
	return library
