extends RefCounted

# A pending move keeps the final *rendered* joints of the action it
# interrupted, including an in-flight turn or a partial stride. Work
# in body space. The gameplay clock and the pivot remain independent.
const POSE=preload("res://poses.gd")
var old:PackedVector4Array
var pins:PackedVector3Array
var guide:Array[Basis]=[]
var start:float
var end:float
var length:float
var brace:float
var swing:=Basis.IDENTITY
var correction:=Basis.IDENTITY
var redirect:=false
var orbit:=.0
var landing:=Basis.IDENTITY
var cap:=17.
var goals:PackedVector3Array
var arrival:PackedVector4Array
var hinges:=PackedVector3Array()
var bend:=PackedFloat32Array()

func _init(book,origin:int,mid:int,first:float,last:float,next:int,mix:float):
	old=book.stage.matrices.duplicate()
	pins=book.marks()
	start=first
	end=last
	length=book.track.length
	brace=10.4 if book.track.slot==2 else 9.64
	guide.resize(POSE.INDEX.JOINTS)
	var index=mid*POSE.ROWS
	var k0=origin*POSE.ROWS
	var a:=POSE.rotation(old,0)
	var b:=POSE.blend(book.track.joints,k0,next*POSE.ROWS,mix) if mix>0. else POSE.rotation(book.track.joints,k0)
	swing=a
	correction=a*b.transposed()
	redirect=correction.get_rotation_quaternion().angle_to(Quaternion.IDENTITY)>.79 or pins[1].distance_to(POSE.position(book.track.joints,k0))>18.
	arrival=book.track.joints.slice(index,index+POSE.ROWS)
	goals=book.track.pins.slice(mid*POSE.MARKS,(mid+1)*POSE.MARKS)
	cap=[17.,16.8,22.7][book.track.slot]
	for n:int in [11,15]:prepare_arm(n)
	var origin_dir:=pins[1]-centre(pins,pins[1])
	var end_dir:=goals[1]-centre(goals,goals[1])
	orbit=wrapf(atan2(origin_dir.x,origin_dir.y),-2.34,TAU-2.34)-wrapf(atan2(end_dir.x,end_dir.y),-2.34,TAU-2.34)
	landing=Basis(Vector3.BACK,-orbit)*POSE.rotation(arrival,0)
	for n:int in POSE.FREE_JOINTS:
		guide[n]=POSE.rotation(book.track.joints,(index if n==0 else k0)+n*3).orthonormalized()

func active(t:float)->bool:
	return t>=start-.00001 and t<end-.00001

func weight(t:float)->float:
	var x:=clampf(inverse_lerp(start,end,t),.0,1.)
	# A short acceleration and braking period keeps the angular
	# velocity even through the middle of a half turn.
	const R=.176
	if x<R:return .5*x*x/(R*(1.-R))
	if x>1.-R:return 1.-.5*(1.-x)*(1.-x)/(R*(1.-R))
	return (x-.5*R)/(1.-R)

# Stay in the same quaternion hemisphere even if the destination rolls
# through 180 degrees during the move. Choose a fixed intermediate
# frame once, then blend the two shorter rotations in its coordinates.
func turn(n:int,next:Basis,u:float)->Basis:
	var from:=POSE.rotation(old,n*3)
	var centre:=guide[n]
	var rotation:=from.orthonormalized().slerp(centre,u)
	var deviation:=centre.transposed()*next.orthonormalized()
	rotation*=Basis.IDENTITY.slerp(deviation,u)
	if n==2:rotation.z*=lerpf(from.z.length(),next.z.length(),u)
	return rotation

# Choose one pole frame per arm. Transport both endpoint elbows to
# that plane first. A fixed world-space rest direction can become
# antiparallel to the forearm during the lift into Sunburst.
static func reach(bones:PackedVector4Array,j:int)->Vector3:
	return (POSE.position(bones,j+3)-POSE.position(bones,j+6)).normalized()

static func elbow(bones:PackedVector4Array,j:int,d:Vector3)->Vector3:
	return (POSE.position(bones,j)-POSE.position(bones,j+6)).slide(d).normalized()

