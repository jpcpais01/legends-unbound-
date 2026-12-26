extends RefCounted

# Oryn uses the same projection as the Courier's blade. The colour and
# shadow meshes share their vertices in space, including the curled tips.
const BODY=preload("res://art/oryn.png")
const SKIN=preload("res://art/starfins.png")
const FLAT=Vector2(1.,.695)
const DIRECT=Vector2(1.,1./.695)
const SUN=Vector2(.48,.31)
const JOINTS=34
const SEAMS=16
const RIBS=11
const COUNT=(SEAMS+1)*(RIBS+1)
var sources:Array[Rect2]=[]
var dest:Array[Rect2]=[]
var entry={}
var axis:Vector2
var lateral:Vector2
var origin:Vector2
var airborne:Vector2
var floor_at:Vector2
var socket:Vector2
var shadow:Vector2
var turn:float
var index:int
var wing:PackedVector3Array
var wave:PackedVector3Array
var color:PackedColorArray
var point:PackedVector2Array
var below:PackedVector2Array
var texture_uv:PackedVector2Array
var indices:PackedInt32Array
var right:PackedInt32Array
var cast:PackedColorArray
var weave:=PackedVector2Array()
var ribbons:=PackedVector2Array()
var penumbra:=PackedVector2Array()
var iridescence:=PackedColorArray()
var stitches:=PackedInt32Array()
var cast_tail:=PackedColorArray()
var t:float
var seconds:float
var power:float
var height:float
var last
var glint:float
var bound:bool
var released:int
var size:float
var alpha:float
var ink:Color
var strength:float
var trim:float
var roll:float

func _init():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://art/oryn.json"))
	for key in data.names:entry[key]=int(data.names[key][0])
	for rect in data.cels:
		var extents:=Vector2(rect[2],rect[3])
		sources.append(Rect2(Vector2(rect[0],rect[1]),extents))
		dest.append(Rect2(Vector2(rect[4],rect[5]),extents))
	for side in 2:
		var signum:float=-1.+2.*side
		for i in SEAMS+1:
			var u=float(i)/SEAMS
			# A broad shoulder and a swept, narrow wingtip. Leading
			# rays move first, the soft outer edge follows.
			var arc=19.*sin(u*PI)-78.*pow(u,2.1)
			var chord=153.*pow(1.-u,.71)+1.2
			for j in RIBS+1:
				var v=float(j)/RIBS
				var f=arc+chord*(.352-v)+(11.*u*(1.-v)+sin(u*28.+.38)*v*v*4.8)*(1.-u*u)
				var r=signum*((16.+14.*sin(v*PI))*(1.-u)+216.*u)
				var h=(15.*sin(v*PI+.54)-8.*v)*(1.-u)+7.*sin(u*PI)
				wing.append(Vector3(f,r,h))
				wave.append(Vector3(u,1.49-u*1.83-(.33+.66*u)*(1.-u*u*u)*v,81.*pow(u,1.56)))
				var tx=4.5+242.*side+233.*u
				texture_uv.append(Vector2(tx,4.5+233.*v)/SKIN.get_size())
				if i<SEAMS and j<RIBS:
					var k=side*COUNT+i*(RIBS+1)+j
					var e=k+RIBS+1
					var pair=PackedInt32Array([k,k+1,e,e,k+1,e+1])
					if side==0:indices.append_array(pair)
					else:right.append_array(pair)
	for side in 2:
		for j in JOINTS:
			var u:=float(j)/(JOINTS-1.)
			var x:=4.5+242.*side+233.*u
			weave.append(Vector2(x,245.5)/SKIN.get_size())
			weave.append(Vector2(x,271.5)/SKIN.get_size())
			if j+1<JOINTS:
				var k:=(side*JOINTS+j)*2
				for n in [0,1,2,2,1,3]:stitches.append(k+n)
	ribbons.resize(JOINTS*4)
	penumbra.resize(JOINTS*4)
	iridescence.resize(JOINTS*4)
	cast_tail.resize(1)
	point.resize(COUNT*2)
	color.resize(COUNT*2)
	below.resize(COUNT*2)
	cast.resize(1)

func plane(f:float,r:float)->Vector2:
	return (f*axis+r*lateral)*FLAT*size

static func displaced(m)->Vector2:
	return m.p+m.get("recoil",Vector2.ZERO)*smoothstep(.0,.14,m.hit)

