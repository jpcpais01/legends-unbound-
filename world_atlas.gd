extends RefCounted

# Screen furniture stays at the menu scale. Only the landscape, its landmark
# anchors and the lights on it are transformed by the map camera.
const MAP = preload("res://art/world_atlas.png")
const AREAS = [4,5,0]
const NAMES = ["Starfall Strand","Rillhaven","The Dawnwild"]
const ROMAN = ["I","II","III"]
const POINTS = [Vector2(173,294),Vector2(473,214),Vector2(761,302)]
const LIGHTS = [Vector2(174,240),Vector2(473,192),Vector2(761,292)]
const LORE = [
	"Follow the golden swallow to the beacon.",
	"Follow the bells through the orchards to Water Abbey.",
	"Light both woodland shrines to awaken the Briar King."
]
# Pin the names to the features of the miniature, independent of the
# navigation grids of the individual regions.
const LANDMARKS = {
	"Beacon Hill":Vector2(174,191),
	"Starfall Priory":Vector2(169,130),
	"Pilgrim’s Beach":Vector2(126,269),
	"Gull Bridge":Vector2(251,285),
	"Windward Bay":Vector2(101,375),
	"Water Abbey":Vector2(473,111),
	"Bellfoundry":Vector2(371,126),
	"Cider Green":Vector2(316,241),
	"Reed Market":Vector2(573,199),
	"Willow Bridge":Vector2(515,309),
	"Monks’ Landing":Vector2(474,401),
	"Briar Court":Vector2(760,199),
	"Sunspire":Vector2(765,168),
	"Glassmere":Vector2(837,182),
	"Emberfall":Vector2(638,297),
	"Crownwood":Vector2(684,165),
	"Amber Ford":Vector2(861,301)
}
const ORIGIN = Vector2(480,270)
const EXTENT = Vector2(960,540)
const GOLD = Color("f5c46e")
const PAPER = Color("fff3d4")
const SHADE = Color("0d1929")
const INK = Color("070e1c")
const BRASS = Color("b18b5d")
const GREEN = Color("80e6b7")
const SILVER = Color("bac7d0")
const ZOOM_LIMIT = 2.4
enum ControlId { BACK = 3, PLUS, MINUS, RESET, TRAVEL, PAPER }

var selected := 0
var center := ORIGIN
var zoom := 1.
var held := -1
var pointer := -2
var start := Vector2.ZERO
var last := Vector2.ZERO
var moved := false
var second := -2
var pinch := Vector2.ZERO

func profile(h):
	return (h.gear.campaign if h.gear.campaign else h.gear).atlas_progress()

func open(h):
	selected = clampi(profile(h).chapter,0,2)
	center = ORIGIN
	zoom = 1.
	cancel()

func cancel():
	held = -1
	pointer = -2
	second = -2
	moved = false

func ui_scale(h):
	return minf(1.,minf(h.size.x/960.,h.size.y/540.))

func bounds(h):
	var size = h.size/ui_scale(h)
	return Rect2(ORIGIN-size*.5,size)

func layout(h):
	var sheet = bounds(h)
	var corner = sheet.position+sheet.size*.03
	var edge = sheet.end-sheet.size*.03
	return {
		ControlId.BACK:Rect2(corner,Vector2(110,46)),
		ControlId.PLUS:Rect2(edge.x-48,edge.y-104,48,48),
		ControlId.MINUS:Rect2(edge.x-48,edge.y-48,48,48),
		ControlId.RESET:Rect2(edge.x-68,corner.y,68,76),
		ControlId.TRAVEL:Rect2(660,edge.y-69,158,56),
		ControlId.PAPER:Rect2(126,edge.y-82,708,82)
	}

func minimum_zoom(h):
	var size = bounds(h).size
	return maxf(.74,maxf(size.x/1920.,size.y/1080.))

