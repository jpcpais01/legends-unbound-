extends SubViewport
# One transparent orthographic pass, shared by every live figure. Each tile
# has its own depth buffer region, so the 2D world can still interleave trees,
# spells and actors. No readback, orientation lookup or per-frame mesh builds.
const Arms = preload("res://arms.gd")
const Feet = preload("res://footwork.gd")
const TILE = 300
const PIVOT = Vector2(150,198)
const PROJECTION = Basis(Vector3.RIGHT,Vector3(0,-.5,1),Vector3(0,1,.5))
const UP = Vector3.BACK
var models = {}
# Only the worn cape and crest inherit the player's impulses. The
# equipment portrait, icons and pickups share the quiet display material.
var display_paint = ShaderMaterial.new()
var display_piece = false
var display_slots = {}
var pool: Array[RID] = []
var bases: Array[RID] = []
var showing := 0
var building := false
var slot = 0
var used = 0
var frame = -1
var lens = Camera3D.new()
var paint = ShaderMaterial.new()
var preview_feet = Feet.new(1.)

static func read_models():
	var f = FileAccess.open("res://art/cast.meshbin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="CAS2": return {}
	var library = {}
	for i in f.get_32():
		var key = f.get_buffer(f.get_32()).get_string_from_ascii()
		var count = f.get_32()
		var indices = f.get_32()
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(count*8).to_vector2_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(count*12).to_vector3_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(indices*4).to_int32_array()
		library[key] = arrays
	return library

func upload(key,arrays):
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,paint)
	models[key] = mesh

func _ready():
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = UPDATE_DISABLED
	msaa_3d = MSAA_DISABLED
	paint.shader = preload("res://art/cast.gdshader")
	display_paint.shader = paint.shader
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect = Camera3D.KEEP_WIDTH
	lens.size = 4*TILE
	lens.near = 1.
	lens.far = 800.
	add_child(lens)
	resize(3)

func resize(rows):
	size = Vector2i(4*TILE,rows*TILE)
	lens.position = Vector3(size.x*.5,-size.y*.5,400.)
	lens.force_update_transform()

func _exit_tree():
	for rid in pool: RenderingServer.free_rid(rid)
	pool.clear()
	bases.clear()
	showing = 0

# Gameplay fills the same atlas in order each frame. Keep the occupied
# prefix visible and retire only the tail when the last actor leaves.
func begin_list():
	building = true

func finish_list():
	for i in range(used,showing):
		RenderingServer.instance_set_visible(pool[i],false)
	showing = used
	building = false

func tile(a):
	if frame!=Engine.get_frames_drawn():
		frame = Engine.get_frames_drawn()
		# Standalone previews can issue tiles without a gameplay list.
		if not building:
			for i in showing: RenderingServer.instance_set_visible(pool[i],false)
			showing = 0
		used = 0
		slot = 0
		paint.set_shader_parameter("wind",a.clock)
		display_paint.set_shader_parameter("wind",a.clock)
		paint.set_shader_parameter("drape",a.feet.drape)
		paint.set_shader_parameter("footbeat",a.feet.phase*2.*TAU)
		paint.set_shader_parameter("sweep",sin(a.progress()*TAU) if a.swing>0 else 0.)
		render_target_update_mode = UPDATE_ONCE
	var corner = Vector2(slot%4,int(slot/4))*TILE
	if corner.y>=size.y: resize(int(slot/4)+1)
	slot += 1
	return Rect2(corner,Vector2.ONE*TILE)

func put(name,pose):
	var mesh: ArrayMesh = models[name]
	if used==pool.size():
		var obj = RenderingServer.instance_create()
		RenderingServer.instance_set_scenario(obj,find_world_3d().scenario)
		RenderingServer.instance_geometry_set_cast_shadows_setting(obj,RenderingServer.SHADOW_CASTING_SETTING_OFF)
		pool.append(obj)
		bases.append(RID())
	var id = pool[used]
	if display_slots.has(used)!=display_piece:
		RenderingServer.instance_geometry_set_material_override(id,display_paint.get_rid() if display_piece else RID())
		if display_piece: display_slots[used] = true
		else: display_slots.erase(used)
	var base_id := mesh.get_rid()
	if bases[used]!=base_id:
		bases[used] = base_id
		RenderingServer.instance_set_base(id,base_id)
	RenderingServer.instance_set_transform(id,pose)
	if used>=showing:
		RenderingServer.instance_set_visible(id,true)
		showing = used+1
	used += 1

static func spin(a):
	return Basis(UP,a)

