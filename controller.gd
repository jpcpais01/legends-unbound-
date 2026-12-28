extends RefCounted

# Button names follow the standard Godot mapping. A second attack on the
# right trigger lets the thumb stay on the aim stick for a full combo.
const LABELS=["X","A","RB","Y","LB"]
const BUTTONS={JOY_BUTTON_X:0,JOY_BUTTON_A:1,JOY_BUTTON_B:1,JOY_BUTTON_RIGHT_SHOULDER:2,
	JOY_BUTTON_Y:3,JOY_BUTTON_LEFT_SHOULDER:4}
const COMPASS={JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
	JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}
var a
var active=false
var device=-1
var left=Vector2.ZERO
var right=Vector2.ZERO
var keys={}
var roll=false
var shoot=false
var menu_axis=0
var repeat_in=.0
var from_touch=false

func _init(world):
	a=world

func release():
	left=Vector2.ZERO
	right=Vector2.ZERO
	roll=false
	shoot=false
	keys.clear()
	menu_axis=0
	repeat_in=.0

func leave():
	if not active:return
	a.touch_feedback.stop()
	active=false
	a.touch=from_touch
	device=-1
	release()
	a.reset_input()

func take(id):
	if active and id==device:return
	a.touch_feedback.stop()
	if not active:from_touch=a.touch
	a.overlay.cancel_gestures()
	device=id
	active=true
	a.touch=false
	a.overlay.last_touch=false

func unplug(id):
	if active and id==device:
		leave()
		if a.started and a.panel=="":a.set_panel("pause")

func moving():
	var d=Vector2(int(keys.has(JOY_BUTTON_DPAD_RIGHT))-int(keys.has(JOY_BUTTON_DPAD_LEFT)),
		int(keys.has(JOY_BUTTON_DPAD_DOWN))-int(keys.has(JOY_BUTTON_DPAD_UP)))
	if d!=Vector2.ZERO:return d.normalized()
	var length=left.length()
	if length<.19:return Vector2.ZERO
	var strength=clampf((length-.19)/.762,.0,1.)
	return left.normalized()*strength

func pointing():
	return right.normalized() if right.length_squared()>.14 else Vector2.ZERO

func attack():
	return shoot or keys.has(JOY_BUTTON_X)

func on_button(e):
	var k=e.button_index
	if not e.pressed:
		if e.device==device:keys.erase(k)
		return
	if k not in BUTTONS and k not in COMPASS and k not in [JOY_BUTTON_START,JOY_BUTTON_BACK]:return
	take(e.device)
	if keys.has(k):return
	keys[k]=true
	if k==JOY_BUTTON_START:
		a.toggle()
	elif k==JOY_BUTTON_BACK:
		if a.panel=="":a.set_panel("map")
		elif a.panel=="map":a.toggle()
		elif a.panel=="pause":a.set_panel("map")
	elif a.panel!="":
		if a.click_lock>.0:return
		if k==JOY_BUTTON_B:a.toggle()
		elif k==JOY_BUTTON_A:a.overlay.navigate(KEY_ENTER)
		elif k in COMPASS:a.overlay.navigate(COMPASS[k])
		elif a.panel in ["field","armory"] and k==JOY_BUTTON_X:a.overlay.navigate(KEY_X)
		elif a.panel=="armory" and k==JOY_BUTTON_Y:a.overlay.navigate(KEY_Y)
		elif (a.panel=="field" or a.overlay.book.can_turn()) and k in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			a.overlay.navigate(KEY_A if k==JOY_BUTTON_LEFT_SHOULDER else KEY_D)
		elif k==JOY_BUTTON_RIGHT_SHOULDER:a.overlay.navigate(KEY_TAB)
		elif k==JOY_BUTTON_LEFT_SHOULDER:a.overlay.navigate(KEY_TAB,true)
	elif k in BUTTONS:a.trigger(BUTTONS[k])

func on_axis(e):
	var axis=e.axis
	var v=e.axis_value
	if not active or device!=e.device:
		if absf(v)<.31:return
		take(e.device)
	if a.panel!="":
		if axis==JOY_AXIS_RIGHT_X:right.x=v
		if axis==JOY_AXIS_RIGHT_Y:right.y=v
		if axis==JOY_AXIS_LEFT_X:left.x=v
		if axis==JOY_AXIS_LEFT_Y:left.y=v
		if axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:return
		if left.length()<.39:
			menu_axis=0
		elif left.length()>.61 and menu_axis==0 and a.click_lock<=.0:
			if absf(left.x)>absf(left.y):menu_axis=KEY_LEFT if left.x<0 else KEY_RIGHT
			else:menu_axis=KEY_UP if left.y<0 else KEY_DOWN
			a.overlay.navigate(menu_axis)
			repeat_in=.39
		return
	match axis:
		JOY_AXIS_LEFT_X:left.x=v
		JOY_AXIS_LEFT_Y:left.y=v
		JOY_AXIS_RIGHT_X:right.x=v
		JOY_AXIS_RIGHT_Y:right.y=v
		JOY_AXIS_TRIGGER_RIGHT:
			if v>.52 and not shoot:
				shoot=true
				a.trigger(0)
			if v<.29:shoot=false
		JOY_AXIS_TRIGGER_LEFT:
			if v>.52 and not roll:
				roll=true
				a.trigger(1)
			if v<.29:roll=false

func tick(dt):
	if right!=Vector2.ZERO:a.overlay.book.steer(right,dt)
	if menu_axis!=0 and a.panel!="":
		repeat_in-=dt
		if repeat_in<=.0:
			a.overlay.navigate(menu_axis)
			repeat_in=.14
