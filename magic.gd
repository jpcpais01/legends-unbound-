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
	for f in a.effects:
		var t = 1.-f.t/f.life
		match f.kind:
			"rush","spear": rush(a,actors,f,t)
			"frost": frost(a,actors,f,t)
			"cyclone": cyclone(a,actors,f,t)
			"solar","tide","storm": ritual(a,actors,f,t)
			"thunder":
				var intensity = (1.-t)*(.81+.19*cos(t*31.))
				light(f.p,PLASMA,128.,48.,intensity)
				stamp(a,"scar",f.p,0,Vector2.ONE,0.,intensity)
				queue(actors,"thunder",f.p,0.,int(t*9.),Vector2(1.,2.2),0.,intensity)
			"rupture":
				stamp(a,"scorch",f.p,0,Vector2.ONE*(f.extra/58.),0.,1.-t)
				light(f.p,a.RED,f.extra*1.35,12.,1.-t)
			"impact": light(f.p+Vector2(0,46),f.c,95.,46.,(1.-t)*.62)
	for s in a.shots: projectile(a,actors,s)
	a.ground.material.set_shader_parameter("wave",wave)
	a.ground.material.set_shader_parameter("wave_color",wave_color)
	a.ground.material.set_shader_parameter("ground_at",a.ground.position)
	a.ground.material.set_shader_parameter("ground_scale",a.ground.scale)
	for mat in [a.material,a.ground.material]:
		mat.set_shader_parameter("lamp_count",count)
		if count:
			mat.set_shader_parameter("lamps",lamps)
			mat.set_shader_parameter("hues",hues)

func rush(a,actors,f,t):
	var v = Vector2.from_angle(f.extra[0])
	var fire = f.kind=="rush"
	var r = f.extra[1]
	var head = minf(1.,t*5.2)*r
	var c = FIRE if fire else GALE
	var fade = 1.-smoothstep(.15,.43,t)
	for i in 7:
		var age = t-i*.023
		if age<=0.: continue
		var point = f.p+v*(i*28.+9.)+v.orthogonal()*sin(i*4.4)*7.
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
		var p = f.p+v*Vector2(158.,112.)*(1.+.12*sin(i*7.1))
		var age = t-.076*(1.-cos(angle-f.extra))
		if age<=0.: continue
		var height = smoothstep(0.,.14,age)*(1.-smoothstep(.5,.82,age))
		var opacity = 1.-smoothstep(.48,.78,age)
		var z = (.76+.19*sin(i*14.)+.22*cos(angle-f.extra))*(1.-.33*maxf(0.,v.y))
		stamp(a,"crack",p,0,Vector2.ONE*z,0.,1.-t)
		a.shadow(p,24.*z*height)
		stamp(a,"ice",p,i,Vector2(z,-z*height*.35),-.38,opacity*.34,Color("111728"))
		if i%3==0: light(p,FROST,149.,38.,height*.93)
		queue(actors,"ice",p,0.,i,Vector2(z,z*height),0.,opacity)
		if age>.46:
			queue(actors,"shock",p,31.*z,(age-.46)*27,Vector2.ONE*z,0.,opacity)
	if t<.34:
		stamp(a,"cleave",f.p-Vector2(0,40),t*21,Vector2.ONE*1.78,f.extra-.47+t*4.,1.-smoothstep(.12,.34,t))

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
		var center = f.p-Vector2(0,height)
		var depth = Vector2(f.p.x,point.y)
		actors.append({"k":-3,"p":depth,"center":center,"rot":angle,"z":z,"frame":int(t*17)+i,"opacity":fade})
		light(point,FIRE,126.,height,.84*fade)
		stamp(a,"scorch",point,0,Vector2(.59,.43),0.,.57*fade)
		for j in 8:
			var arc = angle-.22*j
			var foot = f.p+Vector2.from_angle(arc)*Vector2(102.,58.)*z
			var size = .19+.13*cos(j*2.4+t*19.)
			queue(actors,"flame",foot,height*.52,int(t*21)+j,Vector2(size,size),0.,fade*.87)

