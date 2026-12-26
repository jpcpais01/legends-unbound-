extends "res://tests/controls.gd"

func start_frame():
	a.restart()
	a.enemies.clear()
	a.started=true
	a.active[0]=true
	a.touch=false
	a.overlay.dock_pos=Vector2(640,720)
	# Exercise substantial camera lead, far off the viewport centre.
	a.position=Vector2(556,441)
	a.muted=true
	a.potions=3

func click(point):
	a.overlay.press(point,-2,false)
	a.overlay.release(-2)

func advance(n,dt):
	for t in n:a.update_hero(dt)

func run():
	load_run()
	a.fresh(false)
	for i in 16:
		var dir=Vector2.from_angle(PI*i/8.)
		start_frame()
		# A quick tap can be released before its first physics frame.
		click(a.position+a.hero-Vector2(0,51)+dir*151.)
		a.update_hero(.01)
		assert(a.face.dot(dir)>.999 and a.swing>.0)
		start_frame()
		var victim=a.spawn(0,0,dir*158.)
		a.spawn(0,0,-dir*70.)
		a.spawn(0,0,dir.rotated(2.33)*94.)
		a.face=-dir
		var point=a.position+victim.p-Vector2(0,47.)
		assert(is_same(a.orders.under(point),victim))
		click(point)
		a.update_hero(.012)
		assert(is_same(a.orders.pointed,null) and victim.focused and a.face.dot(dir)>.999)
		# Turning the pointer during a spell only affects the next action.
		start_frame()
		a.face=dir
		a.trigger(2)
		a.update_hero(.01)
		click(a.position+a.hero-Vector2(0,51)-dir*126.)
		advance(8,.016)
		assert(a.shots.size()==5 and a.face.dot(dir)>.999)
		assert(a.shots[2].v.normalized().dot(dir)>.999)
		advance(8,.016)
		assert(a.swing>0 and a.face.dot(dir)<-.999)
		start_frame()
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_RIGHT
		event.pressed=true
		event.position=a.position-Vector2(0,51.)+dir*94.
		a.overlay._input(event)
		a.update_hero(.011)
		assert(a.dash>0. and a.dodge.dot(dir)>.999)
		start_frame()
		contact(4,Vector2(864,351))
		drag(4,Vector2(864,351)+dir*98.)
		a.update_hero(.012)
		assert(not a.active_mouse and not a.down[0] and a.dodge.dot(dir)>.999)
		advance(21,.016)
		assert(a.dash<=.0 and a.swing<.0)
		contact(4,Vector2(864,351),false)
	for hz in [24.,30.,60.,90.,120.,144.]:
		start_frame()
		var dt=1./hz
		a.trigger(0)
		advance(maxi(1,int(hz*.09)),dt)
		a.trigger(0)
		a.trigger(4) # Full health. This must not steal the backhand.
		advance(int(.46*hz),dt)
		assert(a.combo==1 and a.swing>=.0 and a.potions==3,str([hz,a.combo,a.swing,a.potions]))
		advance(int(.73*hz),dt)
		assert(a.combo==1 and a.swing<.0 and a.pending<0)
		start_frame()
		a.hero_hp=83.
		a.trigger(2)
		a.trigger(4)
		a.update_hero(dt)
		assert(a.cast==2 and a.potions==2)
		start_frame()
		a.energy=a.COST[3]
		a.trigger(3)
		a.update_hero(dt)
		a.trigger(1)
		a.update_hero(dt)
		assert(a.dash>.0 and not a.cast and a.cooldown[3]==.0)
		assert(a.energy>=a.COST[3]-a.COST[1])
		start_frame()
		a.energy=14.
		a.trigger(0)
		a.trigger(3)
		a.update_hero(dt)
		assert(a.swing>=.0 and not a.cast)
		start_frame()
		a.trigger(0)
		a.trigger(3)
		a.trigger(1)
		a.update_hero(dt)
		assert(a.dash>.0 and a.pending<0)
		a.trigger(3)
		a.set_panel("pause")
		a.toggle()
		advance(int(.65*hz),dt)
		assert(a.pending<0 and a.swing<0 and not a.cast)
	print("Precise taps, aim, swipes and locked casts at 16 angles. Follow-ups, interruptions and refunds at 24–144 Hz.")
	a.queue_free()
	await create_timer(.37).timeout
	quit()
