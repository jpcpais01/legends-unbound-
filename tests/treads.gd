extends SceneTree

var a
var drift

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func land():
	var count=0
	var wood=0
	var moss=0
	var kinds=[]
	for pile in drift.beds:
		for leaf in pile.bits:
			var field=drift.material_at(leaf.p)
			assert(field!=0 and not drift.water(leaf.p))
			assert(pile.box.has_point(leaf.p))
			if leaf.kind not in kinds:kinds.append(leaf.kind)
			count+=1
	for y in range(-175,148,5):
		for x in range(-389,418,7):
			var field=drift.material_at(a.centers[a.WRECK]+Vector2(x,y))
			if field&128:wood+=1
			if (field&112)>48:moss+=1
	assert(wood>510 and wood<4200 and moss>30)
	assert((drift.material_at(a.centers[a.WRECK])&128)==0)
	assert(drift.material_at(Vector2(-8500,13400))==0)
	assert(kinds.size()>=8 and count>=300)
	for i in a.centers.size():
		var soil=drift.material_at(a.centers[i])
		assert((soil&15)==i+1)
	var mix=a.mix
	for sample in [[1,"boot"],[65,"moss"],[136,"board"]]:
		var last=""
		for k in 8:
			mix.clear()
			mix.step_on(186.,sample[0])
			var used=mix.direct[0].p.stream.resource_path.get_file().get_basename()
			assert(used.begins_with(sample[1]) and used!=last)
			last=used
	print(count," movable leaves and chips, ",wood," plank samples and ",moss," pieces of moss.")

func run_through():
	var steps=0
	var max_error=.0
	a.started=true
	a.enemies.clear()
	a.muted=true
	a.stick_id=7
	for i in 16:
		for hz in [30.,60.,90.,120.,144.]:
			drift.reset()
			a.hero=Vector2.ZERO
			a.face=Vector2.from_angle(PI*i/8.)
			a.stick=a.face
			a.carry=.0
			a.gait=.0
			a.pace=.0
			a.velocity=Vector2.ZERO
			var prev=0
			for frame in floori(hz*.85):
				var t=1./hz
				a.time+=t
				drift.fly(t)
				a.update_hero(t)
				if drift.marks.size()==prev:continue
				prev+=1
				var mark=drift.marks.back()
				var boot=a.painter.frames[a.hero_key()]
				var offset=16 if a.gait<.5 else 19
				var p=a.hero+Vector2(boot[offset],boot[offset+1])
				max_error=maxf(max_error,p.distance_to(mark.p))
				assert(mark.angle==i and mark.moisture==.0)
				assert(boot[offset+2]<=3)
				steps+=1
			assert(prev>=3)
	assert(max_error<.01)
	print(steps," foot contacts over five tick rates. Largest error ",max_error," px.")

func disturbance():
	a.time=11.
	drift.reset()
	var start=Vector2.ZERO
	drift.sweep(start,Vector2.ZERO,a.SUN_RADIUS,2.,.0,true)
	assert(drift.riding.size()>0)
	var kicked=drift.riding.duplicate()
	for leaf in kicked:
		var t=leaf.start-a.time
		var distance=a.ground_distance(leaf.p,start)
		assert(absf(distance-a.sun_radius(t))<.005)
		assert(leaf.end>leaf.start)
	a.time+=.28
	drift.fly(.28)
	assert(drift.riding.any(func(p):return p.z>1.))
	a.time+=1.
	drift.fly(1.)
	assert(not drift.riding)
	var moved=0
	for leaf in kicked:
		if leaf.lost:continue
		assert(drift.material_at(leaf.p) and not drift.water(leaf.p))
		if leaf.spot.distance_to(leaf.p)>1.:moved+=1
		assert(leaf.z==.0 and leaf.p==leaf.dest.round())
	assert(moved>=3)
	for j in 128:
		drift.skid(Vector2.ZERO,Vector2.RIGHT,1.31)
	assert(drift.riding.size()<=drift.MAX_FLYING and drift.marks.size()==drift.MAX_MARKS)
	drift.reset()
	for leaf in kicked:assert(leaf.p==leaf.spot and not leaf.moving and not leaf.lost)
	assert(not drift.marks and not drift.riding)

func trail():
	var wet=a.centers[a.BELLWATER]+Vector2(178.,88.)
	assert(drift.water(wet))
	drift.skid(wet,Vector2.LEFT,1.43)
	assert(not drift.marks and not a.pond.rings.is_empty())
	a.hero=a.centers[0]
	a.gait=.0
	for k in 2:
		drift.step(201.)
		assert(drift.marks.back().moisture>.9)
		a.gait+=.5
	a.time+=2.5
	drift.step(235.)
	assert(drift.marks.back().moisture==.0)
	a.time+=4.
	drift.fly(.01)
	assert(not drift.riding and not drift.marks)

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	drift=a.drift
	land()
	run_through()
	disturbance()
	trail()
	print("Soil, wood, wet boots, sword gust limits and expanding ground contacts passed.")
	a.queue_free()
	await create_timer(.41).timeout
	quit()
