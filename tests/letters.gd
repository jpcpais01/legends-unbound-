extends "res://tests/pad.gd"

func layout(screen:Rect2):
	var area=screen.grow(-22.)
	for pair in a.overlay.controls:
		assert(area.encloses(pair[0]) and pair[0].size.y>=54.)
		for other in a.overlay.controls:
			if other[1]!=pair[1]:assert(not pair[0].intersects(other[0]))

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.muted=true
	a.trigger(0)
	for i in 8:a._process(1./60.)
	var ui=a.overlay
	var book=ui.letters
	var nav=a.navigator
	var freeze=[a.time,a.swing,a.hero,a.hero_hp,a.arena.pacing.state]
	var n=0
	for lines in book.ADDRESS:
		for line in lines:assert(ui.size_of(line,24)<475.,line)
	a.set_panel("pause")
	await wait_for_panel()
	tap(6)
	await wait_for_panel()
	tap(16)
	await wait_for_panel()
	assert(a.panel=="letters" and book.art.get_size()==Vector2(596,1486))
	for size in [Vector2(1280,720),Vector2(1584,720),Vector2(1280,960),Vector2(1920,720)]:
		a.bounds=size
		a.center=size*.5
		await wait_for_panel()
		layout(Rect2(Vector2.ZERO,size))
		for k in 3:
			tap(book.FIRST+k)
			assert(book.page==k and not book.open(k))
			tap(book.SHOW)
			await wait_for_panel()
			assert(nav.selected==k and a.panel=="map" and a.map_parent=="letters")
			tap(0)
			await wait_for_panel()
			assert(book.page==k and a.panel=="letters" and nav.pin==-1)
			n+=1
	a.resized()
	await wait_for_panel()
	tap(0)
	await wait_for_panel()
	assert(a.panel=="records" and not book.art)
	layout(Rect2(Vector2.ZERO,a.bounds))
	tap(16)
	await wait_for_panel()
	assert(book.page==2)
	tap_button(JOY_BUTTON_DPAD_UP)
	assert(book.page==1 and ui.key_focus==book.FIRST+1)
	tap_button(JOY_BUTTON_B)
	await wait_for_panel()
	assert(a.panel=="records")
	tap_button(JOY_BUTTON_DPAD_LEFT)
	tap_button(JOY_BUTTON_A)
	await wait_for_panel()
	assert(a.panel=="letters" and ui.key_focus==book.FIRST+1 and book.page==1)
	tap_button(JOY_BUTTON_DPAD_DOWN)
	assert(book.page==2 and ui.key_focus==book.FIRST+2)
	tap_button(JOY_BUTTON_B)
	await wait_for_panel()
	tap(0)
	await wait_for_panel()
	tap(0)
	assert(a.panel=="" and [a.time,a.swing,a.hero,a.hero_hp,a.arena.pacing.state]==freeze)
	a.cleared.fill(true)
	a.ready_to_save=false
	a.restart()
	for mask in 8:
		a.posted=mask
		a.records.letters=mask
		var amount=0
		a.set_panel("map")
		await wait_for_panel()
		for i in 3:
			var delivered=bool(mask&(1<<i))
			amount+=int(delivered)
			assert(book.open(i)==delivered and nav.waiting(i)!=delivered)
			var marker=a.center-Vector2(572,304)+ui.chart.ORIGIN+a.post.spots[i]*ui.chart.SCALE
			if not delivered:
				nav.selected=-1
				tap_point(marker)
				assert(nav.selected==i)
			n+=1
		assert(a.post.count()==amount)
	a.set_panel("")
	a.started=true
	a.posted=0
	for i in 3:
		a.region=i
		a.hero=a.centers[i]
		a.set_panel("map")
		await wait_for_panel()
		tap(40+i)
		await wait_for_panel()
		tap(10)
		assert(a.panel=="" and nav.pin==i and nav.stop_at==2)
		nav.check()
		assert(nav.pin==i and nav.objective().contains(a.post.NAMES[i]))
		assert(not nav.waypoints().is_empty())
		a.hero=a.post.spots[i]+Vector2(66,51)
		for j in 145:a._process(1./60.)
		assert(a.post.delivered(i) and nav.pin==-1,a.post.NAMES[i])
		a.post.reset()
	assert(a.post.count()==3)
	a.fresh(false)
	assert(a.post.count()==0 and a.post.saved()==7)
	print(n," chart links and letter states, three local deliveries, field pause, D-pad focus and archive passed.")
	a.queue_free()
	await create_timer(.48).timeout
	quit()
