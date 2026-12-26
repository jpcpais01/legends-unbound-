extends SceneTree

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func run():
	var a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var body=a.painter
	assert(body.frames.size()==16*body.STRIDE)
	for frame in body.frames:
		var texture=body.ATLAS[int(frame[10])]
		assert(texture.get_width()<=4096 and texture.get_height()<=4096)
		assert(frame[0]>=1 and frame[1]>=1)
		assert(frame[0]+frame[2]<texture.get_width() and frame[1]+frame[3]<texture.get_height())
		var span=Vector2(frame[6]-frame[8],frame[7]-frame[9]).length()
		assert(span>=22. and span<88.)
	for facing in 16:
		var dir=Vector2.from_angle(facing*PI/8.)
		assert(body._row(dir)==facing*body.STRIDE)
		for j in 3:
			var grip=body.edge(dir,.38,j)
			var tip=body.tip(dir,.38,j)
			assert(dir.dot((tip-grip).normalized())>.94)
	a.muted=true
	a.active[0]=true
	a.face=Vector2.RIGHT
	for j in 3:
		a.combo=j
		a.enemies.clear()
		a.cut_hits.clear()
		var angle=.98*(-1. if j==1 else 1.)
		for side in [angle,0.,-angle,PI]:
			a.spawn(0,0,Vector2.from_angle(side)*118.)
		for step in range(25,57):
			a.swing=step/100.
			a.slash(a.swing-.01,a.swing)
			if step==34: assert(a.cut_hits.size()==1)
			if step==40: assert(a.cut_hits.size()==2)
		assert(a.cut_hits.size()==3)
		assert(a.enemies[3].hp==a.enemies[3].max)
		assert(a.enemies[0].hp==a.enemies[1].hp and a.enemies[1].hp==a.enemies[2].hp)
	a.cleared.fill(true)
	var nodes=a.centers+a.aeries
	for link in a.WORLD.LINKS:
		for i in 121:
			var p=nodes[link[0]].lerp(nodes[link[1]],i/120.)
			assert(a.snap_floor(p).distance_to(p)<.1)
			assert(a.clear_bases(p).distance_to(p)<.1)
	var gates=0
	for prop in a.scenery:
		if prop.key=="crown":
			gates+=1
			assert((prop.p+Vector2(0,-45)*prop.s).distance_to(a.exit_point())<3.)
	assert(gates==1)
	print("Atlas bounds, all 16 directions, all three multi-target sweeps, nine bridges and exit passed.")
	a.queue_free()
	await create_timer(.25).timeout
	quit()
