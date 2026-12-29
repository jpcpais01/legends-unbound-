extends RefCounted

# A knight is drawn from the actual direction of the encounter. +X looks
# at the opponent, +Y is the sword side and +Z is up from the flags.
const STUDIO=preload("res://studio.gd")
const FORGE=preload("res://forge.gd")
const FLAT=Vector2(1.,.695)
const Z=Vector3.BACK
const X=Vector3.RIGHT
const Y=Vector3.UP
const GUARD=0
const KING=1
const WARDEN=2
const PLUMES=3
var frames:=PackedVector4Array()
var look:=Vector2.RIGHT
var shape:=Rect2()
var shadow:=Rect2()
var height:=.0
var style:=0
var scale:=.72
var wave:=Vector3.ZERO
var flash:=.0
var gleam:=-1.
var printed
var stage
var shade

func _init(which:int):
	style=which
	scale=GAIN[style]
	frames.resize(3*STUDIO.JOINTS)
	for i in STUDIO.JOINTS:place(i,Vector3.ZERO,Basis.IDENTITY)

func place(k:int,p:Vector3,b:=Basis.IDENTITY):
	STUDIO.write(frames,k,b,p)

func xy(p:Vector3)->Vector2:
	return Vector2(look.x*p.x-look.y*p.y,(look.y*p.x+look.x*p.y)*.695-p.z)*scale

func project(p:Vector3)->Vector3:
	var h:=xy(p)/scale
	return Vector3(h.x,h.y,p.z)

func set_up(dir:Vector2):
	look=(dir/FLAT).normalized()
	if look==Vector2.ZERO:look=Vector2.RIGHT

static func pitch(yaw:float,tilt:float,slope:=.0)->Basis:
	return Basis(Z,yaw)*Basis(Y,-tilt)*Basis(X,slope)

# Both links meet at a single hinge. The hand can move across the
# body without the elbow turning inside out. The articulated lames
# telescope slightly on the longest stride.
func limb(bone:int,root:Vector3,end:Vector3,pole:Vector3,leg:=false):
	var vector=end-root
	var length=vector.length()
	var line=vector/maxf(.001,length)
	var out=pole.cross(line).normalized()
	if out.length_squared()<.5:out=Y
	var half=length*.5
	var link:=34.64 if leg else 35.17
	var hinge=(root+end)*.5+line.cross(out)*sqrt(maxf(2.17,link*link-half*half))
	var k=(root-hinge).normalized()
	var l=(hinge-end).normalized()
	var a=Basis(out.cross(k),out,k)
	var b=Basis(out.cross(l),out,l)
	var gain=maxf(1.,half/link)
	a.z*=gain
	b.z*=gain
	place(bone,hinge,a)
	place(bone+1,end,b)

func leg(a,side:int,hip:Vector3,reach:float):
	var gait=a.foot(a.step+(.5 if side>0 else .0),47.,16.)
	var direction:=Vector2(a.track.x,a.track.y/.695).rotated(-look.angle())
	var fold:float=-a.shift.y*.43
	var shoe=Vector3(side*reach-fold,side*18.,gait.y+fold*(1.3 if side==1 else .27))
	shoe+=Vector3(direction.x,direction.y,.0)*gait.x
	var k:=14 if side>0 else 17
	var sole=pitch(.15*side,-.021*side*gait.y)
	var ankle=shoe+sole.z*9.
	limb(k,hip,ankle,Vector3(1.,.19*side,-.21),true)
	place(k+2,shoe,sole)
	if fold<.7:a.planted(project(shoe+6.*X),gait.y,23.)

func arm(side:int,origin:Vector3,turn:Basis,palm:Vector3,grip:Basis,weight:float):
	var aim=palm-origin
	var span=aim.length()
	# At full extension reach with the shoulder before straightening
	# the elbow. This keeps the upper arm seated inside the spaulder.
	var shoulder=origin+aim.normalized()*clampf(span-69.,.0,13.)
	var lift=clampf(aim.z*.009+.22,-.13,.77)
	var rot=turn*pitch(.0,lift,.17*side*lift)
	place(6 if side>0 else 7,shoulder,rot)
	var k:=8 if side>0 else 11
	# Swing the elbow's rest plane with the arm. Projecting one
	# fixed pole loses its sign as a high guard crosses the face.
	var neutral=turn*Vector3(.8660254,.0,-.5)
	var pole=turn*Vector3(-.5,(1.26-.16*weight)*side,-.8660254)
	pole=Quaternion(neutral,aim.normalized())*pole
	limb(k,shoulder,palm,pole)
	place(k+2,palm,grip)

