extends RefCounted

# Each of the 16 facings is drawn from the right-handed skeleton. The scarf
# is simulated at the joint even while the wearer changes clips.
const INDEX=preload("res://frame_index.gd")
const BOOK=preload("res://poses.gd")
var shadow=[]
var gallery
var weapon=0
const CLOTH=preload("res://windcloth.gd")
const SILK=CLOTH.SILK
var costume=0
const IDLE = 40
const WALK = 28
const RUN = 28
const STRIKE = 26
const DASH = 12
const FAN = 16
const NOVA = 26
const FIGHT = IDLE + WALK + RUN
const REVERSAL = 3
const EVADE = FIGHT + STRIKE*(REVERSAL+1)
const BLEND = EVADE + DASH + FAN + NOVA
const CARRY = 12
const SPEEDS = 7
const WALK_IN = BLEND + CARRY*(SPEEDS-1)
const LINKS = WALK_IN + CARRY*2
const LINK = 9
const FLINCH = 9
const RECOIL = LINKS + LINK*2
const DRIVE = RECOIL + FLINCH
# Begin each action off the supporting leg, then use its exact contact pose.
const LEADS = [0,4,9,14,19,22,26,31]
const THROUGH = DRIVE + LEADS[7]*2
const FOLLOW = 5
const GREETING = THROUGH + FOLLOW
const KNEEL = 33
const REST = GREETING + KNEEL
const BREATH = 32
# The last set of lead-ins starts from low guard with both feet planted.
# A counter or the middle of a chain can never originate at rest.
const ROOTED = 2
const LOWERED = REST + BREATH
const STRIDE = LOWERED + LEADS[1] + LEADS[7] - LEADS[4]
const CONTACT = .38
var book
var frames:Array
var fabric=CLOTH.new()

func wear(data:Dictionary):
	assert(not data.is_empty())
	INDEX.upload(data,0x7fffffff)
	var pages=data.sheets
	shadow=pages[1]
	book=BOOK.new(pages[0],data.parts,data.keys)
	gallery=BOOK.new(pages[2],data.large,data.faces)
	weapon=data.slot
	frames=book.keys

func _init(source=null):
	if source==null:wear(INDEX.read())
	else:
		book=source
		frames=book.keys

func _row(dir: Vector2) -> int:
	return posmod(roundi(dir.angle()*8./PI),16)*STRIDE

func hood(index:int)->Vector2:
	# Inverse of the neck pin projection used for the scarf. The rows
	# are screen directions, which compress depth at the base of the cowl.
	var d=Vector2.from_angle(PI*(index/STRIDE)/8.)
	d=(d*Vector2(1.,1./.685)).normalized()
	var key:PackedInt32Array=frames[index]
	return Vector2(key[4]+9.*d.x,key[5]-8.+5.*d.y)

func strike_frame(phase:float)->float:
	# Reserve a whole 60 Hz tick for every cutting pose even at the
	# fastest tempo. Sub-frame timing error belongs in the preparation
	# or recovery, never across the two sides of the target.
	var frame:float
	if phase<.17:frame=5.*phase/.17
	elif phase<=.59:frame=10.+(phase-CONTACT)/.042
	else:frame=15.+(phase-.59)*10./.41
	return frame

func _hit(phase:float,combo:int)->int:
	return FIGHT+STRIKE*combo+clampi(roundi(strike_frame(phase)),0,STRIKE-1)

