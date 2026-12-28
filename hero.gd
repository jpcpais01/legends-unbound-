extends RefCounted

# The right-handed rig rotates through the full circle. Sixteen
# compass samples remain as deterministic keys for the combat clock.
const INDEX=preload("res://frame_index.gd")
const BOOK=preload("res://poses.gd")
var gallery
var weapon=0
const CLOTH=preload("res://windcloth.gd")
const SILK=CLOTH.SILK
var costume=0
const IDLE = 40
const WALK = 28
const RUN = 28
const SUB = INDEX.SUB
const STRIKE = 25*SUB+1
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
const LEADS = [0,4*SUB,9*SUB,14*SUB,19*SUB,19*SUB+3,19*SUB+7,19*SUB+12]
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
const LINK_START = .59
const LINK_END = .17
var book
var frames:Array
var fabric=CLOTH.new()
const HANDOFF=preload("res://handoff.gd")
var transition

func connect_motion(a,k:int):
	transition=null
	if not book.stage or book.stamp<0:return
	var start:float=a.swing if k==0 else .0
	var last:float=[lerpf(LINK_END,CONTACT,.2),6./11.,5./15.,7./25.][k]
	var mix:=.0
	var adjacent:=-1
	var first:int
	var mid:int
	if k==0:
		var f:=cut_frame(start,a.stroke(),false)
		first=cut_index(roundi(f),a.stroke(),a.drive_foot,false)
		adjacent=cut_index(roundi(f)+(1 if f>=roundi(f) else -1),a.stroke(),a.drive_foot,false)
		mix=absf(f-roundi(f))
		mid=cut_index(6*SUB,a.stroke(),a.drive_foot,false)
	elif k==1:
		first=leap(Vector2.RIGHT,1.,a.drive_foot,false)
		mid=EVADE+6
	else:
		var start_id=cast_pose(Vector2.RIGHT,k,.0)
		first=entry(k+3,0,a.drive_foot,start_id)
		mid=start_id+(5 if k==2 else 7)
	if last>start:transition=HANDOFF.new(book,first,mid,start,last,adjacent,mix)


func wear(data:Dictionary):
	transition=null
	assert(not data.is_empty())
	INDEX.upload(data,0x7fffffff)
	var current=book
	var prior=gallery
	book=BOOK.new(data)
	gallery=BOOK.new(data)
	book.adopt(current)
	gallery.adopt(prior)
	weapon=data.slot
	frames=book.keys

func _init(source=null):
	if source==null:wear(INDEX.read())
	else:
		book=source
		weapon=book.track.slot
		frames=book.keys

func key_at(dir:Vector2,index:int)->PackedInt32Array:
	return book.key_at(dir,index)

func visible_key(dir:Vector2,index:int)->PackedInt32Array:
	if index==book.stamp and (book.orientation==dir or last_goal==dir):return book.sight
	return book.key_at(dir,index)

func _row(dir: Vector2) -> int:
	return posmod(roundi(dir.angle()*8./PI),16)*STRIDE

func hood(index:int,dir:=Vector2.ZERO)->Vector2:
	var key:PackedInt32Array=frames[index] if dir==Vector2.ZERO else visible_key(dir,index)
	return Vector2(key[10],key[11])

func strike_frame(phase:float)->float:
	# Keep each end of the bridge on its authored grip and toe. The
	# ten cutting intervals each cover a full 60 Hz tick, with two
	# samples a tick for the faster wrist and elbow movement.
	var frame:float
	if phase<LINK_END:frame=5.*phase/LINK_END
	elif phase<=LINK_START:frame=10.+5.*(phase-CONTACT)/(CONTACT-LINK_END)
	else:frame=15.+10.*(phase-LINK_START)/(1.-LINK_START)
	return frame*SUB

func _hit(phase:float,combo:int)->int:
	return FIGHT+STRIKE*combo+clampi(roundi(strike_frame(phase)),0,STRIKE-1)

func cut_frame(phase:float,band:int,link:bool)->float:
	if link and phase>=LINK_START and band<2:
		return clampf((phase-LINK_START)/(1.-LINK_START),.0,1.)*(LINK-1)
	return clampf(strike_frame(phase),.0,STRIKE-1.)

func cut_index(step:int,band:int,foot:int,link:bool)->int:
	if link:return LINKS+LINK*band+clampi(step,0,LINK-1)
	step=clampi(step,0,STRIKE-1)
	return entry(band,step-(2*SUB if band==0 else 0),foot,FIGHT+band*STRIKE+step)

