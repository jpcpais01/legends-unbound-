extends RefCounted

# Every sprite is registered at its contact point in world coordinates.
# Ground markings draw first. Raised sprites enter the same depth sort as creatures.
const SHEET = preload("res://art/magic.png")
const FIRE = Color("ff6414")
const FROST = Color("40cfff")
const PLASMA = Color("a544ff")
const SURF = Color("1df6bf")
const GALE = Color("38fff3")
const GOLD = Color("ffb22e")
var frames = {}
var lamps = PackedVector4Array()
var hues = PackedVector4Array()
var count = 0
var wave = Vector4.ZERO
var wave_color = Vector3.ZERO

func _init():
	lamps.resize(4)
	hues.resize(4)
	var metadata = JSON.parse_string(FileAccess.get_file_as_string("res://art/magic.json"))
	for key in metadata:
		frames[key] = []
		for b in metadata[key]:
			var size = Vector2(b[2],b[3])
			frames[key].append([Rect2(Vector2(b[0],b[1]),size),Rect2(Vector2(b[4],b[5]),size)])

func light(p,c,r,height,strength):
	if strength<.03: return
	var id = count
	if count==4:
		id = 0
		for i in range(1,4):
			if hues[i].w<hues[id].w: id=i
		if hues[id].w>=strength: return
	else:
		count+=1
	lamps[id]=Vector4(p.x,p.y,1./r,height)
	hues[id]=Vector4(c.r,c.g,c.b,strength)

func stamp(a,key,p,index=0,size=Vector2.ONE,rotation=0.,alpha=1.,tint=Color.WHITE):
	if alpha<.01 or absf(size.x*size.y)<.001: return
	var sequence = frames[key]
	var rects = sequence[posmod(int(index),sequence.size())]
	a.draw_set_transform(p.round(),rotation,size)
	a.draw_texture_rect_region(SHEET,rects[1],rects[0],Color(tint,alpha))
	a.draw_set_transform(Vector2.ZERO)

func queue(actors,key,feet,raise,index,size,rot=0.,alpha=1.):
	if alpha>.015:
		actors.append({"k":-2,"p":feet,"key":key,"raise":raise,"frame":index,"size":size,"rot":rot,"opacity":alpha})

func paint(a,m):
	var pos = m.p-Vector2(0,m.raise)
	match m.key:
		"guard","ward": lancet(a,m,pos)
		"briar": shoot(a,pos,m.frame,m.size.x,m.opacity)
		_: stamp(a,m.key,pos,m.frame,m.size,m.rot,m.opacity)

func ground_pass(a,actors):
	count = 0
	wave = Vector4.ZERO
	if a.ward_time>0. and a.guard_flash<=0.: ward(a,actors,a.ward_time,2.45,false)
	# Roots stay wrapped around ankles while the actual snare lasts.
	# Check only visible actors already in the depth list.
	for index in actors.size():
		var target = actors[index]
		if target.k<0 or target.slow<=0. or not target.get("bound",false): continue
		var growth = smoothstep(0.,.31,target.slow)
		if growth>.02:
			queue(actors,"briar",target.p+Vector2.DOWN*9.,0.,target.seed,Vector2.ONE*growth,0.,.95*growth)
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
			"drain":
				for i in 5:
					var u = clampf(t*1.35-i*.08,0.,1.)
					var p = f.p.lerp(f.extra,u)
					queue(actors,"wound",p,42.+sin(u*PI)*(42.+7*i),2,Vector2.ONE*.42,0.,sin(u*PI))
				light(f.p.lerp(f.extra,t),f.c,120.,50.,sin(PI*t))
			"arc": chain(actors,f,t)
			"solar_spark":
				queue(actors,"flash",f.p,36.,t*6,Vector2.ONE*1.5,0.,1.-t)
				light(f.p,GOLD,95.,36.,1.-t)
			"thunder":
				var intensity = (1.-t)*(.81+.19*cos(t*31.))
				light(f.p,FROST if f.c==a.ICE else PLASMA,128.,48.,intensity)
				if a.world.wet(f.p): splash(a,f.p,t,1.3,true)
				else: stamp(a,"scar",f.p,0,Vector2.ONE,0.,intensity)
				queue(actors,"thunder",f.p,0.,int(t*9.),Vector2(1.,2.2),0.,intensity)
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
	for s in a.shots: projectile(a,actors,s)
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
	var points = [left,right,end,start]
	# Separate triangles stay valid during foreshortening and reversal.
	for indices in [[0,1,2],[0,2,3]]:
		var v = PackedVector2Array()
		var colors = PackedColorArray()
		for i in indices:
			v.append(points[i])
			colors.append(core if i<2 else rim)
		if absf((v[1]-v[0]).cross(v[2]-v[0]))>.1:
			a.draw_polygon(v,colors)
	a.draw_line(start,end,Color(color,.68*u),2.6,true)
	a.draw_line(start,end,Color("fffbea",.93*u),1.1,true)
	a.draw_line(start.lerp(left,.36),end.lerp(right,.36),Color(color,.56*u*u),1.,true)

