extends "res://tests/controls.gd"
# Exercise the real input path and the visible button hit areas. The
# tests animate each plate before sending touches, as on a phone.

func wait_for_panel():
	for i in 12:a._process(1./60.)
	await process_frame
	await process_frame

func control(id):
	for pair in a.overlay.controls:
		if pair[1]==id:return pair[0].get_center()
	assert(false,"Missing option %d in %s"%[id,a.panel])
	return Vector2.ZERO

func tap_point(p):
	contact(1,p)
	contact(1,p,false)

func tap(id):
	tap_point(control(id))

func paths():
	var nav=a.navigator
	assert(nav.sites.size()==11 and nav.paths.size()==11)
	for first in a.WORLD.SITE_COUNT:
		for last in a.WORLD.SITE_COUNT:
			var route=nav.paths[first][last]
			assert(route[0]==first and route[-1]==last)
			for i in range(1,route.size()):
				var a0=route[i-1]
				var a1=route[i]
				assert([a0,a1] in a.WORLD.LINKS or [a1,a0] in a.WORLD.LINKS)
		var pin=a.overlay.chart.coord(Vector2.ZERO,nav.sites[first],1.)
		assert(Rect2(Vector2.ZERO,a.overlay.chart.MAP.get_size()).grow(-33).has_point(pin))
		assert(a.overlay.chart.coord(Vector2.ZERO,nav.sites[first],.25).distance_to(pin*.25)<1.)
	assert(nav.waypoints().is_empty())
	for i in range(1,a.WORLD.SITE_COUNT):
		assert(not nav.open(i))
		nav.track(i)
		assert(nav.pin==-1)
	for order in [[1,2],[2,1]]:
		a.cleared.fill(false)
		a.cleared[0]=true
		a.region=order[0]
		a.hero=a.centers[a.region]
		a.cleared[a.region]=true
		assert(nav.step()==3 and nav.destination()==order[1])
		a.cleared[3]=true
		a.region=3
		a.hero=a.centers[3]
		assert(nav.step()==order[1] and not nav.open(4))
		a.cleared[order[1]]=true
		assert(nav.step()==4 and nav.open(4))
		a.cleared[4]=true
		a.region=4
		a.hero=a.centers[4]
		assert(nav.waypoints()[1]==a.exit_point())
	a.region=0
	a.started=true
	a.hero=a.centers[0]
	for k in 3:
		var parent=a.WORLD.PARENTS[k]
		a.cleared[parent]=false
		nav.track(a.WORLD.FIRST_AERIE+k)
		assert(nav.destination()==parent)
		a.cleared[parent]=true
		assert(nav.destination()==k+a.WORLD.FIRST_AERIE)
		# Enter from the far end of each loop before the original
		# sanctuary is restored. The compass and the moth must agree.
		var other=a.WRECK if k==0 else a.BELLWATER
		a.cleared[parent]=false
		a.cleared[other]=true
		a.region=other
		a.hero=a.aeries[k]
		assert(nav.host(k)==other and nav.destination()==k+a.WORLD.FIRST_AERIE)
		a.companions.tick(.016)
		assert(a.rescued[k] and a.roost==k and a.checkpoint==other)
		a.cleared[other]=false
		a.cleared[parent]=true
		a.region=0
		a.hero=a.centers[0]
		nav.check()
		assert(nav.pin==-1)
	a.fresh(false)

func frame_history():
	var m=a.METER.new()
	assert(m.words.is_empty())
	m.start(root)
	for i in 200:
		m.totals[m.PLAY]+=2700
		m.record(10000 if i%10 else 30000)
	assert(m.count==144 and m.path.size()==144 and m.p95==30. and m.peak==30.)
	assert(m.words[2]=="—" and m.words[4]=="2.70")
	assert(m.fps>=78. and m.fps<=88.)
	for i in 220:m.record(8000)
	assert(m.peak==8. and m.p95==8. and is_equal_approx(m.fps,125.))
	m.stop()
	assert(not m.running and not m.surface.is_valid())
	m.start(root)
	assert(m.count==0 and m.previous==0 and m.words.is_empty())
	m.stop()

