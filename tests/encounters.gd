extends SceneTree

const AI=preload("res://encounters.gd")
var a
var checks=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func setup_mob(room,kind,cycle,direction,dist):
	a.region=room
	a.enemies.clear()
	a.effects.clear()
	a.shots.clear()
	a.hurt=0.
	a.invul=0.
	a.dash=0.
	a.dodged=false
	a.hero_hp=999.
	a.velocity=Vector2.ZERO
	a.stick=Vector2.ZERO
	a.spawn(room,kind,Vector2.ZERO,kind==AI.CHIEF)
	var m=a.enemies[0]
	m.cycle=cycle
	a.hero=m.p+direction*dist
	a.arena.commit(m)
	return m

func attack_at(m,hz):
	var dt=1./hz
	var old=a.hero_hp
	var count=0
	while m.phase<.92:
		a.arena.attack(m,dt)
		if a.hero_hp!=old:count+=1
		old=a.hero_hp
		a.invul=0.
	checks+=1
	return count

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.active.fill(true)
	a.cleared.fill(true)
	# Lock the attack and try stepping away, dodging or staying in its path.
	for hz in [24.,60.,120.]:
		for i in 16:
			var ray=Vector2.from_angle(PI*i/8.)*AI.FLAT
			for sample in [[4,AI.CHIEF,1],[4,AI.CHIEF,3],[2,AI.CHIEF,0],
					[4,AI.LANCER,0],[1,AI.SPINDLE,0],[3,AI.CHIEF,0],[0,AI.JAW,0]]:
				var m=setup_mob(sample[0],sample[1],sample[2],ray,122.)
				assert(attack_at(m,hz)==1,"The locked attack missed %s %d at %d Hz."%[str(sample),i,hz])
				var averted=setup_mob(sample[0],sample[1],sample[2],ray,122.)
				a.hero=averted.p-ray*164.
				assert(attack_at(averted,hz)==0)
				var avoided=setup_mob(sample[0],sample[1],sample[2],ray,122.)
				a.energy=27.
				a.invul=1.
				a.dash=.13
				a.arena.attack(avoided,avoided.duration*.68)
				assert(a.dodged and a.counter>1. and a.energy==55. and a.hero_hp==999.)
	# Release and hit positions are determined by the simulation. No render
	# pass is needed and the starting point is the animated hand, beak or vent.
	for room in 5:
		for i in 16:
			var ray=Vector2.from_angle(PI*i/8.)*AI.FLAT
			var idx=AI.CHIEF_SEQUENCES[room].find(AI.VOLLEY)
			var m=setup_mob(room,AI.CHIEF,idx,ray,277.)
			m.phase=.35
			var q=m.rays.duplicate()
			a.hero+=Vector2(-13.,-23.)
			a.arena.attack(m,(AI.CONTACT-.35)*m.duration+.000001)
			assert(a.shots.size()==q.size())
			m.phase=AI.CONTACT
			a.bestiary.pose(m,a.time)
			for j in q.size():
				var shot=a.shots[j]
				var pos=shot.p+shot.offset-Vector2(0,42)
				assert(pos.distance_to(m.p+m.muzzle)<.12)
				assert(shot.v.normalized().dot(q[j].normalized())>.9999)
				checks+=1
	var guard=setup_mob(2,AI.CHIEF,0,Vector2.RIGHT,108.)
	a.arena.stagger(guard,6000.,true,true,false)
	assert(guard.broken>1. and guard.phase<0.)
	var life=guard.hp
	a.strike(guard,100.,Vector2.ZERO,a.AQUA)
	assert(life-guard.hp==127)
	var fire=setup_mob(0,AI.CASTER,0,Vector2.RIGHT,161.)
	a.arena.fire(fire)
	var missile=a.shots[0]
	missile.p=a.hero-Vector2(72,0)
	missile.age=.23
	a.face=Vector2.LEFT
	a.parry.meet(a.PARRY.pin(a.hero-Vector2(44,0),42.),a.PARRY.pin(a.hero-Vector2(99,0),42.),
		a.PARRY.pin(a.hero-Vector2(88,19),44.),.38)
	assert(not missile.foe and missile.returned and missile.v.x<0.)
	for i in 22:a.arena.missiles(1./60.)
	assert(a.hero_hp==999. and fire.hp<fire.max and a.shots.is_empty())
	print("Checked ",checks," locked targets and joint emissions, dodge timing, guard breaks and deflected shots.")
	a.queue_free()
	await create_timer(.3).timeout
	quit()