func orbit(a,m):
	var plane = Transform2D(0.,Vector2(1.,.57),0.,m.center.round())
	a.draw_set_transform_matrix(plane.rotated_local(m.rot).scaled_local(Vector2(m.z,-m.z)))
	var rects = frames.spin[m.frame%6]
	a.draw_texture_rect_region(SHEET,rects[1],rects[0],Color(Color.WHITE,m.opacity))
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
	if s.enemy:
		key = "hex" if s.c==a.RED else "comet"
		color = s.c
	else:
		# Fan outward as the missiles leave the grip. Settle onto their
		# simulation paths before the volley reaches distant targets.
		var opening = 1.-smoothstep(.07,.24,age)
		var stagger = 14. if absi(s.lane)%2 else 0.
		p += v*((33. if arrow else 49.)-stagger)*opening
		p -= v.orthogonal()*s.lane*4.*opening
	var lift = 38.+17.*maxf(0.,1.-age/.16)
	var scale = .68 if s.enemy else (.8 if arrow else .73)
	if not s.enemy:
		for j in 3:
			var u = fposmod(age*7.+j*.33+s.lane*.43,1.)
			var trail = p-v*(18.+u*72.)+v.orthogonal()*sin(u*7.+j)*6.
			queue(actors,"flash" if arrow else "burst",trail,lift,1,Vector2.ONE*(.24-.14*u),v.angle(),1.-u)
	light(p,color,76.,lift,.51 if s.enemy else .56)
	a.shadow(p,8. if arrow else 12.)
	queue(actors,key,p,lift,int(age*23)+s.lane,Vector2.ONE*scale,v.angle())

func charge(a,hand,u):
	var key = ["flash","shock","shock","flash","burst","flash"][a.attack_weapon]
	if a.action==2: key = ["flash","shock","burst"][a.attack_cape]
	var c = {"flash":GOLD,"shock":FROST,"burst":PLASMA}[key]
	a.halo(hand,c,13.+17.*u,.52)
	if a.action or a.attack_weapon==4:
		for i in 5:
			var pos = hand+Vector2.from_angle(i*TAU/5.+u)*(36.-u*31.)
			stamp(a,key,pos,1,Vector2.ONE*u*.26)

func overlay(a,f):
	var fade = f.t/f.life
	var t = 1.-fade
	match f.kind:
		"spark":
			var size = maxf(1.,roundf(f.extra*.58*fade))
			a.draw_rect(Rect2(f.p.round(),Vector2(size,size+1)),Color(f.c,minf(1.,fade*2.)))
		"impact":
			var key = "flash"
			if f.c==a.VIOLET: key = "burst"
			elif f.c.b>f.c.r: key = "shock"
			var size = 1.27 if f.extra[1] else .92
			a.halo(f.p,f.c,46.*size,.46*fade)
			stamp(a,key,f.p,t*8,Vector2.ONE*size,f.extra[0],minf(1.,fade*3.))
		"slash":
			var signum = 1. if f.extra[2]==1 else -1.
			var rot = f.extra[0]+signum*(-.44+1.67*(1.-pow(fade,3)))
			var scale = f.extra[1]/101.*(.96+t*.22)
			var key = "rend" if f.c==a.RED else ("cleave" if f.c==a.ICE else "slash")
			stamp(a,key,f.p,t*6,Vector2(scale,scale*signum),rot,1.-smoothstep(.46,1.,t))
		"pierce":
			var v = Vector2.from_angle(f.extra[0])
			var reach = f.extra[1]*(1.11-.27*fade*fade)
			stamp(a,"pierce",f.p+v*reach,t*6,Vector2(reach/104.,.84),f.extra[0],minf(1.,fade*2.))
		"claw":
			for i in [-1,0,1]:
				var v = Vector2.from_angle(f.extra+.88)
				var p = f.p+v.orthogonal()*i*9.+v*(41.-78.*fade*fade)
				stamp(a,"hex",p,t*6,Vector2(.59,.22),v.angle(),fade)
		"echo":
			var pose = a.hero_pose(a.direction_index(f.extra[0]),f.extra[1],f.extra[2])
			var e = a.gear.equipped
			for layer in [6+e[2],e[3],3+e[1],9+e[4]]:
				a.piece(pose*11+layer,f.p,1.,Color(.64,1.42,1.95,fade*.36))
