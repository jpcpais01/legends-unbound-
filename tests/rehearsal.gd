extends "res://tests/pad.gd"

var prepared:=0
var frame_count:=0
var ripostes:=0
var hub
var actor
var envelope=Rect2(0,0,504,418)

func capture():
	var state=[a.time,a.hero,a.hero_hp,a.face,a.swing,a.energy,a.counter,a.painter.book.stamp,
		a.loot_count,a.ascension,a.feats.duplicate(),a.enemies.size(),a.effects.size(),a.arena.pacing.state]
	for m in a.enemies:state.append([m.phase,m.hp,m.p,m.hit])
	return state

func fit(p):
	var z=actor.transform*p-Vector2(252,319)
	assert((z/Vector2(200,81)).length()<1.,str([actor.page,p,z]))

func check_frame():
	assert(actor.page==hub.page)
	var m=actor.rival
	var i=actor.page
	fit(m.p)
	fit(actor.hero)
	var box=Rect2(m.p,Vector2.ZERO)
	if i==8:
		var rig=actor.storm.ink
		for v in rig.point:box=box.expand(v)
		box=box.merge(Rect2(rig.floor_at+rig.shape.position*rig.scale,rig.shape.size*rig.scale))
	else:
		if m.has("harness"):
			var rig=m.harness
			box=box.merge(Rect2(m.p+rig.shape.position*rig.scale,rig.shape.size*rig.scale))
		if i==9:
			for h in actor.vows.crown.hinges(m):
				for leaf in h.leaves:box=box.merge(Rect2(leaf.tip-Vector2(9,9),Vector2(18,18)))
	var part:Rect2=actor.painter.book.stage.extent
	part.position+=actor.hero.round()
	box=box.merge(part)
	assert(envelope.encloses(actor.transform*box),str([i,actor.elapsed,actor.transform*box]))
	frame_count+=1

func play(i:int,rate:int,press:bool):
	hub.select(i)
	actor.pace_rate=.48 if rate==24 else 1.
	assert(actor.cut_hits.is_empty() and not actor.finish and not actor.achieved())
	var moment=(actor.band().x+actor.band().y)*.5
	var step=1./rate
	for j in 590:
		if actor.effort<.0 and actor.elapsed+step*actor.pace_rate*.5>=moment and press:
			if rate==24:tap_point(hub.turn_area().get_center())
			elif rate==60:tap_button(JOY_BUTTON_X)
			else:a.overlay.navigate(KEY_SPACE)
			assert(actor.effort>=.0)
		hub.refresh(step)
		if rate==60:check_frame()
		if actor.finish:
			if actor.can_answer():
				assert(actor.answer<.0)
				hub.attempt()
				assert(actor.answer>.0 and not actor.finish)
				continue
			break
	assert(actor.finish)
	assert(actor.achieved()==press,str([actor.sword,i,actor.effort,rate,actor.feats]))
	if press:
		assert(actor.feats.damage==0)
		if i not in [1,3]:
			assert(actor.connected(),str([actor.sword,i,rate,actor.effort,actor.answer,actor.rival.hp]))
			ripostes+=1
	else:assert(actor.feats.damage>0)
	prepared+=1

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.muted=true
	a.cleared[0]=true
	a.save()
	a.loot_count=19
	a.trigger(0)
	for i in 6:a._process(1./60.)
	hub=a.overlay.field
	a.set_panel("pause")
	await wait_for_panel()
	tap(1)
	await wait_for_panel()
	for id in 3:
		if id:
			a.painter.wear(a.armory.INDEX.decode(id))
			a.sword=id
		var frozen=capture()
		tap(15)
		await wait_for_panel()
		tap(hub.TRY)
		await wait_for_panel()
		assert(hub.practicing and not hub.actor.visible)
		actor=hub.duel
		assert(actor.sword==id)
		assert(is_same(actor.painter.frames,a.painter.frames))
		assert(not is_same(actor.painter.book,a.painter.book))
		assert(not is_same(actor.painter.fabric,a.painter.fabric))
		assert(actor.elapsed<.0)
		tap(hub.PLAY)
		assert(actor.elapsed>=.0 and actor.effort<.0)
		var hold=actor.pace_rate
		tap(hub.PACE)
		assert(actor.pace_rate!=hold)
		tap(hub.PACE)
		for i in 10:
			if not id:
				play(i,60,false)
				assert((hub.seals&(1<<i))==0)
			for fps in [24,60,144]:
				play(i,fps,true)
				assert(hub.seals&(1<<i))
			await process_frame
		assert(hub.seals==1023 and a.wardrobe.owns(5))
		tap(hub.TRY)
		await wait_for_panel()
		assert(not hub.practicing and hub.actor.visible)
		tap(0)
		await wait_for_panel()
		assert(a.panel=="help" and frozen==capture())
		assert(not is_instance_valid(actor))
	assert(a.journal.cfg.get_value("play","records").practice==1023)
	assert(a.journal.cfg.get_value("run","shards")==0)
	a.queue_free()
	await create_timer(.36).timeout
	print(prepared," practice exchanges, ",ripostes," counters and ",frame_count," paired poses. Live fight and save stayed intact.")
	quit()