func field(a,actors,f,t):
	var gravity = f.kind in ["well","collapse"]
	var bursting = f.kind in ["collapse","eruption"]
	var fade = 1.-smoothstep(.42,1.,t) if bursting else .4+.6*t
	var radius = f.extra*((.13+.87*t) if bursting else (1.-.86*t if gravity else 1.))
	if gravity and not bursting:
		# Broken arcs spiral inward before the delayed strike. Displaced
		# chips rise away from their shadows and accelerate into the well.
		for i in 6:
			var path = PackedVector2Array()
			for j in 11:
				var u = minf(1.,t+.019*j)
				var axis = Vector2.from_angle(i*TAU/6.+u*u*3.)
				path.append(f.p+axis*Vector2(1.,.57)*f.extra*(1.-u))
			var toe = path[-1]
			var elevation = 43.*sin(PI*t)
			var pos = toe-Vector2.DOWN*elevation
			a.draw_polyline(path,Color("d4a9ff",fade*.6),1.25)
			a.diamond(toe,4.,Color("171027",fade*.56))
			a.diamond(pos,4.,Color("261b39",fade))
			a.draw_line(pos+Vector2.LEFT*4.,pos+Vector2.UP*4.,Color("fce3ff",fade),2.)
	light(f.p,f.c,f.extra*1.45,22.,fade)
	stamp(a,"rift" if gravity else "crown",f.p,t*16,Vector2(1.,.57)*radius/123.,0.,fade)
	for i in 12:
		var v = Vector2.from_angle(i*TAU/12.+t*(2. if gravity else .28))
		var p = f.p+v*Vector2(1.,.57)*radius
		if not gravity and a.world.wet(p):
			if bursting and i%2==0: splash(a,p,t,.79,true)
			continue
		var z = .6+.35*sin(i*13.4)
		if bursting:
			# Vent the far side first and keep the near flames below
			# the target's shoulders so its next attack stays readable.
			var near = smoothstep(-.4,.7,v.y)
			var scale = Vector2(.88,1.-.39*near)*z
			var lift = (39. if gravity else 17.-12.*near)*sin(t*PI)*z
			queue(actors,"burst" if gravity else "flame",p,lift,t*19+i,scale,0.,fade*(1.-.26*near))
		else:
			queue(actors,"burst" if gravity else "flash",p,z*28.*t,1,Vector2.ONE*.39,0.,fade)