func prepare_arm(n:int):
	var j:=n*3
	var first:=reach(old,j)
	var last:=reach(arrival,j)
	var axis:=Vector3.FORWARD
	if maxf(first.z,last.z)>.56:
		axis=(Vector3(1.34,.33 if n==11 else -.33,-.28)+(first+last)*.64).normalized()
	var from:=Quaternion(first,axis)*elbow(old,j,first)
	var to:=Quaternion(last,axis)*elbow(arrival,j,last)
	hinges.append(axis)
	hinges.append(from)
	bend.append(from.signed_angle_to(to,axis))

func inside(n:int,d:Vector3,u:float)->Vector3:
	var side:=0 if n==11 else 1
	var axis:=hinges[side*2]
	var normal:=hinges[side*2+1]
	return Quaternion(axis,d)*normal.rotated(axis,bend[side]*u)

# Bring the hand around the side of the ribs. Interpolating a straight
# line between two opposite stances sends the pommel through the chest.
static func arc_point(a:Vector3,b:Vector3,u:float,sign_y:float)->Vector3:
	var alpha:=wrapf(atan2(a.x,a.y*sign_y),-2.34,TAU-2.34)
	var beta:=wrapf(atan2(b.x,b.y*sign_y),-2.34,TAU-2.34)
	var direction:=lerpf(alpha,beta,u)
	var dist:=lerpf(Vector2(a.x,a.y).length(),Vector2(b.x,b.y).length(),u)
	dist+=minf(6.,absf(alpha-beta)*2.3)*4.*u*(1.-u)
	return Vector3(dist*sin(direction),sign_y*dist*cos(direction),lerpf(a.z,b.z,u))

static func centre(mark:PackedVector3Array,p:Vector3)->Vector3:
	var hood:=mark[3]
	var base:=(mark[5]+mark[6])*.5
	var mid:=lerpf(.39,.91,smoothstep(29.,hood.z-9.,p.z))
	return (base-Vector3(3.,.0,.0)).lerp(hood-Vector3(2.,.0,.0),mid)

func path(mark:PackedVector3Array,i:int,u:float)->Vector3:
	var a:=centre(pins,pins[i])
	var b:=centre(mark,mark[i])
	var p:=pins[i]-a
	var q:=mark[i]-b
	var side:=1. if i==1 else -1.
	if i==4 and p.y<-.01 and q.y<-.01:
		var v:=pins[i].lerp(mark[i],u)
		v.y-=4.*u*(1.-u)*smoothstep(7.,46.,absf(p.x-q.x))*6.75
		return v
	return a.lerp(b,u)+arc_point(p,q,u,side)

# The wake is sampled more frequently than the body. Project just the
# shoulder joint for those intermediate samples so the same reach limit
# applies to the actual blade and the leading end of its ribbon.
func support(joints:PackedVector4Array,a:int,b:int,mix:float,u:float)->Vector3:
	var root:Vector3
	var chest:Basis
	var pad:Vector3
	if redirect:
		root=POSE.position(arrival,6)
		chest=POSE.rotation(arrival,6)
		pad=POSE.position(arrival,39)
	else:
		root=POSE.position(joints,a+6).lerp(POSE.position(joints,b+6),mix)
		chest=POSE.blend(joints,a+6,b+6,mix)
		pad=POSE.position(joints,a+39).lerp(POSE.position(joints,b+39),mix)
	var v:=u if redirect else 1.-(1.-u)*(1.-u)
	var current:=POSE.position(old,6).lerp(root,v)+turn(2,chest,v).z*26.
	var first:=POSE.position(old,39)-neck(old)
	return current+first.slerp(pad-root-chest.z*26.,v)