static func at(p,b=Basis.IDENTITY):
	return Transform3D(b,p)

static func heading(face):
	return Basis(Vector3(sin(face),-cos(face),0.),Vector3(cos(face),sin(face),0.),UP)

static func unproject(p):
	return Vector3(p.x,p.z,.5*p.z-p.y)

static func base(rect):
	var pos = rect.position+PIVOT
	return Vector3(pos.x,-pos.y,0.)

static func aim(p,q,length,side=Vector3.RIGHT):
	var line = q-p
	var axis = line.normalized()
	var x = side.slide(axis)
	if x.length_squared()<.0001: x = Vector3.UP.slide(axis)
	x = x.normalized()
	return at(p,Basis(x,axis.cross(x),line/length))

func skeleton(root,feet,boots,leather):
	for i in 2:
		var joints = feet.spatial[i]
		var leg = heading(feet.heading[i])
		put("trousers" if leather else "thigh",root*aim(joints[0],joints[1],20.25,leg.x))
		put("leather" if leather else "shin%d"%boots,root*aim(joints[1],joints[2],20.25,leg.x))
		put("breeches" if leather else "knee%d"%boots,root*at(joints[1],leg))
		put("shoe" if leather else "boot%d"%boots,root*at(joints[2],leg*Basis(Vector3.RIGHT,-feet.boot_pitch(i))))

func knight(a,held,body,face,preview=false):
	var rect = tile(a)
	var e = a.gear.equipped
	# Each starting piece has its own replacement. Changing boots leaves
	# the linen sleeves in place, and the band can be worn with plate.
	var traveler = a.gear.traveler
	var linen = traveler and e[1]==0
	var feet = a.feet
	if preview:
		preview_feet.reset(Vector2.ZERO,face)
		feet = preview_feet
	var turn = heading(face)
	var tilt = Basis(UP,-body.get_rotation())
	var offset = body.origin-a.hero if not preview else Vector2.ZERO
	var root = at(base(rect)+Vector3(offset.x,-offset.y,0.),tilt*PROJECTION*feet.stature)
	var chest = root*at(Vector3.ZERO,turn)
	var twist = held.twist
	var lean = held.lean
	var rig = held.skeleton
	var plate = rig.torso.basis if rig else spin(twist)
	var floor_basis = Basis(Vector3.RIGHT,Vector3(0,-.75,1.),Vector3(0,1,.5))
	var belt = at(base(rect)+Vector3(feet.shift.x,-feet.shift.y*.75,feet.shift.y),floor_basis*feet.stature)
	skeleton(belt,feet,e[3],traveler and e[3]==0)
	display_piece = preview
	put("hem" if linen else "skirt%d"%e[1],belt*at(Vector3(0,0,45.-feet.dip),heading(feet.hip_angle())))
	display_piece = false
	var armor = rig.torso if rig else at(Vector3(0,lean*1.03,70),plate*Basis(Vector3.RIGHT,-lean/28.))*at(Vector3(0,0,-70))
	put("tunic" if linen else "chest%d"%e[1],chest*armor)
	# Keep the clasp with the armor. Stabilize the head over the neck
	# while the shoulders roll, with a slight gaze into a change of heading.
	var look = 0. if preview else .006*feet.turn_lag
	# Cushion the skull through mid-stance, then let it catch up as
	# the foot leaves the ground. Keep gaze level across shoulder roll.
	var run = 0. if preview else feet.run_mix
	var spring = run*(feet.dip-1.35)
	var nod = held.nod if preview else .018*sin(a.clock*2.7-.64)+.009*feet.dip
	var neck = spin(twist*lerpf(.16,.085,run)+look)*Basis(Vector3.RIGHT,lean*.011-nod)
	neck *= Basis(Vector3.UP,-body.get_rotation()*sin(face)*.54*run)
	display_piece = preview
	put("wool" if traveler and e[2]==0 else "cape%d"%e[2],chest*(rig.clasp if rig else at(Vector3(0,lean,73),spin(twist*.63))))
	put("traveler" if traveler and e[4]==0 else "helm%d"%e[4],chest*(rig.neck if rig else at(Vector3(0,lean*1.24,84.+.29*spring),neck)))
	display_piece = false
	var weapon = root*at(unproject(held.grip),turn*held.model)
	if not held.visiting: put("worn" if traveler and e[0]==0 else "weapon%d"%e[0],weapon)
	for i in 2:
		var arm = held.rig[i]
		var s = 1.-2.*i
		var p = unproject(arm[0])
		var q = unproject(arm[1])
		var hand = unproject(arm[2])
		var frame_arm = turn*plate*Basis.from_scale(Vector3(s,1,1))
		# Follow the humerus a little. A cloth sleeve flexes farther
		# than the rim of a metal pauldron. Keep the glove frame rigid.
		var reach = clampf((q-p).dot(frame_arm.y)/15.6,-1.,1.)
		var cap = frame_arm*Basis(Vector3.RIGHT,reach*(.54 if linen else .26))
		put("sleeve" if linen else "shoulder%d"%e[1],root*at(p,cap))
		put("rolled" if linen else "arm",root*aim(p,q,15.6,turn.x))
		put("forearm" if linen else "bracer",root*aim(q,hand,15.6,turn.x))
		var fist = at(hand,frame_arm)
		if not held.visiting and (i==0 or held.rig[2]):
			fist = aim(hand,hand+turn*held.model.y.normalized(),1.,turn*held.model.x)
		put("hand" if linen else "fist",root*fist)
	if not held.visiting and e[0]%6==5:
		var mid = weapon*Vector3(-18,0,0)
		var pull = root*unproject(held.rig[1][2])
		var shooting = not preview and a.swing>0 and a.clip=="draw"
		var draw = shooting and a.pending
		if draw:
			mid = mid.lerp(pull,smoothstep(0.,.26,a.progress()))
		elif shooting:
			# Vibrate only the free center after release. Both limb tips
			# and the projectile socket stay attached to the same solid.
			var age = maxf(0.,a.progress()-a.CONTACT)
			mid += weapon.basis.x*(6.*sin(55.*age)*exp(-14.*age))
		for s in [-1,1]: put("string",aim(mid,weapon*Vector3(-18,45*s,0),1.))
		if draw: put("arrow",aim(mid,weapon*Vector3(12,0,0),1.))
	return rect

