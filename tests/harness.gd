extends SceneTree

# The same skeleton drives the battlefield and the rotating Field Guide.
# Use intermediate headings between the sixteen principal views. Include
# interrupted attacks that would otherwise hide an axis reversal at the pole.
const POSE=preload("res://poses.gd")
const STUDIO=preload("res://studio.gd")
const BEASTS=preload("res://beasts.gd")
const WATCH=preload("res://watch.gd")
const F=Vector2(1.,.695)
const STEP_COUNT=96
var bestiary=BEASTS.new()
var checks=0
var worst_arc=.0
var worst_jump=.0
var least_margin=INF
var arc_at=[]
var jump_at=[]
var edge_at=[]

func _initialize():
	run.call_deferred()

static func transform(rows:PackedVector4Array,index:int)->Transform3D:
	return Transform3D(POSE.rotation(rows,index*3),POSE.position(rows,index*3))

func room(window:Rect2,size:Vector2i,pivot:Vector2,zoom:float,action:Array):
	var low=window.position*zoom+pivot
	var high=Vector2(size)-window.end*zoom-pivot
	var padding=minf(low.x,minf(low.y,minf(high.x,high.y)))
	if padding<least_margin:
		least_margin=padding
		edge_at=action+[size,low,high]

func pose(m,previous,when:float,context:Array):
	bestiary.pose(m,when)
	var rig=m.harness
	var data=rig.frames
	var which=rig.style
	var zoom=1. if which==WATCH.GUARD else rig.GAIN[which]
	room(rig.shape,rig.VIEWS[which],rig.ROOTS[which],zoom,context)
	if which==WATCH.KING:room(rig.shadow,WATCH.KING_SUN,WATCH.KING_FOOT,.39,context)
	else:room(rig.shadow,STUDIO.SUN,Vector2(91,59),.39,context)
	var grip=transform(data,0)
	assert(grip.is_equal_approx(transform(data,10)))
	assert(grip.basis.determinant()>.9999)
	if which==WATCH.WARDEN:
		var face=grip*Vector3(84.,31.,.0)
		assert(rig.xy(face).distance_to(m.mallet)<.001)
		if m.pattern!=1 and m.phase>=.62 and m.phase<=.72 and not m.has("fallen"):
			assert(absf(face.z)<.001 and m.target.distance_to(m.p+m.mallet)<.001)
	else:
		var end=grip*Vector3(136. if which==WATCH.KING else 126.,.0,.0)
		assert(end.z>=-.0001)
		assert(rig.xy(end).distance_to(m.edge)<.001 and rig.xy(grip.origin).distance_to(m.hilt)<.001)
	if which==WATCH.GUARD:
		var shield=transform(data,1)
		assert((shield*Vector3(-13.,0.,0.)).distance_to(transform(data,13).origin)<.001)
	if previous:
		for bone in [0,1,2,3,4,6,7,8,9,10,11,12,13,14,15,16,17,18,19]:
			var current=transform(data,bone)
			var prior=transform(previous,bone)
			assert(current.is_finite())
			assert(current.basis.determinant()>.99 and prior.basis.determinant()>.99)
			var q=current.basis.orthonormalized().get_rotation_quaternion()
			var p=prior.basis.orthonormalized().get_rotation_quaternion()
			var turn=rad_to_deg(p.angle_to(q))
			var move=prior.origin.distance_to(current.origin)
			if turn>worst_arc:
				worst_arc=turn
				arc_at=context+[bone]
			if move>worst_jump:
				worst_jump=move
				jump_at=context+[bone]
	checks+=1
	return data.duplicate()

func inspect(style:int,action:int,bearing:float,kind:int,break_at:float):
	var axis=Vector2.from_angle(PI*bearing/8.)
	var ray=axis*F
	var m={"kind":4 if style==WATCH.GUARD else 2,"dir":ray.normalized(),"p":Vector2(37.,27.),
		"seed":.331,"hit":.0,"boss":style!=WATCH.GUARD,"pattern":action,
		"room":4 if style==WATCH.KING else 2,"phase":-.1,"stride":.26,"speed":.0,
		"target":Vector2(37.,27.)+ray*108.}
	var previous=[]
	for frame in STEP_COUNT+1:
		var u=float(frame)/STEP_COUNT
		if kind==0:m.phase=u
		elif kind==1:
			m.stride=u
			m.speed=1.
			m.track=axis.rotated(1.89)
		else:
			m.phase=break_at
			if frame>0:m.fallen=u*.67
		previous=pose(m,previous,1.3+u,[style,action,bearing,kind,break_at,frame])

func run():
	for style in [WATCH.KING,WATCH.GUARD,WATCH.WARDEN]:
		var actions=[[4],[0,1,2,3],[2,1]][style]
		for action in actions:
			for i in 16:
				inspect(style,action,i+.24,0,.0)
				if action==actions[0]:inspect(style,action,i+.24,1,.0)
				var stop=[.0,.137,.37,.398,.43,.48,.516,.59,.65,.733][i%10]
				inspect(style,action,i+.24,2,stop)
			await process_frame
	print(checks," weapon poses including falls, minimum margin %.1f px, largest joint turn %.2f degrees."%[least_margin,worst_arc])
	assert(least_margin>2.,str(edge_at))
	assert(worst_arc<23.,str(arc_at))
	assert(worst_jump<14.,str(jump_at))
	quit()