func complete(a,m):
	var boxes=FORGE.load_models(FORGE.WATCH).bounds[style]
	shape=STUDIO.project(frames,boxes,look,false).grow(2.)
	shadow=STUDIO.project(frames,boxes,look,true).grow(2.)
	a.height=maxf(-a.head_box.position.y,-shape.position.y*scale-a.shift.y)
	a.cast_box=Rect2(shadow.position*scale+a.cast_shift,shadow.size*scale)
	gleam=fposmod(a.t*.58,2.77)-.64
	flash=a.flare_up

# Cinder Warden. The cross peen is fixed to a real shaft. The striking
# face lands on the mark on the flags, even beside a pier where that
# mark had to be moved. All rotations are ahead of the wrist anchor.
func foundry(a,m):
	set_up(a.screen_dir)
	var walk:float=a.drift*sin(a.step*TAU)
	var lift:float=a.drift*absf(walk)
	var u:float=a.phase
	var cast:bool=m.pattern==1
	var slam:float=a.load_up*(.27 if cast else 1.)
	var drive:float=a.strike*(.2 if cast else 1.)
	var thrust:float=20.*drive-10.*slam-6.*a.hurt-12.*a.flinch_back+13.*a.collapse
	var hip=Vector3(.0,5.*walk,54.+lift*5.-3.*slam-7.*drive-34.*a.collapse)
	var hit:Vector2=(a.recoil/FLAT).rotated(-look.angle())
	var center=hip+Vector3(2.+thrust*.64+hit.x,hit.y,37.+1.78*a.breath+slam*6.-drive*8.-7.*a.collapse)
	var lean=.05*walk-.13*slam+.26*drive-.06*a.hurt-.12*a.flinch_back+.29*a.collapse
	var turn=pitch(-.09*walk+.26*slam-.23*drive,-lean,.04*walk)
	var head=center+Vector3(12.+thrust*.29+17.*a.settle,0.,51.+1.2*a.breath-4.*drive-22.*a.settle)
	var face=pitch(.046*walk-.16*drive,-lean*.74,.045*sin(a.t*1.93))
	place(2,center,turn)
	place(3,hip,pitch(.0,.0,.057*walk))
	place(4,head,face)
	a.head_box=Rect2(xy(head)+a.shift-Vector2(27.,41.),Vector2(54.,71.))
	for s in [-1,1]:
		var gait=a.foot(a.step+(.5 if s>0 else .0),42.,12.,.67)
		var direction:=Vector2(a.track.x,a.track.y/.695).rotated(-look.angle())
		var shoe=Vector3(-20.*s,27.*s,gait.y)+Vector3(direction.x,direction.y,.0)*gait.x
		var knee=14 if s>0 else 17
		var pivot=pitch(.17*s,-.013*gait.y)
		limb(knee,hip+Vector3(.0,18.*s,3.),shoe+9.*pivot.z,Vector3(1.,.34*s,.0),true)
		place(knee+2,shoe,pivot)
		a.planted(project(shoe+4.*X),gait.y,31.)
		var stack=center+turn*Vector3(-30.+s*6.,30.*s,27.-s*5.+a.breath)
		var perch=turn*pitch(.0,.18,-.129*s)
		place(20 if s==1 else 21,stack,perch)
		var mouth=stack+perch.z*24.
		a.vents.append([xy(mouth)+a.shift,.43+.23*a.flare_up+.34*a.flinch_back-.38*a.collapse,s*3.1])
		a.glow(project(mouth),a.FIRE,46.,.23+.16*a.flare_up)
	var left=center+turn*Vector3(6.,-39.,14.+walk*4.)
	var wrist=left+Vector3(40.-13.*walk-9.*slam-12.*drive,-8.-14.*drive,-39.+13.*slam+6.*drive+2.*a.breath)
	wrist=wrist.lerp(Vector3(38.,-47.,31.),a.collapse)
	var guard=pitch(-.368-.126*slam,-.24+.32*drive,.14*walk)
	place(1,wrist+14.*guard.x,guard)
	arm(-1,left,turn,wrist,Basis(guard.z,guard.y,-guard.x),slam)
	var shoulder=center+turn*Vector3(-4.,39.,16.-walk*4.)
	# Turn the striking surface down before landing. Solve back from
	# that point so the grip and iron head travel in a single arc.
	var plant=.0 if cast else smoothstep(.417,.62,u)*(1.-smoothstep(.72,.993,u))*(1.-a.recovery)
	var raise_arm=smoothstep(.04,.391,u)*(1.-smoothstep(.461,.843,u))*(1.-a.recovery)
	if cast:raise_arm*=.27
	var rest=shoulder+Vector3(27.+walk*9.,14.+4.*raise_arm,-39.+a.breath*2.7)
	var high=shoulder+Vector3(24.,24.,47.)
	var hand=rest.lerp(high,raise_arm)
	var yaw=.17+.073*walk+.19*raise_arm
	var tilt=.809+.083*walk+1.106*raise_arm
	var roll=-1.173+.14*a.breath+.32*raise_arm
	if plant>.0 and m.has("target"):
		var mark:Vector2=((m.target-m.p)/FLAT).rotated(-look.angle())
		var facing=-asin(clampf((46.-mark.y)/84.,-.96,.96))
		var end=Vector3(mark.x,mark.y,31.)-pitch(facing,.0).x*84.
		hand=hand.lerp(end,plant)
		yaw=lerp_angle(yaw,facing,plant)
		tilt*=1.-plant
		roll=lerpf(roll,-PI*.5,plant)
	if a.falling>.0:
		var drop=smoothstep(.0,.398,a.falling)
		hand=hand.lerp(Vector3(35.,56.,31.),drop)
		tilt*=1.-drop
		yaw=lerp_angle(yaw,.066,drop)
		roll=lerpf(roll,-PI*.5,drop)
	var steel=pitch(yaw,tilt,roll)
	arm(1,shoulder,turn,hand,steel,slam)
	place(0,hand,steel)
	var anvil=hand+84.*steel.x
	var impact=anvil+31.*steel.y
	m.mallet_height=anvil.z
	m.mallet=xy(impact)
	a.glow(project(impact),a.FIRE,58.,.18+.36*a.flare_up)
	var muzzle=center+turn*Vector3(42.,.0,.0)
	a.raw_muzzle=project(muzzle)
	if look.y>-.25:
		a.glow(a.raw_muzzle,a.FIRE,48.,.36+.31*a.flare_up+.08*cos(a.t*4.))
		a.glow(project(head+face.x*20.),a.FIRE,31.,.2+.22*a.flare_up)
	complete(a,m)

