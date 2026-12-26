extends SceneTree

const AI=preload("res://encounters.gd")
const HUNT=AI.HUNT
var a
var samples=0
var hits=0
var misses=0
var escapes=0
var errors=.0
var crest=.0
var lift=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func start(room,angle,d,cycle):
	a.region=room
	a.enemies.clear()
	a.effects.clear()
	a.shots.clear()
	a.invul=.0
	a.dash=.0
	a.takeoff=Vector2.INF
	a.dodged=false
	a.hero_hp=999.
	a.velocity=Vector2.ZERO
	a.stick=Vector2.ZERO
	var m=a.spawn(room,AI.JAW,Vector2.ZERO)
	m.cycle=cycle
	m.seed=angle+room*.126
	a.hero=m.p+Vector2.from_angle(angle)*AI.FLAT*d
	assert(a.arena.reach(m,AI.BITE)>=d)
	a.arena.commit(m)
	return m

func bite(m,hz:float,action:int):
	var entry=m.target
	var pivot=m.p
	var pressure=(a.hero-m.p).normalized()
	var foot=a.hero
	if action==1:a.hero+=Vector2(-pressure.y,pressure.x)*64.
	if action==2:a.hero=pivot-pressure*96.
	if action==3:
		a.takeoff=foot
		a.hero+=Vector2(pressure.y,-pressure.x)*85.
		a.dash=.12
		a.invul=.6
		a.energy=.0
	var dt=1./hz
	var injuries=0
	while m.phase>=.0:
		a.time+=dt
		var hp=a.hero_hp
		var prev=m.phase
		a.arena.attack(m,dt)
		assert(m.target==entry)
		if a.hero_hp!=hp:
			assert(prev<HUNT.CLOSE and m.phase>=HUNT.OPEN)
			injuries+=1
			a.invul=.0
		if m.phase>=.0 and action==0:
			a.bestiary.pose(m,a.time)
			crest=maxf(crest,m.top)
			if m.phase>=HUNT.OPEN and m.phase<=HUNT.CLOSE:
				var p=HUNT.teeth(m,m.phase,m.phase,m.p)
				errors=maxf(errors,p.distance_to(m.p+m.fang))
			if m.pounce>.85 and m.phase>=.47 and m.phase<=.52:
				assert(m.contacts.size()==4)
				for paw in m.contacts:assert(paw[2]<.16)
				lift+=1
			samples+=1
	match action:
		0:
			assert(injuries==1,str([entry,foot,hz,m.dir,pivot,m.landing,m.p]))
			hits+=1
		1,2:
			assert(injuries==0,str([action,entry,foot,hz,m.dir,m.p]))
			misses+=1
		3:
			assert(a.dodged and a.energy==28. and injuries==0)
			escapes+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.active.fill(true)
	a.cleared.fill(false)
	for key in HUNT.CUES:assert(key in a.mix.sounds)
	for key in ["maw","fanglit"]:assert(key in a.etchings)
	for heading in 32:
		var angle=heading*PI/16.+.00003
		for config in [[0,77.,0],[0,141.,0],[1,218.,0],[3,136.,1]]:
			for rate in [15.,30.,90.,144.]:
				for mode in 4:
					var m=start(config[0],angle,config[1],config[2])
					bite(m,rate,mode)
					if samples%230==0:await process_frame
		await process_frame
	print(hits," contacts, ",misses," sidesteps and ",escapes," perfect evasions. ",samples," poses, ",lift," airborne frames. Tip ",errors," px. Crest ",crest)
	assert(errors<.002 and lift>0 and crest<a.BAR_HEIGHT[AI.JAW]-7.)
	a.queue_free()
	await create_timer(.39).timeout
	quit()
