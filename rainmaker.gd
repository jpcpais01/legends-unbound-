extends RefCounted

const SQUALL_INK=preload("res://art/squall.png")
const FLAT=Vector2(1.,.695)
const DIRECT=Vector2(1.,1./.695)
const SWOOP=0
const SALVO=1
const SQUALL=2
const SWOOP_WIDTH=67.
const RAIN_WIDTH=76.
const NAMES=["Sundering Dive","Glass Harpoons","Stormfall"]
const BLUE=Color("50ccff")
const STAR=Color("cbecff")
const FIRE=Color("ff753f")
const HAZARD=Color("ef424e")
const MARK=Color("ffcc8d")
const SHADE=Color("131531")
var a
var m
var ink=preload("res://skate.gd").new()
var rig=preload("res://mooring.gd").new(ink)
var pins=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var shocks=[]
var dropped=[]
var aperture:float=.0

func light():
	if not m:return
	if m.p.distance_squared_to(a.hero)>1030.*1030.:return
	a.bounce(m.p,BLUE if m.loose==3 else FIRE,245.,.19+.38*m.charge)
	for ring in m.marks:
		if m.verb==SQUALL and not ring.spent:a.bounce(ring.p,HAZARD,145.,.26)
	for bolt in shocks:
		var e=1.-smoothstep(.0,.434,bolt.age)
		a.bounce(bolt.p,BLUE,272.,.69*e)
		a.bounce(bolt.from,BLUE,179.,.27*e)

func gather(stack,view:Rect2):
	if not m or not view.grow(506.).has_point(m.p):return
	if m.loose==3:
		stack.append({"z":m.p.y+116.,"rescue":true})
	elif m.hp>0.:
		stack.append({"z":m.p.y-.5,"tether":true})

func shadow(layer,view:Rect2):
	if m and view.grow(380.).has_point(m.p) and ink.last:
		rig.shadow(layer)
		ink.shade(layer)

func warning():
	if not m or not ink.last:return
	var p:Vector2=m.p
	if p.distance_squared_to(a.hero)>1060.*1060.:return
	a.pool(p,BLUE if m.loose==3 else SHADE,131.,.51*m.opacity)
	if m.loose==3:return
	var u:=clampf(m.action_time/maxf(.005,m.delay),.0,1.)
	if m.verb==SWOOP and u<1.:
		var axis=m.aim*DIRECT
		var head=Vector2(-axis.y,axis.x)
		var length=a.ground_distance(m.start,m.landing)
		a.tells.ground_stamp("lane",m.start,axis*length,head*(SWOOP_WIDTH*112./48.),Vector2(.0,.5),Color(1.,1.,1.,.62+.36*u))
		for signum in [-1,1]:
			var r=head*signum*FLAT*SWOOP_WIDTH
			var start=m.start+r
			var last=m.landing+r
			a.paper.draw_line(start,last,Color(HAZARD,.86),2.)
			a.paper.draw_line(start,start.lerp(last,u),Color(MARK,.84),2.6)
			a.flare(start.lerp(last,u),MARK,39.,axis.angle(),u)
		a.edge_wave(m.landing,SWOOP_WIDTH,Color(HAZARD,.86),2.)
		a.seal("field",m.landing,SWOOP_WIDTH,u,.64+.29*u)
		a.pool(m.start.lerp(m.landing,u),HAZARD,103.,.37*u)
	elif m.verb==SALVO and u<1.:
		for ray in m.rays:
			var dir=ray[0]*DIRECT
			a.tells.ground_stamp("salvo",m.start,dir*ray[1],Vector2(-dir.y,dir.x)*48.,
				Vector2(.0,.5),Color(1.13,1.02,1.13,.53+.4*u))
			var tip=m.start+ray[0]*ray[1]*u
			a.flare(tip,MARK,43.,dir.angle(),u*.83)
	elif m.verb==SQUALL:
		for ring in m.marks:
			if ring.spent:continue
			var lead=ring.eta-m.action_time
			if lead>m.delay+.082:continue
			var charge=clampf(1.-lead/m.delay,.0,1.)
			a.warn_ground(ring.p,RAIN_WIDTH,charge,true)
			for j in 3:
				var point=ring.p+Vector2.from_angle(j*TAU/3.+charge*2.)*FLAT*RAIN_WIDTH
				a.flare(point,BLUE,37.,charge,.93*charge)
	for bolt in shocks:
		var t=bolt.age/.54
		a.pool(bolt.p,BLUE,151.,(.41 if a.soft_light else .61)*(1.-t))
		a.edge_wave(bolt.p,RAIN_WIDTH*(.58+.67*sqrt(t)),Color(STAR,(1.-t)*.85),2.)
		var heat=(.71 if a.soft_light else 1.)*(1.-smoothstep(.17,1.,t))
		charred(bolt.cell,bolt.p,heat,true)

