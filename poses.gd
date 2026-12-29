extends RefCounted

# A camera observes a solid rig in a tiny offscreen window. Changing
# a heading never changes the grip, length, winding or cutting edge.
const STUDIO=preload("res://studio.gd")
const INDEX=preload("res://frame_index.gd")
const ELEVATION=.695
const STRIDE=INDEX.CELL_COUNT
const ROWS=INDEX.JOINTS*3
const MARKS=INDEX.MARKS
var track:Dictionary
var keys:Array
var stage
var shade
var stamp:=-1
var orientation:=Vector2.ZERO
var sight:=PackedInt32Array()
var shine:=-1.
var power:=-1.
var fraction:=-1.
var other:=-1
var points:=PackedVector3Array()
var interpolated:=false
var joined:=false
var cached:PackedInt32Array
var last_facing:=Vector2.ZERO
var last_pose:=-1
var sampled:=PackedInt32Array()
var probe_points:=PackedVector3Array()
var probe_look:=Vector2.ZERO
var probe_mix:=-1.
var probe_frame:=-1
var probe_end:=-1

func _init(data:Dictionary):
	track=data
	keys=data.keys

func setup(parent:Node,large:=false,shadows:=true):
	if stage:return
	stage=STUDIO.new()
	stage.dress()
	if large:stage.resize(STUDIO.PORTRAIT,Vector2(230,361),2.)
	stage.select(track.slot)
	parent.add_child(stage)
	if shadows:
		shade=STUDIO.new(true)
		if large:shade.moonlight()
		shade.dress()
		shade.select(track.slot)
		parent.add_child(shade)

func adopt(source):
	if not source:return
	stage=source.stage
	shade=source.shade
	if stage:stage.select(track.slot)
	if shade:shade.select(track.slot)

static func bearing(dir:Vector2)->Vector2:
	if dir==Vector2.ZERO:return Vector2.RIGHT
	return Vector2(dir.x,dir.y/ELEVATION).normalized()

func incline(tilt:float,zoom:=.0)->bool:
	var lens:=STUDIO.DEFAULT_LENS.rotated(-tilt)
	if not stage:return false
	if zoom>.0 and stage.scale!=zoom:
		stage.resize(stage.size,stage.offset,zoom)
	elif stage.lens==lens:return false
	stage.incline(lens)
	stamp=-1
	return true

static func screen(p:Vector3,x:Vector2,y:Vector2,h:=1.)->Vector2:
	var lane:=Vector2(p.x,p.y)
	return Vector2(x.dot(lane),y.dot(lane)-p.z*h)

# The first ten fields are the hit and trail interface. Next come
# hood, palm, clasp height, palm height and both sole contacts.
static func project(pins:PackedVector3Array,k:int,look:Vector2,eye:=STUDIO.DEFAULT_LENS)->PackedInt32Array:
	var x:=Vector2(look.x,-look.y)
	var y:=Vector2(look.y,look.x)*eye.x
	var tip:=screen(pins[k],x,y,eye.y)
	var grip:=screen(pins[k+1],x,y,eye.y)
	var pin:=screen(pins[k+2],x,y,eye.y)
	var hood:=screen(pins[k+3],x,y,eye.y)
	var palm:=screen(pins[k+4],x,y,eye.y)
	var right:=screen(pins[k+5],x,y,eye.y)
	var left:=screen(pins[k+6],x,y,eye.y)
	return PackedInt32Array([roundi(tip.x),roundi(tip.y),roundi(grip.x),roundi(grip.y),
		roundi(pin.x),roundi(pin.y),roundi(grip.x),roundi(grip.y+pins[k+1].z*eye.y),
		roundi(tip.x),roundi(tip.y+pins[k].z*eye.y),roundi(hood.x),roundi(hood.y),
		roundi(palm.x),roundi(palm.y),roundi(pins[k+2].z),roundi(pins[k+4].z),
		roundi(right.x),roundi(right.y+pins[k+5].z*eye.y),roundi(pins[k+5].z),
		roundi(left.x),roundi(left.y+pins[k+6].z*eye.y),roundi(pins[k+6].z)])

