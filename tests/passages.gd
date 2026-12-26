extends SceneTree
# Contact and telegraph checks at the corners of the combat courts.
const AI=preload("res://encounters.gd")
var a
var tracks=0
var turns=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func inspect(from:Vector2,to:Vector2):
	for i in 29:
		var p=from.lerp(to,float(i)/28.)
		var error=a.arena.footing(a.region,p).distance_to(p)
		assert(error<.027, str("Court ",a.region," at ",p," from ",from," to ",to))
	tracks+=1

func charges(rng,room:int,kind:int,cycle:int):
	a.enemies.clear()
	a.region=room
	var m=a.spawn(room,kind,Vector2.ZERO,kind==AI.CHIEF)
	for trial in 320:
		m.p=a.arena.footing(room,a.centers[room]+Vector2(rng.randf_range(-450.,450.),rng.randf_range(-276.,276.)))
		m.cycle=cycle
		m.enraged=room==4
		m.wait=.0
		m.glance=.0
		m.routing=.0
		var action=AI.kind_of(m)
		var heading=Vector2.from_angle(rng.randf()*TAU)
		var pos=m.p+heading*AI.FLAT*rng.randf_range(89.,AI.reach(m,action))
		a.hero=a.arena.footing(room,pos)
		var distance=a.ground_distance(m.p,a.hero)
		if distance<58.:continue
		var flank=a.arena.route(m,1./60.,distance,action)
		if flank:
			turns+=1
			inspect(m.p,m.waypoint)
		var waiting=flank or m.wait>.0
		# Also inspect the fallback line in case the player moves to
		# cover during the brief interval between two sight checks.
		a.arena.commit(m)
		inspect(m.p,m.landing)
		if m.pattern==AI.DIVE:
			assert(waiting or m.p.distance_to(m.landing)>2.)
			assert(m.target==m.landing)
			if not m.retrace and distance>AI.space(m)*.65:
				assert(a.ground_distance(a.hero,m.target)>=AI.space(m))

func projectiles():
	# One long step from the launch animation to the first simulated
	# projectile position. The far side must not take damage.
	a.enemies.clear()
	var total=0
	for base in a.obstacles:
		for dir in [Vector2.RIGHT,Vector2.DOWN]:
			var span=base[1].dot(dir)+64.
			var start=base[0]-dir*span
			if start.distance_to(a.clear_bases(start))>.04:continue
			a.hero=base[0]+dir*span
			a.hero_hp=400.
			a.invul=.0
			a.shots.clear()
			a.effects.clear()
			var shot={"v":dir*320.,"p":a.hero,"from":start,"len":1.,"age":.0,"damage":57.,"foe":true}
			a.shots.append(shot)
			a.arena.missiles(1./60.)
			assert(a.hero_hp==400. and a.shots.is_empty())
			assert((shot.p-base[0]).dot(dir)<.0)
			total+=1
	assert(total>64)
	print(total," long projectile steps stopped at the first blocker.")

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.cleared.fill(true)
	a.cleared[4]=false
	a.active.fill(true)
	var rng=RandomNumberGenerator.new()
	rng.seed=712678
	for choice in [[1,AI.CHIEF,2],[3,AI.CHIEF,0],[4,AI.CHIEF,1],[3,AI.SPINDLE,0],
			[4,AI.LANCER,0],[0,AI.CHIEF,0],[0,AI.JAW,0]]:
		charges(rng,choice[0],choice[1],choice[2])
		await process_frame
	projectiles()
	assert(tracks>2050 and turns>81)
	print(tracks," swept attacks and approaches stayed clear, including ",turns," flanks.")
	a.queue_free()
	await create_timer(.32).timeout
	quit()