# Begin folding the membrane back before sorting changes at the foot
# line. The yoke, trailing fins and their glow use the same opening.
func shade_wings(ink_material:ShaderMaterial):
	var extent:=.0
	if m:
		var depth:float=m.p.y-a.hero.y+(116. if m.loose==3 else .0)
		extent=smoothstep(-56.,.0,depth)
	if extent!=aperture:
		aperture=extent
		ink_material.set_shader_parameter("aerial",extent)

# Project both ends of a moving shaft. The rear is the previous
# point on the very same arc, and stays pinned to its socket while
# the first handspan of steel comes through.
const DART_LENGTH=91.*.85
const SUN=Vector2(.48,1.31)
static func spine(s)->Vector2:
	var duration:float=s.get("glide",.206)
	var span:=minf(s.age,DART_LENGTH/maxf(1.,s.v.length()))
	if span<.00001:return s.v.normalized()*.01
	var fall:=smoothstep(.0,duration,s.age)-smoothstep(.0,duration,s.age-span)
	return s.v*span-s.offset*fall

func harpoon(canvas:Node2D,s,at:Vector2,axis:Vector2,gain:float,projecting:=false):
	var i=posmod(floori(s.age*28.),8)
	var cell:int=ink.entry["bolt"]+i
	var src:Rect2=ink.sources[cell]
	var span:float=clampf(s.age*s.v.length()/.85,1.,src.size.x)
	# The nose is the collision point, even when a return changes direction.
	src.position.x+=src.size.x-span
	src.size.x=span
	var rect=Rect2(Vector2(.5-span,ink.dest[cell].position.y),src.size)
	# The blue marker separates the bolt from the creature on this page.
	var tint:=Color(1.34,.99,6.91,gain) if s.foe else Color(.92,1.21,7.23,gain)
	if projecting:
		at+=SUN*(s.p.y-at.y)
		axis+=SUN*(s.v.y*minf(s.age,DART_LENGTH/maxf(1.,s.v.length()))-axis.y)
		tint=Color(1.,6.,1.,gain)
	var angle:=axis.angle()
	var scale_x:=clampf(axis.length()/span,.082,1.67)
	canvas.draw_set_transform(at,angle,Vector2(scale_x,.69 if projecting else .85))
	canvas.draw_texture_rect_region(ink.BODY,rect,src,tint)
	canvas.draw_set_transform(Vector2.ZERO)
	if not projecting:a.flare(at,MARK if s.foe else BLUE,30.,angle,gain*.91)


func tether():
	rig.show(a)

# A socket or a glowing fin can sit right on the Courier during
# the first half of a dive. Keep the distant end of that wing lit.
func clearance(p:Vector2,radius:float)->float:
	if aperture==.0:return 1.
	var near=Geometry2D.get_closest_point_to_segment(p,a.eye_line,a.hero-Vector2(0,11))
	return 1.-aperture*.957*(1.-smoothstep(12.,44.+radius*.34,p.distance_to(near)))

func body():
	if not m:return
	if m.loose==3:
		tether()
		a.halo(ink.airborne,BLUE,224.*m.scale,m.reward_glow*m.opacity*.52*clearance(ink.airborne,171.))
		for j in 6:
			var p=ink.airborne+Vector2((j%3-1)*86.,92.+21.*sin(j))*m.scale
			a.threads(p,STAR,m.clock*.5+j,64.,147.,7,m.reward_glow*m.opacity*clearance(p-Vector2(0,71.),168.))
	ink.paint(a)
	if m.loose==3:return
	var charge=m.charge
	var pulse=.71+.24*sin(m.clock*5.)
	var gaze:=clearance(ink.socket,46.+charge*74.)
	a.halo(ink.socket,FIRE,46.+charge*74.,(pulse*.48+.11*charge)*gaze)
	a.flare(ink.socket,STAR,26.+charge*33.,m.clock*1.6,(pulse+.15*charge)*gaze)
	if charge>.045:
		a.threads(ink.socket,BLUE,m.clock+.34,44.,58.,12,charge*.92*gaze)
		var scale=49.+32.*charge
		for i in 2:
			var at=ink.point[(i+1)*ink.COUNT-6]
			var gain:=clearance(at,scale)
			a.halo(at,BLUE,scale,charge*.49*gain)
			a.flare(at,STAR,scale*.76,ink.turn,charge*.78*gain)
	if m.broken>0.:
		var at=ink.socket
		for j in 5:
			var t=m.clock*6.+TAU*j/5.
			var p=at+Vector2(cos(t)*39.,-18.+sin(t)*16.)
			a.flare(p,BLUE,25.,t,.87*clearance(p,25.))

