extends "res://kin.gd"

const HUNT=preload("res://hunt.gd")
# Upper canine roots are at (19.41, +/-5.3, -5.78) on the skull.
# The sockets of damage, sparks and the guide all use their real tips.
const FANGS=Vector3(19.,.0,-10.65)

func animate(a,m,asleep:float):
	begin(a,m)
	var theta:float=a.step*TAU
	var trot:float=a.drift*sin(theta*2.-.63)
	var bound:float=a.drift*absf(sin(theta))
	var force:float=m.get("pounce",.0)*a.action
	var u:float=a.phase
	var surge:float=HUNT.head(a.load_up,a.strike,a.hurt)-41.-5.*a.strike
	var arc=clampf((u-.332)/.343,.0,1.)
	var lift=4.*arc*(1.-arc)*force
	var landing=a.pulse(u,.618,.71,.731,.927)*force
	m.clearance=lift
	var lower:float=a.load_up*(8.+4.*force)-4.*a.strike+11.*a.land-9.*a.entering-25.*lift+8.*landing
	var shoulder_z:float=41.+2.*a.breath+3.4*trot-lower+7.*a.flinch_back-26.*a.collapse-21.*asleep
	var hip_z:float=35.+a.breath-2.8*trot+2.6*bound-2.7*a.load_up-19.*a.settle+7.*a.entering-4.*a.land-15.*asleep
	hip_z+=27.*lift-6.*a.pulse(u,.687,.779,.796,.952)*force-6.*force*a.load_up
	surge+=5.*a.collapse-6.*a.flinch_back+6.*asleep
	var sway:float=.36*sin(a.t*1.7)+a.drift*1.66*sin(theta)
	var neck:=Vector3(25.+surge,sway,shoulder_z+3.)+kick*.61
	var hip:=Vector3(-26.+surge*.47,-sway*.7,hip_z)+kick*.14
	var back:=neck-hip
	var spine:=pitch(atan2(back.y,back.x),atan2(back.z,Vector2(back.x,back.y).length())-.049,
		.039*sin(theta+.2)*a.drift+.52*a.collapse)
	spine.x*=back.length()/51.
	spine.y*=1.+.037*a.breath
	spine.z*=1.+.017*a.breath-.147*a.load_up
	var middle:=hip.lerp(neck,.55)
	place(0,middle,spine)
	a.glow(project(middle+spine*Vector3(4.,1.,34.)),a.ORCHID,41.,.172+.076*sin(a.t*3.2))
	# Flexion travels down the tail a fraction behind the hindquarters.
	var swing:float=.35*sin(a.t*2.7)+.21*sin(a.t*4.51-1.)+.245*a.drift*cos(theta-.42)
	var rump:=hip+Vector3(-5.,.0,2.1)
	var plume:=pitch(swing,-.176+.115*sin(a.t*3.1)+.213*a.strike-.218*a.load_up+.34*lift-.26*landing+.32*a.collapse)
	place(3,rump,plume)
	place(4,rump-plume.x*16.,pitch(.53*sin(a.t*2.7-.81)+swing*.52,-.533+.272*sin(a.t*3.1-.78)+.17*a.strike+.33*lift-.46*landing+.55*a.settle))
	# Keep both teeth together around the attack path while the mandible
	# closes. On the approach the nose tracks independently of the chest.
	var bite:float=a.pulse(u,.12,.417,.542,.627)*a.action+.71*a.flinch_back
	var hold:float=a.pulse(u,.0,.362,.702,.958)
	var bob:float=sin(theta-.36)*a.drift*2.+3.7*a.hurt-.92*a.breath+5.*a.flinch_back+2.7*a.collapse
	var search:float=(1.-hold)*(1.-.77*a.drift)*(1.-asleep)
	var head_z:float=shoulder_z-4.1+bob-4.*a.strike-8.*lift-6.*asleep*asleep
	var yaw:float=search*(.168*sin(a.t*1.17)+.058*sin(a.t*3.63-.43))
	var nod:float=-.14-.073*a.breath+.24*a.load_up-.104*a.strike+.22*a.hurt+.31*a.flinch_back-.23*a.settle
	var skull:=pitch(yaw,nod,.054*search*sin(a.t*2.17)-.37*a.collapse)
	var brow:=Vector3(41.+surge+5.*a.strike,1.2*search*sin(a.t*2.3),head_z)+kick*.84
	# Pivot about the canine midpoint during the bite.
	var offset:=skull*FANGS-FANGS
	brow-=offset*hold
	place(1,brow,skull)
	var jaw:float=-.046-.61*bite-.033*sin(a.t*5.)-.148*a.pulse(u,.663,.719,.724,.803)
	place(2,brow+skull*Vector3(-2.51,.0,-6.04),skull*pitch(.0,jaw))
	head(a,brow+skull*Vector3(5.,.0,.0),19.,18.5)
	a.raw_muzzle=project(brow+skull*FANGS)
	m.fang=a.screen(a.raw_muzzle)+Vector2(0.,a.raw_muzzle.z)
	for s in [-1,1]:
		var twitch:float=pow(maxf(.0,cos(a.t*2.91+s*1.9)),13.)
		var ear:=pitch(s*(.19*twitch-.1*a.load_up),-.14+.59*lift+.15*asleep-.29*twitch,
				s*(-.29*a.strike-.23*a.collapse-.29*asleep+.18*twitch))
		place(19 if s>0 else 20,brow+skull*Vector3(-3.4,s*9.,7.31),skull*ear)
		var eye=brow+skull*Vector3(8.15,10.05*s,2.74)
		var facing:=skull*Vector3(.669,.81*s,.26)
		var lit=clampf(1.7*facing.dot(Vector3(look.y,look.x,.695)),.0,1.)
		a.glow(project(eye),a.FIRE,24.,lit*(.24+.52*flash)*(1.-.79*asleep))
		stride(a,s,hip,neck,spine,asleep,lift,landing,force)
	complete(a)