func pose(m):
	last=m
	seconds=m.clock
	t=m.stroke
	strength=m.stroke_power
	power=m.charge
	size=m.scale
	height=m.altitude*size
	roll=m.bank
	trim=m.pitch
	glint=m.hit
	released=m.loose
	bound=released<3
	alpha=m.opacity
	floor_at=displaced(m)
	axis=(m.dir*DIRECT).normalized()
	if axis==Vector2.ZERO:axis=Vector2.DOWN
	lateral=Vector2(-axis.y,axis.x)
	var raw:=axis.angle()
	index=posmod(roundi(raw*32./TAU),32)
	turn=wrapf(raw-float(index)*TAU/32.,-PI,PI)
	origin=floor_at-plane(20.,0.)
	airborne=origin-Vector2(0,height)
	shadow=origin+SUN*height
	socket=floor_at-Vector2(0,height+48.*size)
	m.muzzle=socket-m.p
	m.head_box=Rect2(socket-m.p-Vector2(33.,30.),Vector2(66.,63.)).merge(
		Rect2(airborne+plane(49.,.0)-m.p-Vector2(35.,23.),Vector2(70.,48.)))
	m.top=maxf(-m.head_box.position.y,164.)
	ink=Color(1.05,1.02,1.08,alpha)
	if glint>0.:ink=ink.lerp(Color(1.92,1.63,1.26,alpha),smoothstep(.0,.154,glint))
	if not bound:ink=ink.lerp(Color(1.48,1.67,1.69,alpha),m.reward_glow)
	cast[0]=Color(1.,1.,1.,(.43-.16*smoothstep(62.,177.,height))*alpha)
	cast_tail[0]=Color(1.,4.,1.,cast[0].a*.89)
	for i in COUNT*2:
		var v:=wing[i]
		var w:=wave[i]
		var s:=sin(t+w.y)
		var flap:=s*strength
		var amp:=w.z*(.173+flap)
		var r:=v.y*(1.-.139*w.x*flap*flap)
		var dip:=v.z+amp+.92*r*roll+v.x*trim
		var f:=v.x+sin(t*.72+w.y)*w.x*14.+24.*power*w.x*w.x
		var offset:=plane(f,r)
		# Catch air just above the paving. A banking, wounded wing can
		# approach the stone but its tip must stay above its own shadow.
		var gap:=height+size*dip-6.*size
		var high:=.5*(gap+sqrt(gap*gap+84.))+6.*size-height
		point[i]=airborne+offset-Vector2(.0,high)
		below[i]=shadow+offset+SUN*high
		var light:=1.+.094*s-.16*maxf(.0,flap)*w.x+.16*float(r<.0)*roll
		color[i]=ink*Color(light,light+.029+.15*power,light+.039+.24*power)
	for i in 2:tail(i)

func tail(side:int):
	var signum:float=side*2.-1.
	var length:=188.+34.*side
	for j in JOINTS:
		var u:=float(j)/(JOINTS-1.)
		var phi:=t*.83-u*4.6-.42*side
		var f:float=-80.-u*length
		var r:float=signum*(4.+39.*u*u)+sin(phi)*38.*u
		var curl:=phi*.73+seconds
		var lift:float=-6.-14.*u+22.*sin(curl)*u-46.*trim
		# Ease up off the deck just as the wing does. Take the derivative
		# along the spine so adjacent sections have a continuous normal,
		# even as the pennant turns back across its own tip.
		var gap:=height+size*(lift-6.)
		var radial:=sqrt(gap*gap+48.)
		var level:=.5*(gap+radial)+6.*size
		var base:=floor_at+plane(f-20.,r)
		var pin:=base-Vector2(0,level)
		var dr:=signum*78.*u+38.*(sin(phi)-4.6*u*cos(phi))
		var dz:=(-14.+22.*(sin(curl)-3.358*u*cos(curl)))*size*.5*(1.+gap/radial)
		var tangent:=plane(-length,dr)-Vector2(.0,dz)
		var roll_phase:=phi*.76+side*.53
		var width:=13.33*size*(.83+.138*sin(roll_phase)+.04*power)
		var edge:=Vector2(-tangent.y,tangent.x).normalized()*width
		var i:=(side*JOINTS+j)*2
		var sun:=Vector2(.48,1.31)*level
		ribbons[i]=pin-edge
		ribbons[i+1]=pin+edge
		penumbra[i]=ribbons[i]+sun
		penumbra[i+1]=ribbons[i+1]+sun
		var glimmer:=maxf(.0,cos(roll_phase*2.+seconds*2.7-.41))
		var silver:=.82+.14*power+glimmer*glimmer*glimmer*.24
		iridescence[i]=ink*Color(silver,silver+.08,silver+.05)
		iridescence[i+1]=ink*Color(silver-.12,silver-.071,silver+.02)

func quills(a:Node2D,projecting:=false):
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),stitches,
		penumbra if projecting else ribbons,cast_tail if projecting else iridescence,
		weave,PackedInt32Array(),PackedFloat32Array(),SKIN.get_rid())


func glyph(a:Node2D,key:String,slot:int,at:Vector2,angle:float,tint:Color,zoom:=1.):
	var k:int=entry[key]+slot
	a.draw_set_transform(at,angle,Vector2.ONE*zoom)
	a.draw_texture_rect_region(BODY,dest[k],sources[k],tint)
	a.draw_set_transform(Vector2.ZERO)

func skin(a:Node2D,side:int,projecting:=false):
	if projecting:
		RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),indices if side==0 else right,below,cast)
	else:
		RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),indices if side==0 else right,
			point,color,texture_uv,PackedInt32Array(),PackedFloat32Array(),SKIN.get_rid())

func shade(a:Node2D):
	if alpha<=.001:return
	quills(a,true)
	for i in 2:skin(a,i,true)
	var ellipse=PackedVector2Array()
	for i in 22:
		var phi=TAU*i/22.
		ellipse.append(shadow+plane(-17.+95.*cos(phi),42.*sin(phi)))
	a.draw_colored_polygon(ellipse,cast[0])
	for signum in [-1,1]:
		var shoulder=shadow+plane(56.,signum*26.)
		a.draw_line(shoulder,shadow+plane(111.,signum*35.),cast[0],11.*size)

func horn(a:Node2D,signum:int):
	var anchor:=airborne+plane(57.,29.*signum)+Vector2(0,6.*size)
	var angle:=sin(t-.56+signum*.27)*strength*.103+turn
	glyph(a,"lobe"+str(signum),index,anchor,angle,ink,size)

func paint(a:Node2D):
	if alpha<=.001:return
	quills(a)
	var far:=0 if axis.x>=.0 else 1
	var signum:=far*2-1
	skin(a,far)
	if axis.y<.85:horn(a,signum)
	if axis.y<-.23:horn(a,-signum)
	skin(a,1-far)
	glyph(a,"body",index,airborne,turn,ink,size)
	if axis.y>=.85:horn(a,signum)
	if axis.y>=-.23:horn(a,-signum)
	if bound:
		glyph(a,"collar"+str(released),index,airborne,turn,ink,size)
