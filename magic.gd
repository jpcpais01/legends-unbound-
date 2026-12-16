extends RefCounted

# Every sprite is registered at its contact point in world coordinates.
# Ground markings draw first. Raised sprites enter the same depth sort as creatures.
const Bells = preload("res://bells.gd")
const SHEET = preload("res://art/magic.png")
const FIRE = Color("ff6414")
const FROST = Color("40cfff")
const PLASMA = Color("a544ff")
const SURF = Color("1df6bf")
const GALE = Color("38fff3")
const GOLD = Color("ffb22e")
var frames = {}
var strips = {}
var sprite_pool:Array[Dictionary] = []
var sprite_index:int = 0
var sparks: Array[Dictionary] = []
var labels: Array[Dictionary] = []
var secondary: Array[Dictionary] = []
var empty_uv := PackedVector2Array()
var ink_triangle := PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE])
var ink_quad := PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE])
var quad := PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
var strip_pool:Array[Dictionary] = []
var strip_index:int = 0
var lamps = PackedVector4Array()
var hues = PackedVector4Array()
var count = 0
var focus = Vector2.ZERO
var priority = PackedFloat32Array([0.,0.,0.,0.])
var wave = Vector4.ZERO
var wave_color = Vector3.ZERO
var vine_rays := PackedVector2Array()
var solar_rays := PackedVector2Array()

func _init():
	lamps.resize(4)
	hues.resize(4)
	var metadata = JSON.parse_string(FileAccess.get_file_as_string("res://art/magic.json"))
	for key in metadata:
		frames[key] = []
		for b in metadata[key]:
			var size = Vector2(b[2],b[3])
			frames[key].append([Rect2(Vector2(b[0],b[1]),size),Rect2(Vector2(b[4],b[5]),size)])

	# Store the fan geometry once. A cast still grows, tests current
	# terrain and follows the hero at full update frequency.
	for j in 9:
		for i in 14:
			var u := i/13.
			var angle := j*TAU/9.+.31*sin(u*5.)+.047*sin(u*15.+j)
			vine_rays.append(Vector2.from_angle(angle)*FLOOR_SCALE)
	for i in 24: solar_rays.append(Vector2.from_angle(i*2.4))

	# Slice immutable art during setup, outside the first swing or tide.
	for key in ["swell","surf","spin","slash","cleave","rend"]:
		for index in frames[key].size(): slices(key,index)

func light(p: Vector2,c: Color,r: float,height: float,strength: float):
	if strength<.03: return
	# Do not let distant burning grass starve the four lights closest
	# to the camera. Co-located sparks feed one pool and cast one shadow.
	var dist := p.distance_squared_to(focus)
	var merge := minf(32.,r*.31)
	var score = strength*(.6+minf(r,192.)/240.)/(1.+dist/110000.)
	var id = count
	for i in count:
		var old = lamps[i]
		var at = Vector2(old.x,old.y)
		if absf(old.w-height)>36. or at.distance_squared_to(p)>merge*merge: continue
		var share = strength/(hues[i].w+strength)
		var prev = Color(hues[i].x,hues[i].y,hues[i].z)
		p = at.lerp(p,share)
		height = lerpf(old.w,height,share)
		r = maxf(r,1./old.z)
		c = prev.lerp(c,share)
		strength = maxf(hues[i].w,strength)+.12*minf(hues[i].w,strength)
		score = maxf(priority[i],score)
		id = i
		break
	if id==4:
		id = 0
		for i in range(1,4):
			if priority[i]<priority[id]: id=i
		if priority[id]>=score: return
	elif id==count:
		count+=1
	priority[id] = score
	lamps[id]=Vector4(p.x,p.y,1./r,height)
	hues[id]=Vector4(c.r,c.g,c.b,strength)

func stamp(a,key,p: Vector2,index=0,size: Vector2=Vector2.ONE,rotation: float=0.,alpha: float=1.,tint: Color=Color.WHITE):
	if alpha<.01 or absf(size.x*size.y)<.001: return
	var sequence = frames[key]
	var rects = sequence[posmod(int(index),sequence.size())]
	if rotation==0. and size.x>0. and size.y>0.:
		var local: Rect2 = rects[1]
		var dst := Rect2(p.round()+local.position*size,local.size*size)
		a.draw_texture_rect_region(SHEET,dst,rects[0],Color(tint,alpha))
		return
	a.draw_set_transform(p.round(),rotation,size)
	a.draw_texture_rect_region(SHEET,rects[1],rects[0],Color(tint,alpha))
	a.draw_set_transform(Vector2.ZERO)

func queue(actors,key,feet,raise,index,size,rot=0.,alpha=1.):
	if alpha<=.015: return
	var sprite := command(actors,key,feet,raise,alpha)
	sprite.frame = index
	sprite.size = size
	sprite.rot = rot

func command(actors: Array,key: String,feet: Vector2,raise: float,alpha: float) -> Dictionary:
	# These commands live only until the current canvas draw finishes.
	# Reuse their fields, including the two sort keys set by Depth.
	if sprite_index==sprite_pool.size(): sprite_pool.append({"k":-2})
	var sprite:Dictionary = sprite_pool[sprite_index]
	sprite_index+=1
	sprite.p = feet
	sprite.key = key
	sprite.raise = raise
	sprite.opacity = alpha
	actors.append(sprite)
	return sprite

func paint(a,m):
	var pos = m.p-Vector2(0,m.raise)
	match m.key:
		"vespers":
			var pose = Bells.REST if a.gear.reduced_motion else Bells.swing(m.frame)
			a.draw_set_transform(pos,0.,m.size)
			a.draw_texture_rect_region(Bells.SHEET,Rect2(-Bells.OFFSET,Bells.SIZE),
				Bells.cell(pose,false),Color(m.tint,m.opacity))
			a.draw_set_transform(Vector2.ZERO)
		"guard","ward": lancet(a,m,pos)
		"ice":
			# Scatter the blue into the base and keep only the highest
			# facets bright as the ice drains back into the floor.
			stamp(a,"ice",pos,m.frame,m.size,m.rot,m.opacity,Color("abcbe8") if a.area==1 else Color("ebf6fc"))
		"chip": chip(a,m,pos)
		"petal": petal(a,m,pos)
		"petal_edge":
			var p = m.edge
			var edge = Color("ff86ac",.86*m.opacity)
			var base = Color("ac3064",.04*m.opacity)
			a.draw_primitive(p,PackedColorArray([base,base,edge,edge]),empty_uv,null)
			a.draw_line(p[2],p[3],Color("fff0d8",m.opacity),2.)
			a.draw_line(p[0],p[1],Color("ff86ac",m.opacity*.6),1.)
		"lance": lance(a,m,pos)
		"wisp": wisp(a,m,pos)
		"briar": shoot(a,pos,m.frame,m.size.x,m.opacity)
		_: stamp(a,m.key,pos,m.frame,m.size,m.rot,m.opacity)

func affliction(actors,target):
	if target.k<0 or target.slow<=0.: return
	var growth = smoothstep(0.,.31,target.slow)
	if growth<=.02: return
	if target.get("bound",false):
		queue(actors,"briar",target.p+Vector2.DOWN*9.,0.,target.seed,Vector2.ONE*growth,0.,.95*growth)
	else:
		var width = 1.52 if target.k==3 else 1.
		for side in [-1,1]:
			var foot = target.p+Vector2(12.*side,6.)*width
			var size = Vector2(.27,.16+.06*side)*width
			queue(actors,"ice",foot,0.,side+2,size*growth,side*.4,.92*growth)

