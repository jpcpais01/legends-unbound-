extends "res://kin.gd"

# A single sapling can be seen turning around the old heart. The crown
# sways a fraction after the skull. The talons have an actual planting
# point in the world, even during a step towards the player.
const TACTICS=preload("res://encounters.gd")
const NAIL=Vector3(7.,.0,-21.5)
const FINGER=Vector3(8.61,.0,1.51)
var thorn:=Vector3.ZERO
var seed:=Vector3.ZERO

func animate(a,m,asleep:float):
	begin(a,m)
	study_scale=1.36
	stature=1.62
	var gait:float=a.step*TAU
	var sway:float=a.drift*sin(gait)
	var low:float=a.drift*absf(sin(gait))
	var raise:float=a.load_up
	var pulse:float=a.breath
	var reach:float=a.strike
	var plant:bool=m.pattern==TACTICS.BITE
	var dip:float=(1. if plant else .421)*reach
	var doze:float=asleep*asleep
	var fall:float=a.collapse
	var rise:float=78.6+4.18*low-16.2*dip+3.18*raise-42.72*fall-28.*asleep+1.86*pulse
	var lunge:float=12.4*dip-8.6*raise-5.8*a.hurt-14.2*a.flinch_back+14.*fall
	var trunk:=Vector3(lunge,sway*5.2+.67*cos(a.t*1.3),rise)+kick*.31
	var turn:float=-.112-.14*sway+.281*raise-.36*dip+.049*sin(a.t*1.18)
	var lean:float=-.067-.035*pulse+.134*raise-.238*dip+.31*a.hurt+.27*a.flinch_back-.762*a.settle-.44*asleep
	var pose:=pitch(turn,lean,.103*sway-.047*raise+.39*fall)
	var spine:=pose
	spine.y*=1.+.034*pulse
	spine.z*=1.+.024*pulse-.052*low
	place(0,trunk,spine)
	var heart:=trunk+spine*Vector3(23.86,.0,-3.76)
	var size:float=1.+.057*pulse+flash*.17
	place(5,heart,pose.scaled(Vector3.ONE*size))
	var heat:float=clampf(1.48*Vector3(look.y,look.x,.695).dot(pose.x),.0,1.)
	a.glow(project(heart),a.ORCHID,41.,(.17+.034*pulse+.33*flash)*heat)
	var loom:float=.073*sin(a.t*.97)+.056*sin(a.t*2.7+.3)
	var forehead=trunk+spine*Vector3(21.81+.26*lunge,.0,29.3+1.55*sin(a.t*2.)+2.6*raise)
	forehead+=kick*.612+Vector3(.0,.0,6.*a.flinch_back-4.*fall-14.12*doze)
	var neck:=pitch(.4*turn+loom,-.103+.13*raise-.24*dip+.117*a.hurt-.468*a.settle-.66*doze,
		.051*sin(a.t*1.77)+.156*fall-.11*raise)
	place(1,forehead,neck)
	place(2,forehead+neck*Vector3(1.,.0,-8.),neck*pitch(.0,-.08-.069*pulse-.498*reach-.194*a.hurt))
	head(a,forehead+neck.x*4.,21.,21.)
	var pelvis:=trunk+spine*Vector3(-3.,.0,-31.)
	pelvis.z=maxf(16.,pelvis.z)
	var hips:=pitch(.129*sway-.14*raise+.17*dip,.0,.047*sway)
	# Keep the leading stance first in the contact list on every body.
	for i in [1,0]:
		var s:int=1-2*i
		leg(a,i,s,pelvis,hips)
		var pin=forehead+neck*Vector3(-4.-s*3.01,s*14.27,13.18)
		var lag:float=sin(a.t*2.5+.64*s)
		place(3+i,pin,neck*pitch(.051*lag,.062*lag+.18*raise-.285*reach+.253*a.flinch_back,
			(.061*lag-.28*a.settle+.267*asleep)*s))
		var eye=forehead+neck*Vector3(16.,9.67*s,1.61)
		var ray=neck*Vector3(.92,.44*s,.23)
		var seen=clampf(1.38*ray.dot(Vector3(look.y,look.x,.695)),.0,1.)
		a.glow(project(eye),a.ORCHID,28.,(.23+.32*flash)*seen)
		var socket=trunk+spine*Vector3(-.25,s*35.2,14.4+3.11*s*sway)+kick*.21
		place(6+i,socket,pose*pitch(.111*s,.21*dip-.35*raise,.226*s*raise))
		arm(a,m,i,s,socket,sway,asleep,plant)
	a.raw_muzzle=project(seed)
	complete(a)