func dress(a,m,weapon:Array):
	set_up(a.screen_dir)
	var king=style==KING
	a.scale=scale
	var u:float=a.phase
	var walk=sin(a.step*TAU)*a.drift
	var stomp=absf(cos(a.step*TAU))*a.drift
	var spell=king and m.pattern in [1,3] and u>=.0
	var high=king and m.pattern==2 and u>=.0
	var lean=a.load_up*(.0 if spell else 1.)
	var charge=a.strike*(.35 if spell else 1.)
	var thrust=21.*charge-10.*lean-5.*a.hurt-14.*a.flinch_back+15.*a.collapse
	var weight=6.*lean+8.*charge+8.*a.stagger+12.*a.land
	var hip=Vector3(.0,2.*walk,67.+4.*stomp+1.6*a.breath-weight-36.*a.collapse)
	var spine=Vector3(5.+.68*thrust,1.6*walk,34.+2.4*a.breath-weight*.47-6.*a.settle)
	var sway=.06-.078*walk-.13*lean+.24*charge-.12*a.hurt-.17*a.flinch_back+.31*a.collapse
	var hit:Vector2=(a.recoil/FLAT).rotated(-look.angle())
	var recoil=Vector3(hit.x,hit.y,0.)
	var grip:Vector3=weapon[0]
	var point:Vector3=weapon[1]
	var yaw:float=weapon[2]
	var cross:float=weapon[3]
	var heave=cross if high else .0
	var cut=cross if not high and not spell and king else .0
	var stroke=clampf((u-.462)/.316,.0,1.)
	var twist=.129*walk+.26*lean-.49*charge
	if king:
		twist=lerpf(twist,.49-.97*smoothstep(.0,1.,stroke),cut)
		twist=lerpf(twist,-.173,heave)
	else:twist=lerpf(twist,.34*lean-.37*charge,cross)
	var center=hip+spine+recoil
	var shoulder=pitch(twist,-sway,.046*walk-.071*charge)
	var head=center+Vector3(5.+.23*thrust+16.*a.settle+8.*a.stagger,.0,
		41.+sin(a.t*2.83+.41)-3.*charge-15.*a.settle-6.*a.stagger)+recoil*.35
	var cant=sway+.086*sin(a.t*1.83)+.39*a.settle
	var face=pitch(.36*twist,-.67*cant,.044*walk-.048*cross)
	place(2,center,shoulder)
	place(3,hip,pitch(twist*.35,.0,.052*walk))
	place(4,head,face)
	var clasp=center+shoulder*Vector3(-14.,.0,23.)
	var wind=.091*sin(a.t*1.71)+.154*a.drift+.131*charge
	var rise=.091+.18*a.drift+.161*lean+.88*a.collapse
	place(20,clasp,pitch(twist*.65,-rise,wind))
	wave=Vector3(a.t*3.42,2.15+1.51*a.drift+1.9*charge,1.)
	place(21,hip+Vector3(16.,.0,2.),pitch(.08*twist,.31+.176*walk+.41*charge+.81*a.collapse,.08*a.breath))
	for s in [-1,1]:
		leg(a,s,hip+Vector3(.0,s*12.,.0),15.+8.*charge)
	var box=Rect2(xy(head)+a.shift-Vector2(25.,31.)*scale,Vector2(50.,61.)*scale)
	if king:
		var unbind=smoothstep(.245,.78,a.falling)
		var lift=Vector3(-13.,.0,86.)*unbind
		var crest=head+face.z*(39.+1.9*cos(a.t*3.1))+lift
		var orbit=a.t*.18+.67*lean+.14*charge-1.6*unbind
		var disc=head+Vector3(-26.,.0,6.)+Vector3(-22.,.0,71.)*unbind
		place(5,crest,pitch(.13*sin(a.t*.9),-.29*cant,-.1*walk))
		place(22,disc,pitch(.16*twist,.19,orbit))
		box=box.merge(Rect2(xy(crest)+a.shift-Vector2(28.,51.)*scale,Vector2(56.,64.)*scale))
		m.socket_back=xy(clasp)+a.shift
		m.socket_height=clasp.z*scale-a.shift.y
		m.erase("plumage")
		a.glow(project(crest),Color("ff63a4"),77.,.09+.18*a.flare_up)
		if look.y>-.11:a.glow(project(head+face.x*17.),a.RUBY,24.,.29+.17*lean)
	else:box=box.expand(xy(head+face*Vector3(-12.,0.,43.))+a.shift)
	a.head_box=box
	# The edge points into the cut. Unwrap pitch through the vertical on
	# an overhead stroke so the blade, pommel and fingers never flip.
	var axis=(point-grip).normalized()
	var tilt=atan2(axis.z,axis.x*cos(yaw)+axis.y*sin(yaw))
	var roll=-1.138+.11*a.breath+.21*walk
	if king:
		roll=lerpf(roll,-PI*.5-.26*lean+.15*charge,heave)
		roll=lerpf(roll,-2.61-.37*sin(PI*stroke),cut)
	else:roll=lerpf(roll,-1.62-.61*charge,cross)
	var blade=pitch(yaw,tilt,roll)
	place(0,grip,blade)
	m.edge=xy(point)+a.shift
	m.hilt=xy(grip)+a.shift
	m.cutting=not spell and m.phase>.472 and m.phase<.76 and not m.has("fallen")
	if king and u>=.0 and u<.95:a.glow(project(point),a.RUBY,43.,.66*lean+.15*charge)
	arm(1,center+shoulder*Vector3(-4.*walk+4.*lean,27.,16.),shoulder,grip,blade,lean)
	var left=center+shoulder*Vector3(4.*walk-4.*lean,-27.,16.)
	var open=a.pulse(u,.0,.39,.61,.92)*a.action if spell else .0
	var wrist=left+Vector3(13.+walk*12.-14.*charge+9.*lean+26.*open,
		-10.-2.*a.breath-10.*open,-49.+82.*open+11.*lean)
	var hand=pitch(-.52,.411+.095*a.breath+open*.64,.22*a.breath)
	var empty=wrist
	if king:
		wrist=empty.lerp(grip-16.*blade.x,heave)
		hand=hand.slerp(blade,heave)
	else:
		var armed=m.get("buckler",true)
		if armed or a.released:
			wrist=wrist.lerp(left+Vector3(38.+walk*4.,4.,-25.+walk*4.+a.breath),1.-a.recovery)
		wrist=wrist.lerp(left+Vector3(23.,23.,-19.),a.stagger)
		# The shield pivots around the hidden leather handgrip. At
		# full thrust the guard braces the haft behind the spearhead.
		var guard=pitch(-.064,-.096+.051*walk,.09*walk+.032*a.breath)
		var outward=axis.cross(Z).normalized()
		var brace=Basis(outward,axis.cross(outward),axis)
		guard=guard.slerp(brace,cross)
		var support=grip+axis*(28.-10.*charge)
		wrist=wrist.lerp(support,cross)
		# Keep an unbroken buckler strapped through a fatal hit. As
		# the free wrist settles, turn the rim down onto the stone.
		wrist=wrist.lerp(Vector3(38.,-38.,15.) if armed else Vector3(45.,-34.,9.),a.collapse)
		guard=guard.slerp(pitch(-.52,.87,.13),a.collapse)
		var anchor=wrist+guard.x*13.
		hand=Basis(guard.z,guard.y,-guard.x)
		if armed:
			place(1,anchor,guard)
			m.rim=xy(anchor)+a.shift
			if guard.x.dot(Vector3(look.y,look.x,.695))>.0:
				a.glow(project(anchor+guard.x*22.),a.BLUE,41.,.23+.082*sin(a.t*4.2))
		else:place(1,wrist,Basis.IDENTITY.scaled(Vector3.ZERO))
	if king:wrist=wrist.lerp(Vector3(45.,-34.,9.),a.collapse)
	a.raw_muzzle=project(wrist+Vector3(6.,.0,4.))
	if open>.0:a.glow(a.raw_muzzle,a.RUBY,62.,open*.76)
	arm(-1,left,shoulder,wrist,hand,lean)
	complete(a,m)



