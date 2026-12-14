extends RefCounted

# A shared mesh per type, with depth in the red vertex channel. Canvas
# projection keeps the painted stonework in the normal actor draw order.
static func read():
	var f = FileAccess.open("res://art/relief.meshbin",FileAccess.READ)
	var library = {}
	for i in f.get_32():
		var key = f.get_buffer(f.get_32()).get_string_from_ascii()
		var count = f.get_32()
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(count*8).to_vector2_array()
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(count*8).to_vector2_array()
		var paint = f.get_buffer(count*4)
		var colors = PackedColorArray()
		var indices = PackedInt32Array()
		for j in count:
			colors.append(Color8(paint[j*4],paint[j*4+1],paint[j*4+2]))
			if j%4==0: indices.append_array([j,j+1,j+2,j,j+2,j+3])
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		library[key] = arrays
	return library

static func upload(library):
	var models = {}
	for key in library:
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,library[key])
		models[key] = mesh
	return models
