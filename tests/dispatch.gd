extends SceneTree

var a
var returns=0
var early=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func touch(k:int,down:bool):
	var press=InputEventScreenTouch.new()
	press.pressed=down
	press.index=1
	press.position=a.overlay.button_center(k)
	a.overlay._input(press)

func test_reach(hz:float,calm:bool):
	a.calm=calm
	a.restart()
	a.dispatch.begin()
	var d=a.dispatch
	var ticks=0
	var center=a.hero
	var views={}
	var still=0
	while d.age>=.0:
		ticks+=1
		assert(ticks<751)
		if ticks%9==1:a._process(1./hz)
		else:a.play_tick(1./hz)
		assert(a.hero==center and not a.started and a.hero_hp==a.maximum())
		if calm:assert(a.camera==a.hero+a.camera_bias())
		assert(d.frame>=0 and d.frame<72 and d.pin.is_finite())
		for m in a.enemies:
			if m.room!=0:continue
			if d.age>1. and d.age<2.1:assert(d.sleepy(m)>.999)
			if d.age<.0 or d.age>3.41:assert(d.sleepy(m)==.0)
			assert(m.harness.frames.size()>=69 and m.harness.shape.has_area() and m.head_box.has_area())
		if d.age>1.99 and d.age<2.07:
			var id=a.hero_key()
			assert(id%a.painter.STRIDE>=a.painter.GREETING)
			var row=(id%a.painter.STRIDE)*a.painter.INDEX.MARKS+4
			var finger=a.painter.book.track.pins[row]
			var look=a.painter.BOOK.bearing(a.face)
			var p=center+Vector2(finger.x*look.x-finger.y*look.y,(finger.x*look.y+finger.y*look.x)*.695-finger.z)
			assert(d.pin.distance_to(p-Vector2(0,8))<.01)
			still+=1
		views[d.frame]=true
		returns+=1
	assert(still>0 and views.size()>=mini(floori(1.63*hz),71))
	assert(a.face.is_equal_approx(Vector2.from_angle(PI/8.)) and d.rest==.0 and d.kneel==.0)

func interrupt(i:int,age:float):
	a.restart()
	a.dispatch.begin()
	a.dispatch.advance(age)
	a._process(.0)
	var dt=1./60.
	var count=a.potions
	touch(4,true)
	touch(4,false)
	a._process(dt)
	assert(not a.started and a.potions==count)
	if i<4:
		touch(i,true)
		touch(i,false)
	else:
		var e=InputEventScreenTouch.new()
		e.pressed=true
		e.position=Vector2(183.,432.)
		e.index=0
		a.overlay._input(e)
		var drag=InputEventScreenDrag.new()
		drag.position=e.position+Vector2(71.,-11.)
		drag.index=0
		a.overlay._input(drag)
	a._process(dt)
	assert(a.started and a.dispatch.age<.0 and a.dispatch.kneel==.0)
	if i in [0,2,3]:
		var expected=a.centers[0].direction_to(a.enemies[0].p)
		assert(a.enemies[0].boss and a.face.dot(expected)>.995,str([age,i,a.face,expected]))
	if i==0:assert(a.swing>.0 and a.face.x>.2,str([a.swing,a.face]))
	if i==1:assert(a.dash>.0)
	if i in [2,3]:assert(a.cast==i and a.face.x>.2)
	if i==4:assert(a.velocity.x>5.)
	for frame in 19:a._process(dt)
	assert(a.dispatch.rest==.0)
	assert(a.hero_hp==a.maximum())
	early+=1

func pick_caster(age:float):
	a.restart()
	a.dispatch.begin()
	a.dispatch.advance(age)
	a._process(.0)
	var caster=a.enemies[2]
	assert(caster.kind==a.TACTICS.CASTER)
	var direction=a.hero.direction_to(caster.p)
	var press=InputEventScreenTouch.new()
	press.position=a.position+caster.p-Vector2(0,43.)
	press.index=1
	press.pressed=true
	a.overlay._input(press)
	press.pressed=false
	a.overlay._input(press)
	a._process(1./60.)
	assert(a.dispatch.age<.0 and a.swing>.0 and a.face.dot(direction)>.995,str([age,a.face,direction]))

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	for hz in [24.,30.,48.,60.,90.,120.,144.]:
		for calm in [false,true]:test_reach(hz,calm)
		await process_frame
	a.calm=false
	for age in [.62,.81,1.31,1.67,1.79,1.988,2.24,2.49,2.92,3.124,3.48]:
		for i in 5:interrupt(i,age)
		pick_caster(age)
		await process_frame
	a.restart()
	a.dispatch.begin()
	a._process(.062)
	var t=a.dispatch.age
	a.set_panel("pause")
	for j in 17:a._process(.035)
	assert(t==a.dispatch.age)
	a.choose(0)
	a._process(.04)
	assert(t<a.dispatch.age)
	a.cleared[0]=true
	a.restart()
	a.dispatch.begin()
	assert(a.dispatch.age<.0)
	assert(early==55)
	print(returns," opening frames with planted feet and a sealed letter on the glove. ",early," uninterrupted first actions and 11 explicit caster selections.")
	a.queue_free()
	await create_timer(.39).timeout
	quit()
