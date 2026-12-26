extends SceneTree

var a
var probes=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func awards(hz:int,how_many:int):
	var ren=a.renown
	a.level=2
	a.xp=68
	a.hero_hp=318.
	ren.reset()
	for i in how_many:ren.earn(18)
	var earned=floori((68.+how_many*18.)/75.)
	assert(a.level==2+earned and a.xp==(68+how_many*18)%75)
	assert(ren.awards==earned)
	assert(a.maximum()==540+earned*60 and a.hero_hp==318.+82.*earned)
	var full=0
	var last=2
	var highest=.0
	var dt=1./hz
	for j in 3*hz:
		a.time+=dt
		ren.tick(dt)
		var bar=ren.fraction()
		if ren.displayed>last:
			assert(highest==1.)
			full+=1
			highest=.0
		assert(bar>=highest and bar<=1.)
		highest=bar
		last=ren.displayed
		probes+=1
	assert(full==earned and ren.displayed==a.level)
	assert(is_equal_approx(ren.fraction(),a.xp/75.))
	assert(ren.age()>ren.LIFE)
	ren.earn(74)
	a.restart()
	assert(ren.displayed==a.level and ren.age()>ren.LIFE)
	assert(is_equal_approx(ren.fraction(),a.xp/75.))

func layout():
	var ui=a.overlay
	var ren=a.renown
	assert(ui.frames.rising.size==ren.FRAME)
	a.xp=68
	a.level=2
	ren.reset()
	ren.earn(92)
	a.time+=.45
	ren.tick(.45)
	assert(ui.size_of(ren.boosts(),18)<ren.FRAME.x-125.)
	for mobile in [true,false]:
		a.touch=mobile
		for screen in [Vector2(1280,720),Vector2(1560,720),Vector2(1280,960),Vector2(1940,720)]:
			a.bounds=screen
			a.center=a.bounds*.5
			for scale in [.82,1.,1.22]:
				a.pad_scale=scale
				var box=ren.box()
				assert(Rect2(Vector2.ZERO,screen).encloses(box))
				assert(box.end.x<a.center.x-211.)
				if mobile:
					assert(box.position.y>=a.bounds.y*.022+115.)
					for k in 5:assert(not box.grow(ui.radius(k)).has_point(ui.button_center(k)))
				a.figures.prepare()
				assert(a.figures.masks.any(func(b):return b.encloses(box)))
				probes+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	for hz in [24,30,48,60,90,120,165]:
		for n in [1,3,7,9]:awards(hz,n)
	layout()
	a.started=true
	a.active[0]=true
	a.region=0
	a.renown.reset()
	a.renown.earn(75)
	assert(a.renown.slim and a.renown.box().size==a.renown.STRIP)
	assert(a.renown.STRIP.y<=a.renown.FRAME.y*.6)
	var before=a.renown.age()
	a.toggle()
	for j in 20:a._process(1./30.)
	assert(a.renown.age()==before)
	a.toggle()
	a._process(.05)
	assert(a.renown.age()>before)
	print("Level gains, repeated full gauges, stat awards, pause, restart and reserved banner space passed at ",probes," samples.")
	a.queue_free()
	await create_timer(.48).timeout
	quit()