func key_at(dir:Vector2,index:int)->PackedInt32Array:
	var step:=index%STRIDE
	if last_facing==dir and step==last_pose:return cached
	last_facing=dir
	last_pose=step
	var yaw:=dir.angle()*8./PI
	var row:=roundi(yaw)
	if absf(yaw-row)<.00001:cached=keys[posmod(row,16)*STRIDE+step]
	else:cached=project(track.pins,step*MARKS,bearing(dir))
	return cached

static func rotation(rows:PackedVector4Array,i:int)->Basis:
	var a:=rows[i]
	var b:=rows[i+1]
	var c:=rows[i+2]
	return Basis(Vector3(a.x,b.x,c.x),Vector3(a.y,b.y,c.y),Vector3(a.z,b.z,c.z))

static func position(rows:PackedVector4Array,i:int)->Vector3:
	return Vector3(rows[i].w,rows[i+1].w,rows[i+2].w)

static func blend(joints:PackedVector4Array,i:int,j:int,u:float)->Basis:
	# Spherical interpolation keeps the blade solid and the facets on
	# the correct side, even when the point crosses the line of sight.
	var prev:=rotation(joints,i)
	var post:=rotation(joints,j)
	var rot:=prev.orthonormalized().slerp(post.orthonormalized(),u)
	if i%ROWS==6:rot.z*=lerpf(prev.z.length(),post.z.length(),u)
	return rot

func blade_pins(marks:PackedVector3Array,step:int,following:int,u:float,direction:Vector3):
	var pins:PackedVector3Array=track.pins
	marks.resize(MARKS)
	for n in range(1,MARKS):
		marks[n]=pins[step*MARKS+n].lerp(pins[following*MARKS+n],u)
	var length:float=track.length
	if direction.z<-.001:length=minf(length,-marks[1].z/direction.z)
	marks[0]=marks[1]+length*direction

func between(dir:Vector2,index:int,next:int,mix:float,trace=null,carry=null,phase:=1.)->PackedInt32Array:
	var step:=index%STRIDE
	var following:=next%STRIDE
	if carry and carry.active(phase):
		var mid:=blend(track.joints,step*ROWS,following*ROWS,mix)
		var anchors:=PackedVector3Array()
		blade_pins(anchors,step,following,mix,mid.x)
		var u:float=carry.weight(phase)
		var pad:Vector3=carry.support(track.joints,step*ROWS,following*ROWS,mix,u)
		carry.wrist(anchors,mid,u,pad)
		var look:=bearing(dir)
		if trace!=null:trace_edge(trace,anchors,0,look)
		return project(anchors,0,look)
	if step==following or mix<=.00001:
		if trace!=null:trace_edge(trace,track.pins,step*MARKS,bearing(dir))
		return key_at(dir,index)
	if probe_frame!=step or probe_end!=following or probe_mix!=mix:
		# Collision, deflection, scuffs and hit sparks can sample the
		# wrist without posing a body or touching a render target.
		var basis:=blend(track.joints,step*ROWS,following*ROWS,mix)
		blade_pins(probe_points,step,following,mix,basis.x)
		probe_frame=step
		probe_end=following
		probe_mix=mix
		probe_look=Vector2.INF
	if probe_look!=dir:
		sampled=project(probe_points,0,bearing(dir))
		probe_look=dir
	if trace!=null:trace_edge(trace,probe_points,0,bearing(dir))
	return sampled

# Preserve the actual point and hand for the ribbon. Reconstructing
# height from two rounded screen pixels introduces a visible wobble
# in profile and at shallow angles, especially at the tip of an estoc.
static func trace_edge(trace:Array,pins:PackedVector3Array,k:int,look:Vector2):
	var at:Vector2=trace[0]
	var offset:=Vector3(at.x,at.y/ELEVATION,.0)
	for i in 2:
		var p:=pins[k+i]
		trace[i+4]=offset+Vector3(p.x*look.x-p.y*look.y,p.x*look.y+p.y*look.x,p.z)

