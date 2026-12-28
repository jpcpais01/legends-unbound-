extends "res://anatomy.gd"

const WATCH=preload("res://watch.gd")
const SILK=preload("res://silk.gd")
const HUNT=preload("res://hunt.gd")

func pose(m,clock:float,asleep:=.0):
	begin(m,clock)
	if asleep>.0:breath=lerpf(breath,sin(t*1.52)*.69,asleep)
	match m.kind:
		0:nightjaw(m,asleep)
		1:firecaster(m,asleep)
		2:
			match m.room:
				1:weaver(m)
				2:warden(m)
				3:keeper(m)
				4:royal_guard(m,true)
				_:bramble(m,asleep)
		3:spindle(m)
		4:royal_guard(m,false)
	finish(m)

const NIGHTJAW=preload("res://nightjaw.gd")

func nightjaw(m,asleep):
	if not m.has("harness"):m.harness=NIGHTJAW.new(KIN.JAW)
	m.harness.animate(self,m,asleep)

const FIRECASTER=preload("res://firecaster.gd")

func firecaster(m,asleep):
	if not m.has("harness"):m.harness=FIRECASTER.new(KIN.CASTER)
	m.harness.animate(self,m,asleep)

const BRIAR=preload("res://briar.gd")

func bramble(m,asleep):
	if not m.has("harness"):m.harness=BRIAR.new(KIN.BRIAR)
	m.harness.animate(self,m,asleep)

const LEPIDOPTERA=preload("res://lepidoptera.gd")

func weaver(m):
	if not m.has("harness"):m.harness=LEPIDOPTERA.new(KIN.WEAVER)
	m.harness.weaver(self,m)

func spindle(m):
	if not m.has("harness"):m.harness=LEPIDOPTERA.new(KIN.SPINDLE)
	m.harness.spindle(self,m)

func warden(m):
	if not m.has("harness"):m.harness=WATCH.new(WATCH.WARDEN)
	m.harness.foundry(self,m)

const GRYPHON=preload("res://gryphon.gd")

func keeper(m):
	if not m.has("harness"):m.harness=GRYPHON.new(KIN.GRIFFIN)
	m.harness.animate(self,m)

# A pair of local XYZ joints drives both the blade on screen and the
# collision segment on the flags. Mid-stroke probes work without _draw().
static func cross_grip(u:float)->float:
	return smoothstep(.0,.375,u)*(1.-smoothstep(.767,.98,u))

