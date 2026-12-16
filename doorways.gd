extends RefCounted

# A door has two points. The lamp belongs to the facade and the pin
# belongs to the walkable paving immediately outside its collision line.
const Residents = preload("res://residents.gd")
const Homes = preload("res://room_art.gd")
const Arms = preload("res://arms.gd")
const KINDS = ["cider","chapel","priory","beacon","minster","mill"]
const BRASS = Color("d89a57")
const SEA = Color("8bddcf")
const NIGHT = Color("101321")
var people = Residents.new()
var doors: Array[Dictionary] = []
var facades := {}
var near := {}
var inside := {}
var room_time := 0.
var fade := 0.
var closing := false
var entering := false
var finger := -100
var pressed := -1

func build(w):
	doors.clear()
	facades.clear()
	near = {}
	inside = {}
	fade = 0.
	closing = false
	entering = false
	var sequences := {}
	# Keep the edge of each pin clear of numbered stops, shrine rings,
	# and other homes. Route to the exact porch even if its glyph moves.
	var reserved := PackedVector2Array()
	for site in w.data.caches+w.data.shrines+[w.data.exit]:
		reserved.append(w.chart_point(site))
	if w.area in [w.PROLOGUE,w.RILL]:
		for site in w.milestones(): reserved.append(w.chart_point(site))
	if w.area==w.PROLOGUE:
		for i in w.SHORE_FINDS: reserved.append(w.chart_point(w.data.nodes[i]))
	for prop in w.data.props:
		var key: String = prop[0]
		var kind := key.rstrip("0123456789_")
		if kind not in KINDS: continue
		var n: int = sequences.get(kind,0)
		sequences[kind] = n+1
		var person = people.house(w.area,key,n)
		var center := Vector2(prop[1],prop[2])
		var normal := Vector2.LEFT if key in ["cider0","mill"] else Vector2.DOWN
		var extent := 103 if kind=="mill" else (76 if kind=="cider" else 0)
		var sill := center+normal*roundf(extent*prop[3])
		var porch: Vector2 = w.PLANE*(sill+normal*27.)
		if not w.walkable(porch) or w.wet(porch):
			for step in range(10,74,4):
				var candidate: Vector2 = w.PLANE*(sill+normal*step)
				if w.walkable(candidate) and not w.wet(candidate):
					porch = candidate
					break
		person.p = porch
		person.pin = free_pin(w.chart_point(porch),reserved)
		reserved.append(person.pin)
		person.lamp = w.PLANE*sill-Vector2(0,51.*prop[3])
		person.label = person.shop if person.shop!="" else person.name+"  ·  "+person.role
		doors.append(person)
		facades[w.PLANE*center] = person

func free_pin(point: Vector2,reserved: PackedVector2Array) -> Vector2:
	for radius in [0.,8.,14.,21.,27.]:
		for i in (1 if radius==0. else 12):
			var p = (point+Vector2.UP.rotated(i*TAU/12.)*radius).round()
			var clear = true
			for mark in reserved:
				if p.distance_squared_to(mark)<25.*25.:
					clear = false
					break
			if clear: return p
	return point.round()

func destination(p: Vector2) -> String:
	for door in doors:
		if p==door.p: return door.label
	return ""

func update(a):
	near = {}
	if not a.exploring or a.dash_time>0. or a.pending or a.swing>0. or a.combat_view>.05: return
	var best := 84.*84.
	for door in doors:
		var d: float = a.hero.distance_squared_to(door.p)
		if d<best and a.world.clear_line(a.hero,door.p):
			best = d
			near = door
	if near:
		for m in a.mobs:
			if m.hp>0 and m.awake and m.p.distance_squared_to(a.hero)<255.*255.:
				near = {}
				break

func begin(a):
	if near.is_empty() or a.screen!="" or a.potions.hud.opened: return
	inside = near
	if a.world.pinned==near.p:
		a.world.pinned = Vector2.INF
		a.world.last_cell = Vector2i(-1,-1)
		a.world.guide(a.hero)
	# Reset every held input before freezing the outdoor encounter.
	a.change_screen("door")
	entering = true
	closing = false
	room_time = 0.
	fade = 0.
	finger = -100
	a.sound.ui("chest",.77,-15.)

func leave():
	closing = true
	finger = -100

func tick(a,dt: float) -> bool:
	if a.screen!="door" and a.screen!="inside":
		fade = maxf(0.,fade-dt*4.5)
		return false
	var speed := 13. if a.gear.reduced_motion else 5.2
	a.queue_redraw()
	if entering or closing:
		fade = minf(1.,fade+dt*speed)
		if fade>=1.:
			if closing:
				a.change_screen("")
				inside = {}
				near = {}
				closing = false
				a.invul = maxf(a.invul,.28)
			else:
				entering = false
				a.screen = "inside"
				people.enter(a,inside)
	else:
		fade = maxf(0.,fade-dt*speed)
		if not a.gear.still_title:
			room_time += dt
			people.actor.advance(dt,people.shopping)
	return true

func back():
	if not entering and not closing and people.back(): leave()

func input(a,e):
	if entering or closing or fade>.35: return
	if e is InputEventKey and e.pressed and not e.echo:
		if people.key(a,e.keycode): leave()
		return
	if not (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)): return
	var id = e.index if e is InputEventScreenTouch else -1
	var pointer = e.position-a.extra
	if e.pressed:
		if finger!=-100: return
		for i in (5 if people.shopping else 4):
			if people.box(i).has_point(pointer):
				finger = id
				pressed = i
				break
	elif id==finger:
		finger = -100
		if not e.is_canceled() and people.box(pressed).has_point(pointer):
			if people.tap(a,pointer): leave()