static func oracle(u):
	var thrust = smoothstep(.29,.625,u)*(1.-smoothstep(.625,1.,u))
	var wind = sin(clampf(u/.625,0.,1.)*PI)
	return at(Vector3(21.-10.*thrust,11.+19.*thrust-4.*wind,51.+17.*wind+7.*thrust),
		Basis(Vector3.RIGHT,-.12-.69*thrust+.34*wind))

static func oracle_gem(face):
	var p = PROJECTION*heading(face)*(oracle(.625)*Vector3(0,0,36))
	return Vector2(p.x,-p.y)*.94

func creature(a,k,face,t,state,u,scale_factor,patrol=null,species=-1):
	var rect = tile(a)
	var phase = TAU*u
	# Keep the last contact phase on the way into rest. Each part settles
	# at a different tempo, with eyes leading shoulders around a turn.
	var calm = patrol.attention if patrol and state in ["idle","run"] else 0.
	var move = lerpf(float(state=="run"),patrol.walk,calm) if patrol else float(state=="run")
	var stride = -cos(phase)*move
	var breath = sin(t*[2.42,2.1,1.87,1.61][k]+.24*sin(t*.87))
	var shift = (sin(t*1.54)+.4*sin(t*2.3))*(1.-move)
	var gaze = (patrol.look+.11*sin(t*2.1)) * calm if patrol else 0.
	var bank = patrol.bank*calm if patrol else 0.
	var wind = sin(minf(u/.625,1.)*PI) if state=="strike" else 0.
	var reach = smoothstep(.31,.625,u)*(1.-smoothstep(.625,1.,u)) if state=="strike" else 0.
	var finish = sin(maxf(0.,u-.625)*PI/.375) if state=="strike" else 0.
	var flinch = sin(u*PI) if state=="recoil" else 0.
	# A heavier stance gives the King a slower load before the blow.
	# During pursuit the hips still move over the supporting boot.
	var king = k==3
	var support = sin(phase)*move
	var load = wind*(1.45 if king else 1.)
	var impact = reach*(1.3 if king else 1.)
	var sway = lerpf(1.7*breath,breath*(1.15-.72*move),calm)
	sway -= move*1.9*cos(phase*2.-.42)+load*4.+impact*2.4
	var balance = shift*2.2*calm+support*(2.1 if king else 1.65)
	balance += 2.6*load-3.1*impact+1.6*finish
	var root = at(base(rect),PROJECTION*heading(face)*scale_factor)
	var twist = -.22*stride+.32*gaze-.63*wind+.45*reach+.61*finish
	var lean = .035*breath-.085*move-.06*float(k==0)+.16*load-.25*impact+.22*flinch
	var torso = root*at(Vector3(balance,0,42+sway),spin(twist)*Basis(Vector3.RIGHT,lean)*Basis(Vector3.UP,.022*shift*calm))*at(Vector3(0,0,-42))
	if k==1:
		# Compress the upstroke and sweep the wrist back during recovery.
		# Aim follows the target while the wings fold for the dive.
		var flap = t*TAU*2.35
		var glide = smoothstep(.44,1.,sin(t*1.92))*.35*calm
		var pitch = -.18-.43*reach+.25*wind+calm*(.08*breath-.16*move)
		pitch += .085*cos(flap-.35)*(1.-reach)+.33*flinch
		var body = root*at(Vector3(0,7.*reach,34.-reach*6.),spin(.36*gaze)*Basis(Vector3.UP,bank*.73)*Basis(Vector3.RIGHT,pitch))
		put("moth" if species==1 else "bat",body)
		for s in [-1,1]:
			var beat = sin(flap+.21*cos(flap))*(.73+.11*breath*calm-glide)
			beat = beat*(1.-.81*reach)-.88*reach+.58*wind-.14*s*bank
			var fold = .21+.17*cos(flap)+.88*reach+.12*finish
			var wing = spin(-s*fold)*Basis(Vector3.UP,-s*beat)*Basis.from_scale(Vector3(s,1,1))
			put("pane" if species==1 else "wing",body*at(Vector3(s*5,0,3),wing))
		return rect
	var mage = k==2
	var roots = species==0 or species==3
	var abbess = species==4
	var power = 1.53 if king else 1.
	var sovereign = 0
	if king and species<0 and a:
		sovereign = 2 if a.area==a.world.CITY else int(a.area==1)
	var chest = ["king","hollow","regent"][sovereign] if king else ("robe" if mage else "ribs")
	if species>=0: chest = ["sapling","","cantor","graft","tides"][species]
	put(chest,torso)
	var nod = .07*sin(1.9*t)*calm-.09*absf(gaze)+.18*flinch-.53*lean
	var gaze_pose = spin(-twist*.72+.76*gaze)*Basis(Vector3.RIGHT,nod)
	var head = torso*at(Vector3(0,4 if not mage else 0,81 if king else 74),gaze_pose*(1.27 if king else 1.))
	if species>=0:
		put(["bud","","blossom","heartwood","mitre"][species],head)
	else:
		put("hood" if mage else "skull",head)
		if king: put(["crown","ossuary","sunmask"][sovereign],head)
	var staff = Transform3D.IDENTITY
	if mage:
		staff = oracle(u if state=="strike" else 0.)
		staff.origin += Vector3(balance,3.*sin(t*1.77),sway+1.6*breath)*calm
		staff.basis = spin(-.23*gaze)*Basis(Vector3.RIGHT,.095*sin(t*1.8)*calm)*staff.basis
		put("chime" if species==2 else "staff",root*staff)
	for s in [-1,1]:
		var shoulder = Vector3(s*(21 if king else 11),1,65)
		# The leading arm travels across the body and the other arm
		# counterbalances. Both hands drive a two-bone elbow solve.
		var lead = 1. if s>0 else .44
		var claw = Vector3(s*17*power-lead*(15.*reach+21.*finish),
			13.+s*14.*stride+lead*28.*reach-s*8.*wind,
			34.+lead*(30.*wind+14.*reach)+absf(stride)*5.)
		if mage:
			claw = (torso.affine_inverse()*root*staff).origin if s==1 else Vector3(-21,17.+19.*reach,50.+16.*wind)
		if abbess:
			claw = Vector3(s*(42.-25.*reach),23.+reach*25.,51.+wind*31.+4.*sin(3.*t+s))
		var drift = sin(1.85*t+s*.72)*calm
		var length = 18.*power
		if not mage or s<0:
			claw += Vector3(drift*1.8,drift*2.9,calm*(2.*breath+absf(gaze)*4.))
			claw = shoulder+(claw-shoulder).limit_length(2.*length-.2)
		var axis = claw-shoulder
		var pole = Vector3(s*(1.14+.54*load),-.97,-1.)
		var elbow = (shoulder+claw)*.5+pole.slide(axis.normalized()).normalized()*sqrt(maxf(0.,length*length-.25*axis.length_squared()))
		if species<0 or abbess:
			var guard = "shoulder1" if abbess else "shoulder0"
			if king and not abbess: guard = ["briar_guard","hollow_guard","solar_guard"][sovereign]
			put(guard,torso*at(shoulder,Basis.from_scale(Vector3(s,1,1))*power))
		put("bough" if roots else "arm",torso*aim(shoulder,elbow,15.6)*at(Vector3.ZERO,Basis.from_scale(Vector3(power,power,1))))
		put("bough" if roots else ("bracer" if king else "bone"),torso*aim(elbow,claw,15.6)*at(Vector3.ZERO,Basis.from_scale(Vector3(power,power,1))))
		put("root" if roots else ("fist" if mage or abbess else "claw"),torso*at(claw,Basis(Vector3.RIGHT,reach)*power))
		if abbess:
			var orb = claw+Vector3(0,6,16.+sin(t*3.+s)*3.+wind*7.)
			put("pearl",torso*at(orb,spin(t*s)*(1.+wind*.5)))
		if mage or abbess: continue
		var p = Vector3(s*6+balance,0,41+sway)
		# A planted foot travels back at the same rate as the ground.
		# Fold the knee on the swing half and keep both long bones connected.
		var step = fposmod(u+(.5 if s<0 else 0.),1.)
		var swing = clampf((step-.5)*2.,0.,1.)
		var cycle = lerpf(56.,preload("res://patrol.gd").CYCLE,calm)
		var travel = cycle*(.25-step if step<.5 else .5*smoothstep(0.,1.,swing)-.25)
		var lift_arc = sin(PI*swing)*move
		var h = Vector3(s*9,lerpf(s*5.,travel,move),
			6.*power+lift_arc*(10.-4.*calm)*(1.+.24*sin(TAU*swing)))
		if patrol and calm>0.:
			# Unweight alternate boots through a pivot before striding out.
			var lift = maxf(0.,s*sin(patrol.pivot_phase))*patrol.pivot*calm
			h.z += lift*4.
			h.y += lift*s*bank*6.
		var bend = Vector3(.21*s,1,0).slide(p.direction_to(h)).normalized()
		var q = (p+h)*.5+bend*sqrt(maxf(2.,19.5*19.5-.25*p.distance_squared_to(h)))
		var width = at(Vector3.ZERO,Basis.from_scale(Vector3(power,power,1)))
		if roots:
			put("bough",root*aim(p,q,16.)*width)
			put("bough",root*aim(q,h,16.)*width)
		else:
			put("thigh",root*aim(p,q,20.25)*width)
			put("shin2" if king else "bone",root*aim(q,h,20.25 if king else 16.)*width)
		var roll = lift_arc*(.46-.65*smoothstep(.22,.74,swing))
		put("root" if roots else ("boot2" if king else "boot0"),root*at(h,spin(-s*.19)*Basis(Vector3.RIGHT,-roll)*power))
	return rect

