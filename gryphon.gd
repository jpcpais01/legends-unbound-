extends "res://kin.gd"

# The breast, cere and wing wrists share one spatial pose. Long
# primaries turn over one by one on the return stroke.
const BEAK=Vector3(31.,.0,-12.)
var bill:=Vector3.ZERO
var brush:=Vector3.ZERO

func animate(a,m):
	begin(a,m)
	study_scale=1.156
	stature=1.84
	var t:float=a.t
	var u:float=a.phase
	var stride:float=a.drift*sin(a.step*TAU)
	var rise:float=a.drift*absf(stride)
	var beat:float=sin(t*2.32+.06*sin(t*4.82))
	var spring:float=a.pulse(u,.29,.49,.56,.67)*a.action
	var launch:float=a.strike
	var back:float=a.load_up
	var thrust:float=launch*19.-back*13.-a.hurt*7.
	var hip:=Vector3(-35.+thrust*.25,1.64*stride,59.+rise*7.+2.*a.breath-6.*back+14.*spring-33.*a.settle)+kick*.16
	var front:=Vector3(34.+thrust,-1.34*stride,68.+2.*a.breath+launch*3.-back*13.+15.*spring-4.*rise+9.*a.flinch_back-45.*a.collapse)+kick*.61
	var center:=hip.lerp(front,.5)
	var bow:=pitch(.04*stride,atan2(front.z-hip.z,front.x-hip.x),.08*stride-.307*a.collapse)
	var spine=bow
	spine.x*=front.distance_to(hip)/69.
	spine.y*=1.+.037*a.breath
	place(0,center,spine)
	var idle:float=(1.-a.drift)*(1.-smoothstep(-.1,.24,u))
	var gaze:float=.227*sin(.88*t)*idle+.081*cos(2.07*t)
	var bowing:float=-.11-.069*sin(t*1.74)+.154*back-.22*launch-.262*a.settle
	var crest=front+Vector3(17.+5.*launch,1.79*a.breath,32.+3.*sin(t*2.1)-23.*launch+5.*back+7.*a.flinch_back-23.*a.settle)+kick*.26
	crest.z=maxf(22.,crest.z)
	var mask=pitch(gaze,bowing+.11*a.hurt,.053*sin(1.71*t)+.18*a.settle)
	var neck=pitch(gaze*.51,.097-.223*launch+.114*back+.24*a.flinch_back-.651*a.settle,.067*stride)
	var breast=front.lerp(crest,.19)
	place(1,breast,neck)
	place(7,breast+neck*Vector3(26.65,.0,-3.61),neck)
	place(2,crest,mask)
	var gape:float=-.031-.041*sin(2.61*t)-.43*launch-.27*a.hurt
	place(3,crest+mask*Vector3(12.,.0,-5.47),mask*pitch(.0,gape))
	bill=crest+mask*BEAK
	head(a,crest+mask.x*4.,21.,22.)
	a.raw_muzzle=project(bill)
	tail(a,hip,beat)
	for i in [1,0]:
		var s:int=1-2*i
		place(44+i,crest+mask*Vector3(-14.,3.*s,8.61),mask*pitch(.0,.11*beat+.187*launch,.197*s))
		var eye=crest+mask*Vector3(18.14,14.18*s,4.11)
		var incidence=Vector3(look.y,look.x,.695).dot(mask*Vector3(.721,.71*s,.24))
		a.glow(project(eye),a.BLUE,28.,clampf(incidence,.0,1.)*(.133+.27*flash))
		paws(a,i,s,front,hip,spring)
		var shoulder=center+bow*Vector3(11.,17.*s,16.9+beat)
		spread(a,i,s,shoulder,spring,beat)
	complete(a)

