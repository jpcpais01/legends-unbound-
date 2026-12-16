extends RefCounted

# Drawing and touch input share the arena's centered 960 × 540 coordinates.
const REGIONS = preload("res://art/regions.png")
const PLACES = ["The Dawnwild","Nightfall Vault","The Sunmeads","Aurelis","Starfall Strand","Rillhaven"]
const TABS = ["Audio","Graphics"]
const MIX = ["Music","Sound effects","Ambience","Steps & armor"]
const VIDEO = ["World detail","Frame limit","Camera shake","Motion","Performance"]
const CHOICES = [["Light","Full"],["30 FPS","60 FPS","Native"],["Off","Low","Full"],["Full","Reduced","Still"],["Off","FPS","Detail"]]
const HOME = Rect2(78,425,142,54)
const MAP = Rect2(232,425,142,54)
const GEAR = Rect2(386,425,142,54)
const CONTROLS = Rect2(540,425,150,54)
const RESUME = Rect2(702,425,180,54)
const MUTE = Rect2(479,347,191,48)
const RESET = Rect2(718,347,164,48)
const RAIL = Vector2(526,866)
const ACTIVE = Color("efcb8c")
const SOFT = Color("afbfcd")
const PAPER = Color("fff0d6")
const JADE = Color("8edbd2")
const RULE = Color("354251")
const BASE = Color("101722")
const NONE = -10
var tab = 0
var cursor = -1
var pointer = NONE
var dragging = -1
var nested = false

func tab_box(i):
	return Rect2(478+i*202,58,202,53)

func row_box(i):
	return Rect2(479,118+56*i,403,56)

func choices(i):
	return Rect2(620,126+i*56,257,40)

func finish(a,preview=false):
	if dragging<0: return
	a.gear.save()
	if preview and not a.gear.muted:
		if dragging==1: a.sound.ui("select")
		if dragging==3: a.sound.preview_step()
	pointer = NONE
	dragging = -1
	a.queue_redraw()

func graph_value(g,i):
	return [int(g.detail),g.FRAME_LIMITS.find(g.frame_cap),g.camera_shake,g.motion_mode(),g.meter_mode][i]

func graphics(a,i,value):
	match i:
		0: a.gear.detail = value==1
		1:
			a.gear.frame_cap = a.gear.FRAME_LIMITS[value]
			Engine.max_fps = a.gear.frame_cap
		2: a.gear.camera_shake = value
		3: a.gear.set_motion(value)
		4: a.gear.meter_mode = value
	a.gear.save()
	a.sound.ui("select")
	a.queue_redraw()

func volume(a,i,value):
	a.gear.volumes[i] = clampi(value,0,100)
	a.gear.apply_level(i)
	a.queue_redraw()

func slide(a,id,x):
	if pointer==id and dragging>=0:
		volume(a,dragging,roundi(100.*inverse_lerp(RAIL.x,RAIL.y,x)))

func press(a,p,id=NONE):
	if dragging>=0: return
	cursor = -1
	a.queue_redraw()
	if RESUME.has_point(p):
		a.change_screen("")
	elif CONTROLS.has_point(p):
		a.change_screen("controls")
	elif HOME.has_point(p) and a.home_requested.has_connections():
		a.home_requested.emit()
	elif MAP.has_point(p) or GEAR.has_point(p):
		a.change_screen("map" if MAP.has_point(p) else "bag")
	elif tab==0 and MUTE.has_point(p):
		a.gear.muted = not a.gear.muted
		a.sound.muted = a.gear.muted
		a.gear.save()
		a.sound.ui("select")
	elif tab==0 and RESET.has_point(p):
		for i in MIX.size(): volume(a,i,100)
		a.gear.save()
		a.sound.ui("select")
	else:
		for i in 2:
			if tab_box(i).has_point(p):
				tab = i
				a.sound.ui("select")
				return
		for i in (MIX.size() if tab==0 else VIDEO.size()):
			if not row_box(i).has_point(p): continue
			if tab==0:
				if p.x<RAIL.x-18 or p.y<row_box(i).position.y+12: return
				pointer = id
				dragging = i
				slide(a,id,p.x)
				if id==NONE: finish(a,true)
			else:
				var box = choices(i)
				if p.x>=box.position.x:
					graphics(a,i,mini(CHOICES[i].size()-1,int((p.x-box.position.x)*CHOICES[i].size()/box.size.x)))
			return

