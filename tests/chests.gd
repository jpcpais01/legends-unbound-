extends SceneTree

var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(7816)
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var w = a.world
	var lid = a.grove.chests
	check(lid.angle(0.,false)==0. and lid.angle(.3,false)>45. and lid.angle(.47,false)>lid.REST and lid.angle(.75,false)==lid.REST,"catch, swing, recoil and settle")
	check(lid.angle(0.,true)==0. and lid.angle(.32,true)==lid.REST,"short reduced opening without recoil")
	var count = 0
	for region in [w.PROLOGUE,0,1,w.MEADOW,w.CITY,w.RILL]:
		a.area = region
		a.reset()
		var props = w.data.props.filter(func(m): return m[0].begins_with("chest"))
		check(props.size()==w.data.caches.size() and props.all(func(m): return w.PLANE*Vector2(m[1],m[2]) in w.data.caches),"chest pivots match interaction points in region %d"%region)
		if region==w.MEADOW: continue
		if region==w.PROLOGUE:
			a.hero = w.data.caches[0]
			a.travel()
			check(w.opened.is_empty() and a.chest_openings.is_empty(),"the story lid stays shut before lesson five")
			w.seek_lesson(4,a.hero)
		for p in w.data.caches:
			var start = p+Vector2(0,42)
			a.hero = start
			var nearest = INF
			for i in 42:
				start = a.hero
				a.hero = w.move(start,Vector2(0,-4))
				a.skirt_caches(start)
				nearest = minf(nearest,a.hero.distance_to(p))
			check(nearest>33. and a.hero.y<p.y-15 and w.walkable(a.hero),"boots slide past the case at "+str(p))
			var before = a.gear.ranks.duplicate(true)
			a.hero = p+Vector2.RIGHT*54.
			a.travel()
			check(p not in w.opened,"outside reach")
			var gold = a.gear.coins
			a.hero = p+Vector2.RIGHT*52.
			a.travel()
			var event = a.chest_openings[p]
			var scripted = region in [w.PROLOGUE,w.RILL]
			before[event.slot][event.item] += 1 if scripted else 2
			gold += 4 if scripted else 6
			check(event.t<0. and event.p==p and lid.angle(-event.t,false)>55.,"wait for the hinged lid to clear the prize")
			check(a.drop_altitude(event,0.)<24. and a.drop_altitude(event,lid.CLEAR_LIP)>40.,"rise from the well past the lip")
			check(event.landing.distance_to(p)>42. and w.walkable(event.landing),"land clear of the case on walkable ground")
			check(is_equal_approx(a.drop_altitude(event,event.fall),15.) and a.drop_altitude(event,event.fall+.5*event.rebound)>20.,"contact before rebound")
			var saved = a.Gear.new()
			saved.restore()
			check(saved.ranks==before and p in w.opened and (w.inverse*p).round() in saved.journey.opened,"save lid and awarded item together at "+str(p))
			check(saved.coins==gold,"save coins before the reveal")
			a.clock += .42
			a.advance_drops(.42)
			a.magic.count = 0
			lid.illuminate(a,a.magic)
			check(a.magic.count==1 and Vector2(a.magic.lamps[0].x,a.magic.lamps[0].y)==p,"opening key light follows the hinge")
			a.open_chest(p,event.slot,event.item,false)
			a.travel()
			check(a.gear.ranks==before and a.drops.is_empty() and event.start==a.chest_openings[p].start,"no second trigger during opening")
			a.collect_all()
			for i in 100:
				a.clock += .033
				a.advance_drops(.033)
			check(a.chest_openings.is_empty() and a.gear.ranks==before and a.gear.coins==gold,"finish pickup without a second award")
			a.magic.count = 0
			lid.illuminate(a,a.magic)
			check(a.magic.count==0,"the pool of light fades as the lid settles")
			count+=1
		if region==w.PROLOGUE:
			w.seek_lesson(5,a.hero)
			check(w.walkable(w.checkpoint) and w.checkpoint.distance_to(w.data.caches[0])>45.,"the cache checkpoint clears the open lid")
		var ranks = a.gear.ranks.duplicate(true)
		a.gear.restore()
		a.resume_journey()
		for p in w.data.caches:
			a.hero = p
			a.travel()
		check(w.opened.size()==w.data.caches.size() and a.gear.ranks==ranks and a.chest_openings.is_empty(),"restored boxes stay open with no replay in region %d"%region)
	check(count==19,"all nineteen chests")
	a.sound.suspend(true)
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.4).timeout
	quit(1 if failures else 0)