func charred(cell:int,p:Vector2,heat:float,lit:bool):
	if heat<.015:return
	var part=Rect2((cell*2+int(lit))*192,1284,192,144)
	a.paper.draw_texture_rect_region(SQUALL_INK,Rect2(p-Vector2(96,72),Vector2(192,144)),part,
		Color(1.,1.,1.,heat))

func scorch(f):
	var opacity=smoothstep(.0,.068,f.t)*(1.-smoothstep(.336,f.len,f.t))
	charred(f.cell,f.p,.81*opacity,false)

func cable(start:Vector2,p:Vector2,index:int,extent:float,alpha:float):
	if extent<.012 or alpha<.012:return
	var distance=start.distance_to(p)
	if distance<24.:return
	var cell=posmod(index,8)
	var w=384.
	var h=96.
	var at=Vector2((cell%4)*384,504+floori(cell/4.)*96)
	if distance<140.:
		w=96.
		h=48.
		at=Vector2(cell*w,1528.)
	elif distance<278.:
		w=192.
		h=80.
		at=Vector2(cell*w,1448.)
	var region=Rect2(at,Vector2(4.+(w-8.)*extent,h))
	var spread=clampf(distance*96./369.,48.,107.)
	a.draw_set_transform(start,start.angle_to_point(p),Vector2(distance/(w-9.),spread/h))
	a.draw_texture_rect_region(SQUALL_INK,Rect2(Vector2(-4.,-h*.5),region.size),region,
		Color(.97,1.14,1.27,alpha))
	a.draw_set_transform(Vector2.ZERO)

func rainpath(cell:int,at:Vector2,echo:bool,opacity:float):
	# A stepped leader and its return stroke share the same fork.
	# Anchor the last bright pixel at the exact centre of the hazard.
	if opacity<.012:return
	var sheet=Rect2(192*(2*cell+int(echo)),0,192,504)
	var scale=Vector2(1.047+.12*cos(at.x*.114),1.04+.04*sin(at.y))
	var angle=sin(at.x*.731)*.274
	a.draw_set_transform(at,angle,scale)
	a.draw_texture_rect_region(SQUALL_INK,Rect2(-96,-493,192,504),sheet,Color(1.13,1.052,1.13,opacity))
	a.draw_set_transform(Vector2.ZERO)

func stormlight():
	if not m:return
	var strength=.58 if a.soft_light else 1.
	if m.verb==SQUALL:
		for ring in m.marks:
			if ring.spent:continue
			var lead=ring.eta-m.action_time
			if lead>.236:continue
			var reach=smoothstep(.0,.232,.236-lead)
			cable(ink.socket,ring.p,2*ring.cell,reach,.57*reach*strength)
			var precursor=smoothstep(.0,.14,.164-lead)
			a.flare(ring.p,MARK,43.*precursor,.7,.63*precursor)
			rainpath(ring.cell,ring.p,true,precursor*.24*strength)
	for hit in shocks:
		var age=hit.age
		var u=age/.54
		var p=hit.p
		var cell=hit.cell
		var energy=1.-smoothstep(.014,.283,age)
		var pulse=(1.-smoothstep(.011,.094,age))+.71*smoothstep(.095,.12,age)*(1.-smoothstep(.124,.226,age))
		# The second pulse has no second hit. A visible echo stays on
		# the channel even when the frame jumps over its brightest tip.
		if a.soft_light:pulse=1.-smoothstep(.0,.201,age)
		rainpath(cell,p,false,pulse*strength)
		rainpath(cell,p,true,energy*.91*strength)
		cable(hit.from,p,cell*2+int(age>.112),1.,energy*strength*.74)
		if u<.96:
			var frame=mini(17,floori(u*18./.96))
			var sheet=Rect2((frame%6)*256,696+floori(frame/6.)*196,256,196)
			var lean=.25*sin(p.x*3.61)
			var spread=Vector2(.94+.117*cos(p.x),1.01+.178*sin(p.y))
			a.draw_set_transform(p,lean,spread)
			a.draw_texture_rect_region(SQUALL_INK,Rect2(-128,-126,256,196),sheet,Color(1.04,1.,1.14,strength))
			a.draw_set_transform(Vector2.ZERO)
			a.flare(p,STAR,95.,u*.71,energy*.75*strength)
		a.halo(p,BLUE,117.,.38*(1.-u)*strength)
