extends RefCounted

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
var pins=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var shocks=[]
var dropped=[]

func light():
	if not m:return
	if m.p.distance_squared_to(a.hero)>1030.*1030.:return
	a.bounce(m.p,BLUE if m.loose==3 else FIRE,245.,.19+.38*m.charge)
	for ring in m.marks:
		if m.verb==SQUALL and not ring.spent:a.bounce(ring.p,HAZARD,145.,.26)
	for bolt in shocks:a.bounce(bolt.p,BLUE,293.,.97*(1.-bolt.age/.54))

func gather(stack,view:Rect2):
	if not m or not view.grow(506.).has_point(m.p):return
	if m.loose==3:
		stack.append({"z":m.p.y+116.,"rescue":true})
	elif m.hp>0.:
		stack.append({"z":m.p.y-.5,"tether":true})

func shadow(layer,view:Rect2):
	if m and view.grow(380.).has_point(m.p) and ink.last:ink.shade(layer)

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
		a.pool(bolt.p,BLUE,178.,.8*(1.-t))
		a.edge_wave(bolt.p,RAIN_WIDTH*(.58+.67*sqrt(t)),Color(STAR,(1.-t)*.85),2.)
		a.tells.compass("fracture",bolt.p,RAIN_WIDTH,Vector2.from_angle(bolt.p.x),.94*(1.-t*t))

func harpoon(s,at,angle,gain):
	var i=posmod(floori(s.age*28.),8)
	ink.glyph(a,"bolt",i,at,angle,Color(1.,1.16,1.25,gain),.85)
	a.flare(at+Vector2.from_angle(angle)*11.,BLUE,33.,angle,gain)

func chain(start:Vector2,stop:Vector2,id:int,t:float):
	var locked=t<.0
	var loops=clampi(roundi(start.distance_to(stop)/11.),1,58)
	var sag=clampf(start.distance_to(stop)*.27,3.,77.)
	var fall=0. if locked else maxf(t,.0)
	var spin=1.36*m.clock+1.771*id
	var prev=start
	var cap=a.hero-Vector2(0,68)
	var alive=1.-smoothstep(.32,.794,fall)
	# Short links turn over their own pivots. A released chain splits at
	# the locking ring. The free ends recoil, then fall under gravity.
	for j in range(1,loops+1):
		var u=float(j)/loops
		var curve=4.*u*(1.-u)
		var q:=start.lerp(stop,u)+Vector2(.0,curve*(sag+5.*sin(spin-3.*u)))
		if not locked:
			var radial:=q.direction_to(start)
			var delay:=maxf(.0,fall-.151*(1.-u))
			q+=radial*(delay*423.*u)+Vector2(.0,431.*delay*delay-166.*u*delay)
		var angle=(q-prev).angle()+3.*fall*sin(2.*j+spin)
		var center=q.lerp(prev,.5)
		var fade=.23+.77*smoothstep(28.,78.,center.distance_to(cap))
		var flare=pow(maxf(.0,cos(u*6.-spin*2.7)),9.)
		var gain=.89+flare*.69
		ink.glyph(a,"chain",j%2,center,angle,Color(.87,.86*gain,1.2*gain,alive*fade))
		if flare>.69 and j%5==1:a.flare(q,BLUE,24.,angle,fade*alive*.71)
		prev=q

func tether():
	for j in range(m.loose,3):
		chain(pins[j],ink.socket,j,-1.)
	for f in dropped:
		chain(f.start,f.end,f.id,f.age)

func body():
	if not m:return
	if m.loose==3:
		tether()
		a.halo(ink.airborne,BLUE,224.*m.scale,m.reward_glow*m.opacity*.52)
		for j in 6:
			var p=ink.airborne+Vector2((j%3-1)*86.,92.+21.*sin(j))*m.scale
			a.threads(p,STAR,m.clock*.5+j,64.,147.,7,m.reward_glow*m.opacity)
	ink.paint(a)
	if m.loose==3:return
	var charge=m.charge
	var pulse=.71+.24*sin(m.clock*5.)
	a.halo(ink.socket,FIRE,46.+charge*74.,pulse*.48+.11*charge)
	a.flare(ink.socket,STAR,26.+charge*33.,m.clock*1.6,pulse+.15*charge)
	if charge>.045:
		a.threads(ink.socket,BLUE,m.clock+.34,44.,58.,12,charge*.92)
		var scale=49.+32.*charge
		for i in 2:
			var at=ink.point[(i+1)*ink.COUNT-6]
			a.halo(at,BLUE,scale,charge*.49)
			a.flare(at,STAR,scale*.76,ink.turn,charge*.78)
	if m.broken>0.:
		var at=ink.socket
		for j in 5:
			var t=m.clock*6.+TAU*j/5.
			var p=at+Vector2(cos(t)*39.,-18.+sin(t)*16.)
			a.flare(p,BLUE,25.,t,.87)

func jagged(first:Vector2,last:Vector2,offset:float,w:float,energy:float):
	var v=last-first
	var unit=v.normalized()
	var left:=Vector2(-unit.y,unit.x)
	var line=PackedVector2Array([first])
	var cells=clampi(roundi(v.length()/15.),6,24)
	var beat=offset+floorf(m.clock*26.)*.31
	for j in range(1,cells):
		var t=float(j)/cells
		var bend=sin(t*PI)*w*(.71*sin(j*4.771+beat)+.46*cos(beat*1.3-j*7.7))
		var point=first+t*v+left*bend
		line.append(point)
		if j%5==1:
			var elbow=point+left*w*.93*cos(beat+j)+unit*17.
			var tip=point+left*w*2.65*cos(beat+j)+unit*32.
			a.draw_line(point,elbow,Color(BLUE,energy),1.85)
			a.draw_line(elbow,tip,Color(STAR,energy*.64),1.)
	line.append(last)
	a.draw_polyline(line,Color("3a66ff",.24*energy),10.)
	a.draw_polyline(line,Color(BLUE,.72*energy),5.)
	a.draw_polyline(line,Color(STAR,energy),2.)

func stormlight():
	if not m:return
	for hit in shocks:
		var u=hit.age/.54
		var energy=1.-smoothstep(.012,.29,hit.age)
		var p=hit.p
		if energy>.01:
			var sky=p-Vector2(sin(hit.p.x)*98.,354.)
			jagged(sky,p,p.x,24.,energy)
			jagged(hit.from,p,p.y,14.,energy*.58)
			a.rune("ray",p,Vector2(117,229.),.0,Color(BLUE,.78*energy),Vector2(.5,1.))
			a.flare(p,STAR,145.,u*.71,energy*.94)
		a.threads(p,BLUE,u*.67,86.,133.,14,.93*(1.-u))
		a.halo(p,BLUE,155.,.47*(1.-u))
