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
	print("Pilgrim ray flight cels, nine underpasses, encounter frequency and suspension passed.")
	a.queue_free()
	await create_timer(.37).timeout
	quit()
