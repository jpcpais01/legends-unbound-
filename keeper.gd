extends "res://kin.gd"

# A visitor stands in the same space as the Courier. The gaze leads
# the shoulders around, with a pair of small weight-bearing steps on
# wider turns. See tools/nightpost.py for all left and right fittings.
const SHOE_WIDTH=[8.,6.4,10.43]
const BUILD=[-.96,.77,-3.04]
const SIDE=[11.9,11.36,15.]
const HIPS=44.
const LIFT=.54
const RECEIVE=1.43/2.21
const DURATION=.168
var number:int
var body_yaw:=.0
var gaze:=.0
var stance:=Basis.IDENTITY
var shoes:=[.0,.0]
var soles:=[Vector3.ZERO,Vector3.ZERO]
var stepping:=-1
var turn_time:=.0
var from:=.0
var swivel:=.0
var hand:=Vector3.ZERO
var handle:=Vector3.ZERO
var lamp:=Vector3.ZERO
var crown:=Vector3.ZERO
var phase:=.0
var lift:=.0
var read:=.0
var hum:=.0
var open:=.0
var torso:=Basis.IDENTITY
var belt:=Vector3.ZERO
var fidget:=.0
var face:=Basis.IDENTITY
var folio:=Vector3.ZERO

func _init(who:int):
	number=who
	super(MARA+number)

func balance(angle:float,dt:float):
	gaze=angle
	look=Vector2.from_angle(angle)
	if dt<.0:
		body_yaw=angle
		shoes[0]=angle
		shoes[1]=angle
		stepping=-1
		turn_time=.0
	else:
		var lag=angle_difference(body_yaw,gaze)
		var goal=body_yaw+lag-clampf(lag,-.287,.287)
		body_yaw=rotate_toward(body_yaw,goal,dt*4.11)
		if stepping<0:
			var a=angle_difference(shoes[0],body_yaw)
			var b=angle_difference(shoes[1],body_yaw)
			if maxf(absf(a),absf(b))>.256:
				# Open the turn with the outside foot, then close it.
				stepping=int(a<.0) if absf(a-b)<.016 else int(absf(b)>absf(a))
				from=shoes[stepping]
				swivel=clampf(angle_difference(from,body_yaw)*.59+.41*angle_difference(from,gaze),-1.09,1.09)
				turn_time=.0
		if stepping>=0:
			turn_time=minf(1.,turn_time+dt/DURATION)
			shoes[stepping]=from+swivel*smoothstep(.0,1.,turn_time)
			if turn_time>=1.:stepping=-1
	stance=pitch(body_yaw-angle)

func feet(k:int):
	var s:=1.-k*2.
	var lane=SHOE_WIDTH[number]
	var rise:=sin(PI*turn_time) if k==stepping else .0
	var foot=pitch(shoes[k]-gaze)
	var sole=foot*Vector3(1.-k*3.,s*lane,4.76*rise)
	soles[k]=sole
	var ankle=sole+Z*6.9
	var hip=belt+stance*Vector3(.0,s*lane*.787,.0)
	var joint=8+3*k
	var kneel=(stance.x+foot.x).normalized()
	pair(joint,joint+1,hip,ankle,-Z,kneel,19.1,19.,18.1,false)
	place(joint+2,sole,foot*pitch(.136*s,.1*rise))

func animate(angle:float,cycle:float,offer:float,dt:float=-1.):
	balance(angle,dt)
	phase=cycle*TAU
	fidget=sin(phase)
	hum=sin(phase-.741)
	lift=smoothstep(.027,LIFT,offer)
	read=smoothstep(RECEIVE,.969,offer)
	open=smoothstep(RECEIVE,RECEIVE+.067,offer)
	var bow=read*.8+fidget*.178-.37*sin(offer*PI)
	var rise=fidget*1.14+lift*1.14-read*2.35
	var step=sin(PI*turn_time) if stepping>=0 else .0
	var weight=step*(-1. if stepping==0 else 1.)
	belt=stance*Vector3(.0,1.524*weight,HIPS+rise*.14-.62*step)
	place(1,belt,stance*pitch(.012*fidget,.016*lift,.014*hum+.031*weight))
	for k in 2:feet(k)
	# Roll the chest towards the open letter. The planted hips have
	# their own angle. The head can still turn to either shoulder.
	var lag=angle_difference(body_yaw,gaze)
	torso=pitch(-.572*lag-.125*lift+.087*read,-.063*bow-.065*lift,.027*hum-.027*weight)
	torso.z*=1.+(rise*.86+BUILD[number])*.02439
	place(0,belt,torso)
	head_pose(bow)
	hands(0)
	hands(1)
	gleam=fposmod(cycle,1.)
	measure()

