extends SceneTree
var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	run.call_deferred()

func advance(a,n,hz=60.):
	for k in n:
		a.clock += 1./hz
		a.roosts.advance(a,1./hz)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var r = a.roosts
	for area in a.world.regions.size():
		a.area = area
		a.reset()
		a.mobs.clear()
		advance(a,1)
		var good = true
		var perched = 0
		var feeding = 0
		for g in r.groups:
			for b in g.members:
				if not a.world.walkable(b.pad) or a.world.wet(b.pad): good = false
				if b.tree:
					if b.tree not in a.grove.trees or absf(b.tree.p.x-b.home.x)>110.: good = false
				if b.state==r.FEED: feeding+=1
				if b.state==r.REST: perched+=1
		check(good and feeding>0 and perched>0,"dry feeding ground and anchored perches in area %d"%area)
		var flock = r.groups[0]
		if area==3: check(flock.center.distance_to(a.world.data.nodes[2])<263.,"doves at First Light")
		var bird = flock.members[1]
		a.hero = bird.pad
		advance(a,20)
		check(bird.state==r.RISE and bird.h>0. and bird.flap>0. and r.down.size()==1,"staggered launch and first downstroke in area %d"%area)
		var pose = Vector3(bird.p.x,bird.p.y,bird.h)
		a.change_screen("pause")
		a._process(.05)
		check(Vector3(bird.p.x,bird.p.y,bird.h)==pose,"pause freezes flight in area %d"%area)
		a.change_screen("")
		advance(a,390,30.)
		check(bird.state==r.REST and bird.p==bird.home and r.down.is_empty(),"no repeated takeoff underfoot in area %d"%area)
		a.hero = flock.center+Vector2(268,22)
		var returned = false
		for tick in 420:
			advance(a,1,30.)
			if bird.state==r.FEED:
				returned = bird.h==0. and bird.alpha>.99 and bird.p.distance_to(bird.pad)<1.
				break
		check(returned,"lands after a quiet interval in area %d"%area)
		a.mobs = [a.dict_mob(flock.center,0,45)]
		a.mobs[0].awake = true
		advance(a,11,30.)
		check(bird.state==r.RISE,"nearby fight scatters birds in area %d"%area)
		var actors = []
		a.gear.reduced_motion = true
		r.gather(a,actors,Rect2(a.hero-Vector2(520,300),Vector2(1040,600)))
		a.gear.reduced_motion = false
		a.gear.detail = false
		r.gather(a,actors,Rect2(a.hero-Vector2(520,300),Vector2(1040,600)))
		a.gear.detail = true
		check(actors.is_empty(),"no flights in Light or Reduced in area %d"%area)
	a.sound.muted = true
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
