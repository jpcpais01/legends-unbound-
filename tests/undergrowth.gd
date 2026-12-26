extends SceneTree

var a
var grove

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func boundaries():
	var counts={}
	var hits=0
	var skips=0
	var origin=Vector2.ZERO
	for stem in grove.flowering:
		if not counts.has(stem.kind):counts[stem.kind]=0
		counts[stem.kind]+=1
		assert(stem in grove.walking[a.bucket(stem.root)])
		assert(stem in grove.waving[a.bucket(stem.root)])
		assert(stem in grove.swinging[a.bucket(stem.root)])
		for angle in 16:
			var dir=Vector2.from_angle(PI*angle/8.)*grove.PLANE
			origin=stem.root+dir*94.
			if not a.supported(origin) or not grove.exposed(origin,stem):continue
			grove.stroke_id+=1
			var start=Vector3(stem.p.x-78.,stem.p.y,stem.height+11.)
			var end=start+Vector3(156,0,0)
			grove.blade(origin,start,end,end,1.3)
			assert(stem.blade!=grove.stroke_id)
			skips+=1
			start.z=stem.height*.58
			end.z=start.z
			grove.blade(origin,start,end,end,1.31)
			assert(stem.blade==grove.stroke_id)
			var n=stem.pulses.size()
			grove.blade(origin,start,end,end,1.31)
			assert(stem.pulses.size()==n)
			hits+=1
			break
	assert(counts.size()==9 and hits==grove.flowering.size())
	print(hits," reachable plants, ",skips," blades above them and ",counts.size()," kinds of seed.")
	grove.reset()

func wave():
	var marks=0
	var loops=0
	for stem in grove.flowering:
		var dir=Vector2.from_angle(stem.seedling)
		var dist=42.+stem.seedling*13.
		var at=stem.root+dir*dist*grove.PLANE
		if not grove.exposed(at,stem):continue
		grove.reset()
		a.time=1.
		a.drift.sweep(at,Vector2.ZERO,a.SUN_RADIUS,2.,.0,true)
		var arrival=(1.-sqrt(1.-dist/a.SUN_RADIUS))*a.SUN_RISE
		assert(absf(stem.born-a.time-arrival)<.00001)
		a.time=1.+arrival-.001
		grove.light()
		assert(stem.shift==Vector2.ZERO and stem.shine==.0)
		var maximum=.0
		for i in 80:
			a.time+=1./60.
			grove.light()
			assert(stem.bend(.0)==Vector2.ZERO)
			maximum=maxf(maximum,stem.shift.length())
			if stem.kind==grove.CRYSTAL:assert(maximum==.0)
			assert(stem.shift.length()<=.59*stem.height)
			loops+=1
		if stem.kind!=grove.CRYSTAL:assert(maximum>.04*stem.height)
		a.time=4.
		grove.light()
		assert(stem.shift==Vector2.ZERO and stem.shine==.0 and grove.live.is_empty())
		marks+=1
	assert(marks>99)
	print(marks," delayed wave contacts. ",loops," samples kept roots still and crystal faces rigid.")

func strikes():
	var stem
	for piece in a.scenery:
		if piece.key=="rose" and piece.room==5:
			stem=piece.growth
			break
	assert(stem!=null)
	var passes=0
	for blade in 3:
		if blade:a.painter.wear(a.armory.INDEX.decode(blade))
		for heading in range(16):
			var dir=Vector2.from_angle(PI*heading/8.)
			var target=stem.root-dir*89.
			if not a.supported(target) or not grove.exposed(target,stem):continue
			for i in 4:
				for rate in [24.,60.,90.,120.,144.]:
					grove.reset()
					a.hero=target
					a.face=dir
					a.chain=.0
					a.swing=-1.
					a.launch_cut()
					a.combo=mini(2,i)
					a.empowered=i==3
					var t=.17
					while t<.56:
						var u=t+1./(.46*rate)
						a.slash(t,u)
						t=u
					if stem.blade!=-1:
						assert(stem.pulses.size()==1)
						passes+=1
	assert(passes>205)
	print(passes," directed strokes shed one spray each at five tick rates.")

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.cleared.fill(true)
	a.enemies.clear()
	a.muted=true
	grove=a.grove
	boundaries()
	wave()
	strikes()
	grove.reset()
	assert(grove.live.is_empty())
	a.queue_free()
	await create_timer(.4).timeout
	quit()
