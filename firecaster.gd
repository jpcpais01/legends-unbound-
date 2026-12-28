extends "res://kin.gd"

# Small movements start in the sternum. The shoulder and wrist follow
# one another, then the talons relax as the flame leaves the glove.
const CONTACT=preload("res://encounters.gd").CONTACT
const BIRD=preload("res://emberwing.gd")
const PALM=Vector3(8.,.0,4.46)
var perch:Vector3
var hook:Basis

func animate(a,m,asleep:float):
	begin(a,m)
	study_scale=1.74
	var gait:float=a.step*TAU
	var sway:float=a.drift*sin(gait)
	var bob:float=absf(cos(gait))*a.drift
	var cast:bool=m.get("falcon",false)
	var raise:float=a.load_up
	var fling:float=a.strike
	var fade:float=a.collapse
	var rise:float=35.+4.*bob-6.*raise+1.24*a.breath+3.*fling-24.*fade-16.*asleep
	var surge:float=7.1*fling-6.12*raise-4.1*a.hurt-14.2*a.flinch_back+12.*fade
	var hip:=Vector3(-3.+surge*.4,sway*2.,rise)+kick*.16
	var turn:float=-.11-.42*fling+.31*raise-.147*sway
	var lurch:float=-.23-.13*raise-.21*fling+.37*a.hurt+.061*a.breath+.41*a.flinch_back-.78*a.settle-.31*asleep
	var chest:=pitch(turn,lurch,-.052*sway+.103*fling+.41*a.settle)
	chest.z*=1.+.037*a.breath-.058*bob
	chest.y*=1.+.039*a.breath
	place(0,hip,chest)
	var belt:=pitch(.1+.13*sway+.11*raise-.227*fling,.0,.061*sway+.17*fade)
	place(3,hip,belt)
	var root:=hip+belt*Vector3(-10.,.0,.0)
	var lash:float=.27*sin(a.t*3.1+gait*.16)
	var tail:=pitch(-.21+lash+.32*raise-.41*fling,.42+.161*sin(a.t*3.23)-.27*fling-.32*fade-.18*asleep)
	for i in 3:
		if i>0:
			root-=tail.x*13.4
			tail=tail*pitch(.29+.29*sin(a.t*3.1-.63*i),-.67+.24*cos(a.t*3.2-.71*i)+.161*fade)
		place(i+4,root,tail)
	# Shoulders settle independently. Look at the flame during the
	# wind-up, and at its destination just ahead of release.
	var skull:=pitch(.066+.131*sin(a.t*.82)*(1.-fling)+.333*raise-.198*fling,
			-.137+.094*raise+.057*cos(a.t*2.7)+.21*a.hurt-.28*a.settle-.204*asleep,
			.061*sin(a.t*3.74)+.119*raise-.47*fade)
	var brow:=hip+chest*Vector3(10.,-.13,26.8)+Vector3(1.+surge*.77,2.4*fling,
			5.77+sin(a.t*2.5)+3.3*a.hurt-7.*a.settle)+kick*.77
	place(1,brow,skull)
	var snarl:float=-.078-.046*sin(a.t*4.77)-.097*a.drift-.312*fling-.18*a.hurt
	place(2,brow+skull*Vector3(-1.,.0,-7.),skull*pitch(.0,snarl))
	head(a,brow+skull*Vector3(5.,.0,.0),15.6,17.)
	for side in [-1,1]:
		var iris:=brow+skull*Vector3(10.39,side*7.94,.83)
		var normal=skull*Vector3(.92,.44*side,.28)
		var seen=clampf(1.47*normal.dot(Vector3(look.y,look.x,.695)),.0,1.)
		a.glow(project(iris),a.FIRE,24.,(.19+.28*flash)*seen)
		legs(a,side,belt,hip)
		var shoulder:=hip+chest*Vector3(2.,side*14.,22.87)+kick*.49
		casting(a,side,shoulder,asleep,sway,cast)
	a.raw_muzzle=project(perch)
	m.perch_height=perch.z
	if cast and a.phase>.11 and a.phase<CONTACT and a.action>.0:
		var age:float=m.seed+m.duration*a.phase
		var size:float=smoothstep(.11,.37,a.phase)*a.action
		var face=hook.slerp(pitch(.0,.07),smoothstep(.256,.549,a.phase))
		BIRD.beat(self,29,perch,age,face.scaled(Vector3.ONE*size),.0)
	else:
		BIRD.fold(self,29,perch)
	# Let the wing cover its own aura. The hot centre on the open
	# palm dims as soon as the bird pushes off.
	var heat:float=(.14*flash+.032 if cast else .63*flash+.092)
	a.glow(project(perch-Z*6.3),a.FIRE,32.,heat)
	complete(a)