func cut_key(dir:Vector2,phase:float,band:int,foot:=-1,link:=false,trace=null,join_from=null)->PackedInt32Array:
	link=link and phase>=LINK_START and band<2
	var f:=cut_frame(phase,band,link)
	var k:=roundi(f)
	var start:=cut_index(k,band,foot,link)
	var end:=cut_index(k+(1 if f>=k else -1),band,foot,link)
	return book.between(dir,start,end,absf(f-k),trace,join_from,phase)

# Retain the point and the fist in space. Effects, the Armory and
# the mirror duel all use the same subframe as the contact probes.
func impression(at:Vector2,dir:Vector2,phase:float,band:int,foot:=-1,link:=false,join_from=null)->Array:
	var trace:=[at,at,phase,_hit(phase,band),Vector3.ZERO,Vector3.ZERO]
	var key:=cut_key(dir,phase,band,foot,link,trace,join_from)
	trace[0]=at+Vector2(key[0],key[1])
	trace[1]=at+Vector2(key[2],key[3])
	return trace

# Once the windup is over, the two ends of the cutting edge are
# sufficient for all contact tests. Work in the same 3D space as the
# weapon mesh. Rounding two separate views of the guard loses height
# precision and can miss the other blade at a shallow crossing.
func segment(dir:Vector2,phase:float,band:int,foot:=-1)->PackedVector3Array:
	var f:=cut_frame(phase,band,false)
	var k:=roundi(f)
	var i:=cut_index(k,band,foot,false)*BOOK.ROWS
	var j:=cut_index(k+(1 if f>=k else -1),band,foot,false)*BOOK.ROWS
	var u:=absf(f-k)
	var joints:PackedVector4Array=book.track.joints
	var h:=BOOK.position(joints,i)
	var ray:=BOOK.rotation(joints,i).x
	if u>.00001 and i!=j:
		h=h.lerp(BOOK.position(joints,j),u)
		ray=BOOK.blend(joints,i,j,u).x
	var span:float=book.track.length
	if ray.z<-.001:span=minf(span,-h.z/ray.z)
	var look:=BOOK.bearing(dir)
	var end:=h+ray*span
	return PackedVector3Array([
		Vector3(h.x*look.x-h.y*look.y,h.x*look.y+h.y*look.x,h.z),
		Vector3(end.x*look.x-end.y*look.y,end.x*look.y+end.y*look.x,end.z)])

