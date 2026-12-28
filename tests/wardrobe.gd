extends "res://tests/pad.gd"

func run():
	load_run()
	a.muted=true
	a.started=true
	a.cleared[0]=true
	a.checkpoint=2
	a.save()
	a.hero_hp=21
	a.loot_count=19
	a.touch=true
	a.set_panel("pause")
	await wait_for_panel()
	tap(13)
	await wait_for_panel()
	var loom=a.wardrobe
	assert(a.panel=="wardrobe" and loom.preview==a.costume and a.costume==0)
	var ui=a.overlay
	var swatches=preload("res://art/swatches.png").get_image()
	assert(swatches.get_size().y==loom.NAMES.size()+1)
	var ghost=loom.NAMES.size()
	for cell in swatches.get_width():assert(swatches.get_pixel(cell,ghost).a==(.0 if cell==0 else 1.))
	assert(swatches.get_pixel(27,ghost).r>swatches.get_pixel(27,ghost).g)
	for i in loom.NAMES.size():
		var id=loom.FIRST+i
		tap(id)
		await wait_for_panel()
		assert(loom.preview==i and a.costume==0)
		assert(ui.material.get_shader_parameter("costume")==i)
		assert(ui.book.actor.costume==i and a.painter.costume==0)
		var stage=ui.book.likeness.stage
		var shade=ui.book.likeness.shade
		assert(stage.outfit==i and shade.outfit==i)
		assert(stage.crest.mesh==stage.FORGE.load_models(stage.FORGE.RAIMENT).mesh[i+1])
		assert(shade.crest.mesh==stage.crest.mesh and stage.crest.mesh!=stage.actor.mesh)
		assert(a.painter.book.stage.outfit==0)
		assert(a.pond.mirror.material.get_shader_parameter("costume")==0)
		assert(a.material.get_shader_parameter("costume")==0)
		assert(a.painter.SILK[i].get_size()==Vector2(152,32))
		assert(a.BLADES[i].get_size()==Vector2(384,384))
		assert(not ui.controls.any(func(row):return row[1]==loom.WEAR))
		a.choose(loom.WEAR)
		assert(a.costume==0)
		for cell in swatches.get_width():assert(swatches.get_pixel(cell,i).a==(.0 if cell==0 else 1.))
		tap_point(ui.book.turn_area().get_center())
	var angle=ui.book.angle
	tap_button(JOY_BUTTON_RIGHT_SHOULDER)
	assert(ui.book.angle==(angle+1)%16)
	tap_button(JOY_BUTTON_LEFT_SHOULDER)
	assert(ui.book.angle==angle)
	tap(0)
	await wait_for_panel()
	assert(ui.material.get_shader_parameter("costume")==0)
	a.records.bellwater=true
	a.records.wreck=true
	a.records.rescued=3
	a.records.wins=1
	for wrong in [1021,1024,-1,1023.,true,"1023"]:
		a.records.practice=wrong
		assert(not loom.owns(5))
	a.records.practice=1023
	tap(13)
	await wait_for_panel()
	for i in [3,0,2,4,5,1]:
		tap(loom.FIRST+i)
		await wait_for_panel()
		tap(loom.WEAR)
		assert(a.costume==i and a.painter.costume==i and ui.book.actor.costume==i)
		assert(a.pond.mirror.material.get_shader_parameter("costume")==i)
		assert(a.material.get_shader_parameter("costume")==i)
		assert(a.hero_hp==21 and a.loot_count==19)
		await wait_for_panel()
	a.queue_free()
	await create_timer(.21).timeout
	load_run()
	assert(a.costume==1 and a.painter.costume==1)
	assert(a.checkpoint==2 and a.loot_count==0)
	a.fresh(false)
	for i in 6:assert(a.wardrobe.owns(i))
	assert(a.checkpoint==0 and a.painter.costume==1)
	a.costume=309
	a.wardrobe.apply()
	assert(a.costume==0)
	a.records.bellwater=false
	a.costume=1
	a.wardrobe.apply()
	assert(a.costume==0)
	print("Six costumes passed touch and controller previews, locked choices, ink and mirror synchronization, restarts and checkpoint isolation.")
	a.queue_free()
	await create_timer(.35).timeout
	quit()