func tip(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: PackedInt32Array = frames[_row(dir)+_hit(phase,combo)]
	return Vector2(key[0],key[1])

func edge(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: PackedInt32Array = frames[_row(dir)+_hit(phase,combo)]
	return Vector2(key[2],key[3])

func ground(dir: Vector2, phase: float, combo:int) -> Rect2:
	var key:PackedInt32Array=frames[_row(dir)+_hit(phase,combo)]
	return Rect2(Vector2(key[6],key[7]),Vector2(key[8],key[9])-Vector2(key[6],key[7]))

func kindle(dir:Vector2,t:float)->int:
	return _row(dir)+GREETING+roundi(clampf(t,.0,1.)*(KNEEL-1))

func resting(dir:Vector2,t:float)->int:
	return _row(dir)+REST+posmod(roundi(t*BREATH),BREATH)

func recoil(dir:Vector2,age:float)->int:
	return _row(dir)+RECOIL+roundi(clampf(age,.0,1.)*(FLINCH-1))

func cast_tip(dir:Vector2,kind:int,phase:float)->Vector2:
	var key=frames[cast_pose(dir,kind,phase)]
	return Vector2(key[0],key[1])

func cast_pose(dir:Vector2,kind:int,phase:float)->int:
	var index:=_row(dir)+EVADE+DASH
	if kind==2:
		# A 60 Hz tick can straddle the instant of release. Keep its
		# full extension visible for that entire tick.
		if phase>=.4 and phase<.457:return index+6
		return index+roundi(clampf(phase,0.,1.)*(FAN-1))
	return index+FAN+roundi(clampf(phase,0.,1.)*(NOVA-1))

func entry(action:int,step:int,foot:int,native:int)->int:
	if foot<0 or step>=LEADS[action+1]-LEADS[action]:return native
	if foot==ROOTED:
		# From a standstill the first cut has its full six-frame
		# preparation. A running cut already starts two frames in.
		if action==0:return LOWERED+clampi(roundi(float(step+2)*LEADS[1]/(LEADS[1]+2)),0,LEADS[1]-1)
		if action>=4:return LOWERED+LEADS[1]+LEADS[action]-LEADS[4]+maxi(0,step)
		return native
	return DRIVE+foot*LEADS[7]+LEADS[action]+maxi(0,step)

func leap(dir:Vector2,remaining:float,foot:int,running:bool)->int:
	var step:=clampi(floori((1.-remaining)*(DASH-1)),0,DASH-1)
	if running and step>=DASH-FOLLOW:return _row(dir)+THROUGH+step-(DASH-FOLLOW)
	return _row(dir)+entry(4,step,foot,EVADE+step)

func pose(dir:Vector2,t:float,gait:float,mode:int,phase:float,combo:int,dash:float,cast:int=0,meter:float=0.,link:bool=false,foot:int=-1)->int:
	var index:=_row(dir)
	if dash>0.:
		return leap(dir,dash,foot,false)
	elif cast>0:
		var step:=roundi(clampf(meter,.0,1.)*((FAN if cast==2 else NOVA)-1))
		index+=entry(cast+3,step,foot,cast_pose(dir,cast,meter)-index)
	elif link and phase>=.57 and combo<2:
		index+=LINKS+LINK*combo+roundi(clampf((phase-.57)/.43,0.,1.)*(LINK-1))
	elif phase>=0.:
		var frame:=_hit(phase,combo)
		var step:=frame-FIGHT-combo*STRIKE-(2 if combo==0 else 0)
		index+=entry(combo,step,foot,frame)
	elif mode<0:
		index+=WALK_IN+(-mode-1)*CARRY+posmod(roundi(gait*CARRY),CARRY)
	elif mode>=3:
		index+=BLEND+(mode-3)*CARRY+posmod(roundi(gait*CARRY),CARRY)
	elif mode==2:
		index+=IDLE+WALK+posmod(roundi(gait*RUN),RUN)
	elif mode==1:
		index+=IDLE+posmod(roundi(gait*WALK),WALK)
	else:
		index+=floori(fposmod(t*.61,1.)*IDLE)
	return index

# The two opposing projections share a skeleton. Their ground-depth
# terms cancel, leaving twice the height of the actual collar pin.
func clasp(index:int)->Vector2:
	var knot=frames[index]
	var reverse=frames[(index+8*STRIDE)%(16*STRIDE)]
	var height=-.5*(knot[5]+reverse[5])
	return Vector2(knot[4]+.48*height,knot[5]+1.31*height)

func stream(dt:float,p:Vector2,dir:Vector2,velocity:Vector2,swing:float,dash:float,combo:int,index:int=-1,assemble:bool=true):
	if index<0:index=_row(dir)
	var key=frames[index]
	var knot=Vector2(key[4],key[5])
	# Use the angle represented by the drawing for the pin and visor.
	var heading=Vector2.from_angle(PI*(index/STRIDE)/8.)
	fabric.advance(dt,p,knot,heading,velocity,swing,dash,combo,weapon,costume)
	if assemble:fabric.shape()

func draw(a:Node2D,p:Vector2,_dir:Vector2,index:int,hurt:float,light:Color):
	var key:PackedInt32Array=frames[index]
	var collar:=p+Vector2(key[4],key[5])
	var tint:=light.lerp(Color(1.95,.76,.93),clampf(hurt,0.,1.))
	fabric.show(a,collar,light,false)
	book.draw(a,index,p,tint)
	fabric.show(a,collar,light,true)