func ground_pass(a,actors,view: Rect2):
	sparks.clear()
	labels.clear()
	secondary.clear()
	var spark_view := view.grow(112.)
	var label_view := view.grow(260.)
	var body_view := view.grow(340.)
	var ring_count := 0
	sprite_index = 0
	strip_index = 0
	count = 0
	focus = a.hero
	a.grove.chests.illuminate(a,self)
	wave = Vector4.ZERO
	if a.ward_time>0. and a.guard_flash<=0.: ward(a,actors,a.ward_time,2.45,false)
	# Roots and rim ice cling to the slowed creature through knockback.
	# Check only visible actors already in the depth list.
	for index in actors.size():
		affliction(actors,actors[index])
	if a.guard_flash>0.: ward(a,actors,a.guard_flash,.55,true)
	if a.pending and (a.action or a.attack_weapon>=4):
		var power = clampf(a.progress()/a.CONTACT,0.,1.)
		var tint = affinity(a)
		if a.attack_weapon>=4 and a.action!=2:
			var socket = a.weapon_socket()
			light(socket+Vector2.DOWN*54.,tint,109.,54.,.61*power*power)
		else:
			light(a.hero+Vector2.from_angle(a.attack_dir)*26.,tint,109.,54.,.61*power*power)
	for f in a.effects:
		# Sparks and floating numbers are composited after the depth pass.
		match f.kind:
			"ripple":
				if ring_count<a.grove.ripples.size():
					a.grove.ripples[ring_count] = Vector3(f.p.x,f.p.y,f.life-f.t)
					ring_count+=1
				continue
			"spark":
				if spark_view.has_point(f.p): sparks.append(f)
				continue
			"text":
				if label_view.has_point(f.p): labels.append(f)
				continue
			"ashes","rootburst","upwelling":
				if body_view.has_point(f.p): secondary.append(f)
				continue
		var t = 1.-f.t/f.life
		match f.kind:
			"rush","spear": rush(a,actors,f,t)
			"steam":
				for i in 4:
					var p = f.p+Vector2(9.*sin(i*4.+t*5.),-t*(27.+i*7.))
					a.halo(p,Color("d4ecfa"),9.+t*19.,.36*(1.-t))
			"frost","bloom": frost(a,actors,f,t)
			"cyclone": cyclone(a,actors,f,t)
			"solar","tide","storm": ritual(a,actors,f,t)
			"well","fuse","collapse","eruption": field(a,actors,f,t)
			"ward","briar": aura(a,actors,f,t)
			"drain": siphon(a,actors,f,t)
			"arc": chain(a,actors,f,t)
			"petals": blossom(a,actors,f,t)
			"vespers": vespers(a,actors,f,t)
			"solar_spark":
				queue(actors,"flash",f.p,36.,t*6,Vector2.ONE*1.5,0.,1.-t)
				light(f.p,GOLD,95.,36.,1.-t)
			"thunder":
				var intensity = (1.-t)*(.81+.19*cos(t*31.))
				light(f.p,FROST if f.c==a.ICE else PLASMA,128.,48.,intensity)
				if a.world.wet(f.p): splash(a,f.p,t,1.3,true)
				else: stamp(a,"scar",f.p,0,Vector2.ONE,0.,intensity)
				queue(actors,"bolt" if f.c==a.ICE else "thunder",f.p,0.,int(t*9.),Vector2(1.,2.2),0.,intensity)
			"rupture":
				stamp(a,"scorch",f.p,0,Vector2.ONE*(f.extra/58.),0.,1.-t)
				light(f.p,a.RED,f.extra*1.35,12.,1.-t)
			"impact":
				var foot = f.p+Vector2(0,f.extra[2])
				light(foot,f.c,112. if f.extra[1] else 81.,maxf(0.,f.extra[2]),(1.-t)*.61)
				if a.world.wet(foot): splash(a,foot,t,1.,false)
				actors.append({"k":-5,"p":foot+Vector2.DOWN*8.,"effect":f})
			"release":
				var foot = f.p+Vector2.DOWN*f.extra[1]
				light(foot,f.c,88.,f.extra[1],1.-t)
				if a.action==1: fan(actors,a.attack_item,foot,f.extra,t)
				actors.append({"k":-5,"p":foot+Vector2.DOWN*3.,"effect":f})
			"echo","claw":
				var depth = 42. if f.kind=="claw" else -1.
				actors.append({"k":-5,"p":f.p+Vector2(0,depth),"effect":f})
			"slash":
				var side = 1. if f.extra[2]==1 else -1.
				var rot = f.extra[0]+side*(-.44+1.67*(1.-pow(1.-t,3)))
				var scale = f.extra[1]/101.*(.96+t*.22)
				var key = "rend" if f.c==a.RED else ("cleave" if f.c==a.ICE else "slash")
				var height = 51. if f.c==a.RED else 49.
				sweep(actors,key,f.p+Vector2(0,height),height,rot,scale,side,t*6,1.-smoothstep(.46,1.,t))
	a.ground.material.set_shader_parameter(&"print_count",ring_count)
	if ring_count: a.ground.material.set_shader_parameter(&"footprints",a.grove.ripples)
	# Short, tapered strips connect only consecutive samples of this blade.
	for i in range(1,a.cut_path.size()):
		var end = a.cut_path[i]
		if end.start: continue
		var start = a.cut_path[i-1]
		var first = start.strength*clampf(1.-(a.clock-start.t)/a.TRAIL_TIME,0.,1.)
		var last = end.strength*clampf(1.-(a.clock-end.t)/a.TRAIL_TIME,0.,1.)
		if maxf(first,last)>.01:
			actors.append({"k":-7,"p":end.p,"a":start,"b":end,"first":first,"last":last})
	for grass in a.grove.burning:
		var age = a.clock-grass.lit_at
		if age>0. and grass.p.distance_squared_to(a.hero)<520.*520.:
			light(grass.p,FIRE,87.,21.,.54*a.grove.intensity(age))
	for s in a.shots:
		# Preserve light selection even when the entire trail and its
		# projection are outside the frame.
		projectile(a,actors,s,body_view.has_point(s.p))
	for mat in [a.material,a.ground.material]:
		mat.set_shader_parameter("wave",wave)
		mat.set_shader_parameter("wave_color",wave_color)
		mat.set_shader_parameter("lamp_count",count)
		if count:
			mat.set_shader_parameter("lamps",lamps)
			mat.set_shader_parameter("hues",hues)

# A tapered, two-tone strip with one fine cutting edge. Follow the moving
# tip in world space even if the hero strafes or the camera is panning.
func blade_trail(a,m):
	var u = (m.first+m.last)*.5
	var start = m.a.b
	var end = m.b.b
	var color = m.b.c
	if m.b.thrust:
		# A thrust leaves two short lines along the shaft, never a projectile.
		var dir = m.b.a.direction_to(end)
		for side in [-1,1]:
			var n = dir.orthogonal()*side
			var from = start+n*(3.+(1.-u)*5.)
			var to = end+n*(3.+(1.-u)*4.)
			a.draw_line(from,to,Color(color,.7*u*u),1.25,true)
		return
	var left = start.lerp(m.a.a,minf(m.first*1.65,1.))
	var right = end.lerp(m.b.a,minf(m.last*1.65,1.))
	var rim = Color(color,.54*u)
	var core = Color(color,.015*u)
	# Separate triangles stay valid during foreshortening and reversal.
	if absf((right-left).cross(end-left))>.1:
		a.draw_primitive(PackedVector2Array([left,right,end]),PackedColorArray([core,core,rim]),empty_uv,null)
	if absf((end-left).cross(start-left))>.1:
		a.draw_primitive(PackedVector2Array([left,end,start]),PackedColorArray([core,rim,rim]),empty_uv,null)
	a.draw_line(start,end,Color(color,.68*u),2.6,true)
	a.draw_line(start,end,Color("fffbea",.93*u),1.1,true)
	a.draw_line(start.lerp(left,.36),end.lerp(right,.36),Color(color,.56*u*u),1.,true)

const FLOOR_SCALE = Vector2(1.,.57)

# The floor point, height and velocity are separate. A chip can tumble
# above a character while its shadow travels along the paving below.
func debris(a,actors,foot,h,c,scale,angle,alpha):
	if alpha<.04 or scale<.05: return
	var shade = a.shadow_plane(foot)*Vector2.UP*h
	a.draw_line(shade-Vector2.RIGHT*4.*scale,shade+Vector2.RIGHT*4.*scale,Color("100f22",alpha*.57),3.*scale)
	queue(actors,"chip",foot,h,c,Vector2.ONE*scale,angle,alpha)

# These small convex faces already have a winding order. Canvas
# primitives avoid tessellating a general polygon for every fragment.
func face(a,points: PackedVector2Array,color: Color):
	if points.size()==3:
		ink_triangle.fill(color)
		a.draw_primitive(points,ink_triangle,empty_uv,null)
	else:
		ink_quad.fill(color)
		a.draw_primitive(points,ink_quad,empty_uv,null)

func chip(a,m,pos):
	var d = Vector2.from_angle(m.rot)*m.size.x
	var w = d.orthogonal()
	var tip = pos+d*6.
	var base = pos-d*4.
	var edge = pos+w*3.
	var core = pos-w*3.-d
	var c = m.frame
	face(a,PackedVector2Array([base,edge,tip,core]),Color(c.darkened(.68),m.opacity))
	face(a,PackedVector2Array([base,edge,tip]),Color(c,m.opacity))
	a.draw_line(edge,tip,Color(c.lightened(.72),m.opacity),1.2)