func leg(a,i:int,s:int,pelvis:Vector3,hips:Basis):
	var gait=a.foot(a.step+(.5 if s>0 else .0),43.,13.,.65)
	var root=pelvis+hips.y*s*15.
	var sole=Vector3(-s*19.72,s*24.46,gait.y)+track*gait.x
	var toes:=pitch(.13*s+.17*a.collapse,.021*gait.y,.0)
	var ankle=sole+toes.z*11.41
	pair(8+i,10+i,root,ankle,-Z,Vector3(1.,s*.821,.0),27.72,30.,30.,false)
	place(12+i,sole,toes)
	a.planted(project(sole),gait.y,31.)

func arm(a,m,i:int,s:int,shoulder:Vector3,sway:float,asleep:float,plant:bool):
	var cast:bool=m.pattern==TACTICS.VOLLEY
	var fork:bool=m.pattern==TACTICS.THORNS
	var strength:float=(.55 if s<0 and cast else 1.)
	var up:float=a.load_up*strength
	var out:float=a.strike*strength
	var load:float=up*(1. if s>0 else .657)
	var pulse:float=sin(a.t*2.31+.47*s)
	var grab:=Vector3(22.7-6.84*s+15.3*s*sway,s*(13.41+4.16*pulse),-51.2+3.16*pulse)
	var lifted=Vector3(4.44,29.64*s,47.41)
	if fork:lifted=Vector3(17.2,17.*s,48.91)
	if cast:lifted=Vector3(6.7,21.8*s,42.81)
	grab=grab.lerp(lifted,load)
	var goal=shoulder+grab+Vector3(-17.*a.flinch_back,s*10.*a.flinch_back,27.*a.flinch_back)
	var roll:=pitch(.113*s,-.133+.074*pulse,-.174*s)
	roll=roll.slerp(pitch(-.293*s,1.471,-.276*s),load)
	var loose:float=.34-.51*up+.073*sin(a.t*1.8)
	if plant:
		var target=local(m.target-m.p)
		target.z=.0
		# The middle talon touches first. The neighbouring fingers
		# settle a few pixels higher, curving in on either side.
		target=target.limit_length(111.)
		if i==1:target+=Vector3(-9.,-39.,.0)
		var impact:=pitch(-.254*s,.0,.0)
		var wrist=target-impact*(FINGER+NAIL)
		roll=roll.slerp(impact,out)
		goal=goal.lerp(wrist,out)
		# Reach out in an arc over the mark. Passing straight through
		# the shoulder would force the forearm to whip round too fast.
		var arc:float=out*(1.-out)*4.*smoothstep(.0,.622,load)
		goal+=Vector3(34.4,11.67*s,21.21)*arc
		loose=lerpf(loose,.0,out)
	else:
		var palm=Vector3(59.,-9.*s,-6.) if cast else Vector3(36.,12.*s,-43.)
		goal=goal.lerp(shoulder+palm,out)
		roll=roll.slerp(pitch(-.274*s,.617 if cast else -.159,.21*s),out)
		loose=lerpf(loose,-.512 if cast else .13,out)
	goal=goal.lerp(Vector3(39.-13.*s,s*46.81,22.),sqrt(asleep))
	goal=goal.lerp(Vector3(53.-s*11.,s*52.,19.),a.collapse)
	roll=roll.slerp(pitch(.533*s,.09,.0),maxf(asleep,a.collapse))
	pair(14+i,16+i,shoulder,goal,Vector3(.581,.61*s,-.49),Vector3(-.92,1.16*s,-.312),
		39.,37.,37.,true)
	place(18+i,goal,roll)
	for j in 5:
		var offset:=float(j-2)
		var base=goal+roll*(FINGER+Vector3(-1.04*offset*offset,offset*5.236*s,.0))
		var finger=roll*pitch(.033*offset*s,loose+.069*offset*offset,-.023*offset*s)
		place(20+5*i+j,base,finger)
		if i==0 and j==2:
			thorn=base+finger*NAIL
			seed=base+finger*Vector3(11.,.0,-9.) if not plant else thorn
	if up+out>.075:
		a.glow(project(goal),a.ORCHID,47.,.23*up+.19*out)
