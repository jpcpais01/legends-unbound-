extends SceneTree

class Recorder:
	var world = preload("res://exploration.gd").new()
	var area = 0
	var clock = 0.
	var gear = {"reduced_motion":false}
	var velocity = Vector2.ZERO
	var hero = Vector2.ZERO
	var shadows = 0
	var rings = 0
	var origin = Vector2.ZERO
	func draw_set_transform(p,_angle=0.,_size=Vector2.ONE): origin = p
	func draw_arc(_p,_r,_start,_end,_n,_c,_w): rings += 1
	func draw_line(_p,_q,_c,_w): shadows += 1
	func draw_primitive(_vertices,_colors,_uv): pass

var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func _initialize():
	var litter = preload("res://litter.gd").new()
	var a = Recorder.new()
	var view = Rect2(-5000,-5000,12000,12000)
	var actors = []
	var floated = false
	var brushed = false
	var rolled = false
	for region in a.world.regions.size():
		a.area = region
		a.world.begin(region,false)
		a.clock = 7.5
		a.shadows = 0
		actors.clear()
		litter.gather(a,actors,view)
		var count = actors.size()
		if region==a.world.RILL:
			check(actors.any(func(m):return m.petal) and actors.any(func(m):return not m.petal),"both apple blossoms and leaves")
		check(count>0 and count<=3*litter.trees.size() and a.shadows==count,"bounded leaves and shadows in region %d"%region)
		var valid = true
		for tree in litter.trees:
			for m in tree.slots:
				var offset = m.start-tree.root
				var reach = tree.width*tree.crown.x*.41
				var rise = (m.lift-offset.y)/tree.crown.y
				valid = valid and m.k==-11 and m.h>=0. and absf(offset.x)<reach
				valid = valid and offset.y>=9. and offset.y<=38.1 and rise>tree.height*.24 and rise<tree.height
				litter.paint(a,m)
		check(valid and a.origin==Vector2.ZERO,"all leaves come from trees, transform restored")
		var before = actors.map(func(m): return Vector4(m.p.x,m.p.y,m.h,m.roll))
		actors.clear()
		litter.gather(a,actors,view.grow(22.))
		check(before==actors.map(func(m): return Vector4(m.p.x,m.p.y,m.h,m.roll)),"pause and camera do not advance flight")
		for i in 12:
			a.clock += .25
			actors.clear()
			litter.gather(a,actors,view)
			for m in actors:
				if m.h>0.:
					if not rolled:
						var turn = m.roll
						var start = m.p
						litter._pose(a,m,fposmod(a.clock+m.period*m.offset,m.period)+.16)
						rolled = turn*m.roll<0. and m.p!=start
					continue
				var p = m.p
				var age = fposmod(a.clock+m.period*m.offset,m.period)
				if m.drift>0. and age-m.fall<.2:
					litter._pose(a,m,age+.1)
					floated = floated or m.p.y>p.y
				elif not brushed and not m.wet and age<m.period-.7:
					a.hero = p
					a.velocity = Vector2.RIGHT*145.
					litter._pose(a,m,age)
					litter._pose(a,m,age+.26)
					brushed = m.p.x>p.x and m.h>12.
					litter._pose(a,m,age+.64)
					brushed = brushed and m.h==0. and m.p.x>p.x
					a.velocity = Vector2.ZERO
	check(rolled,"a drifting leaf turns over in flight")
	check(brushed,"a running boot lifts a resting leaf and it settles again")
	check(floated and a.rings>0,"real shoreline landings ripple and follow the current")
	actors.clear()
	a.shadows = 0
	a.gear.reduced_motion = true
	litter.gather(a,actors,view)
	check(actors.is_empty() and a.shadows==0,"reduced motion removes leaves and shadows")
	litter.reset()
	check(litter.trees.is_empty(),"retry clears disturbed leaves")
	quit(1 if failures else 0)