func limit_camera(h):
	zoom = clampf(zoom,minimum_zoom(h),ZOOM_LIMIT)
	var margin = (EXTENT-bounds(h).size*.5/zoom).max(Vector2.ZERO)
	center = center.clamp(ORIGIN-margin,ORIGIN+margin)

func rescale(h,factor,anchor):
	# Keep the world point under the fingers stationary while magnifying.
	var old = zoom
	zoom = clampf(zoom*factor,minimum_zoom(h),ZOOM_LIMIT)
	center += (anchor-ORIGIN)*(1./old-1./zoom)
	limit_camera(h)

func project(point):
	return ORIGIN+(point-center)*zoom

func plaque(i):
	return Rect2(project(POINTS[i])+Vector2(-94,17),Vector2(188,37))

func hit(h,p):
	var controls = layout(h)
	for button in controls:
		if controls[button].has_point(p): return button
	for i in AREAS.size():
		var marker = project(POINTS[i])
		if plaque(i).grow(5).has_point(p) or Rect2(marker-Vector2(45*zoom,93*zoom),Vector2(90,109)*zoom).has_point(p):
			return i
	return -1

func activate(h,button):
	if button==ControlId.BACK:
		cancel()
		return true
	if button==ControlId.TRAVEL:
		if h.can_visit(AREAS[selected]):
			cancel()
			h.visit_area(AREAS[selected])
		return false
	if button in [0,1,2]:
		selected = button
		var point = project(POINTS[button])
		if not Rect2(107,180,746,193).has_point(point):
			center = POINTS[button]-Vector2(0,20)/zoom
	elif button==ControlId.RESET:
		center = ORIGIN
		zoom = 1.
	elif button in [ControlId.PLUS,ControlId.MINUS]:
		rescale(h,1.3 if button==ControlId.PLUS else 1./1.3,ORIGIN)
	else:
		return false
	limit_camera(h)
	h.arena.sound.ui("select",1.,-11.)
	return false

func handle(h,e):
	if e is InputEventKey and e.pressed:
		if e.echo and e.keycode not in [KEY_A,KEY_D,KEY_W,KEY_S]: return false
		match e.keycode:
			KEY_ESCAPE: return activate(h,ControlId.BACK)
			KEY_ENTER,KEY_SPACE: return activate(h,ControlId.TRAVEL)
			KEY_TAB,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP:
				var previous = e.keycode in [KEY_LEFT,KEY_UP] or (e.keycode==KEY_TAB and e.shift_pressed)
				return activate(h,posmod(selected+(-1 if previous else 1),3))
			KEY_PLUS,KEY_EQUAL,KEY_KP_ADD: return activate(h,ControlId.PLUS)
			KEY_MINUS,KEY_KP_SUBTRACT: return activate(h,ControlId.MINUS)
			KEY_HOME,KEY_0: return activate(h,ControlId.RESET)
			KEY_A: center.x -= 36./zoom
			KEY_D: center.x += 36./zoom
			KEY_W: center.y -= 36./zoom
			KEY_S: center.y += 36./zoom
		limit_camera(h)
		return false
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
		return false
	var p = ORIGIN+(h.to_local(e.position)-ORIGIN)/ui_scale(h)
	var id = -1 if e is InputEventMouse else e.index
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			rescale(h,1.2 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.2,p)
	elif e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed and not e.is_canceled():
			if pointer==-2:
				held = hit(h,p)
				pointer = id
				start = p
				last = p
			elif second==-2 and id!=pointer and held<ControlId.BACK:
				pinch = p
				second = id
				moved = true
		elif id==second:
			second = -2
		elif id==pointer and second!=-2:
			pointer = second
			second = -2
			last = pinch
		elif id==pointer:
			var chosen = held
			var tap = not moved and not e.is_canceled() and p.distance_to(start)<9.
			cancel()
			if tap and chosen>=0 and hit(h,p)==chosen: return activate(h,chosen)
	elif second!=-2 and id in [pointer,second]:
		var before = last.distance_to(pinch)
		var anchor = (last+pinch)*.5
		if id==pointer: last = p
		else: pinch = p
		if before>6. and last.distance_to(pinch)>6.:
			rescale(h,last.distance_to(pinch)/before,anchor)
			center += (anchor-(last+pinch)*.5)/zoom
			limit_camera(h)
	elif id==pointer and held<ControlId.BACK:
		if p.distance_to(start)>=6.: moved = true
		if moved:
			center -= (p-last)/zoom
			limit_camera(h)
			last = p
	return false