# Each ward is an open lancet with a gilded spine. Sort each by its
# own foot so the far arches pass behind the hero's shoulders.
func ward(a,actors,life,duration,gold):
	var age = duration-life
	var growth = 1.-pow(1.-clampf(age*5.8,0.,1.),3.)
	var fade = smoothstep(0.,.26,life)*(.82+.18*(1.-growth))
	var distance = 48.+growth*13. + (growth*22. if gold else 0.)
	var color = GOLD if gold else Color("ad94ff")
	light(a.hero,color,141.,52.,(.21+.55*exp(-age*6.))*fade)
	for j in 6:
		var angle = j*TAU/6.+age*1.63
		var point = a.hero+Vector2.from_angle(angle)*Vector2(1.,.51)*distance
		var width = 15.*(.25+.75*absf(sin(angle)))
		var lift = 22.+4.*sin(4.*age+2.*angle)
		var height = (44.+12.*growth)*(1. if gold else .88)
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
	a.draw_colored_polygon(rim.slice(0,8),Color(light_color,.10*m.opacity))
	a.draw_polyline(rim,Color("2a1e4c",m.opacity*.5),3.7)
	a.draw_polyline(rim,edge,1.55)
	a.draw_line(center-y*.28,center+y*.29,gold,1.)
	a.draw_line(center-x*.56,center+x*.56,gold,1.)
	a.diamond(center,3.,gold)
	a.diamond(base+y,2.,Color(Color.WHITE,m.opacity))

# A pair of tapering stems twist around the target. Each leaf catches
# light along one edge, leaving the center open for the actor silhouette.
func shoot(a,p,seed,growth,fade):
	var lean = 7.*sin(seed)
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
			a.draw_colored_polygon(PackedVector2Array([q,mid+Vector2.UP*4.*growth,tip,mid+Vector2.DOWN*3.*growth]),Color("51d988",fade))
			a.draw_line(q,tip,Color("ebef9a",fade),1.)

func bind(a,actors,f,t):
	var fade = 1.-smoothstep(.59,1.,t)
	var extent = f.extra*(.08+.83*(1.-pow(1.-t,4)))
	for j in 9:
		var path = PackedVector2Array()
		var angle = j*TAU/9.
		var length = extent*(.86+.13*cos(j*13.))
		for i in 14:
			var u = i/13.
			var v = Vector2.from_angle(angle+.31*sin(u*5.)+.047*sin(u*15.+j))
			var point = f.p+v*Vector2(1.,.57)*(length*u)
			if not a.world.walkable(point): break
			path.append(point)
		if path.size()<4: continue
		var root = path[-1]
		var growth = smoothstep(.05,.4,t)*(1.-smoothstep(.7,1.,t))
		a.draw_polyline(path,Color("19322e",fade*.86),5.)
		a.draw_polyline(path,Color("3b9955",fade),3.)
		a.draw_polyline(path,Color("80f8a6",fade*.76),1.5)
		if growth>.02:
			for i in range(2,path.size()-1,2):
				var rootlet = path[i]
				var bud = Vector2.from_angle((path[i+1]-rootlet).angle()).rotated(1.13*sin(i*1.5+j*3.))+Vector2.UP*.34
				var tip = rootlet+bud*(9.+3.*sin(i*4.))*growth
				var ridge = rootlet.lerp(tip,.42)
				var w = bud.orthogonal()*3.*growth
				a.draw_colored_polygon(PackedVector2Array([rootlet,ridge-w,tip,ridge+w]),Color("79dc71",fade))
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
		# Broken arcs sweep outward as hostile projectiles are dispelled.
		a.draw_set_transform(f.p,0.,Vector2(1.,.57))
		for i in 8:
			var angle = i*TAU/8.-t*.52
			a.draw_arc(Vector2.ZERO,r,angle,angle+.68,21,Color(f.c,fade*.65),2.)
			a.draw_arc(Vector2.ZERO,r-6.,angle+.17,angle+.54,11,Color("ffe7bb",fade*.83),1.)
			a.diamond(Vector2.from_angle(angle-.05)*r,5.,Color("ffefc3",fade))
		a.draw_set_transform(Vector2.ZERO)

