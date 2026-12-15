extends RefCounted

# Local coordinates match the carved courses and glass in tools/heliostat.py.
const GOLD = Color("ffc055")
const SUN = Color("fff7c4")
const SKY = Color("b0fff6")
const WATER = Color("55ddd4")
const FACE = Transform2D(Vector2(.94,-.29),Vector2.DOWN,Vector2(0,-105))

static func light(a,m,opacity):
	if opacity <= .01: return
	var frame = Transform2D(0.,m.p).scaled_local(Vector2.ONE*m.scale)
	var t = a.clock+.013*m.p.x+.027*m.p.y
	a.draw_set_transform_matrix(frame)
	match m.name:
		"mirror":
			var age = a.clock-a.ring_times.get(m.p,-100.)
			_mirror(a,frame,t,opacity,m.p in a.world.lit,age)
		"basin":
			_basin(a,t,opacity)
			if not a.gear.reduced_motion: _doves(a,m,t,opacity)
		"lamp":
			_lamp(a,frame,t,opacity)
	a.draw_set_transform(Vector2.ZERO)


static func _gleam(a,p:Vector2,r:float,c:Color,alpha:float):
	if r<.6: return
	a.halo(p,c,r*2.7,.58*alpha)
	a.draw_line(p-Vector2(0,r),p+Vector2(0,r),Color(c,.93*alpha),1.)
	a.draw_line(p-Vector2(r*.71,0),p+Vector2(r*.71,0),Color(c,.93*alpha),1.)
	a.diamond(p,minf(r*.29,3.8),Color(Color.WHITE,alpha))


static func _mirror(a,frame:Transform2D,t:float,alpha:float,lit:bool,age:float):
	var center = FACE.origin
	var breath = .5+.5*sin(2.4*t)
	var flash = maxf(0.,1.-age*.64) if lit and age>=0. else 0.
	var c = GOLD if lit else SKY
	a.halo(center,c,98.,alpha*((.54 if lit else .16)+.09*breath))
	if flash>0.:
		# A column of sunlight spills out onto the street as the mirror turns.
		var tail = center+Vector2(-128,-290)
		for j in 3:
			var width = 8.+j*14.
			var spread = Vector2(width,0)
			var points = PackedVector2Array([tail-spread,tail+spread,center+spread*.32,center-spread*.32])
			a.draw_colored_polygon(points,Color(SUN,flash*alpha*.25))
		a.halo(center,SUN,176.,alpha*flash)
	if lit:
		for i in 7:
			var u = fposmod(t*.29+i*.381,1.)
			var offset = Vector2(48.*sin(i*7.+t*.73),43.-127.*u)
			var glow = sin(u*PI)*alpha
			a.halo(center+offset,GOLD,11.,.53*glow)
			a.diamond(center+offset,1.6,Color(SUN,glow))
	a.draw_set_transform_matrix(frame*FACE)
	if lit:
		a.draw_circle(Vector2.ZERO,31.,Color("ff9938",.54*alpha))
		for j in 3:
			var angle = 2.*PI*j/3.+t*.63
			a.draw_arc(Vector2.ZERO,29.,angle,angle+1.6,18,Color(SUN,.78*alpha),1.25)
			a.diamond(Vector2.from_angle(angle)*29.,1.9,Color(SUN,alpha))
		a.halo(Vector2.ZERO,SUN,39.,(.72+.14*breath)*alpha)
		_gleam(a,Vector2.ZERO,9.+breath*5.,SUN,alpha)
		if flash>0.:
			a.draw_arc(Vector2.ZERO,35.+(1.-flash)*62.,0.,TAU,68,Color(SUN,flash*alpha),2.)
			for j in 12:
				var ray = Vector2.from_angle(j*TAU/12.)
				a.draw_line(ray*17.,ray*(65.+flash*(21.+17.*(j%2))),Color(SUN,flash*.9*alpha),1.5)
	else:
		# The reflected sky moves across the polished disc, clipped at both ends.
		var sweep = fposmod(t*.29,1.)*128.-64.
		var normal = Vector2(.76,.65)
		for band in [0.,5.]:
			var d = sweep+band
			if absf(d)>=30.: continue
			var span = normal.orthogonal()*sqrt(900.-d*d)
			a.draw_line(normal*d-span,normal*d+span,Color(SKY,.52*alpha),3. if band==0. else 1.)
		_gleam(a,Vector2.ZERO,4.+breath*6.,SKY,alpha)
	for j in 2:
		var q = -2.1+j*PI/3.
		_gleam(a,Vector2.from_angle(q)*43.,pow(maxf(0.,sin(t*1.84+j*3.)),5.)*10.,SUN,alpha)


static func _lamp(a,frame:Transform2D,t:float,alpha:float):
	var flame = .7+.07*sin(8.*t)+.034*sin(19.*t)+.056*sin(3.*t)
	var p = Vector2(0,-99)
	a.halo(p,Color("ff9c34"),79.,flame*alpha)
	a.halo(p+Vector2(-5,1.7*sin(t*4.)),SUN,25.,flame*alpha)
	for i in 2:
		var q = t*2.3+i*PI
		var offset = Vector2(cos(q)*30.+sin(q*3.5)*5.,sin(q*1.6)*11.)
		a.diamond(p+offset,1.45,Color(SUN,alpha*(.54+.35*sin(t*17.+i))))
	a.draw_set_transform_matrix(frame.scaled_local(Vector2(1.,.69)))
	a.halo(Vector2.ZERO,GOLD,75.,flame*alpha*.46)


static func _point(q:float,r:float,h:float) -> Vector2:
	var u = r*cos(q)
	var v = r*sin(q)
	return Vector2(u+.8125*v,-.625*u+.75*v-h)