# A luminous thread is split in depth wherever its height or bearing
# changes. Its width tapers toward the part left behind by the source.
func thread(actors,p: Vector2,q: Vector2,z: float,h: float,c: Color,width: float,alpha: float,core_width: float=0.,core_alpha: float=0.):
	var core := core_width>=.25 and core_alpha>=.025
	if width<.25 or alpha<.025:
		if not core: return
		c = Color("da75ff")
		width = core_width
		alpha = core_alpha
		core = false
	var line := q-p+Vector2.UP*(h-z)
	if line.length_squared()<.2: return
	var axis := line.normalized()
	var m := command(actors,"wisp",(p+q)*.5,(z+h)*.5,alpha)
	m.dir = line*.5+axis*.6
	m.normal = axis.orthogonal()
	m.frame = c
	m.width = width
	m.core = core_width if core else 0.
	m.core_alpha = core_alpha

func wisp(a,m,pos):
	var d: Vector2 = m.dir
	quad[0] = pos-d
	quad[2] = pos+d
	strand(a,pos,m.normal,m.frame,m.width,m.opacity)
	if m.core>0.: strand(a,pos,m.normal,Color("da75ff"),m.core,m.core_alpha)

func strand(a,pos: Vector2,normal: Vector2,c: Color,width: float,alpha: float):
	quad[1] = pos+normal*width
	quad[3] = pos-normal*width
	a.draw_line(quad[0],quad[2],Color(c,.18*alpha),width*3.)
	face(a,quad,Color(c,alpha))
	a.draw_line(quad[0],quad[2],Color(c.lightened(.76),alpha),1.25)

# Branching fault lines converge on the hot seam before it opens.
# Keep the plan fixed through the transition from fuse to detonation.
func fault_path(a,p,axis,span):
	var path = PackedVector2Array([p])
	for i in range(1,10):
		var u = i/9.
		var dir = axis.rotated(.12*sin(i*8.46+axis.y*33.))
		var q = p+dir*span*u*FLOOR_SCALE
		if not a.world.walkable(q) or a.world.wet(q): break
		path.append(q)
	return path

func fissure(a,path: PackedVector2Array,charge,fade):
	if path.size()<2: return
	a.draw_polyline(path,Color("230e23",fade),5.)
	a.draw_polyline(path,Color("fa4315",fade),2.6)
	var n = maxi(1,ceili(path.size()*charge))
	if n>1: a.draw_polyline(path.slice(0,n),Color("fff794",fade),1.4)

func field(a,actors,f,t):
	var gravity = f.kind in ["well","collapse"]
	var bursting = f.kind in ["collapse","eruption"]
	var fade = 1.-smoothstep(.42,1.,t) if bursting else .4+.6*t
	light(f.p,PLASMA if gravity else FIRE,f.extra*1.45,22.,fade)
	if gravity:
		vortex(a,actors,f,t,bursting,fade)
		return
	var charge = 1. if bursting else sqrt(t)
	if not f.has(&"vents"):
		f.vents = []
		for i in 9:
			var dir = Vector2.from_angle(i*TAU/9.+.17*sin(i*8.4))
			var span = f.extra*(.92+.19*cos(i*2.7))
			var point = f.p+dir*FLOOR_SCALE*span*(.56+.26*sin(i*4.3))
			f.vents.append([dir,point,fault_path(a,f.p,dir,span),a.world.walkable(point),a.world.wet(point)])
	for i in 9:
		var plan: Array = f.vents[i]
		fissure(a,plan[2],charge,fade)
		if not plan[3]: continue
		var axis: Vector2 = plan[0]
		var vent: Vector2 = plan[1]
		if plan[4]:
			if bursting: splash(a,vent,t,1.15,true)
			continue
		if not bursting:
			var u = fposmod(t+i*.27,1.)
			thread(actors,vent,vent+axis*7.,u*29.,u*32.+7.,FIRE,1.9,fade*sin(u*PI))
			continue
		var age = clampf((t-.05*(1.+cos(i*3.4)))*1.12,0.,1.)
		var rise = (1.-pow(1.-age,6))*(1.-smoothstep(.22,.96,age))
		var height = rise*(1.31+.52*sin(i*4.7))*(1.-.69*maxf(0.,axis.y))
		stamp(a,"scorch",vent,0,Vector2(.51,.48),0.,fade*.79)
		queue(actors,"flame",vent,0.,int(t*21)+i*5,Vector2(.45+.28*rise,height),axis.x*.28,fade)
		for j in 2:
			var foot = vent+axis.rotated(.39*j)*FLOOR_SCALE*age*(34.+j*53.)
			var lift = age*(1.-age)*(235.+134.*sin(i*3.7+j*5.1))
			debris(a,actors,foot,lift,Color("d9713e"),.64+.65*j,i+age*9.,fade)

func vortex(a,actors,f,t,bursting,fade):
	# A dark center underneath the rising debris gives the eye a fixed
	# reference while the projected orbits tighten and accelerate.
	var pull = t*t if not bursting else 1.
	var lift = 52.*pull
	var size = (.29+.38*pull) if not bursting else .67*(1.-t)
	a.draw_set_transform(f.p,0.,FLOOR_SCALE)
	a.halo(Vector2.ZERO,Color("110b29"),f.extra*size*1.8,.94*fade)
	a.draw_set_transform(Vector2.ZERO)
	for i in 11:
		var phase = i*2.4+pull*4.+(t*1.7 if bursting else 0.)
		var axis = Vector2.from_angle(phase)
		var orbit = (.67+.25*cos(i*2.5))*(1.-pull)+.11
		if bursting: orbit+=sqrt(t)*.93
		var radius = f.extra*orbit
		var z = lift+sin(t*PI)*(43.+32.*cos(i*1.7))
		if bursting: z*=1.-t
		var foot = f.p+axis*FLOOR_SCALE*radius
		debris(a,actors,foot,z,Color("ba85ed"),.8+.41*sin(i*6.7),phase*1.7,fade)
		for j in 4:
			var extent = radius+j*(4. if not bursting else -3.)
			var p = f.p+Vector2.from_angle(phase-j*.22)*FLOOR_SCALE*extent
			var q = f.p+Vector2.from_angle(phase-(j+1)*.22)*FLOOR_SCALE*(extent+(4. if not bursting else -3.))
			var drop = minf(6.,z*.2)
			thread(actors,p,q,z-j*drop,z-(j+1)*drop,PLASMA,3.-.66*j,fade*(1.-.22*j))
		if bursting: queue(actors,"burst",foot,z,t*7,Vector2.ONE*.45,phase,fade)

# Each ward is an open lancet with a gilded spine. Sort each by its
# own foot so the far arches pass behind the hero's shoulders.
func ward(a,actors,life,duration,gold):
	var age = duration-life
	var growth = 1.-pow(1.-clampf(age*5.8,0.,1.),3.)
	var fade = smoothstep(0.,.26,life)*(.82+.18*(1.-growth))
	var distance = (48.+growth*13. + (growth*22. if gold else 0.))*a.feet.stature
	var color = GOLD if gold else Color("ad94ff")
	light(a.hero,color,141.,52.,(.21+.55*exp(-age*6.))*fade)
	for j in 6:
		var angle = j*TAU/6.+age*1.63
		var point = a.hero+Vector2.from_angle(angle)*Vector2(1.,.51)*distance
		var width = 18.*(.25+.75*absf(sin(angle)))
		var lift = 22.+4.*sin(4.*age+2.*angle)
		var height = (44.+12.*growth)*(1. if gold else .88)
		# Each translucent pane throws a sliver of colored light.
		width *= a.feet.stature
		height *= a.feet.stature
		lift *= a.feet.stature
		var projection = a.shadow_plane(point)
		var lower = projection*Vector2.UP*lift
		var upper = projection*Vector2.UP*(lift+height)
		a.draw_line(lower,upper,Color(color,.24*fade),width)
		a.draw_line(lower,upper,Color("fff1bf",.37*fade),1.)
		queue(actors,"guard" if gold else "ward",point,lift,age,Vector2(width,height),0.,fade*(.84+.16*cos(j*2.+3.*age)))