static func armament(king:bool,pattern:int,u:float,walk:float,bob:float,rewind:=.0,sink:=.0):
	var fraction=smoothstep(.462,.778,u)
	var windup=smoothstep(.0,.36,u)*(1.-smoothstep(.44,.60,u))
	var drive=smoothstep(.409,.616,u)*(1.-smoothstep(.654,.96,u))
	var backhand=cross_grip(u)
	var yaw=.56-.19*walk
	var tilt=-.317+.055*bob+.064*walk
	var hand_forward=28.-walk*15.
	var hand_side=31.
	var hand_height=69.+bob*1.92+walk*7.
	if king:
		if pattern in [1,3]:
			yaw=lerpf(yaw,1.42,backhand)
			tilt+=1.69*windup-.055*drive
			hand_height+=49.*windup
		elif pattern==2:
			yaw=lerpf(yaw,.0,backhand)
			hand_height+=99.*windup+3.*drive
			hand_forward+=22.*drive
			hand_side-=25.*backhand
			tilt=lerpf(tilt,1.92*windup-asin(clampf((hand_height-2.)/136.,.0,1.))*drive,backhand)
		else:
			yaw=lerpf(yaw,lerpf(1.97,-1.89,fraction),backhand)
			# Come down from high guard onto the Courier’s shoulder line.
			# Ease past the hip before recovering to keep the tip off the deck.
			var crosscut=sin(fraction*PI)
			tilt=lerpf(tilt,.75-.02*windup-1.28*fraction-.26*crosscut,backhand)
			hand_forward+=34.*drive-37.*windup
			hand_side=lerpf(31.,32.*sin(yaw),backhand)
			hand_height+=28.*backhand+15.*windup-12.*drive-31.*crosscut
	else:
		# The point travels from the outside shoulder to centre mass.
		drive=smoothstep(.467,.616,u)*(1.-smoothstep(.654,.96,u))
		yaw=lerpf(.511+.08*walk,-.23+.13*drive,backhand)
		tilt=lerpf(.733+.044*bob-.05*walk,-.048-.033*drive,backhand)
		hand_side+=(6.5+.97*bob)*(1.-backhand)
		hand_forward+=39.*drive-35.*smoothstep(.0,.36,u)*(1.-smoothstep(.475,.61,u))
		hand_side-=19.*drive
		hand_height+=7.*backhand
	if rewind>.0:
		# Blend the angles, not the endpoints. The shaft stays rigid
		# throughout a canceled thrust or overhead swing.
		yaw=lerp_angle(yaw,.56-.19*walk if king else .511+.08*walk,rewind)
		tilt=lerpf(tilt,-.317+.055*bob+.064*walk if king else .733+.044*bob-.05*walk,rewind)
		hand_forward=lerpf(hand_forward,28.-walk*15.,rewind)
		hand_side=lerpf(hand_side,31. if king else 37.5+.97*bob,rewind)
		hand_height=lerpf(hand_height,69.+bob*1.92+walk*7.,rewind)
		backhand*=1.-rewind
	if sink>.0:
		hand_forward+=9.*sink
		hand_side+=6.*sink
		hand_height-=12.*sink
		tilt=lerpf(tilt,-asin(clampf((hand_height-2.)/136.,.0,1.)) if king else .31,sink)
	var grip=Vector3(hand_forward,hand_side,hand_height)
	var length=136. if king else 126.
	var tip=grip+Vector3(cos(yaw)*cos(tilt),sin(yaw)*cos(tilt),sin(tilt))*length
	return [grip,tip,yaw,backhand]

static func royal_probe(m,u:float,clock:float):
	var king=m.kind==2
	var data=armament(king,m.pattern,u,.0,sin((clock+m.seed)*2.83))
	var d=(m.dir/Vector2(1.,FLOOR_RATIO)).normalized()
	var gain=1.09 if king else .72
	for j in 2:
		var q:Vector3=data[j]
		var ground=d*gain*q.x+Vector2(-d.y,d.x)*gain*q.y
		data[j]=Vector3(ground.x,ground.y*FLOOR_RATIO,q.z*gain)
	return data


func royal_guard(m,king:bool):
	if not m.has("harness"):m.harness=WATCH.new(WATCH.KING if king else WATCH.GUARD)
	var walk=sin(step*TAU)*drift
	var data=armament(king,m.pattern,phase,walk,breath,recovery,maxf(stagger,land*.56))
	if falling>.0:yield_weapon(data,king,collapse,settle,flinch_back)
	m.harness.dress(self,m,data)

# The spear slips outwards. The greatsword locks into the flags as
# the king sinks to one knee. Keep the point above the floor even
# when the last hit interrupts a committed overhead attack.
static func yield_weapon(data:Array,king:bool,drop:float,dip:float,rock:float):
	var span=136. if king else 126.
	var original:Vector3=data[0]
	var axis:Vector3=(data[1]-original)/span
	var hand=original.lerp(Vector3(38.,32.,37.) if king else Vector3(24.,39.,13.),drop)
	hand+=Vector3(-6.,9.,12.)*rock
	# Use the authored yaw. Recovering it from the projected axis
	# flips both palms 180 degrees if the blade passed the zenith.
	var old:float=data[2]
	var yaw=lerp_angle(old,.25 if king else .72,drop)
	var floor_pitch=-asin(clampf((hand.z-1.)/span,.0,1.))
	var pitch=atan2(axis.z,axis.x*cos(old)+axis.y*sin(old))
	var tilt=lerpf(pitch,floor_pitch,dip)
	tilt=maxf(floor_pitch,tilt+.23*rock)
	data[0]=hand
	data[1]=hand+Vector3(cos(yaw)*cos(tilt),sin(yaw)*cos(tilt),sin(tilt))*span
	data[2]=yaw
	data[3]*=1.-drop
