extends SceneTree

var a
var trials=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func reset():
	a.enemies.clear()
	a.effects.clear()
	a.shots.clear()
	a.reset_input()
	a.cooldown.fill(.0)
	a.carry=.0
	a.started=true
	a.swing=-1.
	a.chain=.0
	a.combo=0
	a.empowered=false
	a.counter=.0
	a.dash=.0
	a.invul=.0
	a.walk=Vector2.ZERO
	a.hero=Vector2.ZERO
	a.velocity=Vector2.ZERO
	a.energy=100.
	a.hero_hp=a.maximum()

func missed_hit(dir:Vector2,hz:float,source:int):
	reset()
	var dt=1./hz
	var before=a.feats.steps
	a.face=dir
	assert(a.action(1))
	for i in floori(.139*hz):
		a.update_hero(dt)
	assert(a.hero.distance_to(a.takeoff)>93.)
	var m=a.spawn(0,a.TACTICS.JAW,Vector2(12.,5.))
	var span=Vector2(-dir.y,dir.x)
	a.arena.test_circle(m,a.takeoff+span*213.,50.)
	assert(a.counter==.0 and not m.connected)
	match source:
		0:a.arena.test_circle(m,a.takeoff,70.)
		1:a.arena.crosses(a.takeoff-span*123.,a.takeoff+span*123.,39.)
		2:
			a.arena.bolt(m,a.takeoff-5.*span,Vector2.ZERO,span,480.,1.)
			a.arena.missiles(dt)
	a.arena.test_circle(m,a.takeoff,70.)
	assert(a.hero_hp==a.maximum())
	assert(a.counter>1.4 and a.feats.steps==before+1)
	assert(a.cooldown[1]==.0 and a.cooldown[0]==.0)
	a.trigger(0)
	for j in 17:
		a.update_hero(dt)
		if a.swing>=.0:break
	assert(a.dash<=.0 and a.swing>=.0 and a.empowered)
	assert(a.stroke()==a.painter.REVERSAL and a.counter==.0)
	trials+=1

func cut(dir:Vector2,hz:float,reach:float):
	reset()
	a.counter=1.55
	# Center the whole encounter on the open tiles. Starting every
	# lunge at the origin puts the far target inside or past a pillar.
	a.hero=-dir*reach*.5
	var m=a.spawn(0,a.TACTICS.CHIEF,a.hero+reach*dir,true)
	assert(a.visible_line(a.hero,m.p))
	a.trigger(0)
	var dt=1./hz
	for j in ceili(hz*.65):
		a.update_hero(dt)
		if a.swing<.0:break
		assert(a.supported(a.hero))
		assert(not a.linking)
		# On the hit tick the art catches the actual meeting of both
		# weapons before recovering the overshoot in follow-through.
		var shown=a.parry.shown(a.swing)
		assert(shown<=a.swing and a.swing-shown<=dt/a.length_sec+.0001)
		if a.cut_hits.is_empty() or a.swing>=a.painter.LINK_START:assert(shown==a.swing)
		var k=a.painter._hit(shown,3)+a.painter._row(a.face)
		assert(a.hero_key()==k)
	assert(m.max-m.hp==607.,str([dir,hz,reach,a.hero,m.hp]))
	assert(a.cut_hits.size()==1)
	assert(a.action(0))
	assert(a.combo==0 and a.stroke()==0 and not a.empowered)
	trials+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	for i in 16:
		var dir=Vector2.from_angle(i*PI/8.)
		for hz in [24.,30.,60.,90.,120.,144.]:
			for source in 3:missed_hit(dir,hz,source)
			for distance in [76.,161.,254.,292.]:cut(dir,hz,distance)
	reset()
	a.face=Vector2.RIGHT
	assert(a.action(1))
	for i in 18:a.update_hero(1./60.)
	a.arena.test_circle(a.spawn(0,0,Vector2.ZERO),a.takeoff,64.)
	assert(a.counter==.0)
	assert(trials==672)
	print(trials," timed evasions, actual reversal contacts, recoveries and late misses passed.")
	a.queue_free()
	await create_timer(.3).timeout
	quit()
