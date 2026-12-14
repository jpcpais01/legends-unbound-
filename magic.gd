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
	stamp(a,m.key,pos,m.frame,m.size,m.rot,m.opacity)

func ground_pass(a,actors):
	count = 0
	wave = Vector4.ZERO
	if a.pending and (a.action or a.attack_weapon>=4):
		var power = a.progress()/a.CONTACT
		var tint = [GOLD,SURF,PLASMA,SURF,PLASMA][a.attack_cape] if a.action==2 else [FIRE,FROST,GALE,FIRE,PLASMA,GOLD][a.attack_weapon]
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
			"arc":
				var path = PackedVector2Array()
				var delta = f.extra-f.p
				for i in 13:
					var bend = delta.normalized().orthogonal()*sin(i*12.44+t*29.)*sin(i*PI/12.)*14.
					path.append(f.p+delta*i/12.+bend-Vector2(0,49))
				actors.append({"k":-6,"p":f.p.lerp(f.extra,.5),"path":path,"fade":1.-t})
				light(f.p.lerp(f.extra,.5),GALE,153.,49.,1.-t)
			"solar_spark":
				queue(actors,"flash",f.p,36.,t*6,Vector2.ONE*1.5,0.,1.-t)
				light(f.p,GOLD,95.,36.,1.-t)
			"thunder":
				var intensity = (1.-t)*(.81+.19*cos(t*31.))
				light(f.p,PLASMA,128.,48.,intensity)
				stamp(a,"scar",f.p,0,Vector2.ONE,0.,intensity)
				queue(actors,"thunder",f.p,0.,int(t*9.),Vector2(1.,2.2),0.,intensity)
			"rupture":
				stamp(a,"scorch",f.p,0,Vector2.ONE*(f.extra/58.),0.,1.-t)
				light(f.p,a.RED,f.extra*1.35,12.,1.-t)
			"impact":
				var foot = f.p+Vector2(0,f.extra[2])
				light(foot,f.c,81.,f.extra[2],(1.-t)*.61)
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
	a.ground.material.set_shader_parameter("ground_at",a.ground.position)
	a.ground.material.set_shader_parameter("ground_scale",a.ground.scale)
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
	light(f.p,f.c,f.extra*1.45,22.,fade)
	stamp(a,"rift" if gravity else "crown",f.p,t*16,Vector2(1.,.57)*radius/123.,0.,fade)
	for i in 12:
		var v = Vector2.from_angle(i*TAU/12.+t*(2. if gravity else .28))
		var p = f.p+v*Vector2(1.,.57)*radius
		var z = .6+.35*sin(i*13.4)
		if bursting:
			queue(actors,"burst" if gravity else "flame",p,40.*sin(t*PI)*z,t*19+i,Vector2.ONE*z,0.,fade)
		else:
			queue(actors,"burst" if gravity else "flash",p,z*28.*t,1,Vector2.ONE*.39,0.,fade)

func aura(a,actors,f,t):
	var ward = f.kind=="ward"
	var r = f.extra*(.2+.65*(1.-pow(1.-t,4)))
	var fade = 1.-smoothstep(.53,1.,t)
	wave = Vector4(f.p.x,f.p.y,r,fade)
	wave_color = Vector3(f.c.r,f.c.g,f.c.b)
	light(f.p,f.c,r+38.,46.,fade*.92)
	stamp(a,"rift" if ward else "foam",f.p,t*16,Vector2(1.,.57)*r/123.,0.,fade)
	for i in 20:
		var v = Vector2.from_angle(i*TAU/20.+t)
		var point = f.p+v*Vector2(1.,.57)*r
		if ward:
			var spot = a.hero+v*Vector2(57.,31.)
			queue(actors,"burst",spot,48.+34.*sin(i*2.5+t*6.),1,Vector2.ONE*.41,0.,fade)
			queue(actors,"burst",point,32.*sin(t*PI),t*11+i,Vector2.ONE*.62,0.,fade)
		else:
			var z = sin(t*PI)*(.6+.25*sin(i*4.))
			queue(actors,"shock",point,z*61.,1,Vector2(.44,z),v.x*.53,fade)
			stamp(a,"crack",point,0,Vector2.ONE*.67,0.,fade)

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
		if not a.world.walkable(point) or (fire and a.world.wet(point)): continue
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
		var z = (.76+.19*sin(i*14.)+.22*cos(angle-f.extra))*(1.-.33*maxf(0.,v.y))
		stamp(a,"crack",p,0,Vector2.ONE*z,0.,1.-t)
		a.shadow(p,24.*z*height)
		var ice = frames.ice[i%frames.ice.size()]
		a.draw_set_transform_matrix(a.shadow_plane(p).scaled_local(Vector2(z,z*height)))
		a.draw_texture_rect_region(SHEET,ice[1],ice[0],Color("101328",opacity*.42))
		a.draw_set_transform(Vector2.ZERO)
		if i%3==0: light(p,FROST,149.,38.,height*.93)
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
		stamp(a,"scorch",point,0,Vector2(.59,.43),0.,.57*fade)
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
			var ignition = smoothstep(.08,.27,t)
			var z = (.25+.21*absf(sin(j*2.7)))*ignition
			queue(actors,"flame",spot,0.,int(t*26)+j*9,Vector2(.94,z),0.,fade*.79*ignition)
	for i in 12:
		var angle = i*TAU/12.+tilt
		var v = Vector2.from_angle(angle)
		var point = f.p+v*Vector2(1.,.57)*r*.9
		if i%4==0: light(point,c,149.,45.,fade*.73)
		if solar:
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
		key = "hex" if s.c==a.RED else "comet"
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
	var offset = Vector2(.32,.23) if a.area else Vector2(.51,.29)
	a.draw_set_transform(p+offset*lift,v.angle(),size)
	a.draw_texture_rect_region(SHEET,shade[1],shade[0],Color("081026",.33))
	a.draw_set_transform(Vector2.ZERO)
	queue(actors,key,p,lift,int(age*23)+s.lane,size,v.angle())

func charge(a,hand,u):
	var key = ["flash","shock","shock","flash","burst","flash"][a.attack_weapon]
	if a.action==2: key = ["flash","shock","burst","shock","burst"][a.attack_cape]
	var c = {"flash":GOLD,"shock":FROST,"burst":PLASMA}[key]
	a.halo(hand,c,13.+17.*u,.52)
	if a.action or a.attack_weapon==4:
		for i in 5:
			var pos = hand+Vector2.from_angle(i*TAU/5.+u)*(36.-u*31.)
			stamp(a,key,pos,1,Vector2.ONE*u*.26)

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
			var key = "flash"
			if f.c==a.VIOLET: key = "burst"
			elif f.c.b>f.c.r: key = "shock"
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
			var pose = a.hero_pose(a.direction_index(f.extra[0]),f.extra[1],f.extra[2])
			var e = a.gear.equipped
			var order = [3,1,2,4] if sin(f.extra[0])<0. else [2,3,1,4]
			var body = Transform2D(0.,f.p)
			var tint = Color(.64,1.42,1.95,fade*.36)
			for near in [false,true]:
				a.draw_arms(f.extra[3],body,e[1],tint,near)
				a.draw_hands(f.extra[3],body,e[1],tint,f.extra[4],near)
				if not near:
					for slot in order:
						a.piece(pose*a.LAYERS+a.SLOT_START[slot]+e[slot],f.p,1.,tint)
