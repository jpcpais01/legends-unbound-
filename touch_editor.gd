extends RefCounted

# Attack, weapon art, cape, potion, stick. Store each center relative to
# its nearest bottom corner, even if a player switches hands.
const DEFAULTS = [Vector2(890,464),Vector2(786,473),Vector2(789,372),Vector2(884,353),Vector2(118,418)]
const NAMES = ["Attack","Skill","Cape","Potion","Move"]
const STICK = 4
const RESET = Rect2(503,22,126,50)
const CANCEL = Rect2(641,22,126,50)
const SAVE = Rect2(779,22,140,50)
var positions = PackedVector2Array(DEFAULTS)
var dragging = -1
var pointer = -10
var offset = Vector2.ZERO
var previous = Vector2.ZERO
var blocked = false

func anchor(a,p):
	return a.bottom_left if p.x<480. else a.bottom_right

func center(a,i):
	return positions[i]+anchor(a,positions[i])

func apply(a):
	a.STICK = center(a,STICK)-a.bottom_left
	for i in STICK:
		a.BUTTONS[i] = center(a,i)-a.bottom_right
	a.queue_redraw()

func radius(a,i):
	return a.STICK_HIT if i==STICK else a.RADII[i]+11.

func bounds(a,i):
	# The smallest safe viewport is 902 x 508. Leave space for the menu
	# shortcuts above and the player at the center, at every aspect ratio.
	var r = radius(a,i)
	return Rect2(r,122+r,380.-2.*r,418.-2.*r)

func constrain(a,i,p):
	var box = bounds(a,i)
	var left = p.x<480.
	var edge = Vector2(minf(p.x,960.-p.x),p.y).clamp(box.position,box.end)
	# Slide above the objective banner when dragging towards the middle.
	# Allow for the moving thumb cap and the ability cooldown rings.
	var visual = a.STICK_TRAVEL+24. if i==STICK else a.control_radius(i)+6.
	var gap = maxf(0.,206.-edge.x)
	if gap<visual:
		edge.y = minf(edge.y,floorf(466.-sqrt(visual*visual-gap*gap)))
	return edge if left else Vector2(960.-edge.x,edge.y)

func valid(a,layout):
	if layout.size()!=DEFAULTS.size(): return false
	for i in layout.size():
		var p = layout[i]
		if not p.is_finite() or p!=constrain(a,i,p): return false
		for j in i:
			if p.distance_to(layout[j])<radius(a,i)+radius(a,j): return false
	return true

func restore(a):
	dragging = -1
	blocked = false
	var saved = a.gear.touch_layout
	positions = saved.duplicate() if valid(a,saved) else PackedVector2Array(DEFAULTS)
	apply(a)

func resize(a):
	if a.screen=="controls":
		cancel_drag(a)
		apply(a)
	else:
		restore(a)

func cancel_drag(a):
	if dragging<0: return
	positions[dragging] = previous
	dragging = -1
	blocked = false
	apply(a)

func drag(a,p):
	var point = p+offset
	var local = point-anchor(a,point)
	positions[dragging] = constrain(a,dragging,local.round())
	blocked = not valid(a,positions)
	apply(a)

func save(a):
	a.gear.touch_layout = positions.duplicate()
	a.gear.save()
	a.change_screen("")

func reset(a):
	positions = PackedVector2Array(DEFAULTS)
	apply(a)
	a.sound.ui("select")

func input(a,e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_P]: a.change_screen("")
		elif dragging<0:
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER]: save(a)
			elif e.keycode==KEY_R: reset(a)
		return
	var mouse = e is InputEventMouseButton or e is InputEventMouseMotion
	if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag): return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return
	var id = -1 if mouse else e.index
	var p = e.position-a.extra
	if dragging>=0:
		if id!=pointer: return
		if e is InputEventScreenDrag or e is InputEventMouseMotion:
			drag(a,p)
		elif not e.pressed:
			if blocked or e.canceled: cancel_drag(a)
			else:
				dragging = -1
				a.queue_redraw()
		return
	if e is InputEventScreenDrag or e is InputEventMouseMotion or not e.pressed: return
	var header = p-Vector2(0,a.top_left.y)
	if SAVE.has_point(header): save(a)
	elif CANCEL.has_point(header): a.change_screen("")
	elif RESET.has_point(header): reset(a)
	else:
		for i in positions.size():
			var delta = center(a,i)-p
			if delta.length()<radius(a,i):
				dragging = i
				pointer = id
				offset = delta
				previous = positions[i]
				a.queue_redraw()
				return

func draw(a):
	var menu = a.pause_menu
	a.draw_rect(Rect2(-a.extra,a.get_viewport_rect().size),Color("040916a8"))
	a.draw_at(Vector2(0,a.top_left.y))
	a.draw_rect(Rect2(-a.extra.x,-a.extra.y-a.top_left.y,960.+2.*a.extra.x,93.+a.extra.y+a.top_left.y),menu.BASE)
	a.draw_line(Vector2(-a.extra.x,93),Vector2(960+a.extra.x,93),a.BRASS)
	var heading = "Touch controls" if dragging<0 else NAMES[dragging]+" position"
	menu.left(a,45,33,heading,23,menu.PAPER,true)
	var hint = "Drag buttons or the resting stick."
	if dragging>=0:
		hint = "Keep the touch circles apart." if not blocked else "Touch circles overlap. Release to undo."
	menu.left(a,45,61,hint,16,Color("ffaf86") if blocked else menu.SOFT)
	menu.button(a,RESET,"Reset",false,false)
	menu.button(a,CANCEL,"Cancel",false,false)
	menu.button(a,SAVE,"Save",true,false)
	a.draw_at(Vector2.ZERO)
	# Draw the actual hit targets only during a drag. A button can look
	# clear while still stealing a touch from its neighbor.
	if dragging>=0:
		for i in positions.size():
			var p = center(a,i)
			var r = radius(a,i)
			var moving = i==dragging
			var overlap = blocked if moving else p.distance_to(center(a,dragging))<r+radius(a,dragging)
			var ink = Color("ffaf86") if overlap else (menu.JADE if moving else menu.SOFT)
			a.draw_circle(p,r,Color(ink,.13 if moving else .04))
			a.ring(p,r,Color(ink,1. if moving or overlap else .5),1.5)
	a.draw_controls()
	if dragging>=0: return
	for i in positions.size():
		var p = center(a,i)
		var r = a.STICK_RADIUS if i==STICK else a.control_radius(i)
		a.label(p+Vector2(0,r+13.),NAMES[i],15,menu.PAPER)
