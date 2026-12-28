extends SceneTree

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func placements(a):
	var deck=[]
	for isle in a.ISLES+a.WORLD.NESTS:
		deck.append(Rect2(Vector2(isle.x,isle.y)-Vector2.ONE*isle.z,Vector2.ONE*2.*isle.z))
	deck.append_array(a.ROADS)
	deck.append_array(a.WORLD.TERRACES)
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://art/scenery.json"))
	for prop in a.scenery:
		var shape=data.base.get(prop.key,[23,9,7])
		if prop.key=="crown":shape=[180,25,55]
		for i in 64:
			var v=Vector2.from_angle(i*TAU/64.)
			var world=prop.p+Vector2(v.x*shape[0],v.y*shape[1]-shape[2])*prop.s
			var foot=a.grid(world)
			var solid=false
			for r in deck:
				if r.grow(.2).has_point(foot):
					solid=true
					break
			assert(solid,"Undersupported "+prop.key+" at "+str(world))
	print("Checked 64 points around each of ",a.scenery.size()," scenery footprints.")

func barriers(a):
	var keys=a.waygates
	for i in 4:
		var edge=[0,1,5,4][i]
		var bounds=a.ROADS[edge]
		var point=keys.BOUNDS[i]
		var axis=Vector2.DOWN if i==0 else Vector2.RIGHT
		var forward=Vector2.UP if i in [1,3] else (Vector2.LEFT if i==0 else Vector2.DOWN)
		assert(bounds.has_point(point))
		for signum in [-1,1]:
			var peg=point+axis*97.*signum*keys.SCALES[i]
			assert(bounds.has_point(peg))
			assert(not bounds.has_point(peg+axis*signum*16.))
			var leaf=a.timbers[keys.CUTS[i][0 if signum<0 else 1]]
			assert(leaf.get_size()==Vector2(148,176))
		assert(a.timbers[keys.SEALS[i]].get_size()==Vector2(108,112))
		a.cleared.fill(false)
		if i==3:a.cleared[0]=true
		var end=a.plane(point+forward*61)
		var origin=a.plane(point-forward*35)
		assert(origin.is_equal_approx(a.snap_floor(origin)))
		assert(a.snap_floor(end).distance_to(end)>50.)
		a.cleared.fill(true)
		assert(a.snap_floor(end).is_equal_approx(end))
		# A foreground monument must not cover the seal or its opening.
		var eye=a.plane(point)-Vector2(0,57*keys.SCALES[i])
		for piece in a.scenery:
			if piece.z>eye.y+57*keys.SCALES[i]:
				assert(not piece.rect.has_point(eye),"Blocked seal " + str(i) + ": "+piece.key)

func run():
	var a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var body=a.painter
	assert(body.frames.size()==16*body.STRIDE)
	for i in body.frames.size():
		var frame=body.frames[i]
		assert(frame.size()==22)
		for k in [16,19]:
			assert(abs(frame[k])<92 and abs(frame[k+1])<70)
			assert(frame[k+2]>=0 and frame[k+2]<51)
		var dir:=Vector2.from_angle(PI*(i/body.STRIDE)/8.)
		body.book.expose(dir,i)
		assert(body.book.sight==frame)
		var stage=body.book.stage
		var shade=body.book.shade
		assert(stage.matrices==shade.matrices)
		assert(stage.crop.has_area() and shade.crop.has_area())
		assert(Rect2(Vector2.ZERO,Vector2(stage.size)).encloses(stage.crop))
		assert(Rect2(Vector2.ZERO,Vector2(shade.size)).encloses(shade.crop))
		var hand=body.book.position(stage.matrices,0)
		var basis=body.book.rotation(stage.matrices,0)
		assert(is_equal_approx(basis.determinant(),1.))
		# The leading hand and the sword must be one rigid transform.
		assert(hand==body.book.position(stage.matrices,42))
		assert(basis==body.book.rotation(stage.matrices,42))
		var step=i%body.STRIDE
		var pins=body.book.track.pins
		var point=pins[step*body.INDEX.MARKS]
		var direction=basis.x
		var reach=body.book.track.length
		if direction.z<-.001:reach=minf(reach,-hand.z/direction.z)
		assert((hand+reach*direction).distance_to(point)<.001)
		# A blade aimed along the lens may legitimately be a few pixels
		# long on screen. Compare its visible endpoint to the projection.
		var look=body.book.bearing(dir)
		var tip=body.book.screen(point,Vector2(look.x,-look.y),Vector2(look.y,look.x)*body.book.ELEVATION)
		assert(tip.distance_to(Vector2(frame[0],frame[1]))<.711)
		assert(stage.crop.grow(1.).has_point(tip+stage.offset))
		assert(stage.crop.grow(1.).has_point(Vector2(frame[2],frame[3])+stage.offset))
		var cast=Vector2(frame[8],frame[9])+Vector2(.48,.31)*point.z
		assert(shade.crop.grow(1.).has_point(cast*shade.scale+shade.offset))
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
	# A bracketing pair, a center target and a rear control. Include
	# coarse intervals so a missed render frame cannot skip the return cut.
	for j in 3:
		a.combo=j
		for n in 16:
			a.face=Vector2.from_angle(n*PI/8.)
			for rate in [24.,60.,120.]:
				a.enemies.clear()
				a.cut_hits.clear()
				for side in [.98,0.,-.98,PI]:
					a.spawn(0,0,a.face.rotated(side)*118.)
				var prev=.17
				while prev<.55:
					a.swing=prev+1./(rate*a.TEMPO[j])
					a.slash(prev,a.swing)
					prev=a.swing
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
	# A marker on the chart promises a continuous walk to its neighbour.
	# Also validate actual movement, where sliding and gates are applied.
	for link in a.WORLD.LINKS:
		for direction in [0,1]:
			var p=nodes[link[direction]]
			var dest=nodes[link[1-direction]]
			for i in 400:
				p=a.move(p,(dest-p).limit_length(4.29))
				if p.distance_to(dest)<1.:break
			assert(p.distance_to(dest)<1.,"No crossing for "+str(link))
	a.cleared.fill(false)
	a.cleared[0]=true
	var deck=a.centers[a.WRECK]+Vector2(12.,-308.)
	assert(a.snap_floor(deck).distance_to(deck)<.01)
	a.cleared.fill(true)
	placements(a)
	barriers(a)
	var gates=0
	for prop in a.scenery:
		if prop.key=="crown":
			gates+=1
			assert((prop.p+Vector2(0,-45)*prop.s).distance_to(a.exit_point())<3.)
	assert(gates==1)
	print("Atlas bounds, all 16 directions, all three multi-target sweeps, thirteen bridges and exit passed.")
	a.queue_free()
	await create_timer(.25).timeout
	quit()
