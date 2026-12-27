extends RefCounted

# A moving body is a short ordered list of hand-painted parts. Angles
# rotate around the spine. No transform reflects an animal left to right.
const GATE=preload("res://procession.gd")
const ATLAS=preload("res://art/beasts.png")
const FLOOR_RATIO=.695
const FIRE=Color("ff813c")
const ORCHID=Color("dc7bff")
const BLUE=Color("61f8ff")
const IVORY=Color("fff0ba")
const RUBY=Color("ff3e5e")
const BRASS=Color("ffc267")
const QUARTER=PI*.5
const FAR=Color(.74,.73,.85)
const SHADE=Color(.84,.84,.91)
var table={}
# Each joint carries its height alongside its screen coordinates. Keep
# the ink and the floor projection in the same rig, even on a sidestep.
const SUN=Vector2(.48,.31)
const FALL=Transform2D(Vector2.RIGHT,-SUN,Vector2.ZERO)
var cast_box:Rect2
var cast_shift:Vector2
var parts:Array=[]
var glints:Array=[]
var vents:Array=[]
var contacts:Array=[]
const SOFT=preload("res://art/bloom.tres")
var frame:int=0
var c:float
var s:float
var t:float
var phase:float
var drift:float
var step:float
var track:Vector3
var breath:float
var hurt:float
var load_up:float
var strike:float
var flare_up:float
var release:float
var height:float
var head_box:=Rect2()
var priority:int
var raw_muzzle:Vector3
var screen_dir:Vector2
var scale:float=1.
var shift:=Vector2.ZERO
var recoil:=Vector2.ZERO
# Follow-through and yielding joints share one time axis, independent of
# the strike we interrupted. A zero value is the unmodified living rig.
var falling:=.0
var flinch_back:=.0
var collapse:=.0
var settle:=.0
var action:=1.
var recovery:=.0
var stagger:=.0
var released:=false
var entering:=.0
var land:=.0

func _init():
	var book=JSON.parse_string(FileAccess.get_file_as_string("res://art/beasts.json"))
	for key in book.names:
		var list=book.names[key]
		var row=[]
		for j in 16:
			var cel=book.cels[int(list[0])+j%int(list[1])]
			var size=Vector2(cel[2],cel[3])
			row.append([Rect2(Vector2(cel[4],cel[5]),size),Rect2(Vector2(cel[0],cel[1]),size)])
		table[key]=row

static func facing(dir:Vector2)->int:
	return posmod(roundi(atan2(dir.y/FLOOR_RATIO,dir.x)*8./PI),16)

func view(n:int):
	frame=posmod(n,16)
	c=cos(frame*PI/8.)
	s=sin(frame*PI/8.)
	if absf(c)<.00001:c=0.
	if absf(s)<.00001:s=0.

func p(f:float,r:=.0,z:=.0)->Vector3:
	var at=Vector2(c*f-s*r,(s*f+c*r)*FLOOR_RATIO-z)
	if recoil!=Vector2.ZERO:at+=recoil*clampf(z*.0104,.0,1.37)
	return Vector3(at.x,at.y,z)

static func screen(joint:Vector3)->Vector2:
	return Vector2(joint.x,joint.y)

static func floor_point(joint:Vector3)->Vector2:
	return Vector2(joint.x+.48*joint.z,joint.y+1.31*joint.z)

func plane(v:Vector3)->Vector3:
	return p(v.x,v.y,v.z)

func z_of(at:Vector3)->float:
	return at.x*s+at.y*c+at.z*.07

func near_leg(side:int,forward:=1.)->bool:
	return side*c+forward*s*.24>=0.

func foot(clock:float,span:float,lift:float,contact:=.59)->Vector2:
	# Plant for the support interval, lift at the heel and lead with
	# the toes through the airborne part of the stride.
	var u=fposmod(clock,1.)
	if u<=contact:return Vector2((.5-u/contact)*span,0.)*drift
	var v=(u-contact)/(1.-contact)
	# At liftoff and landing the sole still moves backwards relative
	# to the hips. Match the velocities on both sides of each contact.
	var x=smoothstep(.0,1.,v)-.5-v*(1.-v)*(1.-2.*v)*(1.-contact)/contact
	var up=pow(maxf(.0,sin(v*PI)),1.42)*lift*(1.+.21*cos(v*PI))
	return Vector2(span*x,up)*drift

func pulse(u:float,a:float,b:float,d:float,e:float)->float:
	return smoothstep(a,b,u)*(1.-smoothstep(d,e,u))

func sprite(key:String,layer:float,at:Vector3,angle:=.0,size:=Vector2.ONE,tint:=Color.WHITE,slot:=-1):
	var region=table[key][frame if slot<0 else posmod(slot,16)]
	var transform=Transform2D(angle,size,.0,screen(at))
	var silhouette=Transform2D(FALL*transform.x,FALL*transform.y,floor_point(at))
	add_piece(layer,region,transform,tint,silhouette)

func guard_portrait():
	# Read the exact transformed cell of this face in this pose. The
	# crown and the helm contribute separately. No guessed boss height.
	var part=parts[-1]
	var bounds:Rect2=part[3]*part[2][0]
	head_box=head_box.merge(bounds) if head_box.has_area() else bounds