func lancet(a,m,base):
	var light_color = Color("fff1a1") if m.key=="guard" else Color("c499ff")
	var edge = Color(light_color,m.opacity)
	var gold = Color("ffe6ab",m.opacity)
	var x = Vector2.RIGHT*m.size.x
	var y = Vector2.UP*m.size.y
	var center = base+y*.52
	var rim = PackedVector2Array([base,base-x+y*.26,base-x+y*.65,base-x*.7+y*.84,
			base+y,base+x*.7+y*.84,base+x+y*.65,base+x+y*.26,base])
	var shine = .5+.5*sin(m.frame*5.+base.x*.045)
	for i in 8:
		var c = light_color if i%2 else (Color("9c4527") if m.key=="guard" else Color("42229c"))
		var pane = PackedVector2Array([center,rim[i],rim[i+1]])
		face(a,pane,Color(c,(.41+.36*shine)*m.opacity))
		a.draw_line(center,rim[i],Color("f6ddff",m.opacity*.57),1.)
	a.draw_polyline(rim,Color("2a1e4c",m.opacity*.72),4.3)
	a.draw_polyline(rim,edge,1.55)
	# Paired pointed arches and a crown jewel read as stained glass
	# even as the side panels turn nearly edge-on.
	if m.size.x>8.:
		for side in [-1,1]:
			var crown = center+x*side*.41+y*.17
			var arch = PackedVector2Array([base+x*.78*side+y*.27,center+x*.78*side,crown,center])
			a.draw_polyline(arch,Color("2a163a",m.opacity*.92),2.6)
			a.draw_polyline(arch,gold,1.)
		a.diamond(base+y*.78,3.,gold)
	a.draw_line(center-y*.28,center+y*.29,gold,1.)
	a.draw_line(center-x*.56,center+x*.56,gold,1.)
	a.diamond(center,5.,Color("3a2b67",m.opacity))
	a.diamond(center,3.,gold)
	a.diamond(base+y,2.,Color(Color.WHITE,m.opacity))

# A pair of tapering stems twist around the target. Each leaf catches
# light along one edge, leaving the center open for the actor silhouette.
func shoot(a,p,seed,growth,fade):
	var lean = 7.*sin(seed)+3.*sin(seed+a.clock*5.)
	var rise = growth*(32.+14.*cos(seed*2.7))
	for side in [-1,1]:
		var stem = PackedVector2Array()
		for i in 10:
			var u = i/9.
			var x = side*(3.+u*15.)*sin(u*3.9+seed*.5)+lean*u
			stem.append((p+Vector2(x*growth,-u*rise)).round())
		a.draw_polyline(stem,Color("162b2a",fade),4.)
		a.draw_polyline(stem,Color("62bd68",fade),2.)
		for i in [3,6,9]:
			var q = stem[i]
			var tip = q+Vector2(side*(8.+.8*i),-7.+3.*sin(seed+i))*growth
			var mid = q.lerp(tip,.47)
			face(a,PackedVector2Array([q,mid+Vector2.UP*4.*growth,tip,mid+Vector2.DOWN*3.*growth]),Color("51d988",fade))
			a.draw_line(q,tip,Color("ebef9a",fade),1.)
		if side==1 and growth>.42:
			# Small amber flowers unfurl on the tips of the briar.
			var flower = stem[-1]
			var span = smoothstep(.42,.91,growth)
			# At emergence a subpixel bud can collapse to one point in
			# world coordinates. Wait for a visible centre before drawing.
			if span<.21: continue
			for i in 5:
				var petal = flower+Vector2.from_angle(seed+i*TAU/5.)*span*4.
				a.draw_line(flower,petal,Color("cb493a",fade),3.5*span)
				a.draw_line(flower,petal,Color("ffbb57",fade),1.6*span)
			a.diamond(flower,2.4*span,Color("fff6b8",fade))

func bind(a,actors,f,t):
	var fade = 1.-smoothstep(.59,1.,t)
	var extent = f.extra*(.08+.83*(1.-pow(1.-t,4)))
	for j in 9:
		var path = PackedVector2Array()
		var length = extent*(.86+.13*cos(j*13.))
		for i in 14:
			var u = i/13.
			var point = f.p+vine_rays[j*14+i]*(length*u)
			if not a.world.walkable(point): break
			path.append(point)
		if path.size()<4: continue
		var root = path[-1]
		var growth = smoothstep(.035,.32+.14*sin(j*4.),t)*(1.-smoothstep(.7,1.,t))
		for k in range(2,path.size()-1,4):
			var node = path[k]
			var sprout = (path[k+1]-node).normalized().rotated(1.13 if k%8==2 else -1.32)
			var reach = growth*(46.+17.*sin(k+j*3.1))
			var tip = node+sprout*reach*FLOOR_SCALE
			if reach<3. or not a.world.walkable(tip): continue
			var vine = PackedVector2Array([node,node+sprout.rotated(.36)*reach*.42*FLOOR_SCALE,tip])
			a.draw_polyline(vine,Color("143329",fade),4.6)
			a.draw_polyline(vine,Color("91c857",fade),1.6)
			queue(actors,"briar",tip,0.,j+k,Vector2.ONE*growth*.63,0.,fade)
		a.draw_polyline(path,Color("19322e",fade*.86),6.)
		a.draw_polyline(path,Color("3b9955",fade),3.)
		a.draw_polyline(path,Color("80f8a6",fade*.76),1.5)
		if growth>.02:
			for i in range(2,path.size()-1,2):
				var rootlet = path[i]
				var bud = Vector2.from_angle((path[i+1]-rootlet).angle()).rotated(1.13*sin(i*1.5+j*3.))+Vector2.UP*.34
				var tip = rootlet+bud*(9.+3.*sin(i*4.))*growth
				var ridge = rootlet.lerp(tip,.42)
				var w = bud.orthogonal()*3.*growth
				face(a,PackedVector2Array([rootlet,ridge-w,tip,ridge+w]),Color("79dc71",fade))
				a.draw_line(ridge,tip,Color("f9f09c",fade),1.2)
			queue(actors,"briar",root,0.,j,Vector2.ONE*growth,0.,fade)
			if j%3==0: light(root,f.c,120.,18.,fade*.45)

func aura(a,actors,f,t):
	var fade = 1.-smoothstep(.53,1.,t)
	var r = f.extra*(.2+.65*(1.-pow(1.-t,4)))
	wave = Vector4(f.p.x,f.p.y,r,fade)
	wave_color = Vector3(f.c.r,f.c.g,f.c.b)
	light(f.p,f.c,r+38.,46.,fade*.92)
	if f.kind=="briar":
		bind(a,actors,f,t)
	else:
		# Shards of stained glass tumble away from the rising ward.
		for i in 21:
			var axis = Vector2.from_angle(i*2.4-.49*t)
			var foot = f.p+axis*FLOOR_SCALE*r*(.84+.16*sin(i*8.))
			if not a.world.walkable(foot): continue
			var lift = sin(t*PI)*(46.+39.*cos(i*4.))
			debris(a,actors,foot,lift,f.c if i%3 else GOLD,.71+.44*cos(i*1.9),i+t*7.,fade)
			thread(actors,foot,foot-axis*FLOOR_SCALE*27.,lift,lift*.75,f.c,2.1,fade*.57)