func wrist(mark:PackedVector3Array,next:Basis,u:float,shoulder:Vector3)->Basis:
	var steel:=correction.slerp(Basis.IDENTITY,u)*next
	if redirect:
		# A cancelled blow can move the point through half a circle.
		# Catch the destination at the crest of the next swing.
		steel=Basis(Vector3.BACK,u*orbit)*swing.slerp(landing,u)
	var p:=path(goals if redirect else mark,1,u if redirect else 1.-(1.-u)*(1.-u))
	var ray:=steel.x
	var pommel:=p-ray*cap
	var centre_line:=centre(pins,pommel).lerp(centre(goals if redirect else mark,pommel),u if redirect else 1.-(1.-u)*(1.-u))
	var radial:=Vector3(p.x-centre_line.x,p.y-centre_line.y,.0)
	var reach_x:=Vector3(pommel.x-centre_line.x,pommel.y-centre_line.y,.0)
	var disk:=14.4+4.4*(1.-smoothstep(31.,49.,pommel.z))+3.6*smoothstep(56.,71.,pommel.z)
	var fix:=maxf(.0,disk-reach_x.length())
	if fix>.0 and radial.length()>.0:
		p+=radial.normalized()*fix*smoothstep(.0,.158,minf(u,1.-u))
	p=shoulder+(p-shoulder).limit_length(37.15)
	# Withdraw a buried blade before carrying it across the body.
	# Every other transition keeps the physical point above the paving.
	var depth:=minf(.0,POSE.position(old,0).z+length*POSE.rotation(old,0).x.z)*(1.-u)
	var limit:=clampf((depth-p.z)/length,-1.,.0)
	if ray.z<limit:
		var flat:=Vector3(ray.x,ray.y,.0)
		if flat.length_squared()<.00001:flat=Vector3.RIGHT
		ray=flat.normalized()*sqrt(1.-limit*limit)+Vector3.BACK*limit
		steel=Basis(Quaternion(steel.x.normalized(),ray.normalized()))*steel
	mark[1]=p
	mark[0]=p+ray*(minf(length,-p.z/ray.z) if ray.z<-.001 else length)
	return steel

static func neck(joints:PackedVector4Array)->Vector3:
	return POSE.position(joints,6)+POSE.rotation(joints,6).z*26.

func pose(book,mark:PackedVector3Array,t:float):
	var stage=book.stage
	var next:PackedVector4Array=stage.matrices.duplicate()
	var u:=weight(t)
	if u<=.000001:
		stage.matrices=old.duplicate()
		book.points=pins.duplicate()
		return
	var hold:=pins[4].distance_squared_to(pins[1]-POSE.rotation(old,0).x*brace)<.01
	hold=hold and goals[4].distance_squared_to(goals[1]-POSE.rotation(arrival,0).x*brace)<.01
	var v:=u if redirect else 1.-(1.-u)*(1.-u)
	var left:=path(goals,4,u)
	for n:int in POSE.FREE_JOINTS:
		if n==0 or n==18:continue
		var j:=n*3
		var dst:=arrival if redirect else next
		var p:=POSE.position(old,j).lerp(POSE.position(dst,j),v)
		var orientation:=turn(n,POSE.rotation(dst,j),v)
		if n==13 or n==17:
			var start_pad:=POSE.position(old,j)-neck(old)
			var end_pad:=POSE.position(dst,j)-neck(dst)
			p=neck(stage.matrices)+start_pad.slerp(end_pad,v)
		stage.joint(n,Transform3D(orientation,p))
	var steel:=wrist(mark,POSE.rotation(next,0),u,POSE.position(stage.matrices,39))
	stage.joint(0,Transform3D(steel,mark[1]))
	stage.joint(14,Transform3D(steel,mark[1]))
	for k in range(2,POSE.MARKS):mark[k]=pins[k].lerp(goals[k] if redirect else mark[k],v)
	# Lead the empty palm under the guard when taking or releasing
	# the two-handed grip. Do not send it through the other glove.
	var back:=mark[1]-steel.x*brace
	var wrist_turn:=POSE.rotation(old,54).slerp(POSE.rotation(arrival,54),u)
	if hold:
		left=back
		wrist_turn=steel
	else:
		var close:=1.-smoothstep(8.,16.,left.distance_to(mark[1]))
		if close>.0:
			left=left.lerp(back,close)
		var pad:=POSE.position(stage.matrices,51)
		left=pad+(left-pad).limit_length(37.15)
	mark[4]=left
	stage.joint(18,Transform3D(wrist_turn,left))
	for n:int in [5,8,11,15]:
		var j:=n*3
		var pole:=POSE.position(old,j).lerp(POSE.position(arrival if redirect else next,j),v)
		if n<=8:
			var hip:=POSE.hip(old,j).lerp(POSE.hip(arrival if redirect else next,j),v)
			var boot:=POSE.position(stage.matrices,j+6)+POSE.rotation(stage.matrices,j+6).z*5.75
			book.hinge(n,hip,boot,pole,true)
		else:
			var shoulder:=POSE.position(stage.matrices,j+6)
			var palm:=mark[1 if n==11 else 4]
			var axis:=(palm-shoulder).normalized()
			if axis.is_normalized():
				pole=shoulder+inside(n,axis,u)*16.
			book.hinge(n,shoulder,palm,pole)