func run():
	load_run()
	frame_history()
	a.fresh(false)
	a.touch=true
	paths()
	var ui=a.overlay
	for size in [Vector2(1280,720),Vector2(1560,720),Vector2(1280,960),Vector2(1920,720)]:
		a.bounds=size
		a.center=size*.5
		for factor in [.82,1.,1.22]:
			a.pad_scale=factor
			for i in 5:
				var p=ui.button_center(i)
				assert(Rect2(Vector2.ZERO,size).grow(-ui.radius(i)).has_point(p))
				for k in 16:
					var v=Vector2.from_angle(k*PI/8.)
					assert(ui.touch_pick(p+v*ui.radius(i)*.97)==i)
				for k in range(i):
					assert(p.distance_to(ui.button_center(k))>ui.radius(i)+ui.radius(k)+9.)
	a.resized()
	a.pad_scale=1.
	a.trigger(0)
	for i in 8:a._process(1./60.)
	await process_frame
	await process_frame
	assert(a.swing>0. and ui.pause_box.has_area())
	var pins=ui.chart.engraving
	assert(pins and ui.chart.state==0 and pins.get_surface_count()==1)
	var phase=a.swing
	var time=a.time
	tap_point(ui.pause_box.get_center())
	assert(a.panel=="pause")
	await wait_for_panel()
	assert(a.time==time and a.swing==phase)
	var center=ui.book.turn_area().get_center()
	contact(1,center)
	var angle=ui.book.angle
	drag(1,center+Vector2(44,0))
	contact(1,center,false)
	assert(ui.book.angle==(angle+2)%16)
	tap(7)
	await wait_for_panel()
	assert(a.panel=="settings")
	assert(not a.high_refresh and not a.frame_times and Engine.max_fps==60)
	tap(a.METER.TIMINGS)
	tap(a.METER.REFRESH)
	assert(a.high_refresh and a.frame_times and Engine.max_fps==144)
	assert(not a.meter.running)
	for k in 3:
		var slider=ui.sliders[60+k]
		var point=control(60+k)
		contact(4,point)
		var x=lerpf(slider[1],slider[2],.25 if k<2 else 1.)
		drag(4,Vector2(x,point.y))
		# A second fingertip cannot accidentally hit Defaults.
		contact(3,control(11))
		contact(3,control(11),false)
		contact(4,point,false)
	assert(a.music_level==.25 and a.effects_level==.25 and is_equal_approx(a.pad_scale,1.22))
	tap(3)
	tap(8)
	tap(9)
	assert(a.calm and a.soft_light and not a.hints)
	tap(0)
	await wait_for_panel()
	tap(6)
	await wait_for_panel()
	assert(a.panel=="records")
	tap(0)
	await wait_for_panel()
	tap(1)
	await wait_for_panel()
	assert(a.panel=="help")
	tap(0)
	await wait_for_panel()
	tap(4)
	await wait_for_panel()
	assert(a.panel=="reset")
	a.toggle()
	await wait_for_panel()
	tap(5)
	await wait_for_panel()
	assert(a.panel=="map")
	for k in a.WORLD.SITE_COUNT:
		tap(40+k)
		assert(a.navigator.selected==k)
	tap(0)
	await wait_for_panel()
	assert(a.panel=="pause")
	tap(0)
	assert(a.panel=="" and a.swing==phase)
	a._process(1./60.)
	assert(a.swing>phase and a.time>time and a.meter.running)
	a.cleared[0]=true
	a.set_panel("map")
	await wait_for_panel()
	tap(46)
	await wait_for_panel()
	tap(10)
	assert(a.navigator.pin==6 and a.panel=="")
	a._process(.01)
	await process_frame
	await process_frame
	assert(ui.chart.state==1 and ui.chart.engraving!=pins)
	for k in 3:
		a.set_panel("boon")
		await wait_for_panel()
		tap(k)
		assert(a.skills[k]==1)
	a.set_panel("settings")
	await wait_for_panel()
	ui.navigate(KEY_TAB)
	ui.navigate(KEY_RIGHT)
	assert(is_equal_approx(a.music_level,.30))
	a.toggle()
	a.toggle()
	assert(a.panel=="")
	a.queue_free()
	await create_timer(.30).timeout
	load_run()
	assert(a.calm and a.soft_light and not a.hints)
	assert(a.high_refresh and a.frame_times and Engine.max_fps==144)
	assert(is_equal_approx(a.music_level,.30) and is_equal_approx(a.pad_scale,1.22))
	a.set_panel("settings")
	a.choose(11)
	assert(not a.meter.running and not a.frame_times and not a.high_refresh and Engine.max_fps==60)
	a.journal.load_file()
	assert(not a.frame_times and not a.high_refresh)
	print("Sample ring, frame cap, P95, off/on, pause and preference reset passed.")
	a.queue_free()
	await create_timer(.3).timeout
	print("121 routes, marked aeries, touch scales, animated menus, sliders, focus, resume and preference reload passed.")
	quit()
