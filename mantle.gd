extends MeshInstance2D

# The artwork has a clear gap between the horsehair and the mantle.
# Separate panels let the tips pass one another without pulling the
# other panel's pixels across the gap.
func _init():
	texture = preload("res://art/mantle.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	material = ShaderMaterial.new()
	material.shader = preload("res://art/silk.gdshader")
	var vertices = PackedVector2Array()
	var coords = PackedVector2Array()
	var faces = PackedInt32Array()
	for rect in [Rect2(114,1,126,60),Rect2(114,69,224,140)]:
		var nx = ceili(rect.size.x/7.)
		var ny = ceili(rect.size.y/10.)
		for y in ny+1:
			for x in nx+1:
				var p = rect.position+rect.size*Vector2(x,y)/Vector2(nx,ny)
				var i = vertices.size()
				vertices.append(p)
				coords.append(p/texture.get_size())
				if x>0 and y>0:
					var j = i-nx-1
					faces.append_array([j-1,j,i,j-1,i,i-1])
	var surface = []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = vertices
	surface[Mesh.ARRAY_TEX_UV] = coords
	surface[Mesh.ARRAY_INDEX] = faces
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
