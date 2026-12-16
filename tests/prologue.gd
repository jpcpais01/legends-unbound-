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

func frame(title):
	if DisplayServer.get_name()=="headless": return
	a.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if OS.has_environment("STRAND_PREVIEW"):
		root.get_texture().get_image().save_png("/tmp/strand-"+title+".png")

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(74)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var w = a.world
	a.area = w.PROLOGUE
	a.reset()
	a.remember_journey()
	a.arrival = 2.
	a._process(.03)
	check(a.mobs.is_empty() and w.lesson==0 and a.sound.track==7,"the beach is a safe first view")
	await frame("arrival")
	a.arrival = 0.
	await frame("beach")
	check(a.strand.cue(a)[0]==3 and a.strand.bird.is_finite(),"movement prompt and visible guide before input")
	var here = a.hero
	for p in w.milestones()+w.data.caches:
		check(w.walkable(p) and w.path(here,p).size()>0,"walkable route to "+str(w.inverse*p))
		here = p
	var cache = w.data.caches[1]
	var q = w.chart_point(cache)
	check(w.choose_route(q,a.hero) and w.destination==cache,"mark an optional cove")
	check(w.choose_route(q,a.hero) and w.pinned==Vector2.INF and w.destination==w.milestones()[0],"return to the pilgrimage")
	for p in [w.data.exit,w.data.shrines[1],w.data.caches[0]]:
		a.hero = p
		a.travel()
	check(not w.unlocked and not w.lit and not w.opened and w.lesson==0,"future objectives cannot fire out of order")
	a.reset()
	var visited = []
	var spent = [false,false,false]
	var distance = 0.
	for tick in 5400:
		if a.area!=w.PROLOGUE or a.screen!="": break
		var stage = w.lesson
		if stage not in visited:
			visited.append(stage)
			check(a.gear.journey.lesson==stage and w.walkable(w.checkpoint),"checkpoint "+str(stage+1))
			if stage==2:
				check(a.gear.kills==1,"one opening opponent")
			if stage==3:
				check(w.lit.size()==1 and a.hp==a.gear.max_hp(),"healing shrine")
				a.change_screen("map")
				await frame("chart")
				a.menu_click(w.chart_point(w.data.caches[2]))
				check(w.pinned==w.data.caches[2],"map selection by touch")
				a.change_screen("map")
				a.menu_click(w.chart_point(w.milestones()[3]))
			if stage==5:
				check(w.opened.size()==1 and a.gear.ranks[0][1]==1,"Frostbrand awarded")
				a.invul = 0.
				a.hurt(999)
				a.menu_click(Vector2(480,335))
				check(w.lesson==5 and a.screen=="" and a.hero==w.checkpoint,"revive after the cache")
				a.gear.restore()
				a.resume_journey()
				a.travel()
				check(w.lesson==5 and a.gear.ranks[0][1]==1 and w.lit.size()==1,"cold resume keeps gear without duplicating loot")
				a.change_screen("bag")
				a.menu_click(Vector2(535,222))
				a.change_screen("")
				check(a.gear.equipped[0]==1,"equip the cache reward")
			if stage==7:
				check(w.lit.size()==2 and not w.unlocked,"beacon lit before the trial")
			if stage==8:
				check(w.unlocked and a.gear.kills==9,"court cleared and gate open")
				a.gear.restore()
				a.resume_journey()
				check(w.unlocked and w.lesson==8 and a.mobs.is_empty(),"return to the open gate")
			await frame("step-"+str(stage+1))
		var nearest = INF
		var enemy
		for m in a.mobs:
			var d = a.hero.distance_to(m.p)
			if d<nearest and d<254. and w.clear_line(a.hero,m.p):
				nearest = d
				enemy = m
		if nearest<254.:
			a.stick = a.hero.direction_to(enemy.p) if nearest>56. else Vector2.ZERO
			if stage in [3,7] and nearest<117.: a.cast(1)
			if stage in [5,7] and nearest<126.: a.cast(2)
			if nearest<94.: a.cast(0)
			for i in 3:
				if a.strand.tried[i]: spent[i] = true
		else:
			a.stick = a.hero.direction_to(w.waypoint(a.hero,w.route,8))
		var prev = a.hero
		a._process(1./30.)
		if a.area==w.PROLOGUE: distance += a.hero.distance_to(prev)
		if tick%600==599: print("Pilgrimage ",tick," at ",a.hero," stage ",stage," foes ",a.mobs.size())
	check(visited.size()==9 and distance>3000.,"walk all nine stages using normal input")
	check(spent==[true,true,true],"real attacks, weapon arts and cape powers")
	check(a.area==w.RILL and w.area==w.RILL and a.gear.journey.area==w.RILL and a.gear.equipped[0]==1,
		"enter Rillhaven with the saved loadout")
	check(a.gear.journal[w.PROLOGUE].lesson==8 and w.lesson==0 and a.mobs.is_empty(),
		"the open gate stays saved while Cider Green starts in peace")
	a.area = w.PROLOGUE
	a.reset()
	a.gear.traveler = false
	w.seek_lesson(8,a.hero)
	a.hero = w.data.exit
	a.travel()
	check(a.area==0 and a.gear.journey.area==0,"legacy journeys retain the direct Dawnwild route")
	check_guidance(w)
	a.sound.suspend(true)
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.4).timeout
	quit(1 if failures else 0)