func rush(a,actors,f,t):
	var v = Vector2.from_angle(f.extra[0])
	var fire = f.kind=="rush"
	var r = f.extra[1]
	var head = minf(1.,t*5.2)*r
	var c = FIRE if fire else GALE
	var fade = 1.-smoothstep(.18,.38,t)
	var crest = 48.*a.feet.stature
	for i in f.extra[2]:
		var age = t-(i*28.+9.)/(r*5.2)
		if age<=0.: continue
		var point = f.p+v*(i*28.+9.)+v.orthogonal()*sin(i*4.4)*7.
		if not a.world.walkable(point): continue
		if a.world.wet(point):
			splash(a,point,age*1.6,.93,fire)
			continue
		stamp(a,"scorch" if fire else "crack",point,0,Vector2(.58,.54),0.,.86*(1.-t))
		var size = smoothstep(0.,.09,age)*(1.-smoothstep(.25,.84,age))
		if i%2==0: light(point,c,93.,37.,size*.78)
		if fire:
			# Part the jets around the runner, keeping the chest and weapon clear.
			var clearance = smoothstep(13.,62.,point.distance_to(a.hero))
			var height = size*(.47+.23*cos(i*2.)+.07*i)*lerpf(.36,1.,clearance)
			queue(actors,"flame",point,0.,int(age*21)+i*4,Vector2(.82,height),-v.x*.36*(1.-age),minf(1.,size*2.))
		elif i%2 and age<.47:
			# Fork from the advancing spearhead down to each ground scar.
			var start = f.p+v*head-Vector2.DOWN*crest
			var reach = point-start
			var discharge = PackedVector2Array([start])
			var normal = reach.normalized().orthogonal()
			for j in range(1,8):
				var kink = sin(j*8.79+i+floorf(t*17.)*1.61)*8.
				discharge.append(start+reach*j/8.+normal*kink)
			discharge.append(point)
			actors.append({"k":-6,"p":point,"path":discharge,"fade":1.-smoothstep(.13,.47,age)})
		# Fragments are flung sideways by the passing bow wave.
		for side in [-1,1]:
			var u = clampf(age*1.6,0.,1.)
			var q = point+v.orthogonal()*side*u*(46.+22.*cos(i*8.6))+v*u*29.
			var lift = u*(1.-u)*(189.+88.*sin(i*4.79+side))
			debris(a,actors,q,lift,c,.84,i+side*u*6.,1.-u*u)
	if fade>.02:
		var tip = f.p+v*head
		for side in [-1,1]:
			for i in 5:
				var u = i/5.
				var end = tip-v*minf(head,97.*u)+v.orthogonal()*side*22.*sin(PI*u)
				var q = tip-v*minf(head,97.*(u+.2))+v.orthogonal()*side*22.*sin(PI*(u+.2))
				thread(actors,end,q,crest-32.*u,crest-32.*(u+.2),c,2.4*(1.-u),fade)
		# Grow out of the weapon, then spend the last impulse at the tip.
		# The plume cannot extend behind the point where the rush began.
		var length = minf(head,75.)*(1.-.49*smoothstep(.18,.35,t))
		if length>1.:
			queue(actors,"blaze" if fire else "pierce",tip,crest,t*18,Vector2(length/101.,1.03),f.extra[0],fade)

# Ice roots and walls don't move during the cast. Keep the terrain
# queries on the effect, but update the silhouette near moving enemies.
func frost_plan(a,f):
	f.crystals = []
	for i in 11:
		var angle = f.extra+i*TAU/11.
		var v = Vector2.from_angle(angle)
		var bloom = f.kind=="bloom"
		# Alternate short inner petals and long outriders for the seed.
		var spread = (.43 if i%2 else .82) if bloom else 1.
		var p = f.p+v*Vector2(158.,112.)*spread*(1.+.12*sin(i*7.1))
		if not a.world.clear_line(f.p,p): continue
		var delay = .14*spread if bloom else .076*(1.-cos(angle-f.extra))
		var scale = (.67+.21*sin(i*14.)+.16*cos(angle-f.extra))*(1.-.38*maxf(0.,v.y))
		f.crystals.append([i,p,v,delay,scale,a.world.wet(p)])

func frost(a,actors,f,t):
	if not f.has(&"crystals"): frost_plan(a,f)
	var bloom = f.kind=="bloom"
	for crystal: Array in f.crystals:
		var age: float = t-crystal[3]
		if age<=0.: continue
		var i: int = crystal[0]
		var p: Vector2 = crystal[1]
		var v: Vector2 = crystal[2]
		var height = smoothstep(0.,.14,age)*(1.-smoothstep(.5,.82,age))
		var opacity = 1.-smoothstep(.48,.78,age)
		if crystal[5]: splash(a,p,age*1.9,.86,false)
		# Leave a low pocket at a fighter's boots so the hit reads through
		# the advancing teeth, even when a crystal erupts in the same lane.
		var z: float = crystal[4]
		for target in a.mobs:
			if target.hp<=0.: continue
			var offset = p-target.p
			var clearance = maxf(absf(offset.x),absf(offset.y-24.))
			z *= lerpf(.44,1.,smoothstep(12.,47.,clearance))
		if bloom: z*=.56 if i%2 else 1.22
		var lean = v.x*(.47 if bloom else .17)*height
		if not crystal[5] and opacity>0.:
			# The frozen seam reaches each point before the shaft rises.
			var seam = PackedVector2Array()
			for j in 7:
				var u = (.38+.62*j/6.)*smoothstep(-.075,.06,age)
				var kink = v.orthogonal()*sin(i*3.+j*7.8)*sin(PI*u)*10.
				seam.append(f.p.lerp(p,u)+kink)
			a.draw_polyline(seam,Color("193a63",opacity*.84),3.)
			a.draw_polyline(seam,Color("95edff",opacity*.59),1.)
		stamp(a,"crack",p,0,Vector2.ONE*z,0.,1.-t)
		if height>0.: a.shadow(p,24.*z*height)
		if opacity>0.:
			var ice = frames.ice[i%frames.ice.size()]
			a.draw_set_transform_matrix(a.shadow_plane(p).rotated_local(lean).scaled_local(Vector2(z,z*height)))
			a.draw_texture_rect_region(SHEET,ice[1],ice[0],Color("101328",opacity*.42))
			a.draw_set_transform(Vector2.ZERO)
		if i%3==0: light(p,FROST,149.,38.,height*.64)
		queue(actors,"ice",p,0.,i,Vector2(z,z*height),lean,opacity)
		# Shatter on the way down. Smaller fragments outrun the
		# falling crystal and land after its main shaft has vanished.
		if age>.42:
			var u = clampf((age-.42)*2.12,0.,1.)
			for j in 3:
				var q = p+v.rotated(j*2.4)*FLOOR_SCALE*(32.+21.*j)*u
				var lift = (1.-u)*(z*46.+u*(118.+68.*sin(i+j)))
				debris(a,actors,q,lift,FROST,z*(1.15+j*.34),i+j*2.4+u*5.,1.-smoothstep(.54,1.,u))
			queue(actors,"shock",p,31.*z,u*7,Vector2.ONE*z,0.,opacity)
	if t<.34 and f.kind=="frost":
		sweep(actors,"cleave",f.p,44.*a.feet.stature,f.extra-.47+t*4.,1.58,1.,t*21,.79*(1.-smoothstep(.12,.34,t)))

func cyclone(a,actors,f,t):
	var scale = .66+.94*sin(PI*t)
	var fade = 1.-smoothstep(.56,1.,t)
	for i in 3:
		var angle = f.extra+i*TAU/3.-t*10.
		var v = Vector2.from_angle(angle)
		var point = f.p+v*Vector2(102.,68.)*scale
		var z = scale*(1.12-i*.18)
		# Flatten the orbit while the ribbons climb past each other.
		var height = 4.+t*39.+i*27.+13.*sin(angle)
		sweep(actors,"spin",f.p,height,angle,z,-1.,int(t*17)+i,fade)
		light(point,FIRE,126.,height,.84*fade)
		if a.world.wet(point): splash(a,point,t,1.12,true)
		elif a.world.walkable(point): stamp(a,"scorch",point,0,Vector2(.59,.43),0.,.57*fade)
		for j in 8:
			var arc = angle+.22*j
			var foot = f.p+Vector2.from_angle(arc)*Vector2(102.,58.)*z
			var size = .28+.16*cos(j*2.4+t*19.)
			var lift = height*(1.-j*.11)
			queue(actors,"flame",foot,lift,int(t*21)+j,Vector2(size,size),sin(arc)*.94,fade*.87)
			if j%2==1:
				var q = foot+Vector2.from_angle(arc+.69)*FLOOR_SCALE*(t*65.)
				debris(a,actors,q,lift+sin(t*PI)*j*9.,GOLD,.91,arc,fade)

# Source rectangles and local floor anchors depend only on the baked
# frame. Slice a frame on first use, then project its anchors anew.
func slices(key,frame):
	var side = 1 if key=="surf" else (-1 if key=="swell" else 0)
	var sheet = frames[key]
	var index = int(frame)%sheet.size()
	if not strips.has(key):
		strips[key] = []
		strips[key].resize(sheet.size())
	if strips[key][index]!=null: return strips[key][index]
	var rects = sheet[index]
	var parts = []
	if side==0:
		for y in range(0,int(rects[0].size.y),12):
			var length = minf(12.,rects[0].size.y-y)
			var local_y = rects[1].position.y+y+.5*length
			var foot = Vector2(sqrt(maxf(0.,94.*94.-local_y*local_y)),local_y)
			var size = Vector2(rects[0].size.x,length)
			parts.append([foot,Rect2(rects[0].position+Vector2(0,y),size),
				Rect2(rects[1].position+Vector2(0,y),size)])
	else:
		for x in range(0,int(rects[0].size.x),13):
			var span = minf(13.,rects[0].size.x-x)
			var dx = rects[1].position.x+x+span*.5
			var dy = sqrt(maxf(0.,141.*141.-dx*dx))*.56*side
			var size = Vector2(span,rects[0].size.y)
			parts.append([Vector2(dx,dy),Rect2(rects[0].position+Vector2(x,0),size),
				Rect2(rects[1].position+Vector2(x,0),size)])
	strips[key][index] = parts
	return parts

