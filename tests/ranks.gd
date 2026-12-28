extends SceneTree

var a
const AI=preload("res://encounters.gd")

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func exercise(kind:int,i:int,hz:float,signum:float):
	var room=4
	a.region=room
	var q=a.centers[room]
	a.active[room]=true
	a.cleared[room]=false
	a.enemies.clear()
	var axis=Vector2.from_angle(PI*i/8.)
	var guard=a.spawn(room,AI.CHIEF,Vector2.ZERO,true)
	var m=a.spawn(room,kind,-axis*AI.FLAT*125.)
	m.wait=.0
	m.flank=signum
	m.entered=true
	a.hero=q+axis*AI.FLAT*126.
	a.velocity=Vector2.ZERO
	a.stick=Vector2.ZERO
	a.arena.next_windup=.0
	guard.entered=true
	guard.broken=8.
	assert(is_same(a.arena.screened_by(m,m.p),guard))
	var dt=1./hz
	var margin=INF
	var distance=.0
	var path=0
	var switched=0
	var side=signum
	a.time=.0
	for k in ceili(5.*hz):
		var old=m.p
		a.time+=dt
		a.arena.tick(dt)
		if m.flank!=side:
			side=m.flank
			switched+=1
		distance+=a.ground_distance(m.p,old)
		assert(a.supported(m.p))
		margin=minf(margin,a.ground_distance(m.p,guard.p))
		if m.bypass>.0:path+=1
		if m.phase>=.0:
			assert(a.arena.screened_by(m,m.p)==null)
			break
	return [kind,i,hz,signum,m.phase>=.0,roundi(margin),switched,a.time,distance,path]

func soles():
	var error=.0
	var count=0
	var types=[[0,AI.JAW],[0,AI.CASTER],[4,AI.LANCER],[0,AI.CHIEF],[2,AI.CHIEF],[3,AI.CHIEF],[4,AI.CHIEF]]
	a.enemies.clear()
	for sample in types:
		var m=a.spawn(sample[0],sample[1],Vector2.ZERO,sample[1]==AI.CHIEF)
		for heading in 32:
			m.dir=(Vector2.from_angle((heading/2+(0. if heading%2==0 else .379))*PI/8.)*AI.FLAT).normalized()
			for i in 16:
				# Face the opponent and travel in any direction. Over a third
				# of a gait cycle the first planted foot stays on one flag.
				var path=Vector2.from_angle(i*PI/8.)
				m.track=path
				m.stride=.046
				m.motion=1.
				m.p=Vector2.ZERO
				a.bestiary.pose(m,1.3)
				var first=m.contacts[0][0]
				m.p=path*AI.FLAT*AI.stride_length(m)*.357
				a.arena.motion(m,Vector2.ZERO,.065)
				a.bestiary.pose(m,1.365)
				assert(m.contacts[0][2]==1.)
				var drift=a.ground_distance(first,m.p+m.contacts[0][0])
				assert(drift<.001,str([sample,drift]))
				error=maxf(drift,error)
				count+=1
		await process_frame
	print(count," planted steps at independent travel and facing angles. Largest slip ",error," px.")

func traffic():
	a.enemies.clear()
	var shot=a.spawn(4,AI.CASTER,Vector2(-201,0))
	var first=a.spawn(4,AI.LANCER,Vector2(-87,0))
	var second=a.spawn(4,AI.CHIEF,Vector2(45,0),true)
	a.hero=a.centers[4]+Vector2(174,0)
	assert(is_same(a.arena.screened_by(shot,shot.p),first))
	# A cancelled summon, a swooping spindle or a fallen enemy cannot
	# reserve space on the floor. A third body can still block the lane.
	first.arrival=.6
	assert(is_same(a.arena.screened_by(shot,shot.p),second))
	second.hp=.0
	assert(a.arena.screened_by(shot,shot.p)==null)
	first.arrival=.0
	first.phase=.48
	first.pattern=AI.DIVE
	assert(a.arena.screened_by(shot,shot.p)==null)
	first.phase=-1.
	first.p.y+=88.
	assert(a.arena.screened_by(shot,shot.p)==null)
	first.p=a.hero+Vector2(77,0)
	assert(a.arena.screened_by(shot,shot.p)==null)

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.started=true
	a.cleared.fill(true)
	var total=0
	for hz in [24.,60.,120.]:
		for kind in [AI.JAW,AI.CASTER,AI.SPINDLE,AI.LANCER]:
			for i in 16:
				for side in [-1.,1.]:
					var result=exercise(kind,i,hz,side)
					assert(result[4] and result[5]>=105,str(result))
					assert(result[6]<=1 and result[7]<2.1 and result[9]>0,str(result))
					total+=1
			await process_frame
	traffic()
	await soles()
	print(total," right and left passes. No attack locked through the guardian.")
	a.queue_free()
	await create_timer(.36).timeout
	quit()
