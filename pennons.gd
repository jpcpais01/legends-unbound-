extends RefCounted

# A hook is on the centre of the brass crossbar at local y = -230.
# Cache the two meshes. The warp and the embroidery highlights run on
# the vertices, leaving both the pole and its shadow still.
const DEVICE={"standard":"regalia","battleflag":"wingsilk"}
const STAVE="bandstand"
const DROP=238.
const ANGLE=.18
var a
var designs={}

class Cloth:
	var faces:PackedInt32Array
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var color=PackedColorArray()
	var flag:float

func _init(world):
	a=world

func cut(key):
	if designs.has(key):return designs[key]
	var tex=a.timbers[DEVICE[key]]
	var mesh=Cloth.new()
	var shape=a.reveal_grid(12,18)
	mesh.faces=shape[0]
	mesh.flag=6. if key=="standard" else 12.
	var start=tex.region.position
	var size=a.RELIEF.get_size()
	for q in shape[1]:
		var pixel=q*tex.region.size
		mesh.uv.append((start+pixel)/size)
		var x=pixel.x-tex.get_width()*.5
		mesh.points.append(Vector2(x,pixel.y-DROP-ANGLE*x))
	mesh.color.resize(mesh.points.size())
	designs[key]=mesh
	return mesh

func drape(s,tint:Color,actors):
	var cloth:Cloth=designs[s.key]
	var scale=Vector2(-s.s if s.flip else s.s,s.s)
	var pin=s.p.round()
	# The blue channel carries the cut of the hem on relief pages only.
	tint.b+=cloth.flag
	if actors.is_empty():
		cloth.color.fill(tint)
	else:
		for i in cloth.points.size():
			var point=pin+cloth.points[i]*scale
			var fade=1.
			for q in actors:
				var d=Vector2(q.x-point.x,(q.y-point.y)*.73)
				fade=minf(fade,1.-.92*q.z*(1.-smoothstep(42.,105.,d.length())))
			cloth.color[i]=Color(tint,fade*tint.a)
	a.draw_set_transform(pin,0.,scale)
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),cloth.faces,
		cloth.points,cloth.color,cloth.uv,PackedInt32Array(),PackedFloat32Array(),a.RELIEF.get_rid())
	a.draw_set_transform(Vector2.ZERO)
