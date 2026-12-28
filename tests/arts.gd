extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

# A sprint uses a different set of shoulders for the first four or
# five frames. The release key must still match the attacking hand.
func moving(k:int,d:Vector2,hz:float):
	a.restart()
	a.enemies.clear()
	a.hero=-d*136.
	a.face=d
	a.stick_id=7
	a.stick=d
	a.started=true
	var dt=1./hz
	for j in ceili(hz*.522):a.update_hero(dt)
	assert(a.action(k) and a.drive_foot>=0)
	var release=a.CAST_RELEASE[k]
	while a.cast_progress<release:
		a.update_hero(dt)
	a.painter.battle(a,a.hero_key(),1.)
	var frame=a.painter.book.sight
	var actual=a.hero+Vector2(frame[0],frame[1])
	if k==2:
		assert(a.shots.size()==5)
		for s in a.shots:assert(s.source.distance_to(actual)<.001)
	else:
		assert(a.bursts.size()==1)
		var pin=a.bursts[0].p
		while a.cast_progress<.617:
			a.painter.battle(a,a.hero_key(),1.)
			var hand=a.painter.book.sight
			assert(hand[0]==hand[8] and hand[1]==hand[9])
			assert(pin.distance_to(a.hero+Vector2(hand[0],hand[1]))<.01,str([k,hz,d,a.cast_progress,hand,pin-a.hero]))
			a.update_hero(dt)
	a.stick_id=-1
	a.stick=Vector2.ZERO

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	assert(a.SOFT.atlas==a.FLARE.atlas and a.SOFT.atlas.get_size()==Vector2(512,256))
	assert(a.SOFT.region.encloses(a.SEED) and not a.FLARE.region.intersects(a.SOFT.region))
	assert(a.SOFT.get_size()==Vector2(256,256) and a.FLARE.get_size()==a.SOFT.get_size())
	for box in a.etchings.values():
		assert(Rect2(Vector2.ZERO,a.RUNES.get_size()).encloses(box))
	for k in [2,3]:
		for i in 16:
			a.restart()
			a.enemies.clear()
			a.face=Vector2.from_angle(PI*i/8.)
			assert(a.action(k))
			assert(a.action(1))
			assert(is_equal_approx(a.energy,100.-a.COST[1]))
			assert(a.cooldown[k]==0. and not a.cast)
			assert(a.shots.is_empty() and a.bursts.is_empty())
			a.restart()
			a.enemies.clear()
			a.face=Vector2.from_angle(PI*i/8.)
			a.started=true
			assert(a.action(k))
			var step=a.CAST_RELEASE[k]*a.CAST_TIME[k]/6.
			for j in 5:a.update_hero(step)
			assert(a.shots.is_empty() and a.bursts.is_empty())
			a.update_hero(step+.0001)
			var origin=a.hero+a.painter.cast_tip(a.face,k,a.CAST_RELEASE[k])
			if k==2:
				assert(a.shots.size()==5)
				for s in a.shots:
					assert(a.shot_tip(s).is_equal_approx(origin))
					var pose=a.painter.frames[a.hero_key()]
					assert((s.p-a.hero).is_equal_approx(Vector2(pose[8],pose[9])))
			else:
				assert(a.bursts.size()==1)
				assert(a.bursts[0].p.is_equal_approx(origin))
			var charge=a.energy
			assert(a.action(1))
			assert(is_equal_approx(a.energy,charge-a.COST[1]))
			assert(a.cooldown[k]>0.)
			for hz in [60.,72.,90.,120.,144.]:moving(k,a.face,hz)
	# Both axes of the moving front must agree with the floor glyph.
	for hz in [24.,60.,120.]:
		a.restart()
		a.enemies.clear()
		a.active[0]=true
		a.bursts.append({"p":Vector2.ZERO,"t":0.,"struck":[]})
		for d in [Vector2.RIGHT,Vector2.DOWN*a.FLOOR_Y]:
			for r in [82.,242.,a.SUN_RADIUS-.1,a.SUN_RADIUS+.1]:
				a.spawn(0,0,d*r)
				a.enemies[-1].hp=4000.
		var age=0.
		var wave=a.bursts[0]
		while not a.bursts.is_empty():
			var n=0
			age+=1./hz
			a.update_bursts(1./hz)
			for m in a.enemies:
				var touched=a.ground_distance(m.p,Vector2.ZERO)<=a.sun_radius(age)
				if touched:n+=1
				assert((m.hp<4000.)==touched)
			assert(n==wave.struck.size())
		assert(wave.struck.size()==6)
	# At the threshold the arch must have had time to part before victory.
	a.cleared.fill(true)
	a.cleared[4]=false
	for signum in [-1,0,1]:
		var p=a.exit_point()+Vector2(74*signum,109.)
		for i in 35:p=a.move(p,Vector2(0,-13))
		assert(p.y>=a.exit_point().y+30.)
	a.cleared[4]=true
	a.portal_time=0.
	var before=a.clear_bases(a.exit_point())
	assert(before.y>a.exit_point().y+29.)
	a.hero=a.exit_point()
	a.check_rooms()
	assert(a.panel=="")
	a.portal_time=1.5
	assert(a.clear_bases(a.exit_point())==a.exit_point())
	a.check_rooms()
	assert(a.panel=="victory")
	print("Blade emission, cancelled spells, projected pulses and the open arch passed.")
	a.queue_free()
	await create_timer(.25).timeout
	quit()