func tip(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: PackedInt32Array = cut_key(dir,phase,combo)
	return Vector2(key[0],key[1])

func edge(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: PackedInt32Array = cut_key(dir,phase,combo)
	return Vector2(key[2],key[3])

func ground(dir: Vector2, phase: float, combo:int) -> Rect2:
	var blade:=segment(dir,phase,combo)
	var grip:=Vector2(blade[0].x,blade[0].y*BOOK.ELEVATION)
	var point:=Vector2(blade[1].x,blade[1].y*BOOK.ELEVATION)
	return Rect2(grip,point-grip)

func kindle(dir:Vector2,t:float)->int:
	return _row(dir)+GREETING+roundi(clampf(t,.0,1.)*(KNEEL-1))

# The invitation, the folded letter and the fox all meet the same
# moving knuckles. Sample in local space, including during a turn.
func palm(dir:Vector2,t:float)->Vector2:
	var f=clampf(t,.0,1.)*(KNEEL-1)
	var before=(GREETING+floori(f))*INDEX.MARKS+4
	var after=(GREETING+ceili(f))*INDEX.MARKS+4
	var pt:Vector3=book.track.pins[before].lerp(book.track.pins[after],f-floorf(f))
	var aim=BOOK.bearing(dir)
	return Vector2(pt.x*aim.x-pt.y*aim.y,(pt.x*aim.y+pt.y*aim.x)*BOOK.ELEVATION-pt.z)

func resting(dir:Vector2,t:float)->int:
	return _row(dir)+REST+posmod(roundi(t*BREATH),BREATH)

func recoil(dir:Vector2,age:float)->int:
	return _row(dir)+RECOIL+roundi(clampf(age,.0,1.)*(FLINCH-1))

func cast_tip(dir:Vector2,kind:int,phase:float)->Vector2:
	var key=key_at(dir,cast_pose(dir,kind,phase))
	return Vector2(key[0],key[1])

func release_frame(kind:int,phase:float)->float:
	var f:=clampf(phase,.0,1.)
	if kind==2:
		# The instant a fan leaves the sword gets one full 60 Hz
		# tick, including when a display interval straddles the release.
		if f>=.40:return 6.+9.*maxf(.0,f-.457)/.543
		return f*(FAN-1)
	if f>.6:return 15.+10.*maxf(.0,f-.622)/.378
	return f*(NOVA-1)

func cast_pose(dir:Vector2,kind:int,phase:float)->int:
	return _row(dir)+EVADE+DASH+(0 if kind==2 else FAN)+roundi(release_frame(kind,phase))

func entry(action:int,step:int,foot:int,native:int)->int:
	if foot<0 or step>=LEADS[action+1]-LEADS[action]:return native
	if foot==ROOTED:
		# From a standstill the first cut has its full six-frame
		# preparation. A running cut already starts two frames in.
		if action==0:return LOWERED+clampi(roundi(float(step+2*SUB)*LEADS[1]/(LEADS[1]+2*SUB)),0,LEADS[1]-1)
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
		var step:=roundi(release_frame(cast,meter))
		index+=entry(cast+3,step,foot,cast_pose(dir,cast,meter)-index)
	elif link and phase>=LINK_START and combo<2:
		index+=LINKS+LINK*combo+roundi(cut_frame(phase,combo,true))
	elif phase>=0.:
		var frame:=_hit(phase,combo)
		var step:=frame-FIGHT-combo*STRIKE-(2*SUB if combo==0 else 0)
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

func show_cut(dir:Vector2,index:int,at:float,phase:float,band:int,charge:float,foot:=-1,link:=false,capture=null,join_from=null):
	var plate=capture if capture else book
	link=link and phase>=LINK_START and band<2
	var f:=cut_frame(phase,band,link)
	var k:=roundi(f)
	var next:=cut_index(k+(1 if f>=k else -1),band,foot,link)
	plate.expose(dir,index,charge,fposmod(at*.639,2.38)-.57,next,absf(f-k),join_from,phase)

func show_leap(plate,dir:Vector2,index:int,charge:float,u:float,foot:int,running:bool,join_from=null):
	var frame:=clampf(u*(DASH-1),.0,DASH-1.)
	var next:=mini(floori(frame)+1,DASH-1)
	var adjacent:=entry(4,next,foot,EVADE+next)
	if running and next>=DASH-FOLLOW:adjacent=THROUGH+next-(DASH-FOLLOW)
	plate.expose(dir,index,charge,-1.,adjacent,frame-floorf(frame),join_from,u)

var last_goal:=Vector2.ZERO

func battle(a,index:int,charge:float):
	last_goal=a.face
	var look:Vector2=a.presented()
	if a.swing>=.0 and a.dash<=.0 and not a.cast:
		show_cut(look,index,a.time,a.parry.shown(a.swing),a.stroke(),charge,a.drive_foot,a.linking,null,transition)
	elif a.settle>.0 and a.combo<2 and a.dash<=.0 and not a.cast:
		show_cut(look,index,a.time,a.settle,a.combo+1,charge)
	elif a.dash>.0:
		show_leap(book,look,index,charge,1.-a.dash/a.DASH_TIME,a.drive_foot,a.through,transition)
	elif a.cast>0:
		# Hold the exact launch key until the five needles have left
		# the tip. During Sunburst the tip remains planted in the rune.
		var amount:=FAN if a.cast==2 else NOVA
		var frame:=release_frame(a.cast,a.cast_progress)
		var step:=roundi(frame)
		var next:=clampi(step+(1 if frame>=step else -1),0,amount-1)
		var root:=EVADE+DASH+(0 if a.cast==2 else FAN)
		var adjacent:=entry(a.cast+3,next,a.drive_foot,root+next)
		book.expose(look,index,charge,fposmod(a.time*.639,2.38)-.57,adjacent,absf(frame-step),transition,a.cast_progress)
	elif index%STRIDE>=RECOIL and index%STRIDE<DRIVE:
		var blend:=clampf((.27-a.hurt)/.208,.0,1.)*(FLINCH-1)
		var mate:=clampi(roundi(blend)+(1 if blend>=roundi(blend) else -1),0,FLINCH-1)
		book.expose(a.face,index,charge,fposmod(a.time*.639,2.38)-.57,RECOIL+mate,absf(blend-roundi(blend)))
	elif index%STRIDE>=GREETING and index%STRIDE<LOWERED:
		var still:=index%STRIDE>=REST
		var point:=index%STRIDE
		var from:=REST if still else GREETING
		var beat:float=a.post.breath*BREATH if still else a.greeting()*(KNEEL-1)
		var d:=beat-(point-from)
		if still and d>BREATH*.5:d-=BREATH
		var mate:=point-from+(1 if d>.0 else -1)
		var next:=from+(posmod(mate,BREATH) if still else clampi(mate,0,KNEEL-1))
		book.expose(a.face,index,charge,fposmod(a.time*.639,2.38)-.57,next,minf(1.,absf(d)))
	elif moving_key(index) and (a.carry>.0 and a.carry<1. or a.pace>.0 and a.pace<1.):
		in_stride(a.face,index,a.time,a.gait,charge,a.carry,a.pace)
	else:show(a.face,index,a.time,a.gait,charge)

static func moving_key(index:int)->bool:
	var n:=index%STRIDE
	return n<FIGHT or (n>=BLEND and n<LINKS)

# Step and stride both use the same gait clock. Speed itself is a second
# continuous dimension. Even gentle changes of pressure on a stick can
# shift the sword a fraction of the way from a walk to a sprint.
static func cycle(level:int)->Vector2i:
	if level< -2:return Vector2i(0,IDLE)
	if level<0:return Vector2i(WALK_IN+(level+2)*CARRY,CARRY)
	if level==0:return Vector2i(IDLE,WALK)
	if level<SPEEDS:return Vector2i(BLEND+(level-1)*CARRY,CARRY)
	return Vector2i(IDLE+WALK,RUN)

func in_stride(dir:Vector2,index:int,at:float,gait:float,charge:float,speed:float,pace:float):
	var level:=clampf(speed*SPEEDS-3.*(1.-pace),-3.,float(SPEEDS))
	var i:=mini(SPEEDS-1,floori(level))
	var lo:=cycle(i)
	var hi:=cycle(i+1)
	var u:=fposmod(at*.61 if i== -3 else gait,1.)*lo.y
	var v:=fposmod(gait,1.)*hi.y
	var frames_ab:=Vector4i(lo.x+floori(u),lo.x+(floori(u)+1)%lo.y,hi.x+floori(v),hi.x+(floori(v)+1)%hi.y)
	book.stride(dir,index,charge,fposmod(at*.639,2.38)-.57,frames_ab,Vector2(u-floorf(u),v-floorf(v)),level-i)

# Breath, stride and running transitions continue between sampled poses.
func show(dir:Vector2,index:int,at:float,gait:float,charge:=.0):
	var cel:=index%STRIDE
	var from:=-1
	var period:=0
	var motion:=gait
	if cel<IDLE:
		from=0
		period=IDLE
		motion=at*.61
	elif cel<FIGHT:
		from=IDLE if cel<IDLE+WALK else IDLE+WALK
		period=WALK if from==IDLE else RUN
	elif cel>=BLEND and cel<LINKS:
		from=cel-(cel-BLEND)%CARRY
		period=CARRY
	var light:=fposmod(at*.639,2.38)-.57
	if period>0:
		var tick:=fposmod(motion,1.)*period
		var d:=tick-(cel-from)
		if d>period*.5:d-=period
		var adjacent=from+posmod(cel-from+(1 if d>=.0 else -1),period)
		book.expose(dir,index,charge,light,adjacent,minf(1.,absf(d)))
	else:book.expose(dir,index,charge,light)

func clasp(index:int,dir:Vector2)->Vector2:
	var clasp:Vector3
	if book.stage and book.stamp==index and (book.orientation==dir or last_goal==dir):
		clasp=book.stage.pin
	else:
		var local:Vector3=book.track.pins[(index%STRIDE)*INDEX.MARKS+2]
		var look=BOOK.bearing(dir)
		clasp=Vector3(local.x*look.x-local.y*look.y,local.y*look.x+local.x*look.y,local.z)
	return Vector2(clasp.x+.48*clasp.z,clasp.y*BOOK.ELEVATION+.31*clasp.z)

func stream(dt:float,p:Vector2,dir:Vector2,velocity:Vector2,swing:float,dash:float,combo:int,index:int=-1,assemble:bool=true):
	if index<0:index=_row(dir)
	var key=visible_key(dir,index)
	var knot=Vector2(key[4],key[5])
	fabric.advance(dt,p,knot,dir,velocity,swing,dash,combo,weapon,costume)
	if assemble:
		fabric.shape()
		if book.shade and book.shade.outfit!=fabric.style:book.shade.appoint(fabric.style)
		if book.stage:book.stage.hang(fabric)

func draw(a:Node2D,p:Vector2,hurt:float,light:Color):
	var tint:=light.lerp(Color(1.95,.76,.93),clampf(hurt,0.,1.))
	book.draw(a,p,tint)