# Rebuild the hinge around its interpolated pole. Blending each part's
# orientation independently can detach the wrist from the glove when a
# fast parry sweeps across the chest in one frame.
func hinge(index:int,root:Vector3,end:Vector3,pole:Vector3,leg:=false):
	var span:=22.45 if leg else 18.6
	var direction:=end-root
	var distance:=direction.length()
	if distance<.001:return
	direction/=distance
	if distance>2.*span-.05:
		distance=2.*span-.05
		root=end-distance*direction
		if not leg:
			stage.joint(index+2,Transform3D(rotation(stage.matrices,(index+2)*3),root))
	var mid:=(root+end)*.5
	var across:=direction.cross(pole-mid).normalized()
	var bent:=mid+across.cross(direction)*sqrt(span*span-.25*distance*distance)
	var upper:=(root-bent)/span
	var lower:=(bent-end)/span
	if leg:across=-across
	stage.joint(index,Transform3D(Basis(across.cross(upper),across,upper),bent))
	stage.joint(index+1,Transform3D(Basis(across.cross(lower),across,lower),end))

static func hip(joints:PackedVector4Array,seat:int)->Vector3:
	return position(joints,seat)+rotation(joints,seat).z*22.45

func knee(index:int,joints:PackedVector4Array,a:int,b:int,u:float,c:=-1,d:=-1,v:=.0,amount:=.0):
	var seat:=index*3
	var heel:=seat+6
	var root:=hip(joints,a+seat).lerp(hip(joints,b+seat),u)
	var pole:=position(joints,a+seat).lerp(position(joints,b+seat),u)
	if c>=0:
		root=root.lerp(hip(joints,c+seat).lerp(hip(joints,d+seat),v),amount)
		pole=pole.lerp(position(joints,c+seat).lerp(position(joints,d+seat),v),amount)
	var ankle:=position(stage.matrices,heel)+rotation(stage.matrices,heel).z*5.75
	hinge(index,root,ankle,pole,true)

const FREE_JOINTS=[0,1,2,3,4,7,10,13,17,18,19,20,21,22]

func interpolate(step:int,following:int,u:float):
	var a:=step*ROWS
	var b:=following*ROWS
	var joints:PackedVector4Array=track.joints
	for n:int in FREE_JOINTS:
		var i:=a+3*n
		var j:=b+3*n
		var p:=position(joints,i).lerp(position(joints,j),u)
		var rot:=blend(joints,i,j,u)
		stage.joint(n,Transform3D(rot,p))
	var hilt:=rotation(stage.matrices,0)
	blade_pins(points,step,following,u,hilt.x)
	# Between planted Sunburst keys the grip moves around a fixed
	# contact. A free slerp slides the steel across the stone as the
	# knees bend. Retain the roll, aiming the actual mesh at the rune.
	var anchor:Vector3=track.pins[step*MARKS]
	if absf(anchor.z)<.0001 and anchor.distance_squared_to(track.pins[following*MARKS])<.000001:
		var ray:=(anchor-points[1]).normalized()
		hilt=Basis(ray,hilt.y,ray.cross(hilt.y)).orthonormalized()
		points[0]=anchor
		stage.joint(0,Transform3D(hilt,points[1]))
	stage.joint(14,Transform3D(hilt,points[1]))
	# Both hands share the same grip during a double-handed heave.
	var support:=10.4 if track.slot==2 else 9.64
	var left0:=position(joints,a)-rotation(joints,a).x*support
	var left1:=position(joints,b)-rotation(joints,b).x*support
	if (position(joints,a+54).distance_squared_to(left0)<.01 and
			position(joints,b+54).distance_squared_to(left1)<.01):
		points[4]=points[1]-hilt.x*support
		stage.joint(18,Transform3D(hilt,points[4]))
	knee(5,joints,a,b,u)
	knee(8,joints,a,b,u)
	hinge(11,position(stage.matrices,39),points[1],position(joints,a+33).lerp(position(joints,b+33),u))
	hinge(15,position(stage.matrices,51),points[4],position(joints,a+45).lerp(position(joints,b+45),u))

