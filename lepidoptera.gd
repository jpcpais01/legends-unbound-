extends "res://kin.gd"

const SILK=preload("res://silk.gd")
const PIN=Vector3(16.,.0,-5.)
var mouth:=Vector3.ZERO

func wings(a,at:Vector3,rotation:Basis,index:int,rhythm:float,small:bool):
	var amplitude:float=1.-a.settle
	var pulse:float=sin(rhythm)*amplitude
	var size:=.513 if small else 1.01
	var drift:float=.071*sin(a.t*1.35)
	for i in 2:
		var s:=1.-2.*i
		var point:=at+rotation*Vector3(-6.43,4.*s if small else 8.86*s,.0)
		for j in 2:
			var fore:=j==0
			var stroke:float=sin(rhythm-j*.581)*amplitude
			var bend:float=cos(rhythm-j*.367)*amplitude
			# The hindwings follow later. Roll the trailing point above
			# the floor in a dive and tuck it under the larger membrane.
			var sweep:float=.486+.341*stroke+.172*j+.193*a.load_up-.164*a.strike+.862*a.entering
			var closed:float=a.settle*.84
			var yaw=lerpf(sweep,1.31 if fore else 1.45,closed)
			var elevation:float=(.092*stroke+.046*bend+drift if fore else -.138+.121*stroke+drift)
			elevation+=a.strike*(.17 if fore else .514)+.16*a.flinch_back
			elevation+=a.entering*.33+a.settle*(.71 if not fore else -.4)
			var cant:float=(.167 if fore else -.128)+.098*bend-.163*a.load_up
			var axis=rotation*pitch(yaw*s,cant,elevation*s)
			axis=axis.scaled(Vector3.ONE*size*(1. if fore else .84))
			place(index+2*i+j,point,axis)
			var pad=Vector3(.0,s*64.,48.) if fore else Vector3(.0,s*54.,-22.)
			var eye=point+axis*pad
			var normal=axis.x.normalized()
			var visible=absf(normal.dot(Vector3(look.y,look.x,.695)))
			a.glow(project(eye),a.FIRE if small else a.BLUE,37.*size,
				smoothstep(.04,.735,visible)*.164*(1.-pulse*.21))

func spindle(a,m):
	begin(a,m)
	study_scale=1.76
	stature=1.24
	var rhythm:float=a.t*21.+a.falling*13.
	var pulse:float=sin(rhythm)*(1.-a.settle)
	var center=SILK.head(a.t,a.load_up,a.strike,pulse)
	var thorax:=Vector3(center.x-9.*a.stagger+17.*a.collapse,21.*sin(a.collapse*PI),
		center.y-32.*a.entering+15.*a.land-26.*a.stagger+7.*a.flinch_back-36.*a.collapse)+kick
	var tilt:float=-.069-.087*a.breath-.131*a.drift-.485*a.strike+.177*a.load_up-.788*a.settle+.518*a.stagger
	var trunk:=pitch(.04*sin(a.t*3.1),tilt,.074*cos(a.t*5.11)+.279*a.settle)
	place(0,thorax,trunk)
	# Roll the shell around the ferrule without dragging the string.
	mouth=thorax+PIN
	var head_turn=trunk.slerp(pitch(.091*sin(a.t*2.35),-.032,-.061*cos(a.t*2.22)),.65)
	var head_at=mouth-head_turn*Vector3(6.,.0,-8.)
	place(1,head_at,head_turn)
	place(10,mouth,head_turn)
	head(a,head_at,11.86,12.1)
	a.raw_muzzle=project(mouth)
	for i in 2:
		var s:=1.-2.*i
		var nod:float=sin(a.t*3.67+.51*s)
		place(i+2,head_at+head_turn*Vector3(1.,4.75*s,4.78),
			head_turn*pitch(.217*nod,.191*pulse,.227*s*sin(a.t*3.1+.63*s)))
		for j in 3:
			var p=thorax+trunk*Vector3(5.*(j-1),s*5.,-.46)
			var tuck:float=.171*nod+.086*pulse+.49*a.strike
			place(4+i*3+j,p,trunk*pitch(s*.13,.141*nod,-tuck*s))
		var seen=clampf(head_turn.x.dot(Vector3(look.y,look.x,.695)),.0,1.)
		a.glow(project(head_at+head_turn*Vector3(6.,6.24*s,.36)),a.FIRE,18.,seen*(.079+.297*flash))
	var mantle=pitch(.21*trunk.x.y,.29*tilt,.122*cos(a.t*3.21)+.36*a.settle)
	wings(a,thorax,mantle,11,rhythm,true)
	complete(a)

