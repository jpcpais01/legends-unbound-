extends SceneTree
var failures = 0
func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	var w = preload("res://exploration.gd").new()
	var grove = preload("res://grove.gd").new()
	for area in range(5):
		w.begin(area,false)
		grove.load_region(w)
		var consistent = true
		var light = true
		var edges = true
		for center in w.data.nodes:
			for dx in [0.,33.,72.]:
				var p = center+Vector2(dx,0.)
				var view = Rect2(p-Vector2(480,270),Vector2(960,540))
				var reference = [{"p":p,"k":-1},{"p":p-Vector2(120,-23),"k":2}]
				var moving = reference.duplicate()
				grove.gather(w,reference,view)
				grove.depth.sort_visible(reference)
				var result = grove.ordered(w,moving,view)
				if result!=reference: consistent = false
				var sparse = grove.ordered(w,[],view,false)
				if sparse.size()>result.size(): light=false
				for m in result:
					if m.k!=-4 or m.name!="grass": continue
					if not m.bounds.encloses(Rect2(m.p+m.rect.position,m.rect.size)): edges=false
					if not m.overlap: continue
					m.lit_at = 0.
					if not m in grove.ordered(w,[],view,false): light = false
					m.lit_at = -INF
					break
		check(consistent,"cached merge matches full depth sort in area %d"%area)
		check(light,"Light keeps burning roots in area %d"%area)
		check(edges,"bounds include all visible tips in area %d"%area)
		if area==w.MEADOW:
			var view = Rect2(Vector2(1230.0625,1078.25)-Vector2(580,300),Vector2(1160,540))
			var all = grove.ordered(w,[],view)
			var sparse = grove.ordered(w,[],view,false)
			print("Dense view: ",all.size()," full, ",sparse.size()," light")
			check(all.size()<830 and sparse.size()<all.size()*.9,"dense field culling and overlap budget")
	quit(1 if failures else 0)
