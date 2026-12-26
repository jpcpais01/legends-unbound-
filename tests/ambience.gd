extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var hangers=a.crossings
	# Keep the front span and the returns in short, registered depth
	# strips. An opaque guard covers the lower part of a boot only when
	# the player stands behind it, not when approaching from a lower court.
	var across=[]
	var panels=[]
	hangers.queue(panels,Rect2(-a.WORLD.ORIGIN,a.PAVING.get_size()))
	assert(panels.size()==hangers.rails.size())
	for s in panels:
		var frame:Rect2=s.rail
		assert(frame.size==s.at.size and frame.size.x<=36.)
		assert(Rect2(Vector2.ZERO,hangers.SCREENS.get_size()).encloses(frame.grow(1)))
		var road=a.ROADS[s.road]
		var point=a.grid(Vector2(s.at.get_center().x,s.z))
		var near=minf(absf(road.end.x-point.x),absf(road.end.y-point.y))
		var far=minf(absf(road.position.x-point.x),absf(road.position.y-point.y))
		var error=minf(near,far)
		assert(error<1.,str(s))
		if s.road not in across:across.append(s.road)
	assert(across.size()==a.ROADS.size())
	print(panels.size()," depth strips on thirteen bridges and their returns.")
	var touched=[]
	assert(hangers.lamps.size()==16)
	for lamp in hangers.lamps:
		var id=lamp[3]
		assert(id>=0 and id<a.ROADS.size())
		for prior in touched:
			assert(lamp[0].distance_to(prior[0])>73.)
		touched.append(lamp)
		assert(Rect2(Vector2.ZERO,hangers.LANTERNS.get_size()).encloses(lamp[2]))
		var span=a.ROADS[id]
		var point=a.grid(lamp[0]-Vector2(0,45))
		var from_edge=span.end-point
		assert(absf(minf(from_edge.x,from_edge.y))<=1.) # Both axis projections round to pixels
		assert(span.grow(1.01).has_point(point))
		# The body of a pendant and the bottom of its arc must
		# hang over the stars instead of sitting on nearby stone.
		for incline in [-.135,0.,.135]:
			var center=lamp[0]+Vector2.DOWN.rotated(incline)*(lamp[1]*.78+hangers.EYE_HEIGHT[id]*(.72 if id>=6 else .84))
			assert(not a.supported(center))
			assert(not a.supported(center+Vector2(0,23)))
	for id in a.ROADS.size():
		assert(touched.any(func(t):return t[3]==id))
	var sky=Rect2(-a.WORLD.ORIGIN,a.PAVING.get_size())
	var seen=[]
	for light in hangers.windows:
		assert(sky.grow(-24.).has_point(light[0]))
		assert(not a.supported(light[0]))
		if light[1] not in seen:seen.append(light[1])
	assert(seen.size()==a.WORLD.SITE_COUNT)
	var flock=a.shoal
	assert(flock.frames.size()==40)
	for i in flock.frames.size():
		var ink=flock.frames[i]
		assert(Rect2(Vector2.ZERO,flock.BODY.get_size()).encloses(ink))
		assert(flock.dest[i].has_point(Vector2.ZERO))
		for j in i:assert(not ink.intersects(flock.frames[j]))
	a.cleared.fill(true)
	a.cleared[4]=false
	for i in a.ROADS.size():
		a.restart()
		a.hero=a.plane(a.ROADS[i].get_center())
		a._process(.01)
		assert(flock.schools.size()==1)
		assert(flock.schools[0].id==i)
		var start=a.time
		a.toggle()
		a._process(2.)
		assert(a.time==start)
		a.toggle()
		for j in 71:a._process(.021)
		assert(flock.schools.size()==1)
		for j in 177:a._process(.065)
		assert(flock.schools.size()==0)
	a.fresh(false)
	assert(flock.trail.is_empty() and flock.schools.is_empty())
	print("Pilgrim ray flight cels, sixteen suspended lamps and thirteen underpasses, encounter frequency and suspension passed.")
	a.queue_free()
	await create_timer(.37).timeout
	quit()
