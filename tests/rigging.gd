extends SceneTree

# The impression, the shadow and the point of contact must agree even
# between the headings of the earlier sixteen-way drawings. Exercise
# the most tightly folded poses on entry, interruption and release.
const POSE=preload("res://poses.gd")
const BEASTS=preload("res://beasts.gd")
const KIN=preload("res://kin.gd")
const ARENA=preload("res://encounters.gd")
const COUNTS=[21,29,46,30,17,30,30]
const TYPES=[0,1,1,2,3,2,2]
const COURTS=[0,2,2,0,1,1,3]
const MOVES=[[0],[1],[1],[0,1,3],[5],[1,3,5],[0,1,3,5]]
const BREAKS=[-.1,.067,.25,.355,.409,.473,.52,.545,.616,.64,.809,.933]
const STEPS=120
var reader=BEASTS.new()
var checks=0
var limbs=0
var planted=0
var worst_arc=.0
var worst_motion=.0
var arc_at=[]
var motion_at=[]

func _initialize():
	verify.call_deferred()

static func bone(rows:PackedVector4Array,index:int)->Transform3D:
	return Transform3D(POSE.rotation(rows,index*3),POSE.position(rows,index*3))

func track(id:int,heading:float,action:int,mode:int,interrupt:float):
	var axis=Vector2.from_angle(heading)
	var ray=axis*ARENA.FLAT
	var start=Vector2(-758.45,852.58)
	var m={"kind":TYPES[id],"dir":ray.normalized(),"p":start,"hit":.0,"seed":.331,
		"boss":TYPES[id]==2,"pattern":action,"room":COURTS[id],"phase":-.1,
		"speed":.0,"stride":.26,"target":start+ray*72.,"aim":ray,"pounce":1.,
		"enraged":true,"falcon":id==2,"skein":id==4}
	m.duration=ARENA.cadence(m)
	var previous=PackedVector4Array()
	for step in STEPS+1:
		var u=float(step)/STEPS
		match mode:
			0:m.phase=u
			1:
				m.stride=u
				m.speed=1.
				m.track=axis.rotated(1.89)
			2:
				m.phase=interrupt
				if u>.0:m.fallen=u*.67
			3:m.arrival=1.-u
		reader.pose(m,1.3+2.*heading+u)
		var rig=m.harness
		assert(rig.look.distance_to(axis)<.00001)
		assert(rig.shape.has_area() and rig.shadow.has_area())
		var current=rig.frames
		if id==KIN.BRIAR and m.pattern==ARENA.BITE and m.phase>=.616 and m.phase<=.654 and mode==0:
			var nail=bone(current,22)*rig.NAIL
			assert(nail.distance_to(rig.thorn)<.0001)
			assert(absf(nail.z)<.001 and (m.p+rig.xy(nail)).distance_to(m.target)<.001)
			planted+=1
		if not previous.is_empty():
			for k in COUNTS[id]:
				var f=bone(current,k)
				var last=bone(previous,k)
				assert(f.is_finite())
				# The firebird vanishes into the caster's palm when released.
				if minf(absf(f.basis.determinant()),absf(last.basis.determinant()))<.01:continue
				var a=f.basis.orthonormalized().get_rotation_quaternion()
				var b=last.basis.orthonormalized().get_rotation_quaternion()
				var arc=rad_to_deg(a.angle_to(b))
				var motion=f.origin.distance_to(last.origin)
				if arc>worst_arc:
					worst_arc=arc
					arc_at=[id,k,action,heading,mode,interrupt,step]
				if motion>worst_motion:
					worst_motion=motion
					motion_at=[id,k,action,heading,mode,interrupt,step]
				limbs+=1
		previous=current.duplicate()
		checks+=1

func verify():
	for id in 7:
		for i in BREAKS.size():
			var heading=TAU*(i+.3531)/BREAKS.size()
			for action in MOVES[id]:
				track(id,heading,action,0,.0)
				track(id,heading,action,2,BREAKS[i])
			track(id,heading,MOVES[id][0],1,.0)
			if i%2==0:track(id,heading,MOVES[id][0],3,.0)
		await process_frame
	print(checks," creature poses, ",limbs," joints, ",planted," planted strikes, peak turn %.2f degrees, travel %.2f."%[worst_arc,worst_motion])
	assert(planted>=48)
	assert(worst_arc<26.,str(arc_at))
	assert(worst_motion<16.,str(motion_at))
	quit()