func project_strips(actors:Array,parts:Array,plane:Transform2D,raised:Transform2D,opacity:float):
	for part in parts:
		if strip_index==strip_pool.size(): strip_pool.append({"k":-3})
		var strip := strip_pool[strip_index]
		strip_index+=1
		strip.p = plane*part[0]
		strip.pose = raised
		strip.opacity = opacity
		strip.src = part[1]
		strip.dst = part[2]
		actors.append(strip)

# Split a curved sweep into adjacent strips along the painted arc. Sort
# each by the floor underneath it so a single stroke wraps around actors.
func sweep(actors,key,center,height,angle,scale,side,frame,opacity):
	if opacity<.015: return
	var flatten = .57 if key=="spin" else .78
	var plane = Transform2D(0.,Vector2(1.,flatten),0.,center.round())
	plane = plane.rotated_local(angle).scaled_local(Vector2(scale,scale*side))
	var raised = plane.translated(Vector2.UP*height)
	project_strips(actors,slices(key,frame),plane,raised,opacity)

func ritual(a,actors,f,t):
	var solar = f.kind=="solar"
	var tidal = f.kind=="tide"
	var c = GOLD if solar else (SURF if tidal else PLASMA)
	var fade = 1.-smoothstep(.53,1.,t)
	var r = f.extra*(.18+.72*(1.-pow(1.-t,4)))
	wave = Vector4(f.p.x,f.p.y,r*.91,fade*.91)
	wave_color = Vector3(c.r,c.g,c.b)
	light(f.p,c,r*.76+45.,41.,.45*fade)
	if tidal:
		# Lay a thin wake behind the crest on the same ellipse as the
		# refracted floor. Broken whitecaps decay into the return current.
		for i in 12:
			var start = i*TAU/12.+.06*sin(i*3.47)
			var line = PackedVector2Array()
			for j in 8:
				var axis = Vector2.from_angle(start+j*.055)
				var extent = r*(.92-.21*t)+3.*sin(i*2.7+j*.94+t*14.)
				line.append(f.p+axis*FLOOR_SCALE*extent)
			a.draw_polyline(line,Color("124758",.53*fade),5.)
			a.draw_polyline(line,Color("a7ffec",.77*fade),1.6)
		breakers(actors,f.p,t,r,fade)
	elif not solar:
		# Three helices: cool and dark at the foot, hot at the curling
		# tips. Each segment passes the actor at its own ground depth.
		for i in 3:
			var last = f.p
			var height = 0.
			for j in 17:
				var u = j/16.
				var axis = Vector2.from_angle(i*TAU/3.-t*5.+u*2.7+.05*sin(j*6.8))
				var foot = f.p+axis*FLOOR_SCALE*r*(.22+.77*u)
				var lift = maxf(0.,u*u*132.*sin(t*PI)+8.*sin(j*3.8+t*4.))
				if j:
					var taper := sin(u*PI)
					thread(actors,last,foot,height,lift,Color("6115ba"),7.*taper,fade*.67,2.8*taper,fade)
				if j%4==2:
					debris(a,actors,foot,lift+8.,Color("c893fa"),1.1,u*7.+t*12.,fade)
				last = foot
				height = lift
	for i in 24:
		var axis := solar_rays[i]
		var unit = axis*FLOOR_SCALE
		var point = f.p+unit*r*(.92+.08*cos(i*3.7))
		if i<3: light(point,c,149.,45.,fade*.73)
		if solar:
			if not a.world.walkable(point): continue
			if a.world.wet(point):
				splash(a,point,t,1.2,true)
				continue
			# The outward blast leaves jets leaning away from the caster.
			# Individual plumes reach their apex on different beats.
			var age = clampf((t-.05*(1.+cos(i*4.9)))*1.13,0.,1.)
			var size = (.69+.31*sin(i*7.9))*(1.-smoothstep(.26,.86,age))
			var span = size*smoothstep(0.,.21,age)
			# The strongest jets leave a bed of embers halfway across
			# the paving. Hold the mark still as the fire passes over it.
			if r>f.extra*.58 and sin(i*7.9)>0.:
				var settle = f.p+unit*f.extra*.58*(.92+.08*cos(i*3.7))
				if a.world.walkable(settle) and not a.world.wet(settle):
					stamp(a,"scorch",settle,0,Vector2(.43,.36),0.,fade*smoothstep(.18,.36,t)*.58,Color("c4855e"))
			if i%2==0:
				var tail = f.p+unit*r*(.26+.54*age)
				thread(actors,tail,point,28.*(1.-age),3.,GOLD,3.8*size,fade*.73)
			queue(actors,"flame",point,0.,int(t*21)+i*7,Vector2(.33+.39*span,span),axis.x*.56,fade)
			var end = point+unit*(18.+age*58.)
			var lift = sin(age*PI)*(55.+45.*sin(i*7.8))
			thread(actors,point,end,lift*.76,lift,GOLD,3.8*size,fade)
			queue(actors,"flash",end,lift,age*7,Vector2.ONE*.45,axis.angle(),fade)
		elif tidal:
			# A second current carries the spray back to the wearer.
			var u = smoothstep(.015,.94,clampf(t*1.52-i*.022,0.,1.))
			var mote = point.lerp(a.hero,u)+axis.orthogonal()*39.*sin(PI*u)
			var lift = lerpf(19.,53.*a.feet.stature-a.wading.depth,u)+sin(PI*u)*(85.+46.*sin(i*7.9))
			var tail = mote+unit*(13.+9.*sin(i*4.6))
			thread(actors,tail,mote,lift-12.*cos(u*PI),lift,SURF,2.4,fade*sin(PI*u))
			queue(actors,"shock",mote,lift,1,Vector2.ONE*.24,0.,fade*sin(PI*u))

# Split both crests into vertical slices at their actual projected depth.
# The wave pushes up behind a pillar before it curls around the near edge.
func breakers(actors,center,t,r,fade):
	var scale = r/148.
	var pose = Transform2D(0.,Vector2.ONE*scale,0.,center.round())
	project_strips(actors,slices("swell",t*18.),pose,pose,fade)
	project_strips(actors,slices("surf",t*18.),pose,pose,fade)

# Spark trails fan out at the same angles as the launch lanes. On a
# point-blank hit the missiles can be gone before the next drawn frame.
func fan(actors,item,foot,release,t):
	var lanes = 2 if item==4 else (3 if item==5 else (1 if item==11 else 0))
	var spread = .105 if item==11 else .135
	var c = PLASMA if item==4 else (FROST if item==10 else GOLD)
	var reach = 33. if item==5 else 49.
	for i in range(-lanes,lanes+1):
		var dir = Vector2.from_angle(release[0]+i*spread)
		var tip = foot+dir*reach*sqrt(t)
		var base = foot+dir*reach*t*t*.63
		thread(actors,base,tip,release[1],release[1],c,3.8-2.*t,1.-t*t)