func key(a,e):
	if e.keycode in [KEY_ESCAPE,KEY_P,KEY_ENTER,KEY_KP_ENTER]:
		a.change_screen("")
		return
	if dragging>=0: return
	match e.keycode:
		KEY_M: a.change_screen("map")
		KEY_C: a.change_screen("controls")
		KEY_I,KEY_B: a.change_screen("bag")
		KEY_TAB:
			tab = 1-tab
			cursor = 0
			a.sound.ui("select")
		KEY_UP,KEY_DOWN:
			var dir = 1 if e.keycode==KEY_DOWN else -1
			var count = MIX.size() if tab==0 else VIDEO.size()
			cursor = posmod(cursor+dir,count) if cursor>=0 else (0 if dir==1 else count-1)
		KEY_LEFT,KEY_RIGHT:
			cursor = maxi(cursor,0)
			var dir = 1 if e.keycode==KEY_RIGHT else -1
			if tab==0:
				volume(a,cursor,a.gear.volumes[cursor]+5*dir)
				a.gear.save()
			else:
				graphics(a,cursor,posmod(graph_value(a.gear,cursor)+dir,CHOICES[cursor].size()))
		KEY_SPACE:
			if tab==0: press(a,MUTE.get_center())
		KEY_H:
			if a.home_requested.has_connections(): a.home_requested.emit()
	a.queue_redraw()

func left(a,x,y,text,size,color,title=false,width=-1):
	var font = a.TITLE if title else a.font
	while width>0 and size>12 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size -= 1
	var at = Vector2(x,roundf(y+(font.get_ascent(size)-font.get_descent(size))*.5))
	a.draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("090e19c0"))
	a.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func stroke(a,p,points,c,w=1.7):
	var path = PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(p+Vector2(points[i],points[i+1]))
	a.draw_polyline(path,c,w,true)

func icon(a,p,kind,c):
	match kind:
		"Home":
			stroke(a,p,[-11,-1,0,-10,11,-1],c)
			stroke(a,p,[-8,-3,-8,8,-2,8,-2,1,2,1,2,8,8,8,8,-3],c)
		"Map":
			stroke(a,p,[-10,-7,-3,-10,4,-7,11,-10,11,7,4,10,-3,7,-10,10,-10,-7],c)
			stroke(a,p,[-3,-10,-3,7],c)
			stroke(a,p,[4,-7,4,10],c)
		"Gear":
			a.draw_arc(p+Vector2(0,-5),5,PI,TAU,10,c,1.8,true)
			stroke(a,p,[-10,-5,10,-5,9,9,-9,9,-10,-5],c)
			stroke(a,p,[-10,-2,0,2,10,-2],c)
			a.diamond(p+Vector2(0,2),3,c)
		"Controls":
			a.ring(p,10.,c,1.7)
			a.draw_circle(p+Vector2(3,-3),4.,c,true,-1,true)
		"Resume":
			a.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,-9),p+Vector2(9,0),p+Vector2(-6,9)]),c)
		"Audio":
			stroke(a,p,[-9,-4,-9,4],c,2.4)
			stroke(a,p,[-3,-10,-3,10],c,2.4)
			stroke(a,p,[3,-6,3,6],c,2.4)
			stroke(a,p,[9,-3,9,3],c,2.4)
		"Graphics":
			stroke(a,p,[-11,0,-6,-5,0,-7,6,-5,11,0,6,5,0,7,-6,5,-11,0],c)
			a.ring(p,3.3,c,1.8)
		"Music":
			stroke(a,p,[-4,5,-4,-7,7,-10,7,3],c,2.)
			stroke(a,p,[-4,-3,7,-6],c,2.)
			for v in [Vector2(-7,6),Vector2(4,4)]: a.draw_circle(p+v,3.6,c,true,-1,true)
		"Ambience":
			stroke(a,p,[-10,9,-1,0,2,-1],c)
			stroke(a,p,[-6,5,-6,0,-3,-5,9,-9,8,0,5,5,0,7,-6,5],c)
		"Steps & armor":
			for s in [-1,1]:
				var foot = p+Vector2(s*5,s*3)
				stroke(a,foot,[-2,1,-3,-5,0,-8,3,-5,2,1,-2,1],c)
				stroke(a,foot,[-2,6,2,6],c,3.)
		"Sound effects","Mute","Unmute":
			stroke(a,p,[-10,-3,-6,-3,0,-9,0,9,-6,3,-10,3,-10,-3],c)
			if kind=="Unmute":
				stroke(a,p,[4,-3,11,4],c)
				stroke(a,p,[4,4,11,-3],c)
			else:
				for r in [5,10]: a.draw_arc(p,r,-.81,.81,12,c,1.7,true)