# The streams leave each spout horizontally, then accelerate under gravity.
static func _stream(a,start:Vector2,end:Vector2,lift:float,t:float,alpha:float):
	var path = PackedVector2Array()
	for i in 11:
		var u = i*.1
		path.append(start.lerp(end,u)-Vector2(0,lift*u*(1.-u)))
	a.draw_polyline(path,Color("104e6c",alpha*.6),4.)
	a.draw_polyline(path,Color(WATER,alpha*.94),2.6)
	a.draw_polyline(path,Color(SKY,alpha*.77),1.)
	for i in 4:
		var u = fposmod(t+i*.25,1.)
		var p = start.lerp(end,u)-Vector2(0,lift*u*(1.-u))
		var tangent = (end-start)-Vector2(0,lift*(1.-2.*u))
		a.draw_line(p,p+tangent*.057,Color(Color.WHITE,alpha*.93),1.55)
	a.halo(end,SKY,14.,alpha*.63)
	for i in 3:
		var u = fposmod(t*.67+i*.37,1.)
		var offset = Vector2((i-1)*u*9.,-21.*u*(1.-u))
		a.diamond(end+offset,1.5,Color(SKY,alpha*(1.-u)))
	var phase = fposmod(.73*t,1.)
	for j in 2:
		var ripple = PackedVector2Array()
		for i in 9:
			var q = j*PI+i*.29+phase
			ripple.append(end+_point(q,1.+phase*9.,0.))
		a.draw_polyline(ripple,Color(SKY,(1.-phase)*alpha),1.4)


static func _basin(a,t:float,alpha:float):
	# A broken sun path on the near side of the water.
	for i in 14:
		var u = t*3.2+i*7.4
		var p = Vector2(sin(12.*i)*16.+2.*sin(u*.52),-4.+i*2.)
		a.draw_line(p,p+Vector2(6.+3.*sin(u),0),Color(SUN,(.22+.21*cos(u))*alpha),1.)
	for j in range(1,6):
		var q = j*TAU/8.
		_stream(a,_point(q,30.,71.),_point(q,53.,26.),58.+3.*sin(t+j),t*1.7+j*.14,alpha)
	for sign in [-1,1]:
		_stream(a,Vector2(14*sign,-109),Vector2(24*sign,-73),45.,t*2.1+sign*.2,alpha)
		_stream(a,Vector2(0,-122),Vector2(11*sign,-111),65.+7.*sin(t*2.),t*1.03+sign*.41,alpha*.87)
	_gleam(a,Vector2(0,-123),4.+sin(t*2.),SKY,alpha)

# Doves drink from the near lip, react to the approaching party and
# return only after the fountain has been quiet for a while.
static func _doves(a,m,t,opacity):
	var close = a.hero.distance_squared_to(m.p)<162.*162.
	for enemy in a.mobs:
		if enemy.awake and enemy.p.distance_squared_to(m.p)<265.*265.:
			close = true
			break
	if close:
		if not m.get("alert",false) and a.clock>=m.get("return_at",-1.):
			m.departed = a.clock
		m.return_at = a.clock+12.
	m.alert = close
	var elapsed = a.clock-m.get("departed",-1000.)
	var settling = a.clock-m.get("return_at",-1000.)
	if elapsed>1.55 and settling<0.: return
	for j in 2:
		var wait = elapsed-.135*j
		var perch = _point(1.48 if j==0 else 3.03,69.,26.)
		var side = 1. if j==0 else -1.
		var phase = t*2.15+j*2.7
		var fade = opacity*maxf(1.-smoothstep(.76,1.36,wait),smoothstep(.07,.61,settling-.25*j))
		if fade<.025: continue
		var lift = maxf(0.,wait) if settling<0. else 0.
		var step = lift*(62.+lift*85.)
		var pos = perch+Vector2(side*step,-6.-lift*124.-step*.31)
		var flap = sin(lift*25.)*smoothstep(.0,.08,lift)
		pos.y += sin(phase)*.5+flap*1.6
		if lift<.28:
			a.draw_line(perch-Vector2(7,0),perch+Vector2(6,0),Color("30253b",.73*fade),3.)
		var dip = pow(maxf(0.,cos(phase)),7.)*(1.-smoothstep(0.,.07,lift))
		var dir = side*(2.*smoothstep(.0,.115,lift)-1.)
		var head = pos+Vector2(dir*(4.4+dip*3.1),-4.8+dip*6.8)
		var tip = pos+Vector2(-dir*11.,1.+dip*2.-lift*2.)
		var ink = Color("322638",fade)
		var ivory = Color("fff3dc",fade)
		var blue = Color("8997b3",fade)
		a.draw_line(pos,tip,ink,4.)
		a.draw_line(pos,tip,blue,2.)
		a.draw_line(pos,head,ink,6.)
		a.draw_line(pos,head,ivory,4.)
		a.draw_circle(pos,5.5,ink)
		a.draw_circle(pos,4.6,ivory)
		var elbow = pos+Vector2(-3.*dir,-3.-flap*5.)
		var feather = pos+Vector2(-8.*dir,1.-flap*13.)
		a.draw_line(pos,elbow,blue,5.)
		a.draw_line(elbow,feather,blue,4.)
		a.draw_line(elbow-Vector2(0,1),feather,ivory,1.55)
		a.draw_circle(head,3.55,ink)
		a.draw_circle(head,2.77,ivory)
		a.draw_line(head+Vector2(dir*2.,1.),head+Vector2(dir*5.,1.+dip),Color(GOLD,fade),1.6)
		a.draw_circle(head+Vector2(dir,-.45),.91,ink)