# The vault and loot use the same solids and material ramps as the rig.
# Spin around the model, then tilt the whole pose toward the viewer.
func exhibit(a,kind,index,roll=0.,pitch=0.):
	var rect = tile(a)
	var pivot = base(rect)
	var plain = a.gear.traveler and index==0
	if kind==0:
		var mid = [29,30,24,17,20,0][index%6]
		var axis = Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,roll)
		var pose = at(pivot,axis)*at(Vector3(0,-mid,0))
		put("worn" if plain else "weapon%d"%index,pose)
		if index%6==5:
			put("string",aim(pose*Vector3(-18,45,0),pose*Vector3(-18,-45,0),1.))
	else:
		# Present the embroidered outer face of each cloak.
		var yaw = (-PI*.5 if kind==2 else PI*.5)+roll
		var root = at(pivot,PROJECTION*heading(yaw)*Basis(Vector3.RIGHT,pitch))
		display_piece = kind in [1,2,4]
		match kind:
			1:
				root *= at(Vector3(0,0,-53))
				put("tunic" if plain else "chest%d"%index,root)
				put("hem" if plain else "skirt%d"%index,root*at(Vector3(0,0,45)))
				for s in [-1,1]:
					put("sleeve" if plain else "shoulder%d"%index,root*at(Vector3(s*13,0,70),Basis.from_scale(Vector3(s,1,1))))
			2: put("wool" if plain else "cape%d"%index,root*at(Vector3(0,13,31)))
			3:
				for s in [-1,1]:
					var leg = root*at(Vector3(s*7,0,9),spin(-s*.22))
					put("breeches" if plain else "knee%d"%index,leg)
					put("leather" if plain else "shin%d"%index,leg*at(Vector3.ZERO,Basis(Vector3.RIGHT,PI)))
					put("shoe" if plain else "boot%d"%index,leg*at(Vector3(0,0,-20)))
			4:
				if plain: put("band",root*at(Vector3.ZERO,Basis.IDENTITY*1.6))
				else: put("helm%d"%index,root*at(Vector3(0,0,-4)))
		display_piece = false
	return rect