# First interpolate the two cycles at the same foot phase. Blend their
# wrists, boots, shoulders and poles. Solve the four hinges only once.
func stride(dir:Vector2,index:int,heat:float,light:float,keys_ab:Vector4i,uv:Vector2,amount:float):
	if not stage:return
	var a:=keys_ab.x*ROWS
	var b:=keys_ab.y*ROWS
	var c:=keys_ab.z*ROWS
	var d:=keys_ab.w*ROWS
	var joints:PackedVector4Array=track.joints
	for n:int in FREE_JOINTS:
		var j:=n*3
		var p:=position(joints,a+j).lerp(position(joints,b+j),uv.x)
		var q:=position(joints,c+j).lerp(position(joints,d+j),uv.y)
		var r:=blend(joints,a+j,b+j,uv.x)
		var s:=blend(joints,c+j,d+j,uv.y)
		var basis:Basis
		if n==2:
			basis=r.orthonormalized().slerp(s.orthonormalized(),amount)
			basis.z*=lerpf(r.z.length(),s.z.length(),amount)
		else:basis=r.slerp(s,amount)
		stage.joint(n,Transform3D(basis,p.lerp(q,amount)))
	var pins:PackedVector3Array=track.pins
	var k:=keys_ab*MARKS
	points.resize(MARKS)
	for n in range(1,MARKS):
		var first:=pins[k.x+n].lerp(pins[k.y+n],uv.x)
		points[n]=first.lerp(pins[k.z+n].lerp(pins[k.w+n],uv.y),amount)
	var hilt:=rotation(stage.matrices,0)
	points[0]=points[1]+hilt.x*float(track.length)
	stage.joint(14,Transform3D(hilt,points[1]))
	for n:int in [5,8]:knee(n,joints,a,b,uv.x,c,d,uv.y,amount)
	for n:int in [11,15]:
		var j:=n*3
		var p:=position(joints,a+j).lerp(position(joints,b+j),uv.x)
		var q:=position(joints,c+j).lerp(position(joints,d+j),uv.y)
		hinge(n,position(stage.matrices,j+6),points[1 if n==11 else 4],p.lerp(q,amount))
	var look:=bearing(dir)
	joined=false
	record(look,index%STRIDE,true,dir,index)
	stage.expose(look,heat,light)
	stamp=index
	orientation=dir
	power=heat
	shine=light
	fraction=amount
	other=-2

func marks()->PackedVector3Array:
	if interpolated:return points.duplicate()
	var k:=(stamp%STRIDE)*MARKS
	return track.pins.slice(k,k+MARKS)

func record(look:Vector2,step:int,in_between:bool,dir:Vector2,index:int):
	interpolated=in_between
	var clasp:Vector3=points[2] if in_between else track.pins[step*MARKS+2]
	stage.pin=Vector3(clasp.x*look.x-clasp.y*look.y,clasp.y*look.x+clasp.x*look.y,clasp.z)
	if in_between:sight=project(points,0,look,stage.lens)
	elif stage.lens!=STUDIO.DEFAULT_LENS:sight=project(track.pins,step*MARKS,look,stage.lens)
	else:sight=key_at(dir,index)
	if shade:
		shade.matrices=stage.matrices
		shade.expose(look,.0,.0)

