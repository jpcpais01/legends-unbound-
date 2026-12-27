extends MeshInstance2D

# Use a single static mesh for the entire walkable surface and its walls.
# Only the view and light change each frame. Keep the uncut extent for
# projections, normal maps and shadows, even over gaps between islands.
var size:Vector2

func _init():
	texture=preload("res://art/deck.png")
	material=ShaderMaterial.new()
	material.shader=preload("res://masonry.gdshader")
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/deck.json"))
	size=Vector2(info.size[0],info.size[1])
	var points=PackedVector2Array()
	var tex=PackedVector2Array()
	var indices=PackedInt32Array()
	for d in info.blocks:
		var at=Vector2(d[0],d[1])
		var sample=Vector2(d[4],d[5])
		var span=Vector2(d[2],d[3])
		var k=points.size()
		for p in [Vector2.ZERO,Vector2(span.x,0),span,Vector2(0,span.y)]:
			points.append(at+p)
			# Whole texel offsets keep the same integer address even on
			# the far side of the largest stone arch.
			tex.append(sample-at)
		for m in [0,1,2,2,3,0]:indices.append(k+m)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_TEX_UV]=tex
	data[Mesh.ARRAY_INDEX]=indices
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)

func stage(screen:Vector2,origin:Vector2,light:Color):
	self_modulate=light
	material.set_shader_parameter("window",Vector4(screen.x,screen.y,origin.x,origin.y))