func projectile(a,actors,s,visible=true):
	var age = 2.1-s.t
	var v = s.v.normalized()
	var p = s.p
	var arrow = not s.enemy and s.c==a.GOLD
	var key = "arrow" if arrow else "comet"
	var color = GOLD if arrow else PLASMA
	if s.relic==a.Gear.Weapon.WINTERBLOOM:
		color = FROST
		key = "pierce"
	elif s.relic==a.Gear.Weapon.DAWNSTRING:
		key = "blaze"
	if s.enemy:
		key = "blaze" if s.c==a.GOLD else ("hex" if s.c==a.RED else "comet")
		color = s.c
	# Draw directly over the swept collision path, including during launch.
	var lift = lerpf(s.lift,40.,smoothstep(0.,.16,age))
	var scale = .68 if s.enemy else (.8 if arrow else .73)
	# Grow the tail behind the moving head. No streak through the caster.
	if not visible:
		light(p,color,76.,lift,.51 if s.enemy else .56)
		return
	var speed = s.v.length()
	var travel = age*speed
	var size = Vector2(minf(scale,.074+travel/98.),scale)
	if not s.enemy and travel>12.:
		# Leave each spark at the height the shot had when it passed.
		for j in 4:
			var u = fposmod(age*speed/105.+j*.25+s.lane*.43,1.)
			var lag = 12.+105.*u
			if lag>travel: continue
			var z = lerpf(s.lift,40.,smoothstep(0.,.16,age-lag/speed))-13.*u*u
			var trail = p-v*lag+v.orthogonal()*sin(u*7.+j)*u*13.
			if key=="arrow":
				thread(actors,trail-v*17.,trail,z-2.,z,GOLD,1.3,1.-u)
			elif key=="pierce":
				debris(a,actors,trail,z,FROST,.81-u*.62,u*8.+j,1.-u)
			elif key=="blaze":
				thread(actors,trail-v*28.,trail,z,z,GOLD,3.2,1.-u)
				queue(actors,"flash",trail,z,2,Vector2.ONE*.28,v.angle(),1.-u)
			else:
				var ray = v.orthogonal().rotated(j*1.27)*7.*(1.-u)
				thread(actors,trail-ray,trail+ray,z,z,Color("e09aff"),2.6,1.-u)
				thread(actors,trail-ray.orthogonal(),trail+ray.orthogonal(),z,z,PLASMA,2.6,1.-u)
	light(p,color,76.,lift,.51 if s.enemy else .56)
	# Keep the moving silhouette on the floor below the raised missile.
	var shade = frames[key][posmod(int(age*23)+s.lane,frames[key].size())]
	var projected = a.shadow_plane(p)*Vector2.UP*lift
	# As the projectile crosses a ford, the moving light stretches
	# across its ripples in short horizontal glints.
	if a.world.wet(p):
		for i in 4:
			var q = p+Vector2(4.*sin(a.clock*19.+i*2.1),i*5.)
			var span = Vector2(9.-i,0)
			a.draw_line(q-span,q+span,Color(color,.5-.09*i),2.)
	a.draw_set_transform(projected,v.angle(),size)
	a.draw_texture_rect_region(SHEET,shade[1],shade[0],Color("081026",.33))
	a.draw_set_transform(Vector2.ZERO)
	if s.relic==a.Gear.Weapon.DAWNSTRING:
		size.y *= .62
		queue(actors,"lance",p+Vector2.DOWN,lift+1.,0,Vector2(minf(1.,travel/37.),.81),v.angle(),smoothstep(3.,16.,travel))
	queue(actors,key,p,lift,int(age*23)+s.lane,size,v.angle())

func affinity(a):
	if a.action==2: return [GOLD,SURF,PLASMA,Color("79f4aa"),Color("c89bff")][a.attack_cape]
	if a.action==1: return [FIRE,FROST,GALE,FIRE,PLASMA,GOLD,a.RED,FIRE,GALE,PLASMA,FROST,GOLD,a.Gear.BLOSSOM,a.Gear.COPPER][a.attack_item]
	return PLASMA if a.attack_weapon==4 else GOLD

func charge(a,hand,u):
	u = clampf(u,0.,1.)
	var c = affinity(a)
	var key = "flash"
	if c==PLASMA or c==Color("c89bff"): key = "burst"
	elif c==a.RED: key = "wound"
	elif c.g>c.r: key = "shock"
	a.halo(hand,c,13.+17.*u,.52)
	if a.action or a.attack_weapon==4:
		for i in 5:
			var radius = 4.+(1.-u)*(27.+13.*sin(i*4.8))
			var axis = Vector2.from_angle(i*TAU/5.+u*1.75)
			var pos = hand+axis*radius
			var tail = hand+axis.rotated(-.39)*(radius+7.)
			a.draw_line(tail,pos,Color(c,u*.72),1.6)
			stamp(a,key,pos,1,Vector2.ONE*u*.26,axis.angle()+PI)

# Individual flashes start at the incoming edge, then fall away under
# gravity. Stone chips, feathers, and astral fragments have distinct cuts.
func splinters(a,f,t):
	var material = f.extra[3] if f.extra.size()>3 else -1
	var critical = f.extra[1]
	var scale = 1.34 if critical or material==3 else .88
	var axis = Vector2.from_angle(f.extra[0])
	var fade = 1.-smoothstep(.19,.93,t)
	var base = [Color("ad9478"),Color("654f80"),Color("c397ef"),GOLD][material] if material>=0 else f.c
	if critical and t<.69:
		var r = (9.+22.*sqrt(t))*scale
		var forward = axis.angle()
		for angle in [forward,forward+PI]:
			a.draw_arc(f.p,r,angle-.59,angle+.59,12,Color("ffcc57",fade*.77),2.)
	for i in (6 if critical else 4):
		var seed = float(i)+f.p.x*.34
		var v = axis.rotated((i-1.5)*.8+.28*cos(seed))
		var p = f.p+v*(6.+(39.+14.*cos(seed*4.))*t)*scale+Vector2.DOWN*t*t*18.
		var twist = v.rotated(sin(seed*8.)*t*6.)
		var d = twist*scale*(5. if material==1 else 3.)
		var w = twist.orthogonal()*1.8*scale
		var chip = PackedVector2Array([p-d,p+w,p+d,p-w])
		face(a,chip,Color(base,fade))
		a.draw_line(p-d,p+w,Color("fff7db",fade),1.)
		if material==2: a.draw_line(p,p-v*16.*fade,Color(base,fade*.84),1.5)

# The floor responds where the magic lands. A heated ford raises steam
# instead of producing a scorch. Reflections follow the same world point.
func splash(a,p,age,scale,hot):
	if age<=0. or age>=1.: return
	var fade = 1.-smoothstep(.15,1.,age)
	var extent = (4.+27.*sqrt(age))*scale
	a.draw_set_transform(p,0.,Vector2(1.,.51))
	for i in 3:
		var rot = i*TAU/3.+p.x*.05
		a.draw_arc(Vector2.ZERO,extent,rot,rot+1.47,12,Color("c9f8ff",.71*fade),1.6)
	a.draw_set_transform(Vector2.ZERO)
	if hot:
		a.halo(p+Vector2(8.*sin(p.x+age*6.),-age*54.),Color("c8edff"),(13.+age*29.)*scale,.52*fade)
	for i in 5:
		var phase = i*TAU/5.+p.y
		var lift = sin(age*PI)*(9.+17.*absf(sin(i*3.8)))*scale
		var spot = p+Vector2.from_angle(phase)*Vector2(1.,.51)*extent-Vector2(0,lift)
		a.draw_line(spot,spot-Vector2(1.,3.),Color("beebff",fade),1.8)

# Anchor a stepped lightning leader at both targets. Tiny side branches
# die first while the main filament fades to a cool afterimage.
func chain(a,actors,f,t):
	# Only the first jump originates at Stormspire. Follow the actual
	# tip during the thrust and let the remnant discharge at the victim.
	var source = f.p+Vector2.UP*49.
	# Battle adds 40 ms per jump to the first discharge's .38 s.
	if f.life<=.38:
		if a.attack_item!=a.Gear.Weapon.STORMSPIRE or a.action!=1 or t>=.64: return
		var tip = a.blade_at(a.progress())[1]
		source = tip.lerp(f.extra+Vector2.UP*49.,smoothstep(.27,.64,t))
	var delta = f.extra+Vector2.UP*49.-source
	if delta.length_squared()<1.: return
	var phase = floorf(t*6.)
	var n = delta.normalized().orthogonal()
	var path = PackedVector2Array()
	var length = delta.length()
	var amplitude = minf(13.,length*.11)
	var steps = clampi(int(length/10.),7,25)
	for i in steps+1:
		var u = float(i)/steps
		var jitter = sin(i*8.46+phase*2.7)+.63*sin(i*2.29-phase)
		var point = source+delta*u+n*jitter*sin(PI*u)*amplitude
		path.append(point)
		if i%6==3 and i+2<steps and t<.67:
			var dir = n.rotated(.23+.35*jitter)*(-1. if jitter<0. else 1.)
			var fork = PackedVector2Array([point,point+dir*11.,point+dir*15.+n.orthogonal()*7.,point+dir*25.])
			actors.append({"k":-6,"p":point+Vector2(0,49),"path":fork,"fade":.42*(1.-t/.67)})
	var intensity = (1.-t)*(.88+.12*cos(t*34.))
	actors.append({"k":-6,"p":f.p.lerp(f.extra,.5),"path":path,"fade":intensity})
	light(f.p.lerp(f.extra,.5),GALE,153.,49.,intensity)