func weaver(a,m):
	begin(a,m)
	study_scale=1.36
	stature=1.74
	var t:float=a.t
	var wind:float=a.load_up
	var throw:float=a.strike
	var slide:float=throw if m.pattern==5 else .0
	var lift:float=throw if m.pattern==1 else .0
	var rhythm:float=t*5.26+.18*sin(t*1.62)
	var beat:float=sin(rhythm)*(1.-a.collapse)+a.flinch_back
	var up:float=4.*cos(t*3.+1.3)+beat*2.+15.*a.flinch_back-27.*a.collapse+6.*a.settle
	var core:=Vector3(3.*a.breath+throw*12.,sin(t*1.7)*3.,93.+up+wind*13.-throw*12.+a.hurt*3.)+kick*.46
	var lean:float=.173*wind-.209*throw-.347*slide+.17*a.hurt+.064*sin(t*1.83)-.39*a.collapse
	var spin:float=.126*sin(t*1.7)+.33*wind-.282*throw-.15*lift
	var roll:float=.067*sin(t*1.29)-.243*a.collapse+.184*slide
	var trunk:=pitch(spin,lean,roll)
	place(0,core,trunk)
	# The crown turns first. Ear pendants and the long combs of the
	# forehead follow separately on both sides of the porcelain face.
	var neck=core+trunk*Vector3(7.-4.*wind,1.+.8*a.breath,32.+a.breath-8.*a.settle)+kick*.27
	var mask=pitch(.66*spin+.079*cos(t*1.67),-.184+.39*lean+.077*sin(t*1.62),.56*roll+.107*cos(t))
	place(1,neck,mask)
	head(a,neck+mask*Vector3(6.,.0,1.31),16.7,23.)
	var normal=Vector3(look.y,look.x,.695)
	a.glow(project(core+trunk*Vector3(16.,.0,5.)),a.BLUE,34.,(.18+.21*wind)*maxf(.0,normal.dot(trunk.x)))
	for i in 2:
		var s:=1-2*i
		place(2+i,neck+mask*Vector3(-1.,9.*s,12.),mask*pitch(.131*beat*s,.088*beat,.07*s*sin(t*2.7+.3*i)))
		var bail=neck+mask*Vector3(-6.,15.*s,3.)
		place(30+i,bail,pitch(.53*spin,.13+.14*sin(t*2.78-.41*i)+.287*slide,.106*cos(t*3.1)+s*.1))
		var gem=neck+mask*Vector3(14.86,7.19*s,1.44)
		var incidence=clampf(normal.dot(mask*Vector3(.91,.42*s,.1)),.0,1.)
		a.glow(project(gem),a.ORCHID,22.,(.218+.23*wind)*incidence)
		var socket=core+trunk*Vector3(2.,16.8*s,10.)
		arms(a,i,s,socket,wind,throw,slide,lift)
	var mantle=pitch(spin*.36,.24*lean-.073*slide,.57*roll)
	wings(a,core,mantle,26,rhythm,false)
	var hem=core+trunk*Vector3(-1.11,.0,-22.3)
	for i in 12:
		var u=i*TAU/12.
		var billow=sin(t*2.44-u*2.)*.10+.09*beat+wind*.196
		var belt=hem+trunk*Vector3(13.13*cos(u),15.21*sin(u),1.04*cos(t*5.3-u))
		var orient=pitch(.57*spin,lean*.43+.091*cos(t*2.28)+.142*slide,.61*roll)
		var panel=orient*pitch(u+.062*beat,billow,.031*cos(2.*t-u)+.06*beat)
		var height=46.+9.71*cos(u*4.)+7.*sin(u)
		var space=17.+4.*cos(u*3.)
		var edge=panel*Vector3(space,.0,-height-4.)
		if belt.z+edge.z<3.:
			# Gather the skirt over the knees as the dive levels out.
			var flare=clampf((3.-belt.z-edge.z)*.027,.0,.61)
			panel=panel*pitch(.0,flare,.0)
		place(14+i,belt,panel)
	for i in 2:
		var s=1.-i*2.
		var sway=.21*sin(t*2.4+i*.52)+.114*beat
		var hook=hem+trunk*Vector3(-3.31,18.*s,.147)
		var bell=pitch(spin,.1-.09*beat-.233*slide,.272*s+sway)
		place(12+i,hook,bell)
	a.raw_muzzle=project(mouth)
	complete(a)

func arms(a,i:int,s:int,base:Vector3,wind:float,blast:float,dive:float,lift:float):
	var turn:float=sin(a.t*2.42+s)
	var rest=Vector3(24.+s*5.,s*18.,-22.+8.*turn-s*6.)
	var open=Vector3(15.7+s*4.4,39.6*s,23.2+turn*5.4)
	var stretch=Vector3(45.+s*5.,s*(12.-lift*6.),-3.+lift*6.-dive*14.)
	var wave=wind*(1.-blast)
	var aim=rest.lerp(open,wind).lerp(stretch,blast)
	aim.y+=s*13.61*wind*blast
	var hand=(base+aim).lerp(base+Vector3(14.,s*6.,-.0),a.collapse)
	pair(4+i,6+i,base,hand,Vector3(.83,.57*s,-.18),Vector3(-.72,.57*s,-.66),27.26,26.,26.,true)
	var wrist:=pitch(.194*s+.122*turn-.544*blast*s,-.414+.199*turn+.64*wave+.332*blast,.62*s+.222*wave)
	var flex:float=-.546+.136*turn+.669*wave+.873*blast
	var fingers=wrist*pitch(.0,flex,.0)
	var joint=hand+wrist*Vector3(6.6,.0,.48)
	place(8+i,hand,wrist)
	place(10+i,joint,fingers)
	var touch=joint+fingers*Vector3(8.57,.0,-2.14)
	a.glow(project(touch),a.ORCHID,42.,.129+.321*flash)
	if i==0:mouth=touch