func head_pose(bow:float):
	var width=1.124 if number==2 else (.976 if number==1 else 1.)
	crown=belt+torso*Vector3(1.71+bow*1.4,.0,43.-bow*1.1)
	face=pitch(.046*hum-.071*read,.228-.31*bow-.461*read,.056*hum-.065*read)
	place(2,crown,face)
	var wink=smoothstep(.671,.712,phase/TAU)*(1.-smoothstep(.72,.768,phase/TAU))
	for k in 2:
		var s=1.-k*2.
		var eye=face*pitch(.449*s,.053,-.03*s)
		eye.z*=1.-.946*wink
		place(3+k,crown+face*Vector3(9.689,4.634*width*s,2.284-1.01*wink),eye)
		if number!=2:
			var spot=crown+face*Vector3(1.13,11.89*s*width,-3.82)
			place(25+k,spot,pitch(.354*s,.064*fidget-.116*lift,.167*hum))
	if number==0:
		place(5,crown+face*Vector3(6.82,11.62,9.47),face*pitch(.067*fidget,.097*hum,.036*hum))
	elif number==1:
		place(5,crown+face*Vector3(-3.52,-16.2,18.109),pitch(.12,.083*fidget,.118*hum))

func hands(k:int):
	var receiving:=k==0
	var s:=1.-k*2.
	var side=SIDE[number]
	var shoulder=belt+torso*Vector3(.0,s*side,26.8)
	var palm:Vector3
	var grasp:Basis
	if receiving:
		hand=belt+torso*Vector3(14.1+15.7*lift-6.49*read,
			side+3.1+fidget-5.7*lift-(side-7.9)*read,
			-.15+20.64*lift+2.01*read+hum*1.69)
		palm=hand
		grasp=torso.orthonormalized()*pitch(-.293*lift,-.47+.58*lift+.051*hum,.117-.16*lift)
		place(27,hand+grasp.x*1.77,grasp*pitch(.0,-1.34*(1.-lift)-.423*read))
		var page=pitch(-.093+.101*fidget,.96*(1.-read)+.298*read,.036*hum)
		folio=hand+grasp.z*2.31+Z*(.997*open)
		for j in 2:
			var fold=(1.-j*2.)*lerpf(1.437,.188,read)
			var leaf=page*pitch(fold)
			var size=maxf(.001,open)
			place(21+j,hand.lerp(folio,open),leaf.scaled(Vector3.ONE*size))
	else:
		var high=[8.137,11.6,13.4][number]
		handle=belt+torso*Vector3(14.79+.41*hum-1.52*lift,-side-7.36+1.18*fidget-2.03*lift,
			high+1.47*hum-2.56*lift)
		palm=handle
		grasp=torso.orthonormalized()*pitch(.113,-.062+.068*hum,-.09)
		var tool=grasp*pitch(-.821,.026+.062*fidget,.376)
		if number==0:
			tool=pitch(-.397*angle_difference(body_yaw,gaze),.107*sin(phase-.88),.119*sin(phase-.58))
			lamp=handle-tool.z*18.62
		elif number==1:
			tool=grasp*pitch(-.052,-.188-.071*hum,.221)
			lamp=handle+tool*Vector3(.0,-2.,17.)
		else:
			lamp=handle+tool.z*18.
		place(20,handle,tool)
	var wrist=palm-4.22*grasp.x
	# Use the same hinge for both sides of the elbow and a plane
	# carried by the chest, even across a full turn of the head.
	var axis=torso.orthonormalized()
	var joint=14+3*k
	pair(joint,joint+1,shoulder,wrist,-axis.z,axis*Vector3(-.84,.5*s,.0),
		16.34,16.,16.,true)
	place(joint+2,palm,grasp)