# The leading arc traces the edge of the hit cone. Loose petals follow
# the swing, lift above the blade, then drift down independently.
func blossom(a,actors,f,t):
	var bloom = 1.-pow(1.-t,6)
	var fade = 1.-smoothstep(.24,.89,t)
	var reach = 58.+150.*bloom
	light(f.p+Vector2.from_angle(f.extra)*reach*.52,f.c,189.,49.,1.24*fade)
	for i in 28:
		var u = i/28.
		var dir = Vector2.from_angle(f.extra+(u-.5)*2.64)
		var point = f.p+dir*reach
		var h = 43.*a.feet.stature+18.*u
		# Follow the cutting edge with a continuous tapered ribbon. Extend
		# each segment inward towards the hilt by the width of the blade.
		var next = f.p+dir.rotated(2.64/28.)*reach
		var point_a = point+Vector2.UP*h
		var point_b = next+Vector2.UP*(h+18./28.)
		var width = (7.+14.*bloom)*(1.-.86*t)
		var left = point_a-dir*width*maxf(.04,sin(PI*u))
		var right = point_b-dir.rotated(2.64/28.)*width*maxf(.04,sin(PI*(u+1./28.)))
		if fade>0.:
			var edge := command(actors,"petal_edge",point,h,fade*sin(PI*(u+.5/28.)))
			edge.edge = PackedVector2Array([left,right,point_b,point_a])
		var spin = sin(i*17.2)
		var foot = f.p+dir.rotated(.57*t)*(reach*(.68+.37*spin)+26.*t)
		var lift = h*(1.-t)+sin(t*PI)*(54.+32.*cos(i*13.8))
		var color = f.c.lightened(.47+.33*spin)
		var size = Vector2(1.05+.28*spin,.33+absf(cos(i*3.7+t*8.)))
		var shade = a.shadow_plane(foot)*Vector2.UP*lift
		a.draw_line(shade,shade+Vector2.RIGHT*6.,Color("3a1836",.59*(1.-t)),2.)
		queue(actors,"petal",foot,lift,color,size,i+spin*9.*t,1.-t*t)

# Stagger the rings of sound, leaving a luminous bell at their source.
func vespers(a,actors,f,t):
	var fade = 1.-smoothstep(.31,1.,t)
	light(f.p,f.c,223.,64.,1.36*fade)
	for j in 3:
		var u = maxf(0.,t*1.38-.19*j)
		if u<=0. or u>=1.: continue
		var radius = f.extra*(1.-pow(1.-u,3))
		a.draw_set_transform(f.p,0.,FLOOR_SCALE)
		a.draw_arc(Vector2.ZERO,radius,0.,TAU,64,Color(f.c,.34*(1.-u)),8.)
		a.draw_arc(Vector2.ZERO,radius,0.,TAU,64,Color("fff1bd",1.-u),2.)
		a.draw_set_transform(Vector2.ZERO)
		if j==0:
			for i in 16:
				var p = f.p+Vector2.from_angle(TAU*i/16.)*radius*FLOOR_SCALE
				thread(actors,p,p,0.,8.+sin(PI*u)*(28.+17.*cos(PI*i)),f.c,2.4,fade)
	var base = f.p+Vector2.DOWN*4.
	var y = 110.*a.feet.stature+18.*t
	actors.append({"k":-2,"key":"vespers","p":base,"raise":y+66.,"frame":t*1.52,
		"size":Vector2.ONE*1.1,"tint":f.c,"opacity":fade*.94})
	queue(actors,"flash",base,y-4.,t*6,Vector2.ONE*.56,0.,fade)

func contact(a,f):
	var fade = f.t/f.life
	var t = 1.-fade
	match f.kind:
		"spark":
			var size = maxf(1.,roundf(f.extra*.58*fade))
			var age: float = t*f.life
			var point = f.p+Vector2.DOWN*(270.*age*age)
			var motion = (f.v+Vector2.DOWN*(540.*age))*.033*fade
			a.draw_line(point-motion,point,Color(f.c,minf(1.,fade*2.)),size)
		"impact":
			splinters(a,f,t)
			var key = "flash"
			if f.c==a.VIOLET:
				key = "burst"
				# The direction of each bolt separates the star fragments
				# even when several lanes strike the same close opponent.
				if f.life<.16:
					for side in [-1,1]:
						var ray = Vector2.from_angle(f.extra[0]*2.7+side*1.35)
						var point = f.p+ray*(11.+36.*sqrt(t))
						var length = 11.*sqrt(fade)
						a.draw_line(point-ray*length,point,Color(PLASMA,fade),3.7)
						a.draw_line(point-ray*length,point,Color("ffeaff",sqrt(fade)),1.4)
						a.draw_line(point-ray.orthogonal()*length*.41,point+ray.orthogonal()*length*.41,Color("fbb2ff",fade),1.)
			elif f.c.b>f.c.r: key = "shock"
			elif f.c==a.RED: key = "wound"
			var size = (1.16 if f.extra[1] else .81)*(.85 if f.life<.16 else 1.)
			a.halo(f.p,f.c,23.*size,.41*fade*fade)
			stamp(a,key,f.p,t*8,Vector2.ONE*size,f.extra[0],minf(1.,fade*3.))
			if t<.4:
				var glint = Vector2.from_angle(f.extra[0]-.9)*size*17.*(1.-t*2.)
				a.draw_line(f.p-glint,f.p+glint,Color("fff3c9"),2.)
		"release":
			var axis = Vector2.from_angle(f.extra[0])
			for i in [-1,1]:
				var ray = axis.rotated(i*.73)
				a.draw_line(f.p+ray*22.*t,f.p+ray*(7.+21.*t),Color(f.c,fade),1.6)
			a.draw_line(f.p-axis*fade*5.,f.p+axis*fade*12.,Color("fff8df",fade),2.)
		"claw":
			for i in [-1,0,1]:
				var v = Vector2.from_angle(f.extra+.88)
				var p = f.p+v.orthogonal()*i*9.+v*(41.-78.*fade*fade)
				var tail = p-v*36.*sin(PI*t)
				a.draw_line(tail,p,Color("902131",fade),4.)
				a.draw_line(tail.lerp(p,.3),p,Color("ffcc9b",fade),1.)
		"echo":
			var body = f.extra[2]
			body.origin += a.hero-f.p
			var stamp_rect = a.stage3d.knight(a,f.extra[1],body,f.extra[0])
			var tint = Color("ffc471") if a.attack_item==0 else Color("83ecff")
			a.cast_piece(stamp_rect,f.p,Color(tint,fade*.25))

# Blood returns in two strands to the living chest even if the hero
# moves away from the original point of impact.
func siphon(a,actors,f,t):
	var heart = 51.*a.feet.stature-a.wading.depth
	for side in [-1,1]:
		var lead = clampf(t*1.35-(.09 if side<0 else 0.),0.,1.)
		var last = f.p
		var z = 0.
		for j in 6:
			var u = maxf(0.,lead-j*.062)
			var curl = sin(PI*u)
			var q = f.p.lerp(a.hero,u)+f.p.direction_to(a.hero).orthogonal()*side*20.*sin(TAU*u)
			var height = lerpf(45.,heart,u)+curl*(33.+side*14.)
			if j:
				thread(actors,q,last,height,z,a.RED,4.2-.63*j,sin(PI*lead)*(1.-.13*j))
			last = q
			z = height
	var pulse = sin(PI*smoothstep(.53,1.,t))
	light(a.hero,f.c,100.,heart,pulse*.59)
	queue(actors,"wound",a.hero+Vector2.DOWN*3.,heart+3.,t*7,Vector2.ONE*.62,0.,pulse)

# Catch light along the folded edge as each blossom turns in flight.
func petal(a,m,pos):
	var d = Vector2.from_angle(m.rot)*m.size.x
	var w = d.orthogonal()*m.size.y
	var heel = pos-d*5.
	var tip = pos+d*6.
	var high = pos+d*2.+w*3.
	var low = pos+d*2.-w*3.
	face(a,PackedVector2Array([heel,high,tip,low]),Color("b23b70",m.opacity))
	face(a,PackedVector2Array([heel,high,tip]),Color(m.frame,m.opacity))
	a.draw_line(high,tip,Color("fff6df",m.opacity),1.2)

# A split, gilt arrowhead above the travelling flame.
func lance(a,m,pos):
	var axis = Vector2.from_angle(m.rot)*m.size.x
	var crossbar = axis.orthogonal()*m.size.y
	for side in [-1,1]:
		var barb = pos-axis*24.+crossbar*8.*side
		var notch = pos-axis*16.
		var wing = PackedVector2Array([barb,pos,notch])
		face(a,wing,Color("ffb334" if side<0 else "aa481b",m.opacity))
		a.draw_line(barb,pos,Color("fff8ae",m.opacity),1.6)
	a.draw_line(pos-axis*37.,pos,Color("fffce0",m.opacity),2.)
