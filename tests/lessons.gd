extends "res://tests/atlas.gd"

func scene(action):
	a.fresh(false)
	a.touch=true
	a.started=true
	a.run_time=2.2
	a.enemies.clear()
	if action==4:a.hero_hp=a.maximum()*.41
	elif action==3:
		a.spawn(0,a.TACTICS.JAW,Vector2(133,32))
		a.spawn(0,a.TACTICS.JAW,Vector2(-168,-58))
	else:a.spawn(0,a.TACTICS.CASTER,Vector2(293,35))

func run():
	load_run()
	var ui=a.overlay
	var g=ui.lessons
	for k in [3,2,4]:
		for mode in 3:
			a.records.erase("lessons")
			scene(k)
			a.touch=mode==0
			a.controller.active=mode==2
			var hp=a.hero_hp
			var energy=a.energy
			a.hints=false
			for i in 12:ui.refresh(1./60.)
			assert(g.current==-1)
			a.hints=true
			a.started=false
			for i in 100:ui.refresh(.04)
			assert(g.current==-1)
			a.started=true
			a.run_time=1.6
			for i in 12:ui.refresh(.02)
			assert(g.current==-1)
			a.run_time=2.1
			a.counter=.25
			for i in 12:ui.refresh(.02)
			assert(g.current==-1)
			a.counter=.0
			for i in 24:ui.refresh(.03)
			assert(g.current==k and g.age>0.)
			assert(a.hero_hp==hp and a.energy==energy and a.panel=="")
			var caption=g.words(k)
			assert(caption.contains(ui.LABELS[k]) and ui.size_of(caption,21)<319.)
			if mode!=0:assert(caption.begins_with(ui.KEYS[k] if mode==1 else a.controller.LABELS[k]))
			for i in 168:ui.refresh(.019)
			assert(g.current==-1 and a.records.lessons==(1<<k))
			for i in 14:ui.refresh(1.)
			assert(g.current==-1)
			a.controller.leave()
	a.records.erase("lessons")
	scene(2)
	a.energy=.0
	for i in 12:ui.refresh(.04)
	assert(g.current==-1)
	a.energy=100.
	for i in 12:ui.refresh(.04)
	assert(g.current==2)
	a.enemies.clear()
	for i in 12:ui.refresh(.04)
	assert(g.current==-1 and not a.records.has("lessons"))
	for k in [2,3,4]:
		scene(k)
		for i in 12:ui.refresh(.04)
		assert(g.current==k)
		tap_point(ui.button_center(k))
		for i in 3:a._process(1./60.)
		assert(g.current==-1 and (a.records.lessons & (1<<k))!=0)
	assert(a.records.lessons==g.COMPLETE)
	a.save_settings()
	a.queue_free()
	await process_frame
	await process_frame
	load_run()
	assert(a.records.lessons==a.overlay.lessons.COMPLETE)
	scene(4)
	for i in 500:a.overlay.refresh(.024)
	assert(a.overlay.lessons.current==-1)
	a.queue_free()
	await create_timer(.36).timeout
	print("Three contextual lessons across touch, keys and pad. Priority, dismissal, actual actions and a second load passed.")
	quit()