func paws(a,i:int,s:int,front:Vector3,hip:Vector3,spring:float):
	for j in 2:
		var fore=j==0
		var slide:Vector2=a.foot(a.step+(.5 if s>0 else .0)+(.0 if fore else .41),47.,21.,.55)
		var joint=(front if fore else hip)+Vector3(-5. if fore else 4.,s*(21. if fore else 18.),1.)
		var advance:float=41.+17.*a.strike+22.*a.collapse if fore else -42.-9.*a.strike-8.*a.settle
		var up:float=slide.y+spring*(33. if fore else 17.)
		var paw=Vector3(advance+s*(9. if fore else -10.),s*23.,up)+track*slide.x
		var roll:=pitch(.112*s,.013*up,.017*slide.y*s)
		var ankle=paw+roll.z*7.72
		var k:=8+3*(2*i+j)
		var pole:=Vector3(-1. if fore else 1.,.51*s,.0)
		pair(k,k+1,joint,ankle,-Z,pole,33.13 if fore else 30.38,32.,31.,fore)
		place(k+2,paw,roll)
		a.planted(project(paw+8.*roll.x),up,21.)

func tail(a,hip:Vector3,beat:float):
	var anchor=hip+Vector3(-12.,.0,2.)
	var t:float=a.t*2.45
	# Four short vertebrae describe one wave from the rump into the fan.
	# Each collar shares its endpoint with the next length of tail.
	var elbow=anchor
	for j in 4:
		var lag=t-.36*j
		var sway:float=.073+.49*sin(lag)+.066*cos(t*.62-.43*j)
		var lift:float=-.392+.465*j+.177*sin(lag+.3)+.082*beat-.61*a.settle
		var heading=pitch(sway,PI*.5-lift)
		var end=elbow+heading.z*17.
		place([4,46,5,47][j],elbow,heading)
		elbow=end
	var tip=pitch(.43*sin(t-1.42),.173+.163*sin(t-1.26)+.57*a.settle,
		.167*sin(t-1.6)-.113)
	place(6,elbow,tip)
	brush=elbow+tip.z*37.
	a.glow(project(elbow+tip.z*8.),a.BLUE,23.,.164)

func spread(a,i:int,s:int,shoulder:Vector3,spring:float,beat:float):
	var t:float=a.t
	var u:float=a.phase
	var wind:float=a.load_up
	var flight:float=a.pulse(u,.153,.421,.51,.741)*a.action
	var strike:float=a.strike
	var tension:float=.11*beat+.81*wind+.282*spring+.521*a.flinch_back
	var fallen:float=a.settle
	var pull:float=.291*strike
	var pulse:float=sin(t*2.32-.46)
	var open:float=.73*flight+.21*wind
	# Lift from the scapula, spread the wrist, then give ground on
	# contact. All vectors are expressed relative to this shoulder.
	var pivot=pitch(s*(.623-.231*open+.061*beat),-.037*beat,
		s*(.72+.273*tension-.23*pull-.931*fallen))
	var elbow=shoulder+pivot.y*(39.*s)
	var cuff=pitch(s*(.731-.573*open+.091*pulse-.32*fallen),.033*beat,
		s*(.3+.516*open+.16*pulse-.37*strike-.633*fallen))
	var wrist=elbow+cuff.y*(41.*s)
	place(20+i,shoulder,pivot)
	place(22+i,elbow,cuff)
	place(24+i,shoulder+Vector3(5.,6.*s,-6.),pitch(-.21*s,-.144,.073*s*beat))
	var drive:float=a.pulse(u,.303,.527,.571,.789)*a.action
	for j in 9:
		var k=j/8.
		var lag=sin(t*2.32-.823-.37*k)
		var wave=1.-k
		var root=wrist-cuff.y*(s*36.*k)-cuff.x*(15.*k)
		var yaw:float=.994+.692*k-(.597+.165*k)*open+.107*lag-.187*fallen
		var roll:float=.68-.979*k+.381*open+.131*lag+.18*drive-.711*strike-.81*fallen
		var tilt:float=.63*(1.-open)-.24+.124*wave*lag
		# A folded feather still has its whole length. Twist the face
		# towards the body as it comes in instead of flattening the span.
		var pose=pitch(yaw*s,tilt,roll*s)
		pose=pose*Basis(Y,s*(.63*wave-.367+.43*fallen))
		place(26+9*i+j,root,pose)