func rush(a,actors,f,t):
	var v = Vector2.from_angle(f.extra[0])
	var fire = f.kind=="rush"
	var r = f.extra[1]
	var head = minf(1.,t*5.2)*r
	var c = FIRE if fire else GALE
	var fade = 1.-smoothstep(.15,.43,t)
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
			var height = size*(.68+.21*cos(i*2.)+.07*i)
			queue(actors,"flame",point,0.,int(age*21)+i*4,Vector2(.87,height),0.,minf(1.,size*2.))
		elif i%2 and age<.47:
			queue(actors,"bolt",point,0.,int(age*18)+i,Vector2(.8,2.1+.05*i),0.,1.-smoothstep(.13,.47,age))
	if fade>.02:
		var tip = f.p+v*head
		queue(actors,"blaze" if fire else "pierce",tip,44.,t*18,Vector2(1.92,1.56),f.extra[0],fade)

func frost(a,actors,f,t):
	for i in 11:
		var angle = f.extra+i*TAU/11.
		var v = Vector2.from_angle(angle)
		var p = f.p+v*Vector2(158.,112.)*(.72 if f.kind=="bloom" else 1.)*(1.+.12*sin(i*7.1))
		if not a.world.clear_line(f.p,p): continue
		var age = t-.076*(1.-cos(angle-f.extra))
		if age<=0.: continue
		var height = smoothstep(0.,.14,age)*(1.-smoothstep(.5,.82,age))
		var opacity = 1.-smoothstep(.48,.78,age)
		if a.world.wet(p): splash(a,p,age*1.9,.86,false)
		var z = (.76+.19*sin(i*14.)+.22*cos(angle-f.extra))*(1.-.33*maxf(0.,v.y))
		stamp(a,"crack",p,0,Vector2.ONE*z,0.,1.-t)
		a.shadow(p,24.*z*height)
		var ice = frames.ice[i%frames.ice.size()]
		a.draw_set_transform_matrix(a.shadow_plane(p).scaled_local(Vector2(z,z*height)))
		a.draw_texture_rect_region(SHEET,ice[1],ice[0],Color("101328",opacity*.42))
		a.draw_set_transform(Vector2.ZERO)
		if i%3==0: light(p,FROST,149.,38.,height*.64)
		queue(actors,"ice",p,0.,i,Vector2(z,z*height),0.,opacity)
		if age>.46:
			queue(actors,"shock",p,31.*z,(age-.46)*27,Vector2.ONE*z,0.,opacity)
	if t<.34 and f.kind=="frost":
		sweep(actors,"cleave",f.p,40.,f.extra-.47+t*4.,1.78,1.,t*21,1.-smoothstep(.12,.34,t))

func cyclone(a,actors,f,t):
	var scale = .68+.92*sin(PI*t)
	var fade = 1.-smoothstep(.56,1.,t)
	for i in 3:
		var angle = f.extra+i*TAU/3.-t*8.
		var v = Vector2.from_angle(angle)
		var point = f.p+v*Vector2(102.,68.)*scale
		var z = scale*(1.12-i*.18)
		# Flatten the orbit while the ribbons climb past each other.
		var height = 6.+t*40.+i*18.
		sweep(actors,"spin",f.p,height,angle,z,-1.,int(t*17)+i,fade)
		light(point,FIRE,126.,height,.84*fade)
		if a.world.wet(point): splash(a,point,t,1.12,true)
		elif a.world.walkable(point): stamp(a,"scorch",point,0,Vector2(.59,.43),0.,.57*fade)
		for j in 8:
			var arc = angle-.22*j
			var foot = f.p+Vector2.from_angle(arc)*Vector2(102.,58.)*z
			var size = .19+.13*cos(j*2.4+t*19.)
			queue(actors,"flame",foot,height*.52,int(t*21)+j,Vector2(size,size),0.,fade*.87)

