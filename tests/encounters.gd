extends SceneTree
# Contact and timing checks with the real input, world and simulation.
var a
var failures = 0

func _initialize():
	run.call_deferred()

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func start(area=0):
	a.area = area
	a.reset()
	a.started = true
	a.gear.equipped[0] = 4
	a.gear.equipped[2] = 0

func tap(index):
	var ev = InputEventScreenTouch.new()
	ev.index = 3
	ev.position = a.BUTTONS[index]+a.bottom_right+a.extra
	ev.pressed = true
	a._input(ev)
	ev.pressed = false
	a._input(ev)

func check_timing(fps):
	var dt = 1./fps
	start()
	var foe = a.dict_mob(a.hero+Vector2.RIGHT*34.,0,500)
	foe.wait = 0.
	a.mobs = [foe]
	a._process(dt)
	while foe.wind>.12: a._process(dt)
	tap(1)
	var caught = a.clock
	for i in ceili(fps*.16): a._process(dt)
	var refund = a.delay[1]-a.cooldown[1]-(a.clock-caught)
	check(a.guard_button==1 and a.guard_flash>0. and a.hp==a.gear.max_hp() and is_equal_approx(refund,a.delay[1]*.35),"timed skill returns 35%% after real melee contact at %d Hz"%fps)

	start()
	tap(2)
	for i in 3: a.projectile(a.hero+Vector2.RIGHT*23,Vector2.LEFT,400.,10,a.RED,true)
	for i in ceili(fps*.10): a._process(dt)
	var count = a.effects.filter(func(f): return f.kind=="text" and f.extra=="Perfect Guard").size()
	check(a.guard_button==2 and count==1 and a.cooldown[2]>6. and a.cooldown[2]<6.5,"one cape reward per volley at %d Hz"%fps)

	start()
	a.cooldown[0] = .169
	tap(0)
	for i in ceili(fps*.18): a._process(dt)
	check(a.buffered==-1 and a.swing>0. and a.combo==1,"last buffered tap survives the recovery frame at %d Hz"%fps)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(794)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.exploring = false
	for fps in [20,30,60,120]: check_timing(fps)

	start()
	a.cast(1)
	a.incoming(10,Vector2.DOWN)
	check(a.guard_flash==0. and a.cooldown[1]==a.delay[1],"automatic repeat cannot earn a guard")
	start()
	tap(1)
	for i in 18: a._process(.01)
	a.incoming(10,Vector2.DOWN)
	check(a.guard_flash==0. and a.hp==a.gear.max_hp(),"late contact retains normal skill protection without a refund")
	start()
	a.gear.equipped[2] = 4
	tap(2)
	for i in 12: a._process(.03)
	tap(1)
	for i in 6: a._process(.03)
	a.incoming(10,Vector2.DOWN)
	check(a.ward_time>1.9 and a.invul==a.ward_time and a.guard_flash==0.,"chained skills never shorten Night Ward or double its protection")

	start()
	var close = a.dict_mob(a.hero+Vector2.RIGHT*49.,0,150)
	var far = a.dict_mob(a.hero+Vector2.RIGHT*81.,0,150)
	a.mobs = [far,close]
	a.projectile(a.hero,Vector2.RIGHT,2000.,20,a.GOLD,false)
	a.advance_shot(a.shots[0],.05)
	check(close.hp<150 and far.hp==150,"the nearer body intercepts a fast shot regardless of spawn order")
	a.projectile(a.hero,Vector2.RIGHT,2000.,20,a.GOLD,false,0,a.Gear.Weapon.DAWNSTRING)
	var shot = a.shots.back()
	a.advance_shot(shot,.05)
	a.advance_shot(shot,.01)
	check(shot.struck.size()==2 and is_same(shot.struck[0],close),"piercing shots visit each body once in travel order")

	start()
	var first = a.dict_mob(a.hero+Vector2.RIGHT*35,0,500)
	var second = a.dict_mob(a.hero+Vector2.LEFT*35,1,500)
	a.mobs = [first,second]
	first.wait = 0.
	second.wait = 0.
	for i in 10: a.advance_mobs(.02)
	check(first.wind>0. and second.wind==0.,"overlapping melee warnings are staggered")
	for i in 10: a.advance_mobs(.02)
	check(first.wind>0. and second.wind>0.,"the waiting enemy commits after a readable beat")
	start()
	var oracle = a.dict_mob(a.hero+Vector2.RIGHT*160,2,200)
	a.mobs = [oracle]
	oracle.wait = 0.
	var before = oracle.p
	for i in 60: a._process(1./60.)
	check(oracle.p.distance_to(before)>4. and a.world.walkable(oracle.p) and a.world.clear_line(oracle.p,a.hero),"Oracle finds a walkable second firing lane")

	start(1)
	var king = a.dict_mob(a.hero+Vector2.RIGHT*130,3,2000)
	a.mobs = [king]
	a.enemy_turn(king,.02)
	var axis = king.surge_angle
	check(king.surge==a.SURGE_WIND and a.shots.is_empty(),"the Hollow King signals before the first radial attack")
	a.hero += Vector2.DOWN*40.
	for i in 34: a.enemy_turn(king,.02)
	check(a.shots.is_empty(),"the 700 ms warning remains visible before release")
	for i in 2: a.enemy_turn(king,.02)
	var aligned = a.shots.size()==8
	for i in a.shots.size():
		if absf(angle_difference(axis+i*PI/4.,a.shots[i].v.angle()))>.001: aligned = false
	check(aligned,"all eight lanes stay locked after the player moves")
	a.queue_free()
	await create_timer(.3).timeout
	quit(1 if failures else 0)
