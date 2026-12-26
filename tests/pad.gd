extends "res://tests/atlas.gd"

func axis(i,v):
	var e=InputEventJoypadMotion.new()
	e.device=2
	e.axis=i
	e.axis_value=v
	a.overlay._input(e)

func push(i,on):
	var e=InputEventJoypadButton.new()
	e.device=2
	e.button_index=i
	e.pressed=on
	a.overlay._input(e)

func tap_button(i):
	push(i,true)
	push(i,false)

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.muted=true
	var pad=a.controller
	var ui=a.overlay
	axis(JOY_AXIS_LEFT_X,-.09)
	assert(a.touch and not pad.active)
	axis(JOY_AXIS_LEFT_X,-.68)
	axis(JOY_AXIS_LEFT_Y,.46)
	assert(pad.active and not a.touch)
	a._process(.05)
	assert(a.walk.x<-.5 and a.walk.y>.34 and a.walk.length()<.87)
	axis(JOY_AXIS_LEFT_X,.0)
	axis(JOY_AXIS_LEFT_Y,.0)
	axis(JOY_AXIS_RIGHT_X,-.88)
	axis(JOY_AXIS_TRIGGER_RIGHT,.87)
	a._process(.01)
	assert(a.face.dot(Vector2.LEFT)>.99 and a.swing>0. and pad.attack())
	axis(JOY_AXIS_TRIGGER_RIGHT,.11)
	assert(not pad.attack())
	push(JOY_BUTTON_DPAD_UP,true)
	tap_button(JOY_BUTTON_A)
	a._process(.01)
	assert(a.dash>0. and a.face==Vector2.UP)
	push(JOY_BUTTON_DPAD_UP,false)
	tap_button(JOY_BUTTON_START)
	await wait_for_panel()
	assert(a.panel=="pause" and not pad.attack() and ui.key_focus==0)
	for id in [5,6,1]:
		tap_button(JOY_BUTTON_DPAD_DOWN)
		assert(ui.key_focus==id,str(ui.key_focus))
	tap_button(JOY_BUTTON_DPAD_RIGHT)
	assert(ui.key_focus==7)
	tap_button(JOY_BUTTON_A)
	await wait_for_panel()
	assert(a.panel=="settings" and ui.key_focus==60)
	tap_button(JOY_BUTTON_DPAD_LEFT)
	assert(is_equal_approx(a.music_level,.95))
	axis(JOY_AXIS_LEFT_Y,.9)
	axis(JOY_AXIS_LEFT_Y,.0)
	assert(ui.key_focus==61)
	tap_button(JOY_BUTTON_B)
	await wait_for_panel()
	assert(a.panel=="pause")
	tap_button(JOY_BUTTON_BACK)
	await wait_for_panel()
	assert(a.panel=="map" and ui.key_focus>=40)
	var picked=a.navigator.selected
	tap_button(JOY_BUTTON_RIGHT_SHOULDER)
	assert(a.navigator.selected!=picked)
	tap_button(JOY_BUTTON_B)
	await wait_for_panel()
	tap_button(JOY_BUTTON_START)
	assert(a.panel=="" and pad.moving()==Vector2.ZERO)
	a.restart()
	for key in [JOY_BUTTON_Y,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_X]:
		a.restart()
		a.hero_hp=190.
		tap_button(key)
		var k=pad.BUTTONS[key]
		assert(a.pending==k)
		a._process(.01)
		assert(a.cooldown[k]>.0)
	# Removing another pad does not interrupt this player's game.
	push(JOY_BUTTON_X,true)
	a._on_connection(1,false)
	assert(a.panel=="" and pad.attack())
	a._on_connection(2,false)
	assert(a.panel=="pause" and a.touch and not pad.active and not pad.attack())
	a.toggle()
	push(JOY_BUTTON_X,true)
	contact(4,Vector2(184,378))
	assert(not pad.active and a.touch and a.stick_id==4)
	contact(4,Vector2(184,378),false)
	print("Controller dead zones, two sticks, trigger, D-pad movement, all five actions, menu paths, disconnect and touch handoff passed.")
	a.queue_free()
	await create_timer(.4).timeout
	quit()
