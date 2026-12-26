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
	assert(not intro.accepted and intro.picture.v.size()==32)
	intro._process(.01)
	assert(intro.requested)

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
	for layer in [intro.world.painter.book.pages,intro.world.painter.shadow,intro.world.painter.gallery.pages]:
		assert(layer.size()==16)
		for page in layer:assert(page is ImageTexture)
	assert(intro.world.under_title and not intro.world.is_processing())
	assert(not intro.world.overlay.is_processing_input())
	assert(not intro.world.visible and not intro.world.overlay.visible)

func pass_in(dt):
	var a=intro.world
	var start=a.hero
	for i in 152:
		intro._process(dt)
		assert(a.hero==start and not a.started and a.hero_hp==a.maximum())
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
	for key in ["beasts","regrowth","tide","squall","canticle","paving","relief"]:
		assert(not ResourceLoader.has_cached("res://art/"+key+".png"),key+" slows first paint")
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
	assert(not intro.picture.returning)
	pass_in(1./90.)
	assert(intro.world.touch)
	intro.world.cleared[0]=true
	intro.world.cleared[1]=true
	intro.world.checkpoint=1
	intro.world.muted=true
	intro.world.save()
	intro.queue_free()
	await process_frame

	start()
	await wait_cover()
	assert(intro.picture.returning and intro.world.region==1 and intro.world.muted)
	var frames={}
	for j in 70:
		intro._process(.05)
		frames[intro.picture.stamp]=true
	assert(not intro.world.started and intro.picture.fill==1. and frames.size()==32)
	assert(intro.world.mix.elapsed>=3.4)
	intro._input(controller)
	pass_in(1./24.)
	assert(intro.world.controller.active)
	assert(intro.world.panel=="" and intro.world.hero==intro.world.centers[1])
	intro.queue_free()
	await process_frame

	start()
	intro._input(key)
	await wait_cover()
	pass_in(1./144.)
	assert(pin.can_instantiate())
	intro.queue_free()
	await process_frame
	start()
	intro.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("ARRIVAL OK • threaded cold load, early touch, 6 aspect ratios, saved return, key and controller, interrupted load")
	quit()