func legs(a,s:int,turn:Basis,hip:Vector3):
	var i:=23 if s==1 else 26
	var arc:Vector2=a.foot(a.step+(.5 if s>0 else .0),38.,14.)
	var root:=hip+turn*Vector3(.0,s*7.41,.0)
	var sole:=Vector3(-3.+s*(16.7+6.*a.strike)+13.*a.collapse,s*(14.87+5.*a.collapse),arc.y)+track*arc.x
	var roll:=pitch(.253*s+.191*a.collapse,.021*arc.y)
	var ankle:=sole+roll.z*5.26
	pair(i,i+1,root,ankle,-Z,Vector3(1.,.45*s,.11),21.12,22.,20.,false)
	place(i+2,sole,roll)
	a.planted(project(sole+roll.x*4.23),arc.y,15.)

func casting(a,s:int,shoulder:Vector3,asleep:float,sway:float,hawk:bool):
	var right:=s>0
	var n:=7 if right else 15
	var curl:float=.42+.123*sin(a.t*3.1+s)
	var level:float=a.load_up
	var shoot:float=a.strike
	var shake:float=sin(a.t*2.97+.39*s)
	var hand:=Vector3(11.3+11.*sway*s,s*(14.+2.*shake),-31.71+.91*shake)
	var reach:=Vector3(-1.,.37*s,-.491)
	var wrist:=pitch(.17*s,-.861-.103*shake,.263*s)
	if right:
		var turn:float=smoothstep(.04,.31,a.phase)*(1.-smoothstep(.691,.964,a.phase))*a.action
		hand.x+=level*(.11 if hawk else -11.2)+shoot*28.5
		hand.y+=(12.1 if hawk else 8.31)*level-19.31*shoot
		hand.z+=level*(48. if hawk else 42.)+shoot*(39.5 if hawk else 31.)
		reach=reach.lerp(Vector3(-.84,.89,-.62),turn)
		wrist=wrist.slerp(pitch(-.19-.53*level,.247+.114*level-.12*shoot,-.013),turn)
		curl-=.51*turn+.22*shoot
	else:
		hand.x+=22.*level-25.*shoot+11.
		hand.y+=-7.*shoot
		hand.z+=11.*level-6.*shoot
		wrist=wrist.slerp(pitch(.17,-.37,.91),level)
		curl+=.31*level
	hand+=Vector3(14.*s,.0,18.)*a.flinch_back
	var root=shoulder+hand
	if asleep>.0:root=root.lerp(Vector3(28.+s*5.,s*6.,18.+s*3.),asleep)
	if a.collapse>.0:
		root=root.lerp(Vector3(38.+s*9.,s*32.,7.),a.collapse)
		wrist=wrist.slerp(pitch(.24*s,-.078,.17*s),a.collapse)
	pair(n,n+1,shoulder,root,Vector3(.88,.24*s,-.438),reach,24.2,22.94,24.3,true)
	place(n+2,root,wrist)
	for k in 4:
		var y:float=(k-1.5)*3.11*s
		var finger=wrist*pitch((.051-.018*curl)*y,curl+.11*sin(a.t*4.11+.42*k),.0)
		place(n+3+k,root+wrist*Vector3(9.42-.21*k,y,.0),finger)
	place(n+7,root+wrist*Vector3(1.89,-s*4.64,.0),wrist*pitch(-s*.751,.671+curl*.57))
	if right:
		hook=wrist
		perch=root+wrist*PALM+Z*(7.67 if hawk else 2.04)
