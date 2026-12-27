extends SceneTree

var a
var sites=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func settle_sites():
	a.cleared.fill(true)
	var worst=INF
	for center in a.centers+a.aeries:
		for i in 32:
			var dir=Vector2.from_angle(i*TAU/32.)
			var foot=center
			for j in 59:
				foot=a.move(foot,dir*8.6)
			assert(a.supported(foot))
			a.items.clear()
			a.finds.scatter({"p":foot,"boss":true,"room":i%5},true)
			var closest=INF
			assert(a.items.size()==2)
			for it in a.items:
				assert(a.supported(it.home))
				assert(it.p.is_equal_approx(foot))
				assert(it.home.distance_to(foot)<113.)
				closest=minf(closest,it.home.distance_to(foot))
			worst=minf(worst,a.items[0].home.distance_to(a.items[1].home))
			assert(closest>22.)
			sites+=2
	assert(worst>34.,str(worst))

func fly(grade:int,hz:int):
	a.items.clear()
	a.hero=Vector2.ZERO
	a.energy=.0
	a.started=true
	a.rescued.fill(false)
	a.finds.place(Vector2(111,4),0,true,Vector2(44,-59),grade)
	var it=a.items[0]
	var before=a.loot_count
	assert(a.finds.position_of(it).is_equal_approx(Vector2(44,-59)))
	var dt=1./hz
	var max_height=.0
	var approached=false
	for i in 2*hz:
		a.pickup(dt)
		max_height=maxf(max_height,a.finds.height(it))
		if it.t<it.ready:assert(a.items.size()==1 and it.pull==.0)
		if it.pull>.0 and not approached:
			approached=true
			assert(it.p.distance_to(it.home)<16.)
			a.hero=Vector2(-261,51)
		if a.items.is_empty():break
	assert(max_height>(145. if grade else 96.))
	assert(it.p.distance_to(a.hero)<18.)
	assert(a.items.is_empty() and approached)
	assert(a.loot_count==before+(2 if grade else 1))
	assert(a.energy==(26. if grade else 13.))

func passing(hz:int,through:bool):
	a.items.clear()
	a.hero=Vector2(-321,14)
	a.started=true
	var before=a.loot_count
	var dt=1./hz
	a.finds.place(Vector2(84,4),0,true,Vector2(7,-53),2)
	var shard=a.items[0]
	# Spend only a short part of the rising arc inside pickup range.
	# At landing the same character is already far down the road.
	for j in 2*hz:
		a.hero=Vector2(12.,17.) if through and j>hz*.21 and j<hz*.33 else Vector2(-321,14)
		a.pickup(dt)
		if a.items.is_empty():break
		if shard.t<shard.ready:assert(shard.pull==.0 and a.loot_count==before)
	assert(shard.claimed==through)
	assert(a.items.is_empty()==through and a.loot_count==before+(2 if through else 0))
	if not through:assert(shard.p==shard.home and not shard.fetched)
	a.items.clear()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	assert(a.finds.JEWELS.get_size()==Vector2(1920,728))
	settle_sites()
	for hz in [24,30,60,90,120,144]:
		for i in 6:fly(i,hz)
		passing(hz,true)
		passing(hz,false)
	a.hero=Vector2.ZERO
	a.potions=5
	a.drop(Vector2(90,31),1,false)
	a.drop(Vector2(-90,31),1,false)
	for k in 150:a.pickup(1./60.)
	assert(a.potions==6 and a.items.size()==1 and a.items[0].p==a.items[0].home)
	a.potions=5
	for k in 60:a.pickup(1./60.)
	assert(a.potions==6 and a.items.is_empty())
	a.finds.reset()
	a.finds.collect(0,2)
	a.time+=.29
	a.finds.collect(0,1)
	a.finds.collect(1,1)
	assert(a.finds.amounts==[3,1])
	a.time+=.54
	a.finds.collect(0,1)
	assert(a.finds.amounts==[1,1])
	a.finds.reset()
	assert(a.finds.amounts==[0,0])
	# Simulate a six-isle in-memory checkpoint from before the expansion.
	a.cleared=[true,true,false,false,false,false]
	a.seen=a.cleared.duplicate()
	a.checkpoint=1
	a.finds.place(a.centers[1]+Vector2(135,0),0,true,a.centers[1]-Vector2(83,51),2)
	a.pickup(.27)
	assert(a.items[0].home.distance_to(a.items[0].p)>60.)
	a.save()
	a.retry()
	assert(a.cleared.size()==a.centers.size() and a.cleared[1] and not a.cleared[a.WRECK])
	assert(a.items.size()==2)
	assert(a.seen.size()==a.centers.size() and a.seen[1] and not a.seen[a.WRECK])
	var jewel=a.items[0]
	assert(jewel.home.distance_to(a.centers[1]+Vector2(135,0))<.1)
	assert(jewel.home==jewel.p and jewel.grade==2 and jewel.value==2)
	print(sites," edge landings, 36 evasive catches, 12 passes through or away from airborne shards, returning bottles and guardian saves passed.")
	a.queue_free()
	await create_timer(.27).timeout
	quit()