# Split a curved sweep into adjacent strips along the painted arc. Sort
# each by the floor underneath it so a single stroke wraps around actors.
func sweep(actors,key,center,height,angle,scale,side,frame,opacity):
	if opacity<.015: return
	var sheet = frames[key]
	var rects = sheet[int(frame)%sheet.size()]
	var flatten = .57 if key=="spin" else .78
	var plane = Transform2D(0.,Vector2(1.,flatten),0.,center.round())
	plane = plane.rotated_local(angle).scaled_local(Vector2(scale,scale*side))
	var raised = plane.translated(Vector2.UP*height)
	for y in range(0,int(rects[0].size.y),12):
		var length = minf(12.,rects[0].size.y-y)
		var local_y = rects[1].position.y+y+.5*length
		var point = plane*Vector2(sqrt(maxf(0.,94.*94.-local_y*local_y)),local_y)
		var size = Vector2(rects[0].size.x,length)
		actors.append({"k":-3,"p":point,"pose":raised,"opacity":opacity,
			"src":Rect2(rects[0].position+Vector2(0,y),size),
			"dst":Rect2(rects[1].position+Vector2(0,y),size)})

func ribbon(a,m):
	a.draw_set_transform_matrix(m.pose)
	a.draw_texture_rect_region(SHEET,m.dst,m.src,Color(Color.WHITE,m.opacity))
	a.draw_set_transform(Vector2.ZERO)

func ritual(a,actors,f,t):
	var solar = f.kind=="solar"
	var tidal = f.kind=="tide"
	var c = GOLD if solar else (SURF if tidal else PLASMA)
	var fade = 1.-smoothstep(.53,1.,t)
	var r = f.extra*(.18+.72*(1.-pow(1.-t,4)))
	wave = Vector4(f.p.x,f.p.y,r*.91,fade*.91)
	wave_color = Vector3(c.r,c.g,c.b)
	var plane = Transform2D(0.,Vector2(1.,.57),0.,f.p.round())
	var key = "crown" if solar else ("foam" if tidal else "rift")
	var tilt = t*(-.46 if solar else (1.7 if tidal else -1.88))
	a.draw_set_transform_matrix(plane.rotated_local(tilt).scaled_local(Vector2.ONE*r/123.))
	var rects = frames[key][int(t*16)%frames[key].size()]
	a.draw_texture_rect_region(SHEET,rects[1],rects[0],Color(Color.WHITE,fade*.9))
	a.draw_set_transform(Vector2.ZERO)
	light(f.p,c,r*.76+45.,41.,.45*fade)
	if tidal:
		var scale = Vector2.ONE*r/148.
		for side in [-1,1]:
			var depth = side*r*.42
			queue(actors,"surf" if side==1 else "swell",f.p+Vector2(0,depth),depth,t*18,scale,0.,fade)
	if solar:
		for j in 17:
			var spot = f.p+Vector2.from_angle(j*TAU/17.)*Vector2(1.,.57)*r*.91
			if not a.world.walkable(spot): continue
			if a.world.wet(spot):
				splash(a,spot,t,1.4,true)
				continue
			var ignition = smoothstep(.08,.27,t)
			var z = (.25+.21*absf(sin(j*2.7)))*ignition
			queue(actors,"flame",spot,0.,int(t*26)+j*9,Vector2(.94,z),0.,fade*.79*ignition)
	for i in 12:
		var angle = i*TAU/12.+tilt
		var v = Vector2.from_angle(angle)
		var point = f.p+v*Vector2(1.,.57)*r*.9
		if i%4==0: light(point,c,149.,45.,fade*.73)
		if solar:
			if not a.world.walkable(point) or a.world.wet(point): continue
			var size = (.73+.27*cos(i*2.39))*(1.-smoothstep(.24,.91,t))
			if t>.04 and size>.04:
				var scale = Vector2(.64+.17*sin(i*7.),size*smoothstep(.04,.19,t))
				queue(actors,"flame",point,0.,int(t*21)+i*7,scale,0.,fade)
			queue(actors,"flash",point,0.,int(t*11)+i%2,Vector2.ONE*.74,0.,fade)
		elif tidal:
			var mote = a.hero+v*Vector2(41.,20.)
			var lift = fposmod(t+i*.37,1.)
			queue(actors,"shock",mote,lift*137.,1,Vector2.ONE*.28,0.,fade)
		elif i%3==0:
			queue(actors,"burst",point,16.+32.*sin(t*PI),1,Vector2.ONE*.49,0.,fade)