func expose(dir:Vector2,index:int,heat:=.0,light:=-1.,next:=-1,mix:=.0,carry=null,phase:=1.):
	if not stage:return
	var connect_pose:bool=carry!=null and carry.active(phase)
	if not connect_pose and not joined and stamp==index and orientation==dir and power==heat and shine==light and fraction==mix and other==next:return
	var look:=bearing(dir)
	var step:=index%STRIDE
	var in_between:=next>=0 and mix>.00001 and step!=next%STRIDE
	var refresh:=connect_pose or joined or stamp!=index or fraction!=mix or other!=next
	if refresh:
		if in_between:interpolate(step,next%STRIDE,mix)
		else:stage.matrices=track.joints.slice(step*ROWS,(step+1)*ROWS)
	if connect_pose:
		if not in_between:points=track.pins.slice(step*MARKS,(step+1)*MARKS)
		carry.pose(self,points,phase)
		in_between=true
	joined=connect_pose
	if refresh or orientation!=dir:record(look,step,in_between,dir,index)
	stage.expose(look,heat,light)
	stamp=index
	orientation=dir
	power=heat
	shine=light
	fraction=mix
	other=next

func set_ink(node:Node2D,large:=false):
	setup(node,large)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://swatches.gdshader")
	var omens:=preload("res://art/omens.png").get_size()
	ink.set_shader_parameter("fracture",preload("res://art/fracture.png"))
	ink.set_shader_parameter("incidence",preload("res://art/incidence.png"))
	ink.set_shader_parameter("omen_page",omens)
	ink.set_shader_parameter("pigment",preload("res://art/pigment.png"))
	ink.set_shader_parameter("spell_page",preload("res://art/spells.png").get_size())
	ink.set_shader_parameter("relief_page",preload("res://art/relief.png").get_size())
	ink.set_shader_parameter("fire_page",preload("res://art/embers.png").get_size())
	ink.set_shader_parameter("fire_ink",preload("res://art/fire_ink.png"))
	ink.set_shader_parameter("swatches",preload("res://art/swatches.png"))
	ink.set_shader_parameter("enamels",stage.palette)
	node.material=ink

# The foreground and the pool sample the same live texels as the
# hand and helm. No copy of the framebuffer and no CPU readback.
func reveal(ink:ShaderMaterial):
	ink.set_shader_parameter("witness",stage.portrait())

func cast_on(layer:Node2D,foot:Vector2,alpha:float):
	var at:Vector2=foot.round()+(shade.crop.position-shade.offset)/shade.scale
	var box:=Rect2(at,shade.crop.size/shade.scale)
	layer.draw_texture_rect_region(shade.portrait(),box,shade.crop,Color(1.,4.,1.,alpha))

func pedestal(ui:Node2D,foot:Vector2,zoom:float,weight:=1.):
	if not shade or sight.is_empty():return
	# Trace the blade and the shifting weight of each foot over the
	# moonlit inlay. The stage material trims the shadow to the circle.
	var m:float=zoom/shade.scale
	var plane:=Vector2(m,m*stage.lens.x/ELEVATION)
	var at=foot.round()+(shade.crop.position-shade.offset)*plane
	ui.draw_texture_rect_region(shade.portrait(),Rect2(at,shade.crop.size*plane),
			shade.crop,Color(m,1.,1.,.769*weight))
	for k in [16,19]:
		var soft:float=smoothstep(.0,19.,sight[k+2])
		var boot=foot+Vector2(sight[k],sight[k+1])*zoom
		var strength=weight*(1.-soft)
		var width:float=clampf(stage.lens.x/ELEVATION,.47,1.4)
		ui.glow(boot,34.*zoom,12.*zoom*width,Color("060515"),strength*.73)
		ui.glow(boot,19.*zoom,7.5*zoom*width,Color("02020e"),strength*.98)

func draw(a:Node2D,at:Vector2,color:Color,scale:float=1.):
	# Only the spectral opponent needs the dissolving, encoded ink pass.
	if color.r<=6. and stage.display(a,at,scale,color,orientation,posmod(stamp,STRIDE)):return
	a.draw_set_transform(at.round(),.0,Vector2.ONE*(scale/stage.scale))
	var box:=Rect2(stage.crop.position-stage.offset,stage.crop.size)
	a.draw_texture_rect_region(stage.portrait(),box,stage.crop,color)
	a.draw_set_transform(Vector2.ZERO)