func check_guidance(w):
	a.area = w.PROLOGUE
	a.reset()
	w.seek_lesson(1,a.hero)
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_W
	a._input(key)
	check(a.keyboard_hints and "hold J" in a.strand.cue(a)[1],"keyboard guidance names the attack key")
	var touch = InputEventScreenTouch.new()
	touch.position = a.STICK+a.bottom_left+a.extra
	touch.pressed = true
	a._input(touch)
	check(not a.keyboard_hints and "Attack" in a.strand.cue(a)[1],"touch guidance names the highlighted control")
	touch.pressed = false
	a._input(touch)
	a.mobs = [a.dict_mob(a.hero+Vector2.RIGHT*120.,0,30)]
	a.hp = 25
	check(a.strand.cue(a)[0]==6 and "bottle" in a.strand.cue(a)[1],"low health points to the current potion button")
	a.hp = a.gear.max_hp()
	a.strand.fly(a,.016)
	check(a.strand.herald.retreat==1.,"the guide leaves the first opponent clear")
	a.mobs.clear()
	var altar = w.data.shrines[0]
	a.hero = altar+Vector2(0,177)
	w.seek_lesson(2,a.hero)
	a.follow(0.)
	var framing = (altar-a.focus_point).y
	check(framing>155. and framing<175.,"the approach leaves room for the shrine crown")
	a.gear.reduced_motion = true
	a.follow(0.)
	check((a.hero-a.focus_point).distance_to(a.CENTER)<1.,"reduced motion keeps the standard framing")
	check("checkpoint" in a.strand.cue(a)[1],"the shrine is worth reaching even at full health")
	a.hp -= 1
	check("heal" in a.strand.cue(a)[1],"wounded players learn about healing")
	a.area = 1
	a.reset()
	a.hero = w.data.exit+Vector2(0,65)
	a.follow(0.)
	check("Gate sealed" in a.route_caption() and "Shrines  0/2" in a.route_caption(),"gate hint includes the missing shrines")
	w.unlocked = true
	check(a.route_caption()=="Enter the gate","open gate replaces the seal hint")
	a.gear.reduced_motion = false
	a.area = w.CITY
	a.reset()
	a.hero = w.data.shrines[0]+Vector2(0,102)
	a.follow(0.)
	var still = a.focus_point
	check((w.data.shrines[0]-still).y>250. and (a.hero-still).y<380.,"the mirror and offerings share the view with the knight")
	a.velocity = Vector2.RIGHT*208.
	a.follow(0.)
	var before = a.focus_point
	a.velocity = -a.velocity
	a.follow(1./60.)
	check(before.distance_to(a.focus_point)<1.,"a reversal beside the mirror does not snap the camera")
	for i in 60: a.follow(1./60.)
	check(still.distance_to(a.focus_point)<=18.01 and a.focus_point.x<still.x,"the lead stays within 18 pixels of the framed view")
