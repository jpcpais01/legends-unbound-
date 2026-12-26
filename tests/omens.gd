extends SceneTree

var a
var trials=0
var warnings=0
var errors=[]

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func prepare(room:int,d:Vector2):
	a.enemies.clear()
	a.effects.clear()
	a.shots.clear()
	a.region=room
	a.vows.reset()
	a.hero_hp=999.
	a.velocity=Vector2.ZERO
	a.invul=.0
	a.dash=.0
	a.dodged=false
	a.counter=.0
	a.hero=a.centers[room]+d*205.*a.TACTICS.FLAT
	var m=a.spawn(room,a.TACTICS.CHIEF,Vector2.ZERO,true)
	m.hp=m.max*.59
	m.cycle=1
	assert(a.vows.eligible(m))
	a.vows.begin(m)
	assert(m.vowed==1 and not a.vows.eligible(m))
	return m

enum { HOLD, SIDESTEP, STEP, INTERRUPT, VANISH }

func run_case(room:int,dir:Vector2,hz:float,action:int):
	var m=prepare(room,dir)
	var s=a.vows.active
	var elapsed=.0
	var dt=1./hz
	var expected=999.
	var damage=roundf(s.power*.72) if room==1 else s.power
	assert(m.vow and is_equal_approx(m.duration*a.TACTICS.CONTACT,s.delay))
	match action:
		HOLD:expected-=damage
		SIDESTEP:
			var side=dir.orthogonal()
			match room:
				0,1:a.hero+=side*a.TACTICS.FLAT*143.
				2:a.hero=s.origin
				3:a.hero-=dir*135.*a.TACTICS.FLAT
				4:a.hero=s.mark+dir.rotated(.55+PI*.25)*148.*a.TACTICS.FLAT
		STEP:
			a.dash=.18
			a.invul=4.
			a.takeoff=a.hero
			a.hero+=dir*464.*a.TACTICS.FLAT
		INTERRUPT:
			a.vows.tick(s.delay*.98)
			a.arena.stagger(m,30000.,true,true,false)
		VANISH:
			a.vows.tick(s.delay*.98)
			a.region=5
	while elapsed<3.12:
		elapsed+=dt
		a.invul=maxf(.0,a.invul-dt)
		a.vows.tick(dt)
		a.arena.missiles(dt)
		if elapsed<s.delay-.0001:assert(a.hero_hp==999. and a.shots.is_empty())
		if not a.vows.active and a.shots.is_empty():break
	assert(not m.vow and not a.vows.active and m.phase<.0 and a.shots.is_empty())
	if action==INTERRUPT or action==VANISH:assert(not s.released)
	else:assert(s.released)
	if a.hero_hp!=expected or (action==STEP)!=a.dodged:
		errors.append([room,dir,hz,action,a.hero_hp,expected,a.dodged,a.hero,s.mark])
	trials+=1

func edge_case(room:int,q:Vector2,p:Vector2):
	var m=prepare(room,Vector2.RIGHT)
	a.vows.cancel()
	a.hero=a.arena.footing(room,q)
	m.p=a.arena.footing(room,p)
	m.vowed=0
	a.vows.begin(m)
	var s=a.vows.active
	assert(a.supported(s.mark) and a.supported(s.origin))
	if room in [0,1,3]:assert(not s.paths.is_empty())
	for path in s.paths:
		assert(path.span>=15.)
		for j in 17:
			var at=path.from.lerp(path.to,j/16.)
			assert(a.supported(at),str([room,p,q,at]))
	for site in s.points:assert(a.supported(site.p))
	if room==4:assert(s.points.size()>=2)
	a.vows.cancel()
	warnings+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	a.cleared.fill(true)
	a.active.fill(true)
	a.started=true
	for room in 5:
		for i in 16:
			var dir=Vector2.from_angle(PI*i/8.)
			for hz in [24.,60.,120.]:
				for action in 5:
					run_case(room,dir,hz,action)
	for pair in [
		[0,Vector2(-38.72644,268.6368),Vector2(-38.61259,268.6937)],
		[1,Vector2(-752.1924,-651.0962),Vector2(-950.,-750.)],
		[2,Vector2(1106.278,-265.139),Vector2(1010.586,-289.3249)],
		[3,Vector2(-496.272,-1019.864),Vector2(-422.2131,-843.1066)],
		[4,Vector2(1865.796,-1474.898),Vector2(1965.426,-1524.713)]]:
		edge_case(pair[0],pair[1],pair[2])
	var rng=RandomNumberGenerator.new()
	rng.seed=819644
	for room in 5:
		for i in 144:
			var uv=Vector2(rng.randf(),rng.randf())
			uv[i%2]=floori(i/2.)%2
			var q=a.plane(a.floors[room].position+a.floors[room].size*uv)
			var p=q+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(84.,372.)*a.TACTICS.FLAT
			edge_case(room,q,p)
	if errors:
		print("FAILED ",errors.size()," of ",trials," cases: ",errors.slice(0,7))
		quit(1)
		return
	print(warnings," edge and pillar cases, ",trials," guardian casts, contacts, side steps, perfect steps and interrupted releases passed.")
	a.queue_free()
	await create_timer(.3).timeout
	quit()
