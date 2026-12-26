extends "res://tests/pad.gd"

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.muted=true
	a.cleared.fill(true)
	a.rescued.fill(true)
	a.checkpoint=4
	a.restart()
	a.started=true
	a.win()
	var ui=a.overlay
	var party=ui.wedding
	var mix=a.mix
	var before=[a.time,a.run_time,a.hero,a.hero_hp,a.records.wins,a.ascension]
	assert(a.panel=="victory" and not mix.valse and not party.salon)
	for i in 7:
		a.posted=i
		await wait_for_panel()
		a.choose(17)
		assert(a.panel=="victory" and ui.default_action()==0)
		assert(not party.salon and not party.page and not mix.valse)
		for pair in ui.controls:assert(pair[1]!=17)
	a.posted=7
	a.save()
	for size in [Vector2(1280,720),Vector2(1584,720),Vector2(1280,960),Vector2(1920,720),Vector2(2592,810)]:
		a.bounds=size
		a.center=size*.5
		await wait_for_panel()
		assert(ui.default_action()==17)
		tap(17)
		await wait_for_panel()
		assert(party.salon.get_size()==Vector2(1120,1776))
		assert(party.dancers.get_size()==Vector2(2016,2044))
		assert(party.marble.get_size()==Vector2(1656,744))
		assert(party.page.get_size()==Vector2(1408,512) and party.joints.size()==64)
		assert(a.panel=="dance" and party.count==0 and party.lamps.is_empty())
		assert(mix.valse.bus=="Score" and mix.valse.stream.loop)
		assert(is_equal_approx(mix.valse.stream.get_length(),36.))
		assert(party.at(6,4).x<=0. and party.at(6,4).y<=0.)
		assert(party.at(1114,572).x>=size.x and party.at(1114,572).y>=size.y)
		for pair in ui.controls:
			assert(Rect2(Vector2.ZERO,size).grow(-22.).encloses(pair[0]))
			assert(pair[0].size.y>=54.)
			for other in ui.controls:
				if pair[1]!=other[1]:assert(not pair[0].intersects(other[0]))
		tap(1)
		tap_point(a.center)
		assert(party.count==1)
		for j in 71:
			a._process(1./60.)
			assert(party.frame in range(64))
			if j==27:assert(party.frame in range(45,48))
		assert(mix.music_gain==.0 and mix.dance_gain==1.)
		tap_point(a.center-Vector2(151,61))
		assert(party.count==2)
		a.save()
		assert(a.journal.load_file() and a.posted==7)
		tap(0)
		assert(a.panel=="victory")
		assert(not party.page and not party.salon and not party.marble and not party.fabric and party.lamps.is_empty())
		assert(before==[a.time,a.run_time,a.hero,a.hero_hp,a.records.wins,a.ascension])
	for j in 52:a._process(1./60.)
	assert(mix.dance_gain==.0 and not mix.valse.stream and mix.music_gain>.3)
	await wait_for_panel()
	tap_button(JOY_BUTTON_A)
	await wait_for_panel()
	assert(a.panel=="dance" and ui.key_focus==1)
	tap_button(JOY_BUTTON_A)
	assert(party.count==1 and party.lamps.size()==1)
	for i in 291:
		a._process(1./24.)
		assert(before==[a.time,a.run_time,a.hero,a.hero_hp,a.records.wins,a.ascension])
	assert(party.lamps.is_empty())
	tap_button(JOY_BUTTON_B)
	await wait_for_panel()
	assert(ui.key_focus==17 and a.panel=="victory")
	ui.navigate(KEY_ENTER)
	await wait_for_panel()
	assert(a.panel=="dance")
	ui.navigate(KEY_SPACE)
	assert(party.count==1)
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_for_panel()
	assert(a.panel=="victory" and a.posted==7)
	a.choose(0)
	assert(a.ascension==1 and a.panel=="" and a.posted==0)
	print("First dance invitations, five layouts, lanterns, Score fade, save, pad, keyboard and Android back passed.")
	a.queue_free()
	await create_timer(.48).timeout
	quit()
