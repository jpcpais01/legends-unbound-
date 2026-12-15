extends RefCounted

const NONE = -10
const HOLD = .34
const SIZE = Vector2(356,138)
var pointer = NONE
var elapsed = 0.
var opened = false
var hover = -1
var feedback = 0.
var message = ""

func cancel():
	opened = false
	pointer = NONE
	hover = -1
	elapsed = 0.
	feedback = 0.

func center(a):
	return a.BUTTONS[3]+a.bottom_right

func popup(a):
	var at = center(a)
	var lo = a.top_left+Vector2.ONE*9.
	var hi = a.DESIGN_SIZE+a.bottom_right-SIZE-Vector2.ONE*9.
	var y = at.y-SIZE.y-54. if at.y>=lo.y+SIZE.y+54. else at.y+54.
	return Vector2(at.x-SIZE.x*.5,y).clamp(lo,hi).round()

func index_at(a,p):
	var local = p-popup(a)-Vector2(13,35)
	if not Rect2(0,0,330,66).has_point(local): return -1
	return int(local.x/66.)

func select(a,i):
	if i>=0:
		a.gear.selected_potion = i
		a.gear.save()
		a.sound.ui("select",1.+.04*i)
	cancel()
	a.queue_redraw()

func advance(a,dt):
	feedback = maxf(0.,feedback-dt)
	if pointer!=NONE and not opened:
		elapsed += dt
		if elapsed>=HOLD:
			opened = true
			a.potions.hint_shown = true
			# Consume the original touch without spending a bottle. No
			# queued attack or stale drag should fire under the chooser.
			a.touches.clear()
			a.buffered = -1
			a.stick_id = -10
			a.stick = Vector2.ZERO
			a.sound.ui("open",1.24,-10.)
	return opened

func input(a,e):
	if e is InputEventKey:
		if e.echo or not e.pressed: return opened
		if opened:
			if e.keycode==KEY_ESCAPE or e.keycode==KEY_Q: select(a,-1)
			elif e.keycode>=KEY_1 and e.keycode<=KEY_5: select(a,e.keycode-KEY_1)
			return true
		if e.keycode==KEY_Q:
			a.potions.drink(a)
			return true
		if e.keycode>=KEY_1 and e.keycode<=KEY_5:
			select(a,e.keycode-KEY_1)
			return true
		return false
	var mouse = e is InputEventMouseButton or e is InputEventMouseMotion
	if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag): return false
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return opened
	var id = -1 if mouse else e.index
	var p = e.position-a.extra
	var inside = p.distance_to(center(a))<a.RADII[3]+11.
	if e is InputEventScreenTouch and e.canceled:
		if pointer==id: cancel()
		return opened
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if opened and (pointer==id or pointer==NONE): hover = index_at(a,p)
		return opened or pointer==id
	if e.pressed:
		if opened:
			if pointer==NONE:
				if index_at(a,p)<0: select(a,-1)
				else:
					pointer = id
					hover = index_at(a,p)
			return true
		if not inside: return false
		if pointer==NONE:
			pointer = id
			elapsed = 0.
			feedback = 0.
		return true
	if pointer!=id: return opened
	pointer = NONE
	if opened:
		var i = index_at(a,p)
		# Lift over the original button to keep the picker up for a tap.
		# Drag directly to an icon and lift to switch in a single motion.
		if i>=0 or not inside: select(a,i)
	else:
		if inside: a.potions.drink(a)
	elapsed = 0.
	return true

func icon(a,p,i,size,opacity=1.):
	var extent = Vector2.ONE*size
	a.draw_texture_rect(a.potions.icons[i],Rect2((p-extent*.5).round(),extent),false,Color(1,1,1,opacity))

func badge(a,p,i):
	var amount = str(a.gear.potions[i])
	var w = 6.+amount.length()*4.
	var count_box = Rect2(p.x-w,p.y-9,w*2.,18)
	a.draw_rect(count_box,a.pause_menu.BASE)
	a.draw_rect(count_box,a.BRASS,false,1.)
	a.label(p,amount,14,a.CREAM if a.gear.potions[i] else Color("ff9f91"))

