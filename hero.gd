extends RefCounted

# Each of the 16 facings is drawn from the right-handed skeleton. The scarf
# follows a set of independent springs, even when the carrier changes clips.
const INDEX=preload("res://frame_index.gd")
const BOOK=preload("res://poses.gd")
var shadow=[]
var gallery
var weapon=0
const SILK = [preload("res://art/sky_silk.png"),preload("res://art/ribbon1.png"),preload("res://art/ribbon2.png"),
	preload("res://art/ribbon3.png"),preload("res://art/ribbon4.png")]
const LENGTH=[1.,1.078,1.022,.933,1.06]
const BREADTH=[1.,1.085,1.19,1.16,1.12]
const WEIGHT=[1.,1.07,.914,1.18,.864]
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
const STRIDE = GREETING + KNEEL
const CONTACT = .38
const SEGMENTS = 24
var book
var frames:Array
var tail=PackedVector2Array()
var texcoords=PackedVector2Array()
var silk_indices=PackedInt32Array()
var ribbon=PackedVector2Array()
var hues=PackedColorArray()
var tail_sign:=-1.
var last:=Vector2.ZERO
var wind:=0.
var bearing:=0.
var flutter:=0.
var initialized:=false

func wear(data:Dictionary):
	assert(not data.is_empty())
	var pages=[]
	for layers in data.sheets:
		var frameset=[]
		for im in layers:frameset.append(ImageTexture.create_from_image(im))
		pages.append(frameset)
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
	tail.resize(SEGMENTS+1)
	ribbon.resize(2*(SEGMENTS+1))
	hues.resize(2*(SEGMENTS+1))
	for i in SEGMENTS+1:
		var u:float=float(i)/SEGMENTS
		texcoords.append(Vector2(u,.0))
		texcoords.append(Vector2(u,1.))
		if i<SEGMENTS:
			var k:=i*2
			silk_indices.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))

func _row(dir: Vector2) -> int:
	return posmod(roundi(dir.angle()*8./PI),16)*STRIDE

func hood(index:int)->Vector2:
	# Inverse of the neck pin projection used for the scarf. The rows
	# are screen directions, which compress depth at the base of the cowl.
	var d=Vector2.from_angle(PI*(index/STRIDE)/8.)
	d=(d*Vector2(1.,1./.685)).normalized()
	var key:PackedInt32Array=frames[index]
	return Vector2(key[4]+9.*d.x,key[5]-8.+5.*d.y)

func _hit(phase: float, combo: int) -> int:
	# Reserve a whole 60 Hz tick for every cutting pose even at the
	# fastest tempo. Sub-frame timing error belongs in the preparation
	# or recovery, never across the two sides of the target.
	var frame:float
	if phase<.17:frame=5.*phase/.17
	elif phase<=.59:frame=10.+(phase-CONTACT)/.042
	else:frame=15.+(phase-.59)*10./.41
	return FIGHT+STRIKE*combo+clampi(roundi(frame),0,STRIKE-1)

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

func stream(dt:float,p:Vector2,dir:Vector2,velocity:Vector2,swing:float,dash:float,combo:int):
	# A crest starts at the collar and runs towards the tip. Use the actual
	# displacement to avoid a tail blowing in front of a wall during a dash.
	var reset:=not initialized or last.distance_squared_to(p)>240.*240.
	var turn_rate:=1.-exp(-dt*14.)
	var wave:=smoothstep(.17,.43,swing)*(1.-smoothstep(.57,.98,swing))
	var desired:=maxf(wave*.89,clampf(velocity.length()/265.,0.,1.))
	if dash>0.:desired=1.36
	var travel:=dir
	if velocity.length()>107. and swing<0.:travel=velocity.normalized()
	if travel.x<-.34:tail_sign=1.
	elif travel.x>.12 or reset:tail_sign=-1.
	var target=Vector2(tail_sign*maxf(.69,absf(travel.x)),-travel.y*(.43+.16*wind)-.085-.12*desired).angle()
	if reset:
		bearing=target
		initialized=true
		wind=desired
	else:
		bearing=lerp_angle(bearing,target,turn_rate)
		wind=lerpf(wind,desired,1.-exp(-dt*8.))
	flutter=fposmod(flutter+dt*(4.08+wind*3.2)*WEIGHT[costume],TAU)
	var extension:float=(87.+22.*wind)*LENGTH[costume]
	var sweep:float=wave*(.22 if combo!=1 else -.25)
	var axis:=Vector2.from_angle(bearing)
	for i in range(1,SEGMENTS+1):
		var u:=float(i)/SEGMENTS
		var lag:=u*u*.86
		var width:float=(sin(u*8.17-flutter)*13.+sin(u*4.8-flutter)*7.5)*u
		var aim:=axis.rotated(sweep*sin(u*PI*.72)*1.6)
		var desired_point:=aim*u*extension+aim.orthogonal()*width
		desired_point.y+=u*(u*16.-8.-wind*13.)
		if reset:tail[i]=desired_point
		else:
			var local_velocity:Vector2=(last-p).limit_length(10.)*lag
			var response:=1.-exp(-dt*(42.-29.*u))
			tail[i]=(tail[i]+local_velocity).lerp(desired_point,response)
		# Bound segment stretch on sudden direction changes.
		var delta:Vector2=tail[i]-tail[i-1]
		var step:=extension/SEGMENTS
		tail[i]=tail[i-1]+delta.limit_length(step*1.35)
	last=p

func scarf(a:Node2D,base:Vector2,col:Color):
	for i in SEGMENTS+1:
		var u:=float(i)/SEGMENTS
		var tangent:Vector2=(tail[mini(i+1,SEGMENTS)]-tail[maxi(0,i-1)]).normalized()
		var width:=5.5+5.9*sin(u*2.52)+1.4*sin(u*10.-flutter)
		width*=BREADTH[costume]*(1.-(.56 if costume==1 else .86)*smoothstep(.84,1.,u))
		var light:=.91+.135*sin(11.*u-flutter+.6)
		var normal:=tangent.orthogonal()*width
		var pos:Vector2=base+tail[i]
		ribbon[i*2]=(pos+normal).round()
		ribbon[i*2+1]=(pos-normal).round()
		hues[i*2]=Color(col.r*light,col.g*light,col.b*light,col.a)
		hues[i*2+1]=hues[i*2]
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),silk_indices,ribbon,hues,texcoords,PackedInt32Array(),PackedFloat32Array(),SILK[costume].get_rid())

func draw(a:Node2D,p:Vector2,dir:Vector2,index:int,hurt:float,light:Color):
	var key:PackedInt32Array=frames[index]
	var collar:=p+Vector2(key[4],key[5])
	var tint:=light.lerp(Color(1.95,.76,.93),clampf(hurt,0.,1.))
	if dir.y>=-.45:scarf(a,collar,light)
	book.draw(a,index,p,tint)
	if dir.y<-.45:scarf(a,collar,light)