func bezel(h,rect,edge=BRASS,fill=SHADE):
	var p = rect.get_center()
	var half = rect.size*.5
	h.plate(p+Vector2(0,3),half+Vector2(2,2),9,Color(INK,.64))
	h.plate(p,half+Vector2.ONE,8,INK)
	h.plate(p,half,8,edge)
	h.plate(p,half-Vector2(1.5,1.5),7,fill)
	h.draw_line(p+Vector2(10-half.x,1-half.y),p+Vector2(half.x-10,1-half.y),Color(PAPER,.52))

func rose(h,p):
	h.draw_circle(p,30,Color(INK,.83))
	for r in [21,28]:
		h.draw_arc(p,r,0.,TAU,48,GOLD,1.,true)
	for i in 16:
		var ray = Vector2.UP.rotated(i*TAU/16.)
		var d = ray.orthogonal()
		h.draw_line(p+ray*22.,p+ray*26.,BRASS,1.)
		if i%2: continue
		var length = 25. if i%4==0 else 14.
		h.draw_colored_polygon([p-d*4,p+ray*length,p],PAPER if i else Color("ff7456"))
		h.draw_colored_polygon([p,p+ray*length,p+d*4],BRASS if i else Color("af3134"))
	h.cabochon(p,6,GOLD)
	h.label(p+Vector2(0,37),"Reset",13,PAPER)

