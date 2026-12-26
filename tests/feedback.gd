extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.started=true
	a.position=Vector2(640,385)
	a.enemies.clear()
	var hits=0
	for j in 9:
		var boss=j>=2 and j<=6
		var m=a.arena.create(j-2 if boss else 0,[0,1,2,2,2,2,2,3,4][j],Vector2.ZERO,boss)
		m.p=Vector2(116,2)
		for n in 3:
			a.effects.clear()
			a.face=Vector2.RIGHT
			a.swing=.38
			a.combo=n
			a.strike(m,36.,a.face,a.GOLD if n==2 else a.AQUA,1.,n==2,true)
			var f=a.effects[0]
			assert(f.type=="cut" and f.bits.size()==(6 if n==2 else 4))
			assert(a.etchings.has(f.key))
			for bit in f.bits:
				assert(bit[0].begins_with("fleck%d_"%j))
				assert(a.etchings.has(bit[0]))
				f.t=.0
				var start:Vector2=a.impacts.foot(f,bit)-Vector2(0,a.impacts.elevation(f,bit))
				assert(start.distance_to(f.p)<.001)
				f.t=bit[3]
				assert(a.impacts.elevation(f,bit)<.001)
				f.t+=.015
				assert(a.impacts.elevation(f,bit)>.0)
			assert(m.last_number.p.y<m.p.y-90. or absf(m.last_number.p.x-m.p.x)>70.)
			hits+=1
	a.enemies.clear()
	for i in 16:
		a.restart()
		a.started=true
		a.enemies.clear()
		a.face=Vector2.from_angle(PI*i/8.)
		a.damage(24.,-a.face)
		assert(a.hero_hp==a.maximum()-24.)
		var p=a.hero
		for j in 5:
			a.update_hero(1./60.)
			var ix=a.hero_key()-a.painter._row(a.face)
			assert(ix>=a.painter.RECOIL and ix<a.painter.STRIDE)
		assert((a.hero-p).dot(a.face)<-.5)
		a.trigger(0)
		a.update_hero(.01)
		assert(a.swing>0. and a.hero_key()<a.painter._row(a.face)+a.painter.EVADE)
		a.trigger(1)
		a.update_hero(.01)
		assert(a.dash>0. and a.recoil==Vector2.ZERO)
	# Count the exact impact delay inside arbitrary time steps.
	for hz in [30.,60.,90.,120.,144.]:
		a.restart()
		a.enemies.clear()
		a.started=true
		a.active.fill(false)
		a.stop=.024
		var stamp=a.run_time
		for i in 14:a.play_tick(1./hz)
		assert(absf((a.run_time-stamp)+.024-14./hz)<.00001)
	print(hits," impact signatures, 16 cancellable reactions, precise hit pause at five display rates.")
	a.queue_free()
	await create_timer(.39).timeout
	quit()