# Each visible actor gets two short-lived views into the same meshes.
# The viewport pool belongs to its scene, so opening the guide never
# overwrites a frozen opponent or a still-falling king on the field.
const VIEWS=[Vector2i(424,418),Vector2i(744,696),Vector2i(392,468)]
const ROOTS=[Vector2(212,276),Vector2(372,505),Vector2(196,342)]
const GAIN=[.72,1.09,1.]

const KING_SUN=Vector2i(372,261)
const KING_FOOT=Vector2(157,111)

func mount(owner:Node,pool:Array,index:int,study:bool,wings:Array=[]):
	if index==pool.size():
		var pair=[STUDIO.new(false,FORGE.WATCH),STUDIO.new(true,FORGE.WATCH)]
		for page in pair:owner.add_child(page)
		pool.append(pair)
	stage=pool[index][0]
	shade=pool[index][1]
	var zoom=1. if study and style==GUARD else GAIN[style]
	if stage.size!=VIEWS[style] or not is_equal_approx(stage.scale,zoom):
		stage.resize(VIEWS[style],ROOTS[style],zoom)
		stage.material.set_shader_parameter("stature",1.56 if style!=GUARD else 1.32)
		if style==KING:shade.resize(KING_SUN,KING_FOOT,.39)
		else:shade.resize(STUDIO.SUN,Vector2(91,59),.39)
	stage.select(style)
	shade.select(style)
	if wings:
		var props=FORGE.load_models(FORGE.WATCH).bounds[PLUMES]
		for side in wings:
			shape=shape.merge(STUDIO.project(side,props,Vector2.RIGHT,false).grow(2.))
			shadow=shadow.merge(STUDIO.project(side,props,Vector2.RIGHT,true).grow(2.))
	if FORGE.mobile():
		stage.matrices=frames
		shade.matrices=frames
		stage.extent=shape
		shade.extent=shadow
		stage.fit()
		shade.fit()
		if not printed:printed=preload("res://creature_print.gd").new()
		if printed.render(self,stage,shade,true,wings):return
		printed=null
	for page in [stage,shade]:
		if page.leaves or wings:page.array_wings(wings,PLUMES,flash,gleam)
		page.matrices=frames
		page.material.set_shader_parameter("breeze",wave)
	stage.expose(look,flash,gleam,shape)
	shade.expose(look,.0,.0,shadow)

func draw(canvas:Node2D,foot:Vector2,hue:Color):
	if not is_instance_valid(stage):return
	var zoom:float=scale/stage.scale
	var dest=Rect2(foot+(stage.crop.position-stage.offset)*zoom,stage.crop.size*zoom)
	if printed:canvas.draw_texture_rect_region(printed.image,dest,printed.surface,hue)
	else:canvas.draw_texture_rect_region(stage.get_texture(),dest,stage.crop,hue)

func cast_on(canvas:Node2D,foot:Vector2,alpha:float):
	if not is_instance_valid(shade):return
	var zoom:float=scale/shade.scale
	var dest=Rect2(foot+(shade.crop.position-shade.offset)*zoom,shade.crop.size*zoom)
	var tex=printed.shadow if printed else shade.get_texture()
	canvas.draw_texture_rect_region(tex,dest,printed.floor_box if printed else shade.crop,Color(1.,4.,1.,alpha))
