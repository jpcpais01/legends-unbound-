extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func quiet(dir):
	a.restart()
	a.enemies.clear()
	a.face=dir
	a.started=true
	a.down[0]=true
	a.muted=true

func to_phase(c,u,dt):
	var t=0.
	while a.combo<c or a.swing<u:
		a.update_hero(dt)
		t+=dt
		assert(t<1.6)
	assert(a.combo==c)

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var pose=a.painter
	var trials=0
	var max_jump=.0
	var max_hand=.0
	for i in 16:
		var dir=Vector2.from_angle(i*PI/8.)
		for bridge in 2:
			var start=pose.pose(dir,.0,.0,0,pose.LINK_START,bridge,.0)
			var finish=pose.pose(dir,.0,.0,0,pose.LINK_END,bridge+1,.0)
			var link_first=pose.pose(dir,.0,.0,0,pose.LINK_START,bridge,.0,0,.0,true)
			var link_last=pose.pose(dir,.0,.0,0,1.,bridge,.0,0,.0,true)
			for pair in [[start,link_first],[link_last,finish]]:
				var old=pose.frames[pair[0]]
				var next=pose.frames[pair[1]]
				var jump=Vector2(old[0]-next[0],old[1]-next[1]).length()
				var hand=Vector2(old[2]-next[2],old[3]-next[3]).length()
				max_jump=maxf(jump,max_jump)
				max_hand=maxf(hand,max_hand)
				assert(jump==0. and hand==0.,str([i,bridge,jump,hand]))
		for hz in [30.,60.,90.,120.]:
			var dt=1./hz
			quiet(dir)
			a.down[0]=false
			a.trigger(0)
			for frame in int(hz*.65):a.update_hero(dt)
			assert(a.combo==0 and a.swing<0. and not a.linking and a.settle==0.)
			quiet(dir)
			for n in 3:
				to_phase(n,.37,dt)
				assert(a.hero_key()==pose._row(a.face)+pose._hit(a.swing,n))
			a.down[0]=false
			for frame in int(hz*.6):a.update_hero(dt)
			assert(a.swing<0. and a.combo==2 and a.settle==0.)
			for n in 2:
				for phase in [.61,.75,.9]:
					quiet(dir)
					to_phase(n,phase,dt)
					assert(a.linking)
					a.down[0]=false
					var returning=false
					var old=.2
					for j in int(hz*.5):
						a.update_hero(dt)
						if a.settle<=0.:continue
						assert(a.settle<old and a.swing<0.)
						assert(a.hero_key()==pose._row(a.face)+pose._hit(a.settle,n+1))
						old=a.settle
						returning=true
					assert(returning and a.settle<=0. and a.combo==n and a.swing<0.)
					trials+=1
				quiet(dir)
				to_phase(n,.71,dt)
				a.trigger(1)
				a.down[0]=false
				a.update_hero(dt)
				assert(a.dash>0. and not a.linking and a.settle==0. and a.swing<0.)
	print(trials," releases, taps, held chains and dash exits. Largest transfer gap at hand ",max_hand," at tip ",max_jump)
	a.queue_free()
	await create_timer(.38).timeout
	quit()
