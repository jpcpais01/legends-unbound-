extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func light_sources():
	var mat=a.material
	var chart=mat.get_shader_parameter("court")
	var extent=a.paving.size
	assert(a.paving.mesh.get_surface_count()==1 and a.paving.position==-a.WORLD.ORIGIN)
	assert(a.paving.texture.get_size().aspect()>1. and a.paving.texture.get_height()<extent.y)
	assert(a.paving.get_parent()==a.sky_layer and a.paving.get_index()<a.road_layer.get_index())
	assert(Vector2(chart.x,chart.y)==a.WORLD.ORIGIN)
	assert((Vector2(chart.z,chart.w)*extent).is_equal_approx(Vector2.ONE))
	var sky=mat.get_shader_parameter("incidence")
	assert(sky.get_size()==extent*Vector2(.125,.0625))
	var palette=mat.get_shader_parameter("enamels")
	assert(palette==a.painter.book.stage.palette)
	assert(palette.get_size()==Vector2(256,a.painter.book.STUDIO.FORGE.FULL))
	var eye=a.hero
	for i in 16:
		a.face=Vector2.from_angle(PI*i/8.)
		for move in [0,2,3]:
			a.cast=move
			a.cast_progress=a.CAST_RELEASE[move] if move else .0
			a.surface_light()
			var frame=a.painter.frames[a.hero_key()]
			assert(mat.get_shader_parameter("eye_line")==eye.round()+a.painter.hood(a.hero_key()))
			var wick=mat.get_shader_parameter("wick")
			var tip=Vector2(frame[0],frame[1])
			var grip=Vector2(frame[2],frame[3])
			var flash=Vector2(wick.x,wick.y)-eye.round()
			var edge=Geometry2D.get_closest_point_to_segment(flash,grip,tip)
			assert(edge.distance_to(flash)<.003)
			if move:
				assert(wick.w>.72 and flash.distance_to(tip)<3.2)
			else:
				assert(wick.w<.4 and flash.distance_to((grip+tip)*.5)<4.)
	a.cast=0
	a.cast_progress=.0
	print("Directional light and 48 cast and carry positions on the physical blade.")

func banners():
	var count=0
	var seen={}
	for post in a.scenery:
		if post.key not in a.pennons.DEVICE:continue
		assert(post.tex==a.timbers.bandstand)
		assert(post.s>1.)
		var cloth=a.pennons.cut(post.key)
		assert(cloth==a.pennons.designs[post.key])
		seen[[post.key,post.flip]]=true
		var art=a.timbers[a.pennons.DEVICE[post.key]]
		var at=art.region.position
		var sheet=a.RELIEF.get_size()
		assert(cloth.uv.size()==cloth.points.size())
		assert(cloth.color.size()==cloth.points.size())
		for j in cloth.uv.size():
			var pin=cloth.points[j]
			var xy=cloth.uv[j]*sheet-at
			assert(absf(pin.x+48.-xy.x)<.001)
			assert(absf(pin.y+238.+pin.x*.18-xy.y)<.001)
			var world=post.p.round()+pin*Vector2(-post.s if post.flip else post.s,post.s)
			assert(post.rect.has_point(world))
			count+=1
	assert(seen.size()==4 and a.pennons.designs.size()==2)
	var foot=Vector2(500,541)
	var prior=.0
	for i in range(-48,44):
		var focus=a.overlap_at(foot,foot.y+i)
		var gain=a.light_cover(focus,foot-Vector2(0,55),Vector2.ONE,27.,91.)
		assert(gain>=prior and gain-prior<=.042)
		if i<=-36:assert(gain==.0)
		if i>=0:assert(gain==1.)
		prior=gain
	var bowl=Vector2(500,500)
	for scale_fire in [.51,.86,1.,1.62]:
		assert(a.flame_cover(bowl,scale_fire,[])==1.)
		for y in range(-65,31):
			var overlap=Vector3(bowl.x+12.,bowl.y+y*scale_fire,1.)
			assert(a.flame_cover(bowl,scale_fire,[overlap])<.12)
			assert(a.flame_cover(bowl,scale_fire,[overlap+Vector3(160,0,0)])==1.)
	print(count," anchored banner vertices, four placements and clearances behind moving flames.")

func lantern_rooms():
	var houses=a.houses
	var atlas=Rect2(Vector2.ZERO,houses.STONE.get_size())
	var count=0
	assert(houses.rows.size()==a.WORLD.SITE_COUNT)
	a.position=a.WORLD.ORIGIN
	a.bounds=a.paving.size
	a.cleared.fill(false)
	a.rescued.fill(false)
	a.posted=0
	houses.gather()
	assert(houses.open.is_empty())
	for i in houses.rows.size():
		var row=houses.rows[i]
		var first=INF
		var last=0.
		assert(not row.panes.is_empty())
		for pane in row.panes:
			assert(atlas.encloses(pane.frame.grow(1.)))
			assert(row.bounds.encloses(pane.at))
			assert(pane.at.size==pane.frame.size)
			first=minf(first,pane.offset)
			last=maxf(last,pane.offset)
		if i<a.cleared.size():a.cleared[i]=true
		else:a.rescued[i-a.cleared.size()]=true
		a.rites.dates[i]=a.time
		houses.gather()
		assert(houses.open.is_empty())
		a.time+=first+.25
		houses.gather()
		assert(houses.open.size()>0)
		for pane in houses.open:
			assert(pane.c.g>0. and pane.c.g<.35)
		a.time+=last+1.
		houses.gather()
		assert(houses.open.size()==row.panes.size())
		for pane in houses.open:assert(pane.c.g==1.)
		if i<3:
			var before=houses.open.front().c.a
			a.posted|=1<<i
			houses.gather()
			assert(houses.open.front().c.a>before)
		count+=houses.open.size()
		a.cleared.fill(false)
		a.rescued.fill(false)
	assert(count>=130)
	a.position=Vector2(12000,12000)
	a.cleared.fill(true)
	a.rescued.fill(true)
	houses.gather()
	assert(houses.open.is_empty())
	print(count," windows, eleven staggered relightings, three letters and off-camera culling.")

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	light_sources()
	banners()
	var hangers=a.crossings
	# Keep the front span and the returns in short, registered depth
	# strips. An opaque guard covers the lower part of a boot only when
	# the player stands behind it, not when approaching from a lower court.
	var across=[]
	var panels=[]
	hangers.queue(panels,Rect2(-a.WORLD.ORIGIN,a.paving.size))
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
	var sky=Rect2(-a.WORLD.ORIGIN,a.paving.size)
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
	lantern_rooms()
	a.queue_free()
	await create_timer(.37).timeout
	quit()
