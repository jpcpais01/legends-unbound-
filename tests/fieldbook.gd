extends "res://tests/pad.gd"

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.muted=true
	a.trigger(0)
	for i in 6:a._process(1./60.)
	var ui=a.overlay
	var field=ui.field
	var frozen=[a.time,a.swing,a.hero,a.hero_hp,a.arena.pacing.state]
	var before=[]
	for m in a.enemies:before.append([m.p,m.phase,m.hp])
	var prev=ui.book.angle
	a.set_panel("pause")
	await wait_for_panel()
	tap(1)
	await wait_for_panel()
	tap(15)
	await wait_for_panel()
	assert(a.panel=="field" and field.parent=="help")
	assert(field.frame.visible and field.frame.clip_contents)
	assert(field.scenes.get_size()==field.STAGE*Vector2(3,2))
	var s=field.actor
	for size in [Vector2(1280,720),Vector2(1560,720),Vector2(1280,960),Vector2(1920,720)]:
		a.bounds=size
		a.center=size*.5
		await wait_for_panel()
		var display=Rect2(Vector2.ZERO,size).grow(-19)
		assert(display.encloses(Rect2(field.origin(),field.SIZE)))
		for entry in ui.controls:
			assert(display.encloses(entry[0]) and entry[0].size.y>=54.)
			for other in ui.controls:
				if entry[1]!=other[1]:assert(not entry[0].intersects(other[0]))
	a.resized()
	await wait_for_panel()
	var count=0
	var envelope=Rect2(Vector2.ZERO,field.frame.size)
	for i in 10:
		tap(field.FIRST+i)
		assert(s.page==i)
		var heading=ui.book.angle
		var point=field.turn_area().get_center()
		contact(4,point)
		drag(4,point+Vector2(66,0))
		tap(0)
		contact(4,point,false)
		assert(a.panel=="field" and ui.book.angle==posmod(heading+3,16))
		var bar=field.ruler().get_center()
		contact(5,bar)
		drag(5,bar+Vector2(108.5,0))
		contact(5,bar,false)
		assert(s.hold and is_equal_approx(s.m.phase,.75))
		var motion=s.time
		a._process(.03)
		assert(s.time==motion)
		tap(field.PACE)
		tap(field.PLAY)
		a._process(.04)
		assert(is_equal_approx(s.time,motion+.016))
		tap(field.PACE)
		for j in 16:
			s.facing=j
			for k in 27:
				s.set_phase(k/26.)
				var raw=measure(s,i)
				var pose=s.transform*raw
				assert(envelope.encloses(pose),"Clipped specimen %d heading %d at %d, %s"%[i,j,k,pose])
				count+=1
		await process_frame
	tap(0)
	assert(ui.book.angle==prev and a.panel=="help" and not field.frame.visible and field.art==null)
	await wait_for_panel()
	tap(0)
	await wait_for_panel()
	tap(6)
	await wait_for_panel()
	tap(15)
	await wait_for_panel()
	assert(field.parent=="records")
	var was=ui.book.angle
	tap_button(JOY_BUTTON_RIGHT_SHOULDER)
	tap_button(JOY_BUTTON_X)
	assert(s.hold and ui.book.angle==posmod(was+1,16))
	tap_button(JOY_BUTTON_B)
	assert(a.panel=="records")
	a.set_panel("death")
	await wait_for_panel()
	tap(15)
	await wait_for_panel()
	assert(a.panel=="field" and field.parent=="death")
	a.toggle()
	assert(a.panel=="death")
	a.set_panel("")
	assert(frozen==[a.time,a.swing,a.hero,a.hero_hp,a.arena.pacing.state])
	for i in before.size():
		var m=a.enemies[i]
		assert(before[i]==[m.p,m.phase,m.hp])
	a._process(.02)
	assert(a.time>frozen[0] and a.swing>frozen[1])
	a.queue_free()
	await create_timer(.38).timeout
	print(count," framed poses, ten leaves, four screen sizes, rotation, reverse scrub, slow motion and resume.")
	quit()

func measure(s,i):
	var m=s.m
	var box=Rect2(m.p,Vector2.ZERO)
	if i==8:
		var rig=s.skate
		for v in rig.point:box=box.expand(v)
		assert(rig.stage.matrices==rig.frames and rig.shade.matrices==rig.frames)
		box=box.merge(Rect2(rig.floor_at+rig.shape.position*rig.scale,rig.shape.size*rig.scale))
	else:
		if m.has("harness"):
			var rig=m.harness
			var shape=rig.shape
			box=box.merge(Rect2(m.p+shape.position*rig.scale,shape.size*rig.scale))
			assert(rig.stage.matrices==rig.frames and rig.shade.matrices==rig.frames)
		if i==1 and s.missile!=null and s.missile.len>.0:
			var p=s.firebird.point(s.missile,s.missile.age)
			box=box.merge(Rect2(p-Vector2(24,22),Vector2(48,44)))
		if i==9:
			for h in s.crown.hinges(m):
				for leaf in h.leaves:box=box.merge(Rect2(leaf.tip-Vector2(9,9),Vector2(18,18)))
	return box