func prompt_box(a):
	return Rect2(349,446+a.bottom_right.y,262,60)

func interact(a,p):
	if near.is_empty() or a.notice>0. or a.arrival>0.: return false
	if prompt_box(a).has_point(p) or p.distance_squared_to(near.lamp-a.camera)<41.*41.:
		begin(a)
		return true
	return false

func prompt(a):
	var box = prompt_box(a)
	var c = box.get_center()
	var tint = SEA if near.shop!="" else a.GOLD
	a.draw_rect(box.grow(2.),Color("070811cd"))
	a.draw_rect(box,Color("141924ee"))
	a.draw_rect(box,tint,false,1.)
	a.draw_line(box.position+Vector2(46,8),box.position+Vector2(46,52),BRASS)
	var p = c-Vector2(107,0)
	a.draw_arc(p+Vector2.UP*5,10,PI,TAU,18,tint,2.,true)
	a.pause_menu.stroke(a,p,[-10,-5,-10,13,10,13,10,-5],tint)
	a.diamond(p+Vector2(4,4),2,tint)
	a.pause_menu.left(a,c.x-72,c.y-10,near.label,16,a.CREAM,true,194)
	var action = "Visit shop" if near.shop!="" else "Step inside"
	a.pause_menu.left(a,c.x-72,c.y+11,("E   ·   " if a.keyboard_hints else "")+action,14,tint)

func lamp(a,base: Vector2):
	var door = facades.get(base)
	if door==null: return
	var center: Vector2 = door.lamp
	var t = 0. if a.gear.reduced_motion else a.clock
	var distance: float = door.p.distance_squared_to(a.hero)
	var power := 1.-smoothstep(165.,460.,sqrt(distance))
	if power<=0.: return
	var tint: Color = SEA if door.shop!="" else a.GOLD
	var light: float = (.39+.07*sin(t*4.8+base.y))*power
	a.halo(center,tint,44.,light)
	a.diamond(center,8.,Color(NIGHT,power))
	a.diamond(center,6.,Color(tint,power))
	a.diamond(center,3.,Color(a.CREAM,power))
	if door.id not in a.gear.visits or Residents.has_delivery(a,door.id):
		for side in [-1,1]:
			var v = Vector2(side*6,7)
			a.draw_line(center+v,center+Vector2(0,14.+sin(t*3.)*1.6),Color(tint,power),2.)

func chart(a):
	for door in doors:
		var p = door.pin
		var porch = a.world.chart_point(door.p)
		if p.distance_to(porch)>9.:
			a.draw_line(porch,p,NIGHT,3.)
			a.draw_line(porch,p,BRASS,1.)
		var tint = SEA if door.shop!="" else a.GOLD
		a.draw_circle(p,9.,NIGHT)
		a.pause_menu.stroke(a,p,[-6,0,0,-6,6,0,4,0,4,5,-4,5,-4,0,-6,0],tint,1.5)
		if Residents.has_delivery(a,door.id):
			a.diamond(p-Vector2(0,13),5.,NIGHT)
			a.diamond(p-Vector2(0,13),3.,a.CREAM)
		elif door.id not in a.gear.visits: a.diamond(p+Vector2(0,1),2.,tint)
		if a.world.pinned==door.p: a.ring(p,13.,a.CREAM,2.)
	if doors:
		var visited := 0
		for door in doors:
			if door.id in a.gear.visits: visited += 1
		a.pause_menu.left(a,628,45,"%d / %d visited"%[visited,doors.size()],13,a.CREAM)
		a.pause_menu.left(a,182,45,"Homes",13,a.GOLD)
		a.pause_menu.left(a,240,45,"Shops",13,SEA)

func pin(a,p: Vector2) -> bool:
	var closest := 16.*16.
	var selected = null
	for door in doors:
		var d: float = p.distance_squared_to(door.pin)
		if d<closest:
			selected = door
			closest = d
	if not selected: return false
	# On a busy chart let the nearer site win the tap.
	for spot in a.world.data.caches+a.world.data.shrines:
		if p.distance_squared_to(a.world.chart_point(spot))<closest: return false
	var unpin = a.world.pinned==selected.p
	a.world.pinned = Vector2.INF if unpin else selected.p
	a.world.last_cell = Vector2i(-1,-1)
	a.world.guide(a.hero)
	a.news = "Back to the trail" if unpin else "Route to "+selected.label
	a.notice = 1.65
	return true

func draw_room(a):
	a.draw_rect(Rect2(-a.extra,a.get_viewport_rect().size),Color("0d0a13"))
	Homes.draw(a,inside.room,room_time)
	people.actor.draw(a,inside.room,room_time)
	# Use the live equipment rig without advancing the outdoor timers.
	var facing := .22+.038*sin(room_time*1.9)
	var held = Arms.visitor(room_time,facing)
	var pose = a.stage3d.knight(a,held,Transform2D.IDENTITY,facing,true)
	a.stage3d.display_paint.set_shader_parameter("wind",room_time)
	var at := Vector2(382,345)
	a.shadow(at,33.)
	a.cast_piece(pose,at,Color(1,0,1),1.31)
	people.draw(a)

func curtain(a):
	if fade>0.: a.draw_rect(Rect2(-a.extra,a.get_viewport_rect().size),Color(.035,.024,.052,smoothstep(0.,1.,fade)))
