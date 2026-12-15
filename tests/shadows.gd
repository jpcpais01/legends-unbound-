extends SceneTree

# Probe the actual packed textures using the same transforms as a live
# silhouette. This catches stale casts after a mesh, size or plane change.
const Arena = preload("res://arena.gd")
const Facets = preload("res://facets.gd")
var world = preload("res://exploration.gd").new()
var grove = preload("res://grove.gd").new()
var field
var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func reaches(base,height,radius):
	# Edge trees can project beyond the southern edge of the landscape.
	# Follow their ray only as far as the last row of receivers.
	var ray = world.inverse.basis_xform(world.SUN_CAST)
	var start = world.inverse*base-world.ORIGIN
	height = minf(height,(field.get_height()*4.-2.-start.y)/ray.y)
	var center = Vector2i(((start+ray*height)/4.).floor())
	var box = Rect2i(center,Vector2i.ONE).grow(radius).intersection(Rect2i(Vector2i.ZERO,field.get_size()))
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var sample = field.get_pixel(x,y)
			if sample.r>.5 and 1020.*sample.g/sample.r>=height*.9: return true
	return false

func isolated_column(plan,top):
	# A solid shaft should meet the foot, reach its capital and end
	# within a few pixels of the top projected onto open paving.
	var base = world.PLANE*plan
	var aligned = true
	for fraction in [.08,.5,.9]:
		aligned = aligned and reaches(base,top*fraction,1)
	var end = world.inverse*(base+world.SUN_CAST*(top+48.))
	var pixel = Vector2i(((end-world.ORIGIN)/4.).floor())
	check(aligned and field.get_pixelv(pixel).r<.1,"isolated column has a continuous, finite shadow in region %d"%world.area)

func _initialize():
	var tops = {}
	var library = preload("res://relief.gd").read()
	for key in library:
		var top = 0.
		for point in library[key][Mesh.ARRAY_VERTEX]:
			top = maxf(top,-point.y)
		tops[key] = top
	for i in world.regions.size():
		world.begin(i,false)
		grove.load_region(world)
		field = Arena.LIGHT_FIELDS[i].get_image()
		if field.is_compressed(): field.decompress()
		if i==0: isolated_column(Vector2(1958,1566),tops["pillar0_1_2"])
		if i==1: isolated_column(Vector2(2558,343),tops["pillar1_1_2"])
		if i==world.CITY: isolated_column(Vector2(2779,1050),tops["pillar0_2"]*.93)
		var groups = {}
		for row in grove.rows.values():
			for m in row.items:
				var base = m.p
				var distance
				var group
				var radius
				if m.name in ["oak","fir","cypress"]:
					group = "tree"
					distance = m.height*.7
					radius = 12
				elif m.name in ["pillar","watchman","gate"]:
					group = "stone"
					distance = tops[m.key]*m.scale*.8
					radius = 3
				elif m.name in ["cider","mill","minster","chapel","priory","beacon","lantern"]:
					group = "building"
					base += world.SOUTH*Facets.WALLS[m.name].z*m.scale
					distance = m.height*.56
					radius = 5
				else: continue
				if not groups.has(group): groups[group] = Vector2i.ZERO
				groups[group].y += 1
				if reaches(base,distance,radius): groups[group].x += 1
				else: print("miss ",i," ",m.key," ",world.inverse*m.p," ",distance)
		for group in groups:
			var counts = groups[group]
			check(counts.x==counts.y,"%d/%d %s casts reach their projected height in region %d"%[counts.x,counts.y,group,i])
	quit(1 if failures else 0)
