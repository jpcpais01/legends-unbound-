extends SceneTree

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	var w = preload("res://exploration.gd").new()
	var catalog = preload("res://facets.gd")
	var meshes = catalog.build(w.atlas,[load("res://art/harvest.png").get_size(),
		load("res://art/headland.png").get_size(),load("res://art/civic.png").get_size(),load("res://art/rillhouses.png").get_size()])
	for key in catalog.WALLS:
		var mesh = meshes["cider0" if key=="cider" else key]
		var arrays = mesh.surface_get_arrays(0)
		var floor_found = false
		var elevated = false
		var sides = {}
		var valid = true
		for c in arrays[Mesh.ARRAY_COLOR]:
			if c.b<.01: floor_found = true
			if c.b>.08: elevated = true
			sides[roundi(c.g*255.)] = true
		for uv in arrays[Mesh.ARRAY_TEX_UV]:
			if uv.x<0 or uv.y<0 or uv.x>1 or uv.y>1: valid = false
		check(valid and sides.size()>=3 and floor_found and elevated,key+" has textured depth, a fixed base and an elevated silhouette")
	for area in w.regions.size():
		w.begin(area,false)
		var gate = w.data.exit
		if area==w.MEADOW: continue
		var solid = true
		for dx in [-110.,0.,110.]:
			for dy in [-54.,-34.,-17.]:
				if w.walkable(gate+w.EAST*dx+w.SOUTH*dy): solid=false
		check(solid and w.walkable(gate) and not w.path(w.checkpoint,gate).is_empty(),"walk to the threshold without entering the recess in region %d"%area)
		for p in w.data.props:
			var kind = p[0].rstrip("0123456789_")
			if kind in ["priory","beacon","chapel","lantern","minster"]:
				var minimum = {"priory":1.5,"beacon":1.7,"minster":1.15,"chapel":1.1,"lantern":1.35}
				check(p[3]>=minimum[kind],p[0]+" at architectural scale")
			if p[0] in ["minster","chapel","priory"]:
				var profile = catalog.WALLS[p[0]]
				var foot = preload("res://depth.gd").FOOT[p[0]]
				var threshold = w.PLANE*Vector2(p[1],p[2])
				var step = threshold+w.SOUTH*36.
				var enclosed = foot.y==profile.y and -foot.y>foot.x*2
				for east in [-.8,0.,.8]:
					for south in [.05,.5,.95]:
						var inside = threshold+(w.EAST*foot.x*east+w.SOUTH*foot.y*south)*p[3]
						if w.walkable(inside): enclosed=false
				check(enclosed and w.walkable(step) and not w.path(w.checkpoint,step).is_empty(),
					p[0]+" has a reachable door and solid walls along the full nave")
	var magic = preload("res://magic.gd").new()
	for i in 12: magic.light(Vector2(15,11),Color.RED,98.,18.,.21)
	check(magic.count==1,"overlapping sparks share a shadow source")
	for i in 6: magic.light(Vector2(520,67*i),Color.YELLOW,92.,35.,.75)
	magic.light(Vector2(86,12),Color.BLUE,135.,32.,.58)
	check(magic.count==4 and Array(magic.hues).any(func(h):return h.z>.8),"nearby spell survives distant fires")
	quit(failures)
