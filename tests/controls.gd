extends "res://tests/pause.gd"

# Reuse the pause suite's real input events and screenshot helpers.
var editor

func command(rect):
	tap(rect.get_center()+Vector2(0,a.top_left.y))

func move_to(i,p):
	finger(editor.center(a,i),true)
	drag(p)
	finger(p,false)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.home_requested.connect(func(): pass)
	editor = a.touch_editor
	menu = a.pause_menu
	var defaults = editor.positions.duplicate()
	check(editor.valid(a,defaults) and defaults[2].x<defaults[3].x and defaults[2].y>defaults[3].y,"separate potion and cape targets")
	check(a.STICK_RADIUS>=65. and a.STICK.x>100 and a.STICK.y<440,"larger inset stick")
	await shot("default")
	tap(a.top_right+Vector2(921,45))
	await shot("pause")
	tap(menu.CONTROLS.get_center())
	check(a.screen=="controls","touch opens editor from pause")
	var before = [a.clock,a.hero,a.hp,a.cooldown.duplicate(),a.gear.potions.duplicate()]
	await shot("layout")
	finger(editor.center(a,4),true)
	drag(a.bottom_left+Vector2(204,281))
	finger(editor.center(a,1),true,5)
	drag(a.bottom_left+Vector2(110,406),5)
	finger(editor.SAVE.get_center()+Vector2(0,a.top_left.y),false,5)
	check(editor.dragging==4 and a.STICK==Vector2(204,281),"second finger cannot steal a drag")
	a._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(editor.dragging<0 and editor.positions==defaults,"focus loss cancels unfinished movement")
	move_to(2,editor.center(a,0))
	check(editor.positions==defaults,"overlapping controls snap back")
	move_to(4,Vector2(-800,1000))
	check(a.STICK==Vector2(105,435),"stick clamps to safe area")
	move_to(4,Vector2(205,460)+a.bottom_left)
	check(a.STICK.x==205 and a.STICK.y<390,"stick clears the objective banner")
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(a.screen=="pause" and editor.positions==defaults,"Android Back cancels without resuming")
	var profile = a.gear
	a.gear = profile.practice_copy()
	key(KEY_C)
	var expected = PackedVector2Array([Vector2(850,430),Vector2(732,398),Vector2(784,291),Vector2(895,301),Vector2(202,315)])
	for i in [3,2,1,0,4]:
		move_to(i,expected[i]+editor.anchor(a,expected[i]))
		check(editor.positions[i]==expected[i],"drag "+editor.NAMES[i])
	await shot("custom")
	check(before==[a.clock,a.hero,a.hp,a.cooldown,a.gear.potions],"editor freezes combat and consumes no supplies")
	command(editor.SAVE)
	var loaded = a.Gear.new()
	loaded.restore()
	check(a.screen=="pause" and loaded.touch_layout==expected and profile.touch_layout==expected,"test map layout saved to campaign")
	tap(menu.RESUME.get_center())
	var home = a.STICK+a.bottom_left
	var start = Vector2(525,195)
	finger(start,true)
	check(a.stick_center()==start and a.stick==Vector2.ZERO,"press anywhere starts neutral")
	finger(start+Vector2(70,0),true,4)
	drag(start+Vector2(110,0),4)
	check(a.stick_id==2 and a.stick==Vector2.ZERO,"second finger cannot move the stick")
	finger(start,false,4)
	drag(start+Vector2(a.STICK_TRAVEL*.5,0))
	check(a.stick==Vector2(.5,0),"partial travel walks")
	drag(start+Vector2(a.STICK_TRAVEL+38.,0))
	check(a.stick_center()==start+Vector2(38,0),"overtravel follows the finger")
	drag(start+Vector2(18,0))
	check(a.stick.x<0.,"reverse relative to the moving base")
	finger(start,false)
	check(a.stick_center()==home and a.stick==Vector2.ZERO,"release restores saved position")
	finger(start,true)
	var cancel = InputEventScreenTouch.new()
	cancel.index = 2
	cancel.position = start+a.extra
	cancel.canceled = true
	root.push_input(cancel,true)
	check(a.stick_id==-10 and a.stick_center()==home,"cancelled touch releases the floating base")
	finger(home,true)
	drag(home+Vector2(a.STICK_TRAVEL,0))
	finger(a.bottom_right+a.BUTTONS[0],true,5)
	check(a.stick==Vector2.RIGHT and a.touches.get(5)==0 and a.pending,"simultaneous movement and attack at new positions")
	await shot("active")
	finger(editor.center(a,0),false,5)
	finger(editor.center(a,4),false)
	finger(editor.center(a,3),true)
	check(a.potions.hud.pointer==2,"relocated potion receives the touch")
	finger(Vector2(480,260),false)
	key(KEY_P)
	key(KEY_C)
	command(editor.RESET)
	check(editor.positions==defaults,"reset previews original layout")
	command(editor.CANCEL)
	check(editor.positions==expected,"cancel restores previous save")
	key(KEY_C)
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = editor.center(a,1)+a.extra
	root.push_input(click,true)
	var motion = InputEventMouseMotion.new()
	motion.position = a.bottom_left+Vector2(78,458)+a.extra
	root.push_input(motion,true)
	click.pressed = false
	click.position = motion.position
	root.push_input(click,true)
	check(editor.dragging<0 and editor.positions[1]==Vector2(78,458),"mouse repositions skill on the opposite side")
	for size in [Vector2i(960,720),Vector2i(960,540),Vector2i(1320,540)]:
		root.size = size
		await process_frame
		await process_frame
		check(a.BUTTONS[1]+a.bottom_right==Vector2(78,458)+a.bottom_left and a.STICK==expected[4],"cross-hand drag stays anchored at "+str(size))
		await shot("edit-"+str(size.x)+"x"+str(size.y))
	command(editor.RESET)
	command(editor.SAVE)
	loaded.restore()
	check(loaded.touch_layout==defaults,"reset survives reload")
	a.gear.touch_layout[2] = Vector2.INF
	a.update_layout()
	check(editor.positions==defaults,"invalid saved positions fall back safely")
	a.queue_free()
	await create_timer(.25).timeout
	quit(failures)
