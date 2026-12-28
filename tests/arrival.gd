extends SceneTree

var scene
var intro
var press=InputEventScreenTouch.new()
var key=InputEventKey.new()
var controller=InputEventJoypadButton.new()

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func start():
	intro=scene.instantiate()
	root.add_child(intro)
	intro.set_process(false)
	var picture=intro.picture
	for size in [Vector2(1280,720),Vector2(1544,720),Vector2(1808,720),Vector2(1280,960),Vector2(2560,720),Vector2(1280,1244)]:
		picture.arrange(size)
		for f in 4:
			picture.advance(.04,.0,false)
			assert(Rect2(Vector2(.25,.36),Vector2(.23,.41)).has_point(picture.door()))
			for plane in [.0,.21,.54,1.,1.94]:
				var image=Rect2(picture.offset(plane)+picture.ORIGIN*picture.zoom,
						picture.SKY.get_size()*picture.zoom)
				assert(image.encloses(Rect2(Vector2.ZERO,size)))
	intro.resized()
	intro._input(InputEventJoypadMotion.new())
	var release=InputEventScreenTouch.new()
	intro._input(release)
	assert(not intro.accepted and intro.picture.v.size()==180)
	intro._process(.01)
	assert(intro.requested)

func stream():
	for label in intro.LANDMARKS:
		assert(ResourceLoader.exists("res://art/"+label+".png"))
	var index=intro.INDEX
	var track=index.opening(0)
	assert(track.assets.size()==index.OPEN_COUNT)
	var steps=0
	for i in index.SHAPES.size():steps+=track.assets[i].parts.size()
	var cursor=.0
	var ticks=0
	while cursor<index.OPEN_COUNT:
		var progress=index.upload(track,0)
		ticks+=1
		assert(progress>cursor and progress<=index.OPEN_COUNT and ticks<=steps)
		cursor=progress
		# A visible cache entry always contains the entire model.
		for i in index.SHAPES.size():
			assert(index.FORGE._cache.has(index.SHAPES[i])==(i<floori(cursor)))
	assert(ticks==steps)
	for asset in track.assets:assert(asset==null)
	print(ticks," incremental uploads. No half-mounted geometry.")
	index.FORGE._cache.clear()

func wait_cover():
	var last=.0
	var deadline=Time.get_ticks_msec()+20000
	while not intro.warmed and Time.get_ticks_msec()<deadline:
		await process_frame
		intro._process(1./60.)
		assert(intro.picture.target>=last)
		last=intro.picture.target
	assert(intro.warmed and not intro.worker.is_started() and not intro.reader.is_started())
	assert(intro.courier.is_empty())
	var silk=intro.world.painter.fabric
	var index=intro.INDEX
	assert(index.FORGE._cache.size()==index.OPEN_COUNT)
	assert(intro.world.lumen.body.style==intro.world.lumen.FOX.FOX)
	var post=intro.world.post
	for i in post.COUNT:
		assert(post.residents[i].style==post.KEEPER.MARA+i)
		assert(post.pictures[i].style==post.residents[i].style and post.pictures[i]!=post.residents[i])
	assert(silk.set_up and silk.style==intro.picture.costume)
	assert(silk.hem.size()==2*(silk.RIBS+1))
	assert(intro.world.painter.book.stage.scarf.colorway==silk.style)
	var rig=intro.world.painter
	assert(is_same(rig.book.track,rig.gallery.track))
	assert(not is_same(rig.book.stage,rig.gallery.stage))
	assert(rig.book.track.joints.size()==rig.STRIDE*rig.INDEX.JOINTS*3)
	assert(rig.book.track.pins.size()==rig.STRIDE*rig.INDEX.MARKS)
	for stage in [rig.book.stage,rig.book.shade,rig.gallery.stage]:
		assert(stage.actor.mesh is ArrayMesh and stage.steel.mesh is ArrayMesh)
		assert(stage.choice==rig.weapon)
		assert(stage.palette.get_size()==Vector2(256,stage.FORGE.FULL))
	assert(intro.marks>intro.LANDMARKS.size()*.75)
	assert(intro.world.under_title and not intro.world.is_processing())
	assert(not intro.world.overlay.is_processing_input())
	assert(not intro.world.visible and not intro.world.overlay.visible)

