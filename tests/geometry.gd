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
		var umbra=body.shadow[i/body.STRIDE]
		assert(frame[10]>=1 and frame[11]>=1 and frame[12]>0 and frame[13]>0)
		assert(frame[10]+frame[12]<umbra.get_width() and frame[11]+frame[13]<umbra.get_height())
		var span=Vector2(frame[0]-frame[2],frame[1]-frame[3]).length()
		assert(span>=22. and span<98.)
		assert(not body.book.regions[i].is_empty())
		body.book.reveal(a.material,i)
		assert(body.book.orientation==i/body.STRIDE)
		var top=body.book.regions[i][0][1].position.y
		for strip in body.book.regions[i]:
			var texture=body.book.pages[strip[0]]
			assert(texture.get_width()<=4096 and texture.get_height()<=4096)
			assert(strip[2].position.x>=1 and strip[2].position.y>=1)
			assert(strip[2].end.x<texture.get_width() and strip[2].end.y<texture.get_height())
			assert(strip[1].size==strip[2].size)
			var box=strip[1]
			var first=floori((box.position.y-top)/body.book.BAND)
			var last=ceili((box.end.y-top)/body.book.BAND)
			for j in range(first,last):
				assert(body.book.clip[j]==Vector4(box.position.x,box.position.y,box.end.x,box.end.y))
				assert(body.book.sheet[j]+box.position==strip[2].position)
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
