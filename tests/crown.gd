extends SceneTree

var a
var attempts=0
var clear=0
var samples=0
var paths=0
var parries=0
var bursts=0
const AI=preload("res://encounters.gd")
const CROWN=preload("res://regalia.gd")
enum { HOLD, SIDESTEP, DODGE, BREAK, LEAVE, REPEL, PARRY }

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func start_at(q:Vector2,hero:Vector2,wheel:bool):
	a.region=4
	a.cleared.fill(true)
	a.cleared[4]=false
	a.vows.reset()
	a.active[4]=true
	a.enemies.clear()
	a.effects.clear()
	a.shots.clear()
	a.hero_hp=999.
	a.hero=hero
	a.velocity=Vector2.ZERO
	a.invul=.0
	a.stop=.0
	a.dash=.0
	a.dodged=false
	a.counter=.0
	a.takeoff=Vector2.INF
	var m=a.spawn(4,AI.CHIEF,q-a.centers[4],true)
	m.hp=m.max*(.26 if wheel else .547)
	m.vowed=2 if wheel else 1
	m.entered=true
	a.arena.awaken(m)
	assert(a.vows.eligible(m))
	a.vows.begin(m)
	var s=a.vows.active
	assert(s.m==m and s.wheel==wheel and not s.released and m.vow and not a.vows.eligible(m))
	assert(s.name==("Crownwheel" if wheel else "Glassfall"))
	if wheel:m.mantle=1.6
	return s

func lane(p:Vector2,q:Vector2):
	paths+=1
	for j in 17:
		var b=p.lerp(q,j/16.)
		assert(a.supported(b),str([p,q,b,paths]))

func walls(rng:RandomNumberGenerator):
	for case_id in 360:
		var q=a.arena.footing(4,a.centers[4]+Vector2(rng.randf_range(-481.,481.),rng.randf_range(-262.,262.)))
		var d=Vector2.from_angle(rng.randf_range(.0,TAU))
		var p=a.arena.footing(4,q+d*AI.FLAT*rng.randf_range(89.,364.))
		if a.ground_distance(q,p)<81. or not a.visible_line(p,q):continue
		var s=start_at(q,p,false)
		lane(q,s.origin)
		for r in s.paths:
			lane(s.origin,r.from)
			lane(r.from,r.to)
		var arc=start_at(q,p,true)
		for bank in arc.paths:
			for i in [0,5,11,17,22]:
				var r=bank[i]
				lane(q,r.to)
		clear+=1

func trial(i:int,hz:float,action:int,wheel:bool):
	var d=Vector2.from_angle(PI*i/8.)
	var q=a.centers[4]
	var s=start_at(q,q+d*AI.FLAT*161.,wheel)
	var m=s.m
	var dt=1./hz
	var before=m.hp
	var expected=999.
	var total=.0
	var seen=0
	var peak=.0
	var moved=.0
	var old=m.p
	var success=action in [HOLD,DODGE,REPEL,PARRY,SIDESTEP]
	var report=[i,hz,action,s.name]
	var block=false
	if action==HOLD:expected-=s.power
	if action==SIDESTEP:a.hero=q if wheel else q+d.orthogonal()*AI.FLAT*325.
	if action==DODGE:
		a.dash=.14
		a.invul=4.
		a.takeoff=a.hero
		a.hero=q+d*AI.FLAT*764.
	while total<4.2:
		total+=dt
		a.invul=maxf(.0,a.invul-dt)
		m.mantle+=dt
		if not block and total>=s.delay*(1.09 if action==REPEL else .75):
			block=true
			if action==LEAVE:a.region=5
			if action in [BREAK,REPEL]:a.arena.stagger(m,30000.,true,true,false)
		if a.vows.active:
			a.vows.tick(dt)
			moved+=a.ground_distance(old,m.p)
			old=m.p
			assert(a.supported(m.p))
			peak=maxf(peak,m.get("aloft",.0))
		if total<s.delay-.0001:assert(a.shots.is_empty() and a.hero_hp==999.)
		if a.shots and not wheel:
			for r in s.paths:
				if r.delay<=s.age and r.delay>s.age-dt+.00000001 and not r.has("used"):
					r.used=true
					var chosen=null
					for b in a.shots:
						if b.age>.0 or b.p.distance_to(r.from)>.01:continue
						assert(b.source.is_equal_approx(r.from-CROWN.OFFSET))
						assert(b.glass==m and b.v.is_equal_approx(r.axis*AI.FLAT*CROWN.FIRE))
						chosen=b
						break
					assert(chosen!=null)
					seen+=1
					bursts+=1
			if action==PARRY:
				for b in a.shots:
					if not b.foe or b.p.distance_to(a.hero)>147.:continue
					var cross=b.v.orthogonal().normalized()*24.
					a.arena.deflect(b.p-cross,b.p+cross,b.p+cross-Vector2(1.,2.))
					assert(b.returned and b.v.normalized().dot(b.p.direction_to(m.p))>.999)
					parries+=1
		a.arena.missiles(dt)
		samples+=1
		if not a.vows.active and a.shots.is_empty():break
	assert(m.phase<.0 and not m.vow and not a.vows.active and a.shots.is_empty(),str(report))
	assert(s.released==success,str(report))
	assert(a.hero_hp==expected,str([report,a.hero_hp,expected]))
	assert(a.dodged==(action==DODGE),str(report))
	if not wheel:
		assert(peak>32. and is_zero_approx(m.aloft),str([report,peak,m.aloft]))
		assert(absf(moved-a.ground_distance(q,s.origin))<.05)
		assert(seen==(s.paths.size() if success else 0))
		if action==PARRY:assert(m.hp<before)
	else:assert(m.p==q and is_zero_approx(peak))
	if action in [BREAK,LEAVE]:assert(a.vows.eligible(m))
	attempts+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	a.restart()
	for i in 2:
		var window=a.vows.crown.windows[i]-a.centers[4]
		assert(window.y< -282. and window.y> -415. and window.x*(2*i-1)>433.)
	for key in ["plume","strut","rose","pane","covert"]:assert(a.vows.art.names.has(key))
	for key in ["panes","splinter","spin"]:assert(a.mix.sounds.has(key))
	for i in 16:
		for hz in [24.,60.,120.]:
			for action in [HOLD,SIDESTEP,DODGE,BREAK,LEAVE,REPEL,PARRY]:
				if action!=REPEL:trial(i,hz,action,false)
				if action!=PARRY:trial(i,hz,action,true)
		await process_frame
	var rng=RandomNumberGenerator.new()
	rng.seed=401
	walls(rng)
	assert(clear>=210 and parries>=96 and attempts==576)
	print(attempts," royal calls over ",samples," slices. ",bursts," glass feathers, ",parries," returns, ",paths," screened lanes and retreats.")
	a.queue_free()
	await create_timer(.36).timeout
	quit()
