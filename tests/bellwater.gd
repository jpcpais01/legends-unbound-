extends SceneTree

var a
var book
var pond
var steps=0
var flights=0
var quiet=-1.

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func start(tier:int):
	a.cleared.fill(false)
	a.cleared[0]=true
	a.checkpoint=a.BELLWATER
	a.ascension=tier
	a.restart()
	a.started=true
	a.position=(a.center-a.camera).round()
	assert(a.hero==pond.position)

func tune(hz:float):
	var frame=1./hz
	var preview=0
	var before=-1
	var song=book.singer
	var at=.0
	for slice in ceili(5.*hz):
		var save=a.time
		var wait=book.next
		a.time+=frame
		book.tick(frame)
		song.tick(frame)
		assert(song.source==song.p.round()+song.body.xy(song.body.finger))
		if book.repeat!=before:
			before=book.repeat
			if before==0:
				at=book.next
				continue
			var i=book.score[preview]
			assert(song.next_note==i and song.due==wait)
			assert(song.destination==song.cue_point(i))
			assert(book.heard[i]==a.time and book.played[i]==a.time)
			assert(absf(a.time-at-preview*.72)<frame+.0005)
			assert(song.due>save and song.due<=a.time)
			assert(song.faded<.0)
			preview+=1
			flights+=1
			if preview==book.score.size():break
	assert(preview==book.score.size())

func hymn():
	var h=a.hero
	for i in book.score:
		a.hero=h
		book.tick(.05)
		var j=(i+1)%3
		var step=book.step
		# Misses keep the correct prefix, lingering on a switch cannot
		# strike twice, and revisiting the island preserves the phrase.
		a.hero=book.stones[j]
		for k in 6:
			a.time+=.05
			book.tick(.05)
			assert(book.touching==j and book.step==step)
		assert(absf(a.time-book.missed-.25)<.001)
		a.hero=Vector2.ZERO
		book.tick(.05)
		assert(not book.nearby and book.touching==-1)
		a.hero=h
		for k in 14:
			a.time+=1./60.
			book.tick(1./60.)
			book.singer.tick(1./60.)
		assert(book.singer.due>a.time and book.singer.faded<.0)
		a.hero=book.stones[i]
		book.tick(.016)
		assert(book.singer.faded==a.time)
		assert(book.step==step+1)
		assert(book.struck[i]==a.time)
	assert(a.cleared[a.BELLWATER] and a.records.bellwater)
	assert(a.checkpoint==a.BELLWATER and a.hero_hp==a.maximum())
	assert(a.energy==100. and a.unspent_blessings==0)
	var solved=book.solved
	book.hit(2)
	assert(book.solved==solved)
	a.retry()
	assert(book.step==book.score.size() and a.hero==h)
	assert(not book.nearby and book.singer.due<.0)
	a.started=true
	a.play_tick(.01)
	assert(book.repeat<0)

func wade(hz):
	start(0)
	var idx=-1
	var positions=book.score.map(func(k):return book.stones[k])
	positions.push_front(pond.position+book.SEAT)
	var closest=1000.
	a.stick_id=7
	a.hero_hp=21
	a.energy=12.
	for point in positions:
		for i in ceili(hz*4.):
			a.stick=a.hero.direction_to(point)
			a._process(1./hz)
			closest=minf(closest,a.ground_distance(book.singer.p,a.hero))
			if a.hero.distance_to(point)<13.:break
		assert(a.hero.distance_to(point)<13.)
		assert(book.step==idx+1)
		if idx==-1:assert(book.instructor)
		steps+=1
		idx+=1
	assert(a.cleared[a.BELLWATER] and a.hero_hp==a.maximum())
	assert(closest>32.)
	var at=a.time
	a.toggle()
	for j in 3:a._process(.05)
	assert(at==a.time)
	a.toggle()
	assert(pond.rings.size()<=26)
	await process_frame

func shoal(hz:float):
	start(0)
	for p in book.stones:assert(not pond.water(p))
	assert(not pond.water(a.hero))
	assert(not pond.water(Vector2.ZERO))
	var frame=1./hz
	var total=[]
	total.resize(pond.moving.size())
	total.fill(.0)
	for i in ceili(11.*hz):
		var phi=i*frame
		a.time+=frame
		a.hero=pond.position+Vector2(342.*cos(phi*2.9),135.+86.*sin(phi*3.1))
		var old=pond.moving.map(func(f):return f.p)
		pond.tick(frame)
		for j in pond.moving.size():
			var fish=pond.moving[j]
			assert(pond.water(fish.p+pond.position))
			assert(fish.p.distance_to(old[j])<=196.*frame)
			assert(fish.phase>=.0 and fish.phase<1.)
			total[j]+=fish.p.distance_to(old[j])
	assert(total.min()>102.)
	pond.ripple(a.hero,48.,1.)
	a.position=Vector2(3880,3880)
	pond.tick(frame)
	assert(not pond.visible and pond.rings.is_empty() and pond.drops.is_empty())

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	book=a.music_box
	pond=a.pond
	var singer=book.singer
	var rig=singer.body
	var poses=preload("res://poses.gd")
	var worst:=.0
	for i in 41:
		singer.dir=Vector2.from_angle((i+.272)*TAU/41.)
		for j in 121:
			a.time=j/38.
			singer.lift=.5-.5*cos(j*TAU/120.)
			singer.speed=.5+.5*sin(j*.052)
			singer.picture()
			var hand=poses.position(rig.frames,30)+poses.rotation(rig.frames,30)*rig.TIP
			var from_tip=singer.p.round()+rig.xy(hand)
			worst=maxf(worst,singer.source.distance_to(from_tip))
			assert(rig.shape.has_point(rig.xy(hand)))
			assert(rig.shape.has_point(rig.xy(rig.head_at)))
			assert((rig.look*rig.FLAT).normalized().dot(singer.dir)>.99999)
			for k in [8,9,11,12]:
				var ratio=poses.rotation(rig.frames,k*3).z.length()
				assert(ratio<1.17 and ratio>.89,str([i,j,k,ratio]))
			for k in range(34,46):
				if k in [39,45]:continue
				var bar=poses.position(rig.frames,k*3)
				var hem=poses.position(rig.frames,k*3+3)
				assert(absf(hem.distance_to(bar)-13.817)<.0001)
	print("Iona • ",41*121," poses, fingertip error ",worst)
	assert(worst<.0001)
	a.time=.0
	for hz in [24.,30.,48.,60.,90.,120.,144.]:
		for tier in book.PATHS.size():
			a.hints=tier%2==0
			start(tier)
			tune(hz)
			hymn()
		await wade(hz)
		shoal(hz)
	print("Bellwater passed ",flights," timed gestures, ",steps," guided crossings, mistakes, interruptions, checkpoint restores and nine swimming routes at seven rates.")
	a.queue_free()
	await create_timer(.34).timeout
	quit()
