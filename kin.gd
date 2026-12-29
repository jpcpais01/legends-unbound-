extends RefCounted

# A moving animal lives in the same forward, right, up space as the
# Courier. Even non-axial travel, the heel and the ear use this frame.
const STUDIO=preload("res://studio.gd")
const FORGE=preload("res://forge.gd")
const AVIARY=preload("res://aviary.gd")
const FLAT=Vector2(1.,.695)
const Z=Vector3.BACK
const X=Vector3.RIGHT
const Y=Vector3.UP
const JOINTS=48
enum {JAW, CASTER, EMBER, BRIAR, SPINDLE, WEAVER, GRIFFIN, ORYN, FOX, MARA, SENA, ORSO, IONA, VESPER, SOL, RILL}
var frames:=PackedVector4Array()
var look:=Vector2.RIGHT
var track:=Vector3.ZERO
var shape:=Rect2()
var shadow:=Rect2()
var style:=0
var pigment:=0
var scale:=1.
var study_scale:=1.52
var stature:=1.
var flash:=.0
var gleam:=-1.
var printed
var stage:=AVIARY.Print.new()
var shade:=AVIARY.Print.new()
var kick:=Vector3.ZERO
var axes:=Basis.IDENTITY

func _init(which:int):
	style=which
	pigment=style
	frames.resize(3*JOINTS)
	for i in JOINTS:place(i,Vector3.ZERO)

func place(k:int,p:Vector3,b:=Basis.IDENTITY):
	STUDIO.write(frames,k,b,p)

func xy(p:Vector3)->Vector2:
	return Vector2(look.x*p.x-look.y*p.y,(look.y*p.x+look.x*p.y)*.695-p.z)*scale

func project(p:Vector3)->Vector3:
	var h:=xy(p)/scale
	return Vector3(h.x,h.y,p.z)

func local(v:Vector2)->Vector3:
	var plane=v/FLAT
	return Vector3(plane.dot(look),plane.dot(Vector2(-look.y,look.x)),.0)

func begin(a,m):
	look=(a.screen_dir/FLAT).normalized()
	if look==Vector2.ZERO:look=Vector2.RIGHT
	a.scale=scale
	track=local(Vector2(a.track.x,a.track.y))
	kick=local(a.recoil)/scale
	axes=Basis(Z,look.angle())
	gleam=fposmod(a.t*.58,2.77)-.64
	flash=a.flare_up

static func pitch(yaw:=.0,tilt:=.0,slope:=.0)->Basis:
	return Basis(Z,yaw)*Basis(Y,-tilt)*Basis(X,slope)

static func around(axis:Vector3,angle:float)->Basis:
	return Basis(axis.normalized(),angle) if axis.length_squared()>.00001 else Basis.IDENTITY

# The local positive Z axis runs from tip to root. The elbow pole fixes
# roll, so the sharp edge of a claw always leads a slash.
func span(k:int,root:Vector3,end:Vector3,over:Vector3,length:float,width:=1.):
	var up=root-end
	var across=up.cross(over).normalized()
	if across.length_squared()<.5:
		across=up.cross(Y if absf(up.normalized().y)<.8 else X).normalized()
	var facing=across.cross(up).normalized()
	place(k,end,Basis(facing*width,across*width,up/length))

# Rotate the entire plane of flexion from the resting direction. A pole
# projected onto each limb separately flips the forearm at deep flexion.
# Both sides of the elbow share this hinge, even with the arm overhead.
func pair(upper:int,lower:int,root:Vector3,tip:Vector3,neutral:Vector3,pole:Vector3,
		link:float,first:float,second:float,arm:bool):
	var line=tip-root
	var d2=line.length_squared()
	neutral=neutral.normalized()
	var along=line/sqrt(d2) if d2>.000001 else neutral
	var swivel=Quaternion(neutral,along)
	var across=(swivel*neutral.cross(pole)).normalized()
	var bend=across.cross(along)
	# A small amount of give avoids the singularity at full extension.
	var h=link*link-.25*d2
	var soft=link*link*.046
	var distance=sqrt(.5*(h+sqrt(h*h+soft*soft))+2.25)
	var middle=(root+tip)*.5+bend*distance
	if not arm:across=-across
	var high=root-middle
	var low=middle-tip
	place(upper,middle,Basis(across.cross(high).normalized(),across,high/first))
	place(lower,tip,Basis(across.cross(low).normalized(),across,low/second))

func head(a,at:Vector3,w:float,h:float):
	var center=xy(at)+a.shift
	var r:=Vector2(w,h)*scale
	a.head_box=Rect2(center-r,r*2.)

func measure():
	var boxes=FORGE.load_models(FORGE.FAUNA).bounds[style]
	shape=STUDIO.project(frames,boxes,look,false).grow(2.)
	if style==IONA:
		# Leave a clear gutter for the pool's lateral refraction. Its
		# five colour taps must never sample a neighbouring silhouette.
		shadow=STUDIO.project(frames,boxes,look,false,false,Vector2.ZERO,STUDIO.TIDE_LENS).grow_individual(6.,2.,6.,2.)
	else:shadow=STUDIO.project(frames,boxes,look,true).grow(2.)

func complete(a):
	measure()
	a.height=maxf(-a.head_box.position.y,-shape.position.y*scale-a.shift.y)
	a.cast_box=Rect2(shadow.position*scale+a.cast_shift,shadow.size*scale)

func imprint(canvas:Node2D,hue:Color):
	if not stage.texture:return
	if not stage.local:hue.r+=16.*(pigment+1)
	canvas.draw_texture_rect_region(stage.texture,stage.draw_rect,stage.region(),hue,false,false)

func draw(canvas:Node2D,foot:Vector2,hue:Color):
	canvas.draw_set_transform(foot,.0,Vector2.ONE*scale)
	imprint(canvas,hue)
	canvas.draw_set_transform(Vector2.ZERO)

func cast_on(canvas:Node2D,foot:Vector2,alpha:float):
	if not shade.texture:return
	var dest:=Rect2(foot+shade.draw_rect.position*scale,shade.draw_rect.size*scale)
	canvas.draw_texture_rect_region(shade.texture,dest,shade.region(),Color(1.,4.,1.,alpha),false,false)