func button(a,box,text,primary=false,with_icon=true):
	var c = Color("201810") if primary else PAPER
	var p = box.get_center()
	a.draw_rect(box,Color("deaf6a") if primary else Color("1b2735"))
	a.draw_rect(box,Color("ffdf9a") if primary else Color("586068"),false,1.)
	if primary:
		a.draw_rect(box.grow(-4),Color("936836"),false,1.)
		a.draw_rect(Rect2(box.position+Vector2(5,5),Vector2(box.size.x-10,box.size.y*.48-5)),Color("ffdf922d"))
	var size = 21 if primary else 17
	var width = a.TITLE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if with_icon: icon(a,p-Vector2(width*.5+7,0),text,c if primary else ACTIVE)
	var at = (p+Vector2((16 if with_icon else 0)-width*.5,(a.TITLE.get_ascent(size)-a.TITLE.get_descent(size))*.5)).round()
	a.draw_string(a.TITLE,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func journey(a):
	var w = a.world
	a.draw_texture_rect_region(REGIONS,Rect2(59,47,401,96),Rect2(0,136*a.area,680,136))
	# Keep long place names legible over the sunlit part of the painting.
	a.draw_polygon(PackedVector2Array([Vector2(59,47),Vector2(460,47),Vector2(460,143),Vector2(59,143)]),
		PackedColorArray([Color(BASE,.15),Color(BASE,.06),Color(BASE,.38),Color(BASE,.72)]))
	for x in [84,90]: a.draw_rect(Rect2(x,70,3,13),ACTIVE)
	left(a,103,76,"P A U S E D",13,ACTIVE)
	left(a,82,111,w.location if w.location!="" else PLACES[a.area],28,PAPER,true,273)
	left(a,348,76,str(a.gear.coins)+" gold",15,ACTIVE,true,94)
	a.draw_line(Vector2(59,143),Vector2(460,143),a.BRASS)
	var health = "%d / %d HP"%[a.hp,a.gear.max_hp()]
	left(a,83,166,"Level "+str(a.level),16,ACTIVE,true)
	left(a,205,166,health,15,PAPER)
	var cache = "Chests  %d / %d"%[w.opened.size(),w.data.caches.size()]
	if w.data.caches.is_empty(): cache = "Free roam"
	left(a,345,166,cache,14,SOFT)
	a.diamond(Vector2(90,198),6,ACTIVE)
	a.diamond(Vector2(90,198),3,BASE)
	var objective = w.task()
	if a.area==w.PROLOGUE: objective = a.strand.cue(a)[1]
	elif w.pinned!=Vector2.INF: objective = "Follow your marker to the chest" if w.pinned in w.data.caches else "Follow your map marker"
	elif a.area==w.MEADOW: objective = "Cross Saffron Pass to reach Aurelis"
	elif a.area!=w.RILL and not w.unlocked and w.lit.size()<w.data.shrines.size():
		var count = "%d / %d"%[w.lit.size(),w.data.shrines.size()]
		objective = ("Awaken the mirrors    " if a.area==w.CITY else "Light the shrines    ")+count
	else: objective = objective.capitalize()
	left(a,106,198,objective,15,ACTIVE,false,329)
	a.draw_line(Vector2(82,221),Vector2(436,221),RULE)
	for i in 2:
		var y = 254+i*58
		var id = a.gear.equipped[i*2]
		var skill = a.Gear.SUPERS[id] if i else a.Gear.SKILLS[id]
		var at = Vector2(106,y)
		a.draw_circle(at,22,Color("090f17"))
		a.ring(at,22,a.BRASS,1.)
		a.emblem(at,23,a.Gear.emblem_index(i*2,id))
		left(a,142,y-9,skill,17,PAPER,true,212)
		left(a,142,y+12,a.gear.item_name(i*2,id),14,SOFT)
		var time = a.cooldown[i+1]
		a.label(Vector2(402,y),"%.1f s"%time if time>0. else "Ready",14,ACTIVE if time>0. else JADE)
	a.draw_line(Vector2(82,345),Vector2(436,345),RULE)
	left(a,83,365,"Perfect Guard",15,ACTIVE,true)
	left(a,83,385,"Cast just before a hit to cut the cooldown by 35%.",14,SOFT,false,358)

func audio(a):
	for i in MIX.size():
		var box = row_box(i)
		var y = box.position.y
		var level = a.gear.volumes[i]
		var active = cursor==i or dragging==i
		var c = SOFT if a.gear.muted else (PAPER if active else ACTIVE)
		if active: a.draw_rect(box,Color("22303c"))
		icon(a,Vector2(500,y+28),MIX[i],c)
		left(a,526,y+15,MIX[i],16,PAPER)
		a.label(Vector2(849,y+15),str(level)+"%",15,c)
		var point = Vector2(lerpf(RAIL.x,RAIL.y,level*.01),y+39)
		a.draw_rect(Rect2(RAIL.x,y+36,RAIL.y-RAIL.x,6),Color("384452"))
		a.draw_rect(Rect2(RAIL.x,y+36,point.x-RAIL.x,6),c)
		for j in range(1,10):
			var x = RAIL.x+(RAIL.y-RAIL.x)*j*.1
			a.draw_line(Vector2(x,y+36),Vector2(x,y+42),Color(BASE,.5))
		if active: a.halo(point,c,26,.36)
		a.diamond(point,11,BASE)
		a.diamond(point,9,c)
		a.diamond(point,4,BASE)
		a.diamond(point,1.8,c)
	var muted = a.gear.muted
	var tint = Color("ffaf86") if muted else ACTIVE
	a.draw_rect(MUTE,Color("3c302e") if muted else Color("1b2735"))
	a.draw_rect(RESET,Color("1b2735"))
	icon(a,Vector2(520,371),"Unmute" if muted else "Mute",tint)
	left(a,545,371,"Unmute all" if muted else "Mute all",16,tint)
	a.label(RESET.get_center(),"Reset levels",15,PAPER)

func video(a):
	for i in VIDEO.size():
		var box = choices(i)
		var y = box.get_center().y
		var current = graph_value(a.gear,i)
		if cursor==i: a.draw_rect(row_box(i),Color("22303c"))
		left(a,488,y,VIDEO[i],16,PAPER)
		var width = box.size.x/CHOICES[i].size()
		for j in CHOICES[i].size():
			var rect = Rect2(box.position+Vector2(width*j,0),Vector2(width,box.size.y)).grow(-1)
			var selected = current==j
			a.draw_rect(rect,Color("3c352b") if selected else Color("1c2837"))
			if selected: a.draw_rect(rect,ACTIVE,false,1.)
			a.label(rect.get_center(),CHOICES[i][j],14,ACTIVE if selected else SOFT)

func draw(a):
	a.draw_rect(Rect2(-a.extra,a.get_viewport_rect().size),Color("040916a8"))
	var frame = Rect2(58,46,844,450)
	a.draw_rect(frame.grow(6),Color("070c14b8"))
	a.draw_rect(frame,BASE)
	a.draw_rect(Rect2(59,143,401,264),Color("121c29"))
	a.draw_line(Vector2(460,47),Vector2(460,407),RULE)
	journey(a)
	for i in 2:
		var box = tab_box(i)
		var c = ACTIVE if tab==i else SOFT
		var p = box.get_center()
		tab_face(a,box,tab==i)
		icon(a,p-Vector2(57 if i else 43,0),TABS[i],c)
		a.label(p+Vector2(16,0),TABS[i],19,c,true)
	if tab==0: audio(a)
	else: video(a)
	a.draw_line(Vector2(59,407),Vector2(901,407),Color("6b5b4b"))
	if a.home_requested.has_connections(): button(a,HOME,"Home")
	button(a,MAP,"Map")
	button(a,GEAR,"Gear")
	button(a,CONTROLS,"Controls")
	button(a,RESUME,"Resume",true)
	frame_rim(a,frame)

func frame_rim(a,frame):
	a.draw_rect(frame,Color("9e8058"),false,1.5)
	for x in [-1,1]:
		for y in [-1,1]:
			var p = frame.get_center()+frame.size*.5*Vector2(x,y)
			stroke(a,p,[-x*32,0,-x*8,0,0,-y*8,0,-y*28],ACTIVE,1.3)
			a.diamond(p,3,ACTIVE)

func tab_face(a,box,selected):
	if selected:
		a.draw_rect(box,Color("202e3d"))
		a.draw_rect(Rect2(box.position.x,box.end.y-2,box.size.x,2),ACTIVE)
	else:
		a.draw_rect(Rect2(box.position.x,box.end.y-1,box.size.x,1),RULE)
