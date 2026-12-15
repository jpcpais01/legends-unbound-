extends SceneTree

var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func first_strike(fps):
	var w = a.world
	a.area = w.PROLOGUE
	a.reset()
	a.started = true
	a.hero = w.milestones()[1]+Vector2(-14,65)
	w.seek_lesson(1,a.hero)
	a.travel()
	var foe = a.mobs[0]
	var visible = true
	for i in fps:
		a.advance_mobs(1./fps)
		if absf(foe.p.x-a.hero.x)<44.: visible = false
	check(visible and foe.p.distance_to(a.hero)<a.REACH[0],"first target beside the knight and within sword reach at %d Hz"%fps)

func camp(place,offset,count):
	var w = a.world
	a.area = 1
	a.reset()
	a.started = true
	a.hero = w.data.nodes[w.data.names.find(place)]+offset
	a.populate()
	var group = a.mobs.filter(func(m):return m.p.distance_to(a.hero)<285.)
	var clear = true
	var varied = true
	var pairs = 0
	for i in group.size():
		var m = group[i]
		for j in i:
			var other = group[j]
			if m.k!=other.k: continue
			pairs += 1
			if m.k==1 and not is_equal_approx((m.seed-other.seed)*2.35,.5): varied = false
			if m.k==0 and absf(m.stride-other.stride)<.35: varied = false
	for i in 14:
		a.advance_mobs(1./30.)
		for m in group:
			var delta = (m.p-a.hero).abs()
			if delta.x<45. and delta.y<94.: clear = false
			for chest in w.data.caches:
				if absf(m.p.x-chest.x)<58. and absf(m.p.y-chest.y)<78.: clear = false
			for other in group:
				if not is_same(m,other) and other.p.distance_to(m.p)<47.: clear = false
	check(group.size()==count and clear and pairs>0 and varied,"distinct arrivals, clear player and chest at "+place)
	# Keep the knight still long enough for the back row to reach the
	# front. The whole approach must stay outside the player's body.
	var waiting = group.filter(func(m):return m.awake and m.k<2)
	var engaged = not waiting.is_empty()
	a.invul = 20.
	for i in 270:
		a.clock += 1./30.
		a.advance_mobs(1./30.)
		for m in group:
			if m.p.distance_to(a.hero)<49. or not w.walkable(m.p): engaged = false
			if m.wind>0.: waiting.erase(m)
	check(engaged and waiting.is_empty(),"melee attackers reach striking distance without crossing the knight at "+place)

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(7941)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	for fps in [20,30,60,120]: first_strike(fps)
	camp("Iron Steps",Vector2(-40,78),4)
	camp("Crossing",Vector2(32,73),4)
	camp("Vigil",Vector2(19,94),5)
	a.queue_free()
	await create_timer(.25).timeout
	quit(1 if failures else 0)
