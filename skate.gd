extends "res://kin.gd"

# The rigid socket is the pivot. The lips, yoke and crest bank around it.
# Both pennants and the wings stream into a single, small vertex buffer in
# that very same space, including on the far side of the spine.
const SKIN=preload("res://art/starfins.png")
const SUN=Vector2(.48,.31)
const SOCKET=Vector3(20.,.0,48.)
const SEAMS=20
const RIBS=12
const COUNT=(SEAMS+1)*(RIBS+1)
const LINKS=34
const TUBE=6
var lateral:Vector2
var airborne:Vector2
var floor_at:Vector2
var socket:Vector2
var turn:float
var wing:=PackedVector3Array()
var wave:=PackedVector3Array()
var point:=PackedVector2Array()
var below:=PackedVector2Array()
var vertices:=PackedVector3Array()
var texture_uv:=PackedVector2Array()
var indices:=PackedInt32Array()
var heart:=Vector3.ZERO
var bank:=Basis.IDENTITY
var t:float
var seconds:float
var power:float
var height:float
var last
var released:int
var alpha:float
var ink:Color
var strength:float
var trim:float
var pen_lo:Vector2
var pen_hi:Vector2
var cast_lo:Vector2
var cast_hi:Vector2

func _init():
	super(ORYN)
	study_scale=1.077
	stature=2.24
	for side in 2:
		var signum:float=-1.+2.*side
		for i in SEAMS+1:
			var u=float(i)/SEAMS
			# The leading rays take the air first. The softer outer
			# edge follows, with the wrist folding in on the upstroke.
			var arc=19.*sin(u*PI)-78.*pow(u,2.1)
			var chord=153.*pow(1.-u,.71)+1.2
			for j in RIBS+1:
				var v=float(j)/RIBS
				var f=arc+chord*(.352-v)-26.*pow(1.-u,2.)*pow(1.-v,3.)+(11.*u*(1.-v)+sin(u*28.+.38)*v*v*4.8)*(1.-u*u)
				var r=signum*((14.+11.*sin(v*PI)-11.*pow(v,4.))*(1.-u)+216.*u)
				var h=(11.*sin(v*PI+.39)-14.*v)*(1.-u)+7.*sin(u*PI)
				wing.append(Vector3(f,r,h)-SOCKET)
				wave.append(Vector3(u,1.49-u*1.83-(.33+.66*u)*(1.-u*u*u)*v,81.*pow(u,1.56)))
				var tx=4.5+242.*side+233.*u
				texture_uv.append(Vector2(tx,4.5+233.*v)/SKIN.get_size())
				if i<SEAMS and j<RIBS:
					var k=side*COUNT+i*(RIBS+1)+j
					var e=k+RIBS+1
					indices.append_array(PackedInt32Array([k,k+1,e,e,k+1,e+1]))
	for side in 2:
		for j in LINKS:
			var u:=float(j)/(LINKS-1.)
			var x:=4.5+242.*side+233.*u
			var root=COUNT*2+(side*LINKS+j)*TUBE
			for k in TUBE:
				var y:=258.5-13.*cos(k*TAU/TUBE)
				texture_uv.append(Vector2(x,y)/SKIN.get_size())
				if j+1==LINKS:continue
				var l=root+k
				var h=root+(k+1)%TUBE
				indices.append_array(PackedInt32Array([l,h,l+TUBE,l+TUBE,h,h+TUBE]))
	vertices.resize(texture_uv.size())
	point.resize(vertices.size())
	below.resize(vertices.size())

func plane(f:float,r:float)->Vector2:
	return (f*look+r*lateral)*FLAT*scale

static func displaced(m)->Vector2:
	return m.p+m.get("recoil",Vector2.ZERO)*smoothstep(.0,.14,m.hit)