func stride(a,side:int,hip:Vector3,neck:Vector3,spine:Basis,asleep:float,lift:float,landing:float,force:float):
	var phase:float=a.phase
	var tempo:float=a.step+(.5 if side>0 else .0)
	var fore:Vector2=a.foot(tempo,35.5,15.)
	var rear:Vector2=a.foot(tempo+.43,35.5,13.)
	var base:=5 if side>0 else 12
	var spring:float=maxf(.0,sin((phase-.36)*PI/.34))*a.action if phase>.36 and phase<.7 else .0
	spring=maxf(spring,a.entering)
	var point:float=25.+side*10.+a.strike*14.-5.*a.load_up+22.*a.collapse+6.*a.land
	var lead:float=a.pulse(phase,.38,.564,.639,.847)*force
	point+=14.*lead-9.*lift+4.*landing+19.*asleep
	var paw:=Vector3(point,side*17.*(1.25+.23*a.collapse),fore.y+spring*17.+lift*26.)+track*fore.x
	var wrist:=pitch(.069*side,.02*fore.y-.45*lift+.18*lead)
	var ankle:=paw+wrist.z*4.36
	var start:=neck+spine*Vector3(-4.,side*16.,.0)
	var elbow:=start.lerp(ankle,.5)+Vector3(-6.-4.*spring-4.*asleep,1.8*side,-1.)
	span(base,start,elbow,X+Y*.24*side,20.)
	span(base+1,elbow,ankle,X+Y*.15*side,20.)
	place(base+2,paw,wrist)
	a.planted(project(paw+4.*X),paw.z,14.)
	var high:float=rear.y+a.strike*4.+a.pulse(phase,.352,.497,.524,.761)*force*26.
	var drag:=18.*lift-12.*landing
	paw=Vector3(-27.-side*7.-7.*a.strike-8.*a.settle-drag+9.*asleep,side*(14.+7.*a.settle),high)+track*rear.x
	wrist=pitch(.061*side,.017*rear.y-.72*lift)
	start=hip+spine*Vector3(1.,side*11.,.0)
	ankle=paw+wrist.z*4.04
	var knee:=start.lerp(ankle,.39)+Vector3(11.+2.*lift,side*(2.+5.*asleep),1.5)
	var hock:=start.lerp(ankle,.76)+Vector3(-5.3,side,.0)
	span(base+3,start,knee,X+Y*.19*side,18.)
	span(base+4,knee,hock,X+Y*.22*side,20.)
	span(base+5,hock,ankle,X+Y*.21*side,14.)
	place(base+6,paw,wrist)
	a.planted(project(paw+4.*X),paw.z,14.)