func check_dress():
	var picture=intro.picture
	var source=JSON.parse_string(FileAccess.get_file_as_string("res://art/watch.json"))
	var threads={}
	var blades={}
	for slot in 6:
		for id in 3:
			picture.dress(source,id,slot)
			for sheet in [picture.courier,picture.hilt,picture.silk]:
				assert(sheet!=null and sheet.get_width()>0)
			threads[hash(picture.courier.get_image().get_data())]=true
			blades[hash(picture.hilt.get_image().get_data())]=true
			var shortest=INF
			var longest=.0
			for i in picture.v.size():
				var pose=picture.v[i]
				assert(picture.body.has_point(pose[0]))
				assert(picture.hand.has_point(pose[1]) and picture.body.has_point(pose[1]))
				assert(picture.hand.has_point(pose[2+id]))
				var distance:float=pose[1].distance_to(pose[2+id])
				var depth:float=source.poses[i][2+id][2]
				var extent:float=[79.,84.,81.][id]*2.23
				assert(absf(Vector2(distance,depth).length()-extent)<.02)
				shortest=minf(shortest,distance)
				longest=maxf(longest,distance)
			assert(longest-shortest>6.)
			for layer in [picture.courier,picture.hilt]:
				var image=layer.get_image()
				assert(image.get_format()==Image.FORMAT_RG8)
				assert(image.get_width()==2048 and image.get_height()<=2048)
				var table=image.get_data()
				var high=(image.get_height()-96)/8
				for f in picture.v.size():
					var used=0
					for i in 1024:
						var corner=table.decode_u16((f*1024+i)*2)
						assert((corner>>8)<high)
						if corner!=0:used+=1
					assert(used>14)
	assert(threads.size()==6 and blades.size()==3)
	picture.dress(source,0,0)

func pass_in(dt):
	var a=intro.world
	var start=a.hero
	for i in 152:
		intro._process(dt)
		assert(a.hero==start and not a.started and a.hero_hp==a.maximum())
		if intro.turn>=.702:assert(a.overlay.is_processing_input() and not a.under_title)
		if intro.cover==null:break
	assert(not a.under_title and a.is_processing() and a.overlay.is_processing_input())
	assert(a.visible and a.overlay.visible and not intro.is_processing_input())
	assert(intro.cover==null and intro.picture==null and intro.page==null)
	assert(a.touch_ids.is_empty() and a.swing<.0 and a.stick_id==-1 and a.dash==.0)
	a.set_process(false)

func run():
	var source=ProjectSettings.get_setting("application/run/main_scene")
	scene=load(source)
	assert(scene.resource_path=="res://Arrival.tscn")
	for key in ["starfins","regrowth","tide","squall","dispatch","canticle","deck","relief"]:
		assert(not ResourceLoader.has_cached("res://art/"+key+".png"),key+" slows first paint")
	intro=scene.instantiate()
	stream()
	intro.free()
	press.position=Vector2(1151,563)
	press.index=1
	press.pressed=true
	controller.device=2
	controller.pressed=true
	controller.button_index=JOY_BUTTON_START
	key.keycode=KEY_ENTER
	key.pressed=true
	# Keep the world resident for the second and third launch tests.
	# Exercise the complete disk load at least once.
	start()
	intro._input(press)
	assert(intro.accepted)
	await wait_cover()
	var pin=load(intro.GAME)
	assert(not intro.picture.returning and intro.picture.sword==0 and intro.picture.costume==0)
	check_dress()
	pass_in(1./90.)
	assert(intro.world.touch and intro.world.dispatch.kneel>.0)
	intro.world.cleared[0]=true
	intro.world.cleared[1]=true
	intro.world.checkpoint=1
	intro.world.muted=true
	intro.world.sword=2
	intro.world.costume=1
	intro.world.records.wreck=true
	intro.world.records.bellwater=true
	intro.world.save()
	intro.queue_free()
	await process_frame

	start()
	await wait_cover()
	assert(intro.picture.returning and intro.world.region==1 and intro.world.muted)
	assert(intro.picture.sword==2 and intro.picture.costume==1)
	assert(intro.world.painter.weapon==2 and intro.world.costume==1)
	var frames={}
	for j in 210:
		intro._process(1./60.)
		frames[intro.picture.stamp]=true
	assert(not intro.world.started and intro.picture.fill==1. and frames.size()==180)
	assert(intro.world.mix.elapsed>=3.4)
	intro._input(controller)
	pass_in(1./24.)
	assert(intro.world.controller.active and intro.world.dispatch.age<.0)
	assert(intro.world.panel=="" and intro.world.hero==intro.world.centers[1])
	intro.queue_free()
	await process_frame

	start()
	intro._input(key)
	await wait_cover()
	# The skill pressed on the uncovered page must arrive before the
	# last glint of the title has faded. The release follows into play.
	var live=intro.world
	while intro.turn<.75:intro._process(1./144.)
	assert(live.overlay.is_processing_input() and not live.under_title)
	# Input.parse_input_event expects window pixels, even on a headless
	# 64px display. Exercise the engine's viewport conversion as well.
	press.position=root.get_final_transform()*live.overlay.button_center(2)
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	intro._process(1./144.)
	assert(live.cast==2 and live.touch_ids.get(1,-1)==2 and intro.cover!=null, str([live.touch_ids,live.cast,live.panel,live.cooldown,live.touch,press.position]))
	while intro.cover!=null:intro._process(1./144.)
	live.set_process(false)
	press=press.duplicate()
	press.pressed=false
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	assert(live.touch_ids.is_empty() and not live.down.has(true))
	assert(pin.can_instantiate())
	intro.queue_free()
	await process_frame
	start()
	intro.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("ARRIVAL OK • threaded cold load, early touch, 6 aspect ratios, 18 cover combinations, equipped return, key and controller, interrupted load")
	quit()
