extends "res://tests/pad.gd"

const INDEX=preload("res://frame_index.gd")
var studies=0

func loaded():
	var limit=Time.get_ticks_msec()+20000
	while a.armory.loading>=0 and Time.get_ticks_msec()<limit:
		a._process(.016)
		await process_frame
	await wait_for_panel()
	assert(a.armory.loading<0 and a.armory.failure<0)
	assert(a.armory.demo and a.armory.demo.weapon==a.armory.selector)

func study(index:int):
	var hall=a.armory
	var paper=a.overlay
	var width=hall.SCALE
	for i in 16:
		paper.book.angle=i
		hall.elapsed=.0
		var strokes=[false,false,false,false]
		for k in 164:
			hall.refresh(1./41.)
			assert(hall.orientation==i and hall.pose/hall.demo.STRIDE==hall.demo._row(hall.facing)/hall.demo.STRIDE)
			assert(hall.plate.bearing(hall.facing).is_equal_approx(Vector2.from_angle(i*PI/8.)))
			var model=hall.plate.stage
			assert(model.choice==index)
			assert(hall.plate.track.slot==index)
			assert(model!=a.painter.book.stage)
			assert(model!=a.painter.gallery.stage)
			if hall.moving:
				var viewed=hall.demo.cut_key(hall.facing,hall.swing,hall.stroke,-1,hall.swing>=hall.demo.LINK_START)
				assert(hall.plate.sight.slice(0,10)==viewed.slice(0,10))
				if hall.course:
					var item=hall.course[-1]
					assert(item[0]==Vector2(viewed[0],viewed[1]) and item[1]==Vector2(viewed[2],viewed[3]))
			var bounds=model.extent
			assert(width*bounds.end.y+hall.FOOT<205. and width*bounds.position.y+hall.FOOT>-184.,
				str([i,index,hall.pose,bounds]))
			if hall.moving:
				strokes[hall.stroke]=true
				hall.silk.layout(a,hall.course,index,hall.stroke,hall.swing,.0,hall.demo.hood(hall.pose),true)
				for point in hall.silk.path_points:assert(point.is_finite())
			studies+=1
		assert(strokes.all(func(bit):return bit))
		if i%4==0:await process_frame

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.muted=true
	a.started=true
	a.cleared[0]=true
	a.checkpoint=0
	a.save()
	a.loot_count=49
	a.hero_hp=183.
	var ui=a.overlay
	var hall=a.armory
	a.set_panel("pause")
	await wait_for_panel()
	tap(14)
	await loaded()
	assert(a.panel=="armory" and hall.selector==0)
	assert(hall.owns(0) and not hall.owns(1) and not hall.owns(2))
	var pos=ui.book.turn_area().get_center()
	contact(4,pos)
	drag(4,pos+Vector2(66,0))
	contact(4,pos,false)
	assert(ui.book.angle==5)
	await study(0)
	tap(81)
	hall.equip()
	assert(not hall.want_equip and a.sword==0)
	var storage=a.painter.book
	await loaded()
	assert(not ui.controls.any(func(item):return item[1]==hall.EQUIP))
	await study(1)
	a.records.bellwater=true
	await wait_for_panel()
	tap(83)
	assert(a.painter.weapon==1 and a.sword==1 and hall.ready.is_empty())
	assert(a.painter.book!=storage and ui.book.likeness==a.painter.gallery)
	assert(a.painter.frames.size()==16*INDEX.CELL_COUNT and a.painter.book.shade.choice==1)
	storage=null
	assert(is_same(a.painter.gallery.track,a.painter.book.track))
	assert(INDEX.preferred()==1)
	a.records.wreck=true
	# Browse quickly, supersede an order in flight and return to the
	# loaded sword. A late worker must not replace the selected blade.
	hall.choose(80)
	hall.choose(83)
	assert(hall.want_equip)
	hall.choose(81)
	assert(not hall.want_equip and hall.demo and hall.demo.weapon==1)
	await loaded()
	assert(a.painter.weapon==1 and a.sword==1)
	tap_button(JOY_BUTTON_RIGHT_SHOULDER)
	await wait_for_panel()
	assert(ui.key_focus==81)
	tap_button(JOY_BUTTON_DPAD_RIGHT)
	assert(hall.selector==2)
	await loaded()
	await study(2)
	tap_button(JOY_BUTTON_B)
	await wait_for_panel()
	assert(a.panel=="pause" and hall.plate==null and not hall.demo)
	assert(hall.preview.is_empty())
	a.toggle()
	a.hero=Vector2.ZERO
	a.enemies.clear()
	a.face=Vector2.RIGHT
	assert(a.action(0))
	a.update_hero(.082)
	var swing=a.swing
	var left=a.cooldown[0]
	var key=a.hero_key()
	a.set_panel("armory")
	await wait_for_panel()
	hall.choose(82)
	hall.equip()
	assert(hall.want_equip)
	await loaded()
	assert(a.sword==2 and hall.equipped()==1 and not hall.ready.is_empty())
	assert(a.cooldown[0]==left and a.swing==swing and a.hero_key()==key)
	assert(a.loot_count==49 and a.hero_hp==183.)
	a.toggle()
	a.toggle()
	for i in 60:
		a.update_hero(1./60.)
		if a.swing>=.0:assert(hall.equipped()==1)
	assert(a.sword==2 and hall.equipped()==2 and hall.ready.is_empty() and not a.blade_path)
	assert(INDEX.preferred()==2)
	a.queue_free()
	await create_timer(.14).timeout
	load_run()
	assert(a.loot_count==0 and a.sword==2 and a.painter.weapon==2)
	a.fresh(false)
	assert(a.painter.weapon==2 and a.armory.owns(2) and a.armory.owns(1))
	var cfg=ConfigFile.new()
	assert(cfg.load(a.TRACK)==OK)
	for corrupt in [0,-5,13,1.5,"storm",true,1,2,null]:
		cfg.set_value("play","sword",corrupt)
		cfg.set_value("play","records",{})
		assert(cfg.save(a.TRACK)==OK)
		assert(INDEX.preferred()==0)
	assert(INDEX.decode(-5).is_empty() and INDEX.decode(3).is_empty())
	print(studies," armory poses, 3 blades, locks, controller, superseded loads, deferred equip, checkpoint and reload passed.")
	a.queue_free()
	await create_timer(.4).timeout
	quit()