func places(h,buttons,title_box,sheet):
	if zoom<1.38: return
	var blocked = buttons.values()
	blocked.append(title_box)
	for i in AREAS.size():
		blocked.append(plaque(i))
		# Protect the flags, towers and doors as well as their labels.
		blocked.append(Rect2(project(POINTS[i])-Vector2(39,94)*zoom,Vector2(78,100)*zoom))
	for place in LANDMARKS:
		var pin = project(LANDMARKS[place]).round()
		var p = pin-Vector2(0,20)
		var width = h.display_face.get_string_size(place,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+18
		var tag = Rect2(p-Vector2(width*.5,11),Vector2(width,34))
		if not sheet.grow(-8).encloses(tag): continue
		var clear = true
		for other in blocked:
			if other.grow(6).intersects(tag):
				clear = false
				break
		if not clear: continue
		blocked.append(tag)
		h.draw_line(pin,p,INK,3.)
		h.draw_line(pin,p,GOLD,1.)
		h.diamond(pin,5,INK)
		h.diamond(pin,3,GOLD)
		h.plate(p,Vector2(width*.5,11),5,Color(INK,.84))
		h.label(p,place,13,PAPER)

func regions(h,progress):
	for i in AREAS.size():
		var p = project(POINTS[i])
		var box = plaque(i)
		var current = i==selected
		var unlocked = h.can_visit(AREAS[i])
		var trim = GOLD if current else (BRASS if unlocked else SILVER)
		var tint = Color("693122") if current else SHADE
		var pin = p+Vector2(0,9)
		h.diamond(pin,12,INK)
		h.diamond(pin,10,trim)
		h.diamond(pin,7,GREEN if progress.chapter>i else (PAPER if unlocked else SHADE))
		bezel(h,box,trim,tint)
		var q = box.get_center()
		h.label(q+Vector2(-73,0),ROMAN[i],15,trim)
		h.draw_line(q+Vector2(-57,-10),q+Vector2(-57,10),Color(trim,.58))
		h.label(q+Vector2(16,0),NAMES[i],15,PAPER if current or unlocked else SILVER)
		if current:
			for side in [-1,1]:
				h.cabochon(q+Vector2(94*side,0),7,GOLD)

func details(h,buttons,progress):
	var panel = buttons[ControlId.PAPER]
	var p = panel.get_center()
	var travel = buttons[ControlId.TRAVEL]
	var unlocked = h.can_visit(AREAS[selected])
	var here = progress.journey.get("area",-1)==AREAS[selected]
	var entry = progress.journal.get(AREAS[selected],{})
	var state = "Open" if unlocked else "Locked"
	if progress.chapter>selected:
		state = "Cleared"
	elif entry:
		if selected<2:
			state = "Step %d of %d"%[int(entry.get("lesson",0))+1,9 if selected==0 else 14]
		else:
			state = "%d of 2 shrines lit"%entry.get("lit",[]).size()
	bezel(h,panel,GOLD)
	var text_at = p-Vector2(87,0)
	h.label(text_at-Vector2(0,13),NAMES[selected]+"   ·   "+state,19,GOLD)
	h.label(text_at+Vector2(0,14),LORE[selected],14,PAPER)
	if unlocked:
		bezel(h,travel,GOLD,Color("683121") if held!=ControlId.TRAVEL else Color("984527"))
		h.label(travel.get_center(),"Resume" if here else "Travel",20,PAPER)
	else:
		h.label(travel.get_center()-Vector2(0,11),"Requires",13,SILVER)
		h.label(travel.get_center()+Vector2(0,9),NAMES[selected-1],15,PAPER)
		h.draw_line(p+Vector2(170,-24),p+Vector2(170,24),BRASS)

func paint(h):
	limit_camera(h)
	var z = ui_scale(h)
	var sheet = bounds(h)
	var buttons = layout(h)
	var progress = profile(h)
	h.draw_set_transform(ORIGIN*(1.-z),0.,Vector2.ONE*z)
	h.draw_texture_rect(MAP,Rect2(project(ORIGIN-EXTENT),EXTENT*2.*zoom),false)
	var time = 0. if h.gear.still_title or h.gear.reduced_motion else h.clock
	for i in LIGHTS.size():
		var light = project(LIGHTS[i])
		h.glow(light,38.*zoom,Color(1.,.61,.12,.43+.12*sin(time*2.+i)))
		if i==0: h.flare(light,9.*zoom,.8+.2*sin(time*3.))
	for p in [Vector2(50,273),Vector2(195,393),Vector2(100,375),Vector2(630,430),Vector2(839,191),Vector2(528,244)]:
		h.flare(project(p),4.5*zoom,maxf(0.,sin(time*2.+p.x))*.8)
	var title = Vector2(480,sheet.position.y+sheet.size.y*.03+32)
	var title_box = Rect2(title-Vector2(166,32),Vector2(332,64))
	places(h,buttons,title_box,sheet)
	regions(h,progress)
	bezel(h,title_box)
	h.label(title-Vector2(0,10),"World Map",23,GOLD)
	h.label(title+Vector2(0,14),"Drag to pan  ·  Zoom for landmarks",13,PAPER)
	for side in [-1,1]:
		h.cabochon(title+Vector2(151*side,0),8,GOLD)
	for b in [ControlId.BACK,ControlId.PLUS,ControlId.MINUS]:
		var p = buttons[b].get_center()
		bezel(h,buttons[b],GOLD,Color("683121") if b==held else SHADE)
		if b==ControlId.BACK:
			h.label(p+Vector2(7,0),"Back",18,PAPER)
			h.draw_polyline([p-Vector2(29,7),p-Vector2(36,0),p-Vector2(29,-7)],GOLD,2.,true)
		else:
			h.draw_line(p-Vector2(10,0),p+Vector2(10,0),PAPER,2.)
			if b==ControlId.PLUS: h.draw_line(p-Vector2(0,10),p+Vector2(0,10),PAPER,2.)
	rose(h,buttons[ControlId.RESET].get_center()-Vector2(0,6))
	details(h,buttons,progress)
	h.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