func button(a):
	var p = center(a)
	var v = a.potions
	var i = a.gear.selected_potion
	var held = pointer!=NONE or opened
	a.plate(p,9 if held else 7,28.)
	a.halo(p,v.TINT[i],25.,.23)
	icon(a,p-Vector2(0,2),i,37,1. if a.gear.potions[i] else .46)
	var progress = minf(1.,elapsed/HOLD) if held else v.cooldown/v.RECOVERY
	if progress>0.:
		a.draw_arc(p,28.,-PI*.5,TAU*progress-PI*.5,48,a.GOLD,2.,true)
	badge(a,p+Vector2(17,19),i)
	# Three studs on the rim hint at the hold gesture.
	for k in range(-1,2): a.draw_circle(p+Vector2(k*5,-27),1.6,a.HONEY)

# Keep the bottle's feedback clear of the player's saved controls, including
# layouts with the potion below the skill or across on the movement side.
func feedback_position(a,half):
	var lo = a.top_left+half
	var hi = a.DESIGN_SIZE+a.bottom_right-half
	var editor = a.touch_editor
	for offset in [Vector2(0,-55),Vector2(0,55),Vector2(-half.x-42,0),Vector2(half.x+42,0)]:
		var at = (center(a)+offset).clamp(lo,hi).round()
		var free = true
		for i in editor.positions.size():
			var p = editor.center(a,i)
			var radius = a.STICK_RADIUS if i==editor.STICK else a.control_radius(i)
			if p.distance_to(p.clamp(at-half,at+half))<radius+7.:
				free = false
				break
		if free and not Rect2(at-half,half*2).intersects(Rect2(235,463+a.bottom_left.y,490,77)):
			return at
	return Vector2(480,a.top_left.y+54)

func overlay(a):
	var v = a.potions
	var pos = a.top_left+Vector2(40,70)
	for i in range(1,5):
		if v.remaining[i]<=0.: continue
		a.plate(pos,7,17)
		icon(a,pos,i,22)
		a.draw_arc(pos,16.,-PI*.5,TAU*v.remaining[i]/v.DURATION[i]-PI*.5,36,v.TINT[i],2.,true)
		a.label(pos+Vector2(0,22),str(ceili(v.remaining[i]))+"s",13)
		pos.x += 40
	if feedback>0.:
		var width = a.font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20.
		var half = Vector2(ceilf(width*.5),14)
		var at = feedback_position(a,half)
		a.draw_rect(Rect2(at-half,half*2.),Color(a.pause_menu.BASE,.94))
		a.label(at,message,15,a.CREAM)
	if not opened: return
	a.draw_rect(Rect2(-a.extra,a.get_viewport_rect().size),Color("080b143e"))
	var origin = popup(a)
	var pick = a.gear.selected_potion
	var focus = hover if hover>=0 else pick
	a.panel(Rect2(origin,SIZE),a.pause_menu.BASE)
	a.label(origin+Vector2(178,21),v.NAMES[focus],18,a.CREAM,true)
	for side in [-1,1]: a.divider(origin+Vector2(178+side*125,21),24)
	for j in 5:
		var p = origin+Vector2(46+66*j,67)
		a.plate(p,7,26)
		if j==focus:
			a.halo(p,v.TINT[j],33.,.38)
			a.ring(p,28.,a.HONEY,1.8)
		if j==pick:
			var tick = p-Vector2(19,18)
			a.draw_circle(tick,8,a.pause_menu.BASE)
			a.pause_menu.stroke(a,tick,[-4,0,-1,3,5,-4],a.pause_menu.JADE,2.)
		icon(a,p-Vector2(1,1),j,37,1. if a.gear.potions[j] else .45)
		badge(a,p+Vector2(16,18),j)
	a.label(origin+Vector2(178,115),v.EFFECTS[focus],15,a.HONEY)
