extends "res://tests/atlas.gd"

const L=preload("res://thumbs.gd")

func corners():
	var stock=PackedVector2Array(L.HOME)
	var start=stock.duplicate()
	var attempts=0
	var worst=.0
	seed(385442)
	for j in 3584:
		var id=j%5
		var other=(id+randi_range(1,4))%5 if j%3==0 else -1
		var q=start[other] if other>=0 else L.limit(Vector2(randf()*L.EXTENT.x,randf()*L.EXTENT.y),id)
		var pts=L.fit(start,id,q,other)
		assert(L.legal(pts))
		var gap=q.distance_to(pts[id])
		assert(gap<40. and (pts!=start or gap<3.))
		worst=maxf(worst,gap)
		attempts+=1
		if j%40==0:start=stock.duplicate()
		else:start=pts
	print(attempts," free placements and exchanges, including corners. Maximum adjustment ",worst)

func edges(points):
	var ui=a.overlay
	var checks=0
	for size in [Vector2(1280,720),Vector2(1280,960),Vector2(1600,720),Vector2(1947,720)]:
		a.bounds=size
		a.center=size*.5
		for factor in [.82,.96,1.,1.16,1.22]:
			a.pad_scale=factor
			for side in [true,false]:
				a.left_hand=side
				for i in 5:
					var v=ui.button_center(i)
					var r=ui.radius(i)
					assert(v==L.locate(points[i],size,factor,side))
					assert((v.x<a.center.x)==side and v.y-r>=250.)
					assert(Rect2(Vector2.ZERO,size).grow(-r-21.).has_point(v))
					for k in 12:
						assert(ui.touch_pick(v+Vector2.from_angle(k*TAU/12.)*r)==i)
						checks+=1
					contact(4,v)
					assert(a.down[i])
					contact(4,v,false)
	a.resized()
	print(checks," rim picks. Both hands, four screens and five scales.")

func run():
	corners()
	load_run()
	a.fresh(false)
	a.touch=true
	var ui=a.overlay
	var l=ui.layout
	a.set_panel("settings")
	await wait_for_panel()
	tap(L.CHANGE)
	await wait_for_panel()
	assert(a.panel=="layout" and not l.flipped)
	tap(L.SWAP)
	assert(l.flipped)
	var home=l.draft.duplicate()
	var grab=l.button(0)
	contact(0,grab)
	tap(L.APPLY)
	assert(a.panel=="layout")
	drag(0,l.button(3))
	assert(l.target==3 and l.draft[0].distance_to(home[3])<=18.)
	contact(0,grab,false)
	tap_point(l.button(1))
	tap_point(l.button(2))
	assert(l.draft[1].distance_to(home[2])<20.)
	contact(4,l.button(4))
	drag(4,Vector2(720,-319))
	contact(4,Vector2(720,-319),false)
	assert(L.legal(l.draft))
	var saved=l.draft.duplicate()
	tap(L.APPLY)
	assert(a.left_hand and a.pad_points==saved and a.panel=="settings")
	await wait_for_panel()
	tap(L.CHANGE)
	await wait_for_panel()
	tap(L.RESET)
	assert(not l.flipped and l.draft==home)
	tap(0)
	assert(a.left_hand and a.pad_points==saved)
	a.set_panel("")
	contact(2,Vector2(990,403))
	drag(2,Vector2(884,412))
	contact(5,ui.button_center(0))
	assert(a.stick_id==2 and a.stick.x<-.92 and a.down[0])
	drag(5,ui.button_center(0)-Vector2(0,134))
	assert(a.stick_id==2 and a.pending==1 and a.swipe_direction.y<-.9 and not a.down[0])
	contact(5,ui.button_center(0),false)
	contact(2,a.finger,false)
	edges(saved)
	a.queue_free()
	await create_timer(.4).timeout
	load_run()
	assert(a.left_hand and a.pad_points.size()==5)
	for k in 5:assert(a.pad_points[k].distance_to(saved[k])<.01)
	a.journal.cfg.set_value("play","pad_points",PackedVector2Array([Vector2.INF]))
	a.journal.cfg.save(a.TRACK)
	a.journal.load_file()
	assert(a.pad_points==home)
	a.set_panel("settings")
	a.choose(11)
	assert(a.pad_points==home and not a.left_hand)
	a.queue_free()
	await create_timer(.4).timeout
	print("Layout save, cancel, swaps, blocking extra taps, simultaneous controls, restore and recovery passed.")
	quit()
