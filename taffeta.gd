extends MeshInstance3D

# The ribbon is part of the figure's depth buffer. One fixed topology
# serves all six weaves. Only the ends of the battens move at runtime.
const CLOTH=preload("res://windcloth.gd")
const LIGHT=preload("res://taffeta.gdshader")
static var strip:ArrayMesh
var dye:=ShaderMaterial.new()
var colorway:=-1
var local_box:=Rect2()
const DEFAULT_LENS=Vector2(.695,1.)
var eye:=DEFAULT_LENS

func incline(value:Vector2):
	if value==eye:return
	eye=value
	dye.set_shader_parameter("lens",eye)


# A rolled selvage on both edges. Two plies and a shallow crease
# along the grain keep the silk visible when the fold is edge-on.
const PROFILE=[.0,.085,.276,.511,.826,.963,1.,1.,.963,.826,.511,.276,.085,.0]
const RIDGE=[.18,.63,1.12,.19,.95,.54,.12,-.12,-.31,-.23,-1.05,-.13,-.31,-.18]

static func ribbon()->ArrayMesh:
	if strip:return strip
	var vertices:=PackedVector3Array()
	var lift:=PackedVector2Array()
	var faces:=PackedInt32Array()
	var count:=PROFILE.size()
	for i in CLOTH.RIBS+1:
		for n in count:
			var u:=float(i)*CLOTH.RES
			vertices.append(Vector3(2*i,u,PROFILE[n]))
			lift.append(Vector2(float(RIDGE[n])*(1.-.52*smoothstep(.72,1.,u)),.0))
			var j:=i*count+n
			var k:=i*count+(n+1)%count
			if i<CLOTH.RIBS:
				faces.append_array(PackedInt32Array([j,k,j+count,j+count,k,k+count]))
	var surface=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=vertices
	surface[Mesh.ARRAY_TEX_UV]=lift
	surface[Mesh.ARRAY_INDEX]=faces
	strip=ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	return strip

func _init(inks:Texture2D,aperture:Vector4):
	dye.shader=LIGHT
	dye.set_shader_parameter("threads",inks)
	dye.set_shader_parameter("aperture",aperture)
	mesh=ribbon()
	material_override=dye
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3(-224,-224,-224),Vector3(448,448,448))

func wear(fabric):
	if colorway!=fabric.style:
		colorway=fabric.style
		dye.set_shader_parameter("style",colorway)
	local_box=fabric.box
	if eye!=DEFAULT_LENS:
		local_box=Rect2()
		for q:Vector4 in fabric.hem:
			local_box=local_box.expand(Vector2(q.x,q.y*eye.x-q.z*eye.y))
	local_box=local_box.grow(1.41)
	dye.set_shader_parameter("hem",fabric.hem)

func fasten(pin:Vector3)->Rect2:
	dye.set_shader_parameter("clasp",pin)
	return Rect2(local_box.position+Vector2(pin.x,pin.y*eye.x-pin.z*eye.y),local_box.size)