func projectile(a,actors,s):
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
	var travel = age*s.v.length()
	var size = Vector2(minf(scale,.074+travel/98.),scale)
	if not s.enemy and travel>20.:
		for j in 3:
			var u = fposmod(age*7.+j*.33+s.lane*.43,1.)
			var trail = p-v*minf(travel,18.+u*72.)+v.orthogonal()*sin(u*7.+j)*6.
			queue(actors,"flash" if arrow else ("shock" if color==FROST else "burst"),trail,lift,1,Vector2.ONE*(.24-.14*u),v.angle(),1.-u)
	light(p,color,76.,lift,.51 if s.enemy else .56)
	# Keep the moving silhouette on the floor below the raised missile.
	var shade = frames[key][posmod(int(age*23)+s.lane,frames[key].size())]
	var offset = Vector2(.38,.38)
	# As the projectile crosses a ford, the moving light stretches
	# across its ripples in short horizontal glints.
	if a.world.wet(p):
		for i in 4:
			var q = p+Vector2(4.*sin(a.clock*19.+i*2.1),i*5.)
			var span = Vector2(9.-i,0)
			a.draw_line(q-span,q+span,Color(color,.5-.09*i),2.)
	a.draw_set_transform(p+offset*lift,v.angle(),size)
	a.draw_texture_rect_region(SHEET,shade[1],shade[0],Color("081026",.33))
	a.draw_set_transform(Vector2.ZERO)
	queue(actors,key,p,lift,int(age*23)+s.lane,size,v.angle())

func affinity(a):
	if a.action==2: return [GOLD,SURF,PLASMA,Color("79f4aa"),Color("c89bff")][a.attack_cape]
	if a.action==1: return [FIRE,FROST,GALE,FIRE,PLASMA,GOLD,a.RED,FIRE,GALE,PLASMA,FROST,GOLD][a.attack_item]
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
			var pos = hand+Vector2.from_angle(i*TAU/5.+u)*(36.-u*31.)
			stamp(a,key,pos,1,Vector2.ONE*u*.26)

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
		a.draw_colored_polygon(chip,Color(base,fade))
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
func chain(actors,f,t):
	var delta = f.extra-f.p
	if delta.length_squared()<1.: return
	var phase = floorf(t*6.)
	var n = delta.normalized().orthogonal()
	var path = PackedVector2Array()
	var steps = clampi(int(delta.length()/10.),7,25)
	for i in steps+1:
		var u = float(i)/steps
		var jitter = sin(i*8.46+phase*2.7)+.63*sin(i*2.29-phase)
		var point = f.p+delta*u+n*jitter*sin(PI*u)*minf(13.,delta.length()*.11)-Vector2(0,49)
		path.append(point)
		if i%6==3 and i+2<steps and t<.67:
			var dir = n.rotated(.23+.35*jitter)*(-1. if jitter<0. else 1.)
			var fork = PackedVector2Array([point,point+dir*11.,point+dir*15.+n.orthogonal()*7.,point+dir*25.])
			actors.append({"k":-6,"p":point+Vector2(0,49),"path":fork,"fade":.42*(1.-t/.67)})
	var intensity = (1.-t)*(.88+.12*cos(t*34.))
	actors.append({"k":-6,"p":f.p.lerp(f.extra,.5),"path":path,"fade":intensity})
	light(f.p.lerp(f.extra,.5),GALE,153.,49.,intensity)

func contact(a,f):
	var fade = f.t/f.life
	var t = 1.-fade
	match f.kind:
		"spark":
			var size = maxf(1.,roundf(f.extra*.58*fade))
			var point = f.p+Vector2.DOWN*270.*pow(t*f.life,2)
			var motion = (f.v+Vector2.DOWN*540.*t*f.life)*.033*fade
			a.draw_line(point-motion,point,Color(f.c,minf(1.,fade*2.)),size)
		"impact":
			splinters(a,f,t)
			var key = "flash"
			if f.c==a.VIOLET: key = "burst"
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
			a.cast_piece(stamp_rect,f.p,Color(.64,1.42,1.95,fade*.36))