func add_piece(layer:float,region:Array,transform:Transform2D,tint:Color,silhouette:Transform2D):
	transform.x*=scale
	transform.y*=scale
	transform.origin=transform.origin*scale+shift
	silhouette.x*=scale
	silhouette.y*=scale
	silhouette.origin=silhouette.origin*scale+cast_shift
	var penumbra:Rect2=silhouette*region[0]
	cast_box=cast_box.merge(penumbra) if priority>0 else penumbra
	parts.append([layer,priority,region,transform,tint,silhouette])
	priority+=1
	var box:Rect2=transform*region[0]
	height=maxf(height,-box.position.y)

static func bone(start:Vector2,end:Vector2,length:float,width:float,thin:float)->Transform2D:
	var delta=end-start
	var h=maxf(1.,delta.length())
	var axis=delta/h if h>1. else Vector2.DOWN
	var right=Vector2(axis.y,-axis.x)
	return Transform2D(right*width,axis*clampf(h/length,thin,1.92),start)

func line_part(key:String,layer:float,start:Vector3,end:Vector3,length:float,tone:=Color.WHITE,width:=1.,slot:=-1):
	# A joint still has volume when a foreshortened bone points straight
	# at the camera. Preserve its cross section as it turns.
	var paint=bone(screen(start),screen(end),length,width,.37)
	var cast=bone(floor_point(start),floor_point(end),length,width,.025)
	add_piece(layer,table[key][frame if slot<0 else posmod(slot,16)],paint,tone,cast)

func implement(key:String,layer:float,grip:Vector3,tip:Vector3,length:float,width:float,tone:Color=Color.WHITE,slot:=-1):
	var v=screen(tip-grip)
	var angle=v.angle()+QUARTER
	var size=Vector2(width,clampf(v.length()/length,.027,1.56))
	var cell=table[key][frame if slot<0 else posmod(slot,16)]
	var dark=floor_point(tip-grip)
	var cast=Transform2D(dark.angle()+QUARTER,Vector2(width,maxf(.014,dark.length()/length)),.0,floor_point(grip))
	add_piece(layer,cell,Transform2D(angle,size,.0,screen(grip)),tone,cast)
	return screen(grip)+Vector2.UP.rotated(angle)*length*size.y

func drape(key:String,layer:float,at:Vector3,angle:float,tone:Color=Color.WHITE):
	# A constant pivot across the shoulders keeps the brooch attached.
	# Short rows let a gust run down to the tails without a rigid hinge.
	var region=table[key][frame]
	var source:Rect2=region[1]
	var origin:Vector2=region[0].position
	var turn=Transform2D(angle,Vector2(1.09+.18*collapse,1.-.347*collapse),.0,screen(at))
	var pivot=floor_point(at)
	var n=8
	var last=0
	var offset=0.
	var breeze=(.22+.58*drift+.31*load_up+.57*strike)
	var affinity=-c*7.7+sin(t*3.)*2.
	for j in n:
		var y=roundi((j+1)*source.size.y/n)
		var u=(j+1.)/n
		var wave=sin(t*(4.47+drift)-u*4.63)
		var x=u*u*((affinity*breeze+wave*(3.74+6.6*breeze))*(1.-.76*collapse)-c*23.*collapse*u)
		var h=y-last
		var box=Rect2(Vector2.ZERO,Vector2(source.size.x,h))
		var uv=Rect2(source.position+Vector2(0,last),box.size)
		var axis=turn.y+turn.x*(x-offset)/h
		var root=turn*(origin+Vector2(offset,last))
		var xf=Transform2D(turn.x,axis,root)
		var cast=Transform2D(FALL*turn.x,FALL*axis,pivot+FALL*(root-turn.origin))
		add_piece(layer,[box,uv],xf,tone*Color(1.+wave*.064*u,1.+wave*.06*u,1.+wave*.04*u),cast)
		last=y
		offset=x

func planted(at:Vector3,lift:float,width:float):
	contacts.append([(screen(at)+Vector2(0.,lift))*scale+shift,width*scale,clampf(1.-lift/27.,.0,1.)])

func glow(at,tint:Color,radius:float,gain:float):
	if gain>.02:glints.append([(screen(at) if at is Vector3 else at)*scale+shift,tint,radius*scale,gain])

