extends RefCounted

# Living bodies keep one continuous forward axis. The joints that move
# the metal also drive the glints, hit probes and cast shadows.
const GATE=preload("res://procession.gd")
const FLOOR_RATIO=.695
const FIRE=Color("ff813c")
const ORCHID=Color("dc7bff")
const BLUE=Color("61f8ff")
const RUBY=Color("ff3e5e")
# Each joint carries its height alongside its screen coordinates. Keep
# the ink and the floor projection in the same rig, even on a sidestep.
const SUN=Vector2(.48,.31)
var cast_box:Rect2
var cast_shift:Vector2
const KIN=preload("res://kin.gd")
var flock=preload("res://aviary.gd").new()
var gallery:Array=[]
var sitting:=0

func open():
	sitting=0
	flock.open()

func expose(owner:Node,m,study:=false):
	if not m.has("harness"):return
	if m.harness is KIN:
		flock.expose(owner,m.harness,study)
		return
	var wings=[]
	if m.harness.style==m.harness.KING and m.get("mantle",.0)>.19:
		var crown=owner.crown if study else owner.vows.crown
		wings=crown.enamel(m)
	m.harness.mount(owner,gallery,sitting,study,wings)
	if wings:
		var surface:Rect2=m.harness.shadow
		m.cast_box=Rect2(surface.position*m.harness.scale+SUN*m.get("aloft",.0),surface.size*m.harness.scale)
	sitting+=1

var glints:Array=[]
var vents:Array=[]
var contacts:Array=[]
const SOFT=preload("res://art/bloom.tres")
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

static func screen(joint:Vector3)->Vector2:
	return Vector2(joint.x,joint.y)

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

func planted(at:Vector3,lift:float,width:float):
	contacts.append([(screen(at)+Vector2(0.,lift))*scale+shift,width*scale,clampf(1.-lift/27.,.0,1.)])

func glow(at,tint:Color,radius:float,gain:float):
	if gain>.02:glints.append([(screen(at) if at is Vector3 else at)*scale+shift,tint,radius*scale,gain])

func begin(m,clock:float):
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
	screen_dir=m.dir if m.dir!=Vector2.ZERO else Vector2.RIGHT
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
	var axis:Vector2=m.track if m.has("track") else (screen_dir/Vector2(1.,FLOOR_RATIO)).normalized()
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

func finish(m):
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
	var foreground=m.p.y>=a.hero.y and absf(m.p.x-a.hero.x)<(358. if m.has("mantle") else 248.) and m.p.y-a.hero.y<383.
	if fade>.0:color.b=3.+m.cinder*2.+minf(.999,fade)
	elif build<.998:
		var ink=GATE.RIM[clampi(m.room-1,0,2)]
		color.b=3.+2.*ink+clampf(1.-build,.0,.999)
	if foreground:color.r+=6.
	if yields:color.g+=6.
	m.harness.draw(a,at+Vector2(.0,-m.get("aloft",.0)),color)
	if not m.vents.is_empty() and a.has_method("flame"):
		for vent in m.vents:
			a.flame(at+vent[0],vent[1],vent[2],.91*(1.-fade))
	for light in m.glints:
		a.halo(at+light[0],light[1],light[2],light[3]*(1.-fade)*build)
