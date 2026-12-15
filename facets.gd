extends RefCounted

# Intersect vertical screen slices with the plan used by the painters.
# Each profile gives half the facade width, rear and front wall positions.
# The lighthouse and basin use a round section instead of a square seam.
const WALLS = {
	"minster": Vector3(205,-590,0), "chapel": Vector3(94,-340,0),
	"priory": Vector3(145,-408,0), "lantern": Vector3(50,-99,0),
	"cider": Vector3(76,-76,76), "mill": Vector3(98,-98,98), "beacon": Vector3(100,-200,0),
	"mirror": Vector3(36,-32,32), "lamp": Vector3(16,-16,16),
	"basin": Vector3(65,-65,65), "skiff": Vector3(109,-27,27)
}
const World = preload("res://exploration.gd")
const S = World.SOUTH.x
const RISE = World.SOUTH.y-World.EAST.y*S

static func section(key,x):
	var f = WALLS[key]
	if key=="beacon" or key=="basin":
		var centre = (f.y+f.z)*.5
		var d = x-S*centre
		var a = 1.+S*S
		# x = east + S*south, east² + (south-centre)² = radius².
		return centre+(S*d+sqrt(maxf(0.,a*f.x*f.x-d*d)))/a
	return clampf((x+f.x)/S,f.y,f.z)

static func build(atlas,sheets):
	var surfaces = {}
	for id in atlas:
		var key = id.rstrip("0123456789_")
		if not WALLS.has(key): continue
		var b = atlas[id]
		var sheet = sheets[3 if key=="cider" else 0 if key=="mill" else (1 if key in ["beacon","priory","skiff"] else 2)]
		var size = Vector2(b[2],b[3])
		var start = Vector2(b[4],b[5])
		var cell = Vector2(b[0],b[1])
		var vertices = PackedVector2Array()
		var uv = PackedVector2Array()
		var colors = PackedColorArray()
		var indices = PackedInt32Array()
		var cols = ceili(size.x/16.)
		var rows = ceili(size.y/32.)
		for i in cols+1:
			var u = i*size.x/cols
			var x = u+start.x
			var front = section(key,x)
			var floor_y = World.EAST.y*x+RISE*front
			for j in rows+1:
				var p = Vector2(u,j*size.y/rows)
				var lift = maxf(0.,floor_y-start.y-p.y)
				# Colour carries recess and elevation. The red tag is
				# separate from grass, frozen blades and the portcullis.
				colors.append(Color(.82353,(front+639.)/768.,minf(1.,lift/1150.)))
				vertices.append(start+p)
				uv.append((cell+p)/sheet)
				if i>0 and j>0:
					var v = vertices.size()-1
					var k = v-rows-1
					indices.append_array([k-1,v-1,v,k-1,v,k])
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		surfaces[id] = mesh
	return surfaces