func begin(m,clock:float):
	parts=[]
	glints=[]
	vents=[]
	contacts=[]
	height=0.
	head_box=Rect2()
	scale=1.
	shift=Vector2(0,-m.get("aloft",.0))
	cast_shift=-SUN*shift.y
	cast_box=Rect2()
	# Feet stay in place as the spine takes the blow. Never move a
	# committed weapon off the line used to test a hit.
	recoil=Vector2.ZERO
	if m.hit>.0 and (m.phase<.0 or m.has("fallen")) and m.has("recoil"):
		var age=clampf(1.-m.hit/.15,.0,1.)
		recoil=m.recoil*(sin(age*PI)*(1.-age)*1.61)
	priority=0
	screen_dir=m.dir if m.dir!=Vector2.ZERO else Vector2.RIGHT
	view(facing(screen_dir))
	t=clock+m.seed
	phase=m.phase
	falling=m.get("fallen",.0)
	entering=.0
	land=.0
	if m.get("arrival",.0)>.0:
		var wake=GATE.progress(m)
		entering=1.-smoothstep(.17,.57,wake)
		land=pulse(wake,.31,.525,.543,.92)
	flinch_back=pulse(falling,.0,.091,.114,.268)
	collapse=smoothstep(.094,.381,falling)
	settle=smoothstep(.226,.432,falling)-.142*pulse(falling,.414,.478,.48,.57)
	action=1.-smoothstep(.0,.236,falling)
	recovery=.0
	stagger=.0
	released=false
	if m.get("broken",.0)>.0 and m.has("released_at") and phase<.0:
		var elapsed=maxf(.0,clock-m.released_at)
		stagger=smoothstep(.0,.23,elapsed)*smoothstep(.0,.21,m.broken)*action
		if elapsed<.224:
			phase=m.released_pose
			# Keep the time of the break fixed. Wind-up and release
			# melt into rest without playing the canceled impact.
			released=true
			recovery=smoothstep(.0,.224,elapsed)
			action*=1.-recovery
	hurt=maxf(pow(clampf(m.hit/.15,0.,1.),1.3),stagger*.74)
	load_up=pulse(phase,.0,.36,.44,.60)
	strike=pulse(phase,.409,.616,.654,.96)
	release=smoothstep(.43,.64,phase)
	flare_up=pulse(phase,.07,.45,.56,.77)
	drift=clampf(m.get("motion",m.speed),0.,1.)*(1.-pulse(phase,.0,.2,.79,.99))
	step=m.get("stride",t*.97)
	var axis:Vector2=m.get("track",Vector2(c,s))
	track=Vector3(axis.x,axis.y*FLOOR_RATIO,.0)
	breath=sin(t*2.83)
	if falling>.0 or released:
		drift*=(1.-smoothstep(.0,.236,falling))
		strike*=action
		flare_up*=action
		load_up*=action
		breath*=1.-collapse
		hurt*=1.-smoothstep(.0,.236,falling)
	raw_muzzle=Vector3(0,-46,46)

static func higher(a:Array,b:Array)->bool:
	return a[0]<b[0] or (a[0]==b[0] and a[1]<b[1])

func finish(m):
	parts.sort_custom(higher)
	m.paint=parts
	m.glints=glints
	m.contacts=contacts
	m.vents=vents
	m.top=height
	m.head_box=head_box
	m.muzzle=screen(raw_muzzle)*scale+shift
	m.cast_box=cast_box

func shadow(a:Node2D,m,gain:=1.):
	var color=Color(.028,.021,.09)
	for contact in m.contacts:
		var size=Vector2(contact[1]*1.7,contact[1]*.65)
		a.draw_texture_rect(SOFT,Rect2(m.p+contact[0]-size,size*2.),false,Color(color,.88*contact[2]*gain))

func draw(a:Node2D,m,tint:Color,fade:=.0,yields:=false):
	var wash=clampf(m.hit/.15,0.,1.)
	var at=m.p.round()
	var color=tint+Color(.66,.38,.26,0.)*wash
	var forming=m.get("arrival",.0)>.0 and not m.has("fallen")
	var build=GATE.solid(m) if forming else 1.
	var foreground=m.p.y>=a.hero.y and absf(m.p.x-a.hero.x)<248. and m.p.y-a.hero.y<383.
	for cell in m.paint:
		var r=cell[2]
		var xform:Transform2D=cell[3]
		var hue=cell[4]*color
		if fade>.0:
			# The whole piece burns away in small cuts fastened to its
			# own pigment. Farther up the body, the fire catches later.
			var lag=clampf(-xform.origin.y/maxf(30.,m.top),.0,1.)*.37
			var ash=(fade-lag)/.63
			if ash>=1.:continue
			if ash>.0:hue.b=3.+m.cinder*2.+ash
		elif build<.998:
			# Assemble each piece through the shared fracture map.
			# Plates near the ground find their place just before the crest.
			var ink=GATE.RIM[clampi(m.room-1,0,2)]
			var crest=clampf(-xform.origin.y/maxf(30.,m.top),.0,1.)
			hue.b=3.+2.*ink+clampf((1.-build)*(.76+.62*crest),.0,.993)
		if foreground:hue.r+=6.
		if yields:hue.g+=6.
		# Preserve subpixel continuity for adjoining strips of cloth.
		xform.origin+=at
		a.draw_set_transform_matrix(xform)
		a.draw_texture_rect_region(ATLAS,r[0],r[1],hue)
	a.draw_set_transform(Vector2.ZERO)
	if not m.vents.is_empty() and a.has_method("flame"):
		for vent in m.vents:
			a.flame(at+vent[0],vent[1],vent[2],.91*(1.-fade))
	for light in m.glints:
		a.halo(at+light[0],light[1],light[2],light[3]*(1.-fade)*build)