func pose(m):
	last=m
	seconds=m.clock
	t=m.stroke
	strength=m.stroke_power
	power=m.charge
	scale=m.scale
	height=m.altitude*scale
	trim=m.pitch
	flash=m.charge
	gleam=fposmod(m.clock*.531,2.91)-.64
	released=m.loose
	alpha=m.opacity
	floor_at=displaced(m)
	look=(m.dir/FLAT).normalized()
	if look==Vector2.ZERO:look=Vector2.DOWN
	lateral=Vector2(-look.y,look.x)
	turn=look.angle()
	heart=Z*(m.altitude+48.)
	socket=floor_at-Vector2(0,(m.altitude+48.)*scale)
	# Relax the pitch near the stone rather than squash the belly.
	var level=smoothstep(29.,73.,m.altitude)
	bank=pitch(.0,trim*(.063+.859*level),m.bank*(.197+.748*level))
	var body=heart-bank*SOCKET
	place(0,body,bank)
	airborne=floor_at+xy(body)
	var hidden=Basis.IDENTITY.scaled(Vector3.ONE*.0001)
	place(3,body,bank if released<3 else hidden)
	place(6,heart if released<3 else body,
		bank*Basis(Z,.18*t+.12*sin(seconds*1.6)) if released<3 else hidden)
	for j in 2:
		var s:=2.*j-1.
		var stem=body+bank*Vector3(56.3,25.8*s,-8.4)
		var breathe=sin(t-.56+s*.27)*strength
		place(1+j,stem,bank*pitch(.051*breathe*s,.134*breathe,.219*s*cos(t-.26)))
		place(4+j,body,bank if released<=j else hidden)
		place(7+j,body,bank*pitch(.031*s*sin(t-.788),.07*cos(t-.63),.071*s*sin(.717*t)))
		place(9+j,body,bank*pitch(.0,.0,.029*s*sin(4.01*seconds)))
	m.muzzle=socket-m.p
	var nose=floor_at+xy(body+bank*Vector3(51.,.0,4.))-m.p
	m.head_box=Rect2(m.muzzle-Vector2(33.,30.),Vector2(66.,63.)).merge(
		Rect2(nose-Vector2(35.,23.),Vector2(70.,48.)))
	m.top=maxf(-m.head_box.position.y,164.)
	ink=Color(1.05,1.02,1.08,alpha)
	if m.hit>0.:ink=ink.lerp(Color(1.92,1.63,1.26,alpha),smoothstep(.0,.154,m.hit))
	if released==3:ink=ink.lerp(Color(1.48,1.67,1.69,alpha),m.reward_glow)
	measure()
	pen_lo=shape.position
	pen_hi=shape.end
	cast_lo=shadow.position
	cast_hi=shadow.end
	for i in COUNT*2:
		var v:=wing[i]
		var w:=wave[i]
		var flap:=sin(t+w.y)*strength
		v.x+=sin(t*.72+w.y)*w.x*14.+24.*power*w.x*w.x
		v.y*=1.-.139*w.x*flap*flap
		v.z+=w.z*(.173+flap)
		var pin:Vector3=heart+bank*v
		# A wounded wing can approach its shadow without crossing it.
		var gap:=pin.z-6.
		pin.z=.5*(gap+sqrt(gap*gap+81.))+6.
		bind(i,pin)
	for j in 2:tail(j)
	shape=Rect2(pen_lo,pen_hi-pen_lo).grow(1.)
	shadow=Rect2(cast_lo,cast_hi-cast_lo).grow(1.)

func bind(i:int,pin:Vector3):
	vertices[i]=pin
	var p:Vector2=(look*pin.x+lateral*pin.y)*FLAT
	var top:=p-Vector2(.0,pin.z)
	var low:=p+SUN*pin.z
	point[i]=floor_at+top*scale
	below[i]=floor_at+low*scale
	pen_lo=pen_lo.min(top)
	pen_hi=pen_hi.max(top)
	cast_lo=cast_lo.min(low)
	cast_hi=cast_hi.max(low)

func tail(side:int):
	var signum:float=side*2.-1.
	var length:=188.+34.*side
	for j in LINKS:
		var u:=float(j)/(LINKS-1.)
		var phi:=t*.83-u*4.6-.42*side
		var curl:=phi*.73+seconds
		var f:float=-80.-u*length
		var r:float=signum*(4.+39.*u*u)+sin(phi)*38.*u
		# Flexion dissipates towards the tips. The root stays buried
		# in the last broad section even at the bottom of a dive.
		var lift:float=-6.-14.*u+22.*sin(curl)*u
		var root:=Vector3(f,r,lift)-SOCKET
		var flex:=1.-smoothstep(.0,.899,u)
		var p:=heart+root.lerp(bank*root,flex)
		var dr:=signum*78.*u+38.*(sin(phi)-4.6*u*cos(phi))
		var dz:=-14.+22.*(sin(curl)-3.358*u*cos(curl))
		var change:=Vector3(-length,dr,dz)
		var df:float=-6.*u*(.899-u)/(.899*.899*.899) if u<.899 else .0
		var tangent:=change.lerp(bank*change,flex)+(bank*root-root)*df
		var gap:=p.z-18.2
		var radial:=sqrt(gap*gap+75.)
		p.z=.5*(gap+radial)+18.2
		tangent.z*=.5*(1.+gap/radial)
		var phase=phi*.76+side*.53
		var width:float=13.33*(.83+.138*sin(phase)+.04*power)
		var spine:=tangent.normalized()
		var twist=Basis(spine,.72*sin(phase)+.27*cos(t*.919-u*3.1))
		var across:Vector3=twist*spine.cross(Z).normalized()
		var normal=across.cross(spine)
		for k in TUBE:
			var a=k*TAU/TUBE
			var pos=p+across*(width*cos(a))+normal*(2.88*sin(a))
			bind(COUNT*2+(side*LINKS+j)*TUBE+k,pos)

func cast_sail(layer:Node2D):
	if alpha<=.001:return
	cast_on(layer,floor_at,(.43-.16*smoothstep(62.,177.,height))*alpha)

func paint(canvas:Node2D):
	if alpha<=.001:return
	draw(canvas,floor_at,ink)
