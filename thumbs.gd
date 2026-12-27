extends RefCounted

# Store offsets from the lower outside corner at 100% scale. There is
# always room for this envelope on the shortest supported landscape.
const HOME=[Vector2(89,101),Vector2(220,60),Vector2(207,174),Vector2(97,236),Vector2(330,68)]
const RADII=[64.,47.,48.,48.,42.]
const EXTENT=Vector2(413,355)
const GAP=16.
const FIRST=160
const CHANGE=19
const SWAP=20
const APPLY=21
const RESET=22
var ui
var draft:=PackedVector2Array()
var flipped:=false
var owner:=-99
var held:=-1
var target:=-1
var grabbed:=Vector2.ZERO
var origin:=PackedVector2Array()
var selected:=-1
var nudged:=false
var trial:=-99
var stick:=Vector2.ZERO
var thumb:=Vector2.ZERO

func _init(canvas):
	ui=canvas

static func limit(q:Vector2,k:int)->Vector2:
	var keep=Vector2.ONE*(RADII[k]+6.)
	return q.clamp(keep,EXTENT-keep)

static func legal(points:PackedVector2Array)->bool:
	if points.size()!=5:return false
	for i in 5:
		if not points[i].is_finite() or points[i]!=limit(points[i],i):return false
		for j in i:
			if points[i].distance_to(points[j])<RADII[i]+RADII[j]+GAP-.01:return false
	return true

# Move the picked button first, then make the smallest local corrections
# for a larger rim. Keep the held button stationary unless it is trapped
# between a neighbour and an edge. A crowded corner can never eat a key.
static func fit(source:PackedVector2Array,k:int,q:Vector2,swap:int)->PackedVector2Array:
	var pts=source.duplicate()
	if swap>=0:
		pts[swap]=limit(pts[k],swap)
		q=source[swap]
	pts[k]=limit(q,k)
	for step in 24:
		var settled=true
		for i in 5:
			for j in i:
				var dir=pts[i]-pts[j]
				var n=dir.length()
				var spill=RADII[i]+RADII[j]+GAP-n
				if spill<.002:continue
				settled=false
				dir=dir/n if n>.01 else Vector2.RIGHT
				var share=.5
				if step<7:
					if i==k:share=.0
					if j==k:share=1.
				var a=limit(pts[i]+dir*spill*share,i)
				var b=limit(pts[j]-dir*spill*(1.-share),j)
				var extra=spill-dir.dot(a-pts[i]+pts[j]-b)
				if extra>.01:
					if (a-pts[i]).dot(dir)<spill*share-.001:b=limit(b-dir*extra,j)
					else:a=limit(a+dir*extra,i)
				pts[i]=a
				pts[j]=b
		if settled:break
	if legal(pts) and pts[k].distance_to(limit(q,k))<=33.:return pts
	return place_neighbours(source,k,q,swap)

# At the edge two touching circles can be wedged against the same
# wall. Keep the requested position and try the clear points around
# the other rims, starting with the larger buttons. This path runs
# only during arrangement, never while fighting.
static func place_neighbours(source:PackedVector2Array,k:int,q:Vector2,swap:int)->PackedVector2Array:
	var pts=source.duplicate()
	pts[k]=limit(q,k)
	var settled=[k]
	var order=[0,2,3,1,4]
	if swap>=0:
		pts[swap]=limit(source[k],swap)
		order.erase(swap)
		order.push_front(swap)
	for i in order:
		if i==k:continue
		if not clear_of(pts[i],i,pts,settled):
			var chosen=Vector2.INF
			var best=INF
			# The nearest legal position is on a neighbour's rim or
			# one of the four walls. An extra pixel absorbs rounding.
			for j in settled:
				var span=RADII[i]+RADII[j]+GAP+1.25
				var angle=(pts[i]-pts[j]).angle()
				for n in 48:
					var pick=limit(pts[j]+Vector2.from_angle(angle+n*TAU/48.)*span,i)
					var distance=pick.distance_squared_to(pts[i])
					if distance<best and clear_of(pick,i,pts,settled):
						best=distance
						chosen=pick
			for corner in [Vector2.ZERO,Vector2(EXTENT.x,0),EXTENT,Vector2(0,EXTENT.y)]:
				var pick=limit(corner,i)
				if pick.distance_squared_to(pts[i])<best and clear_of(pick,i,pts,settled):
					best=pick.distance_squared_to(pts[i])
					chosen=pick
			if not chosen.is_finite():return source
			pts[i]=chosen
		settled.append(i)
	return pts

static func clear_of(q:Vector2,k:int,pts:PackedVector2Array,settled:Array)->bool:
	for j in settled:
		if q.distance_to(pts[j])<RADII[j]+RADII[k]+GAP:return false
	return true

static func locate(q:Vector2,screen:Vector2,scale:float,left:bool)->Vector2:
	var pos=screen*.966-q*scale
	if left:pos.x=screen.x-pos.x
	return pos.round()

func local(p:Vector2)->Vector2:
	if flipped:p.x=ui.a.bounds.x-p.x
	return (ui.a.bounds*.966-p)/ui.a.pad_scale

func open():
	var a=ui.a
	draft=a.pad_points.duplicate()
	flipped=a.left_hand
	selected=-1
	owner=-99
	held=-1
	trial=-99

func cancel():
	if held>=0:draft=origin
	owner=-99
	held=-1
	target=-1
	trial=-99

func button(i:int)->Vector2:
	return locate(draft[i],ui.a.bounds,ui.a.pad_scale,flipped)

func move_stick(p:Vector2):
	var r=94.*ui.a.pad_scale
	if p.distance_to(stick)>r:stick=p-(p-stick).limit_length(r)
	thumb=((p-stick)/(69.*ui.a.pad_scale)).limit_length()

func grab(id:int,p:Vector2)->bool:
	if owner!=-99:return true
	for k in 5:
		if p.distance_to(button(k))>ui.radius(k)+7.:continue
		origin=draft.duplicate()
		owner=id
		held=k
		target=-1
		nudged=false
		grabbed=p-button(k)
		return true
	if p.y<253.:return false
	if (p.x<ui.a.center.x)!=flipped and trial==-99:
		trial=id
		stick=p
		thumb=Vector2.ZERO
	return true

func drag(id:int,p:Vector2):
	if id==trial:
		move_stick(p)
		return
	if id!=owner or held<0:return
	var q=local(p-grabbed)
	if not nudged and q.distance_to(origin[held])<6.:return
	nudged=true
	selected=-1
	target=-1
	for k in 5:
		if k!=held and q.distance_to(origin[k])<RADII[k]*.79:
			target=k
			break
	draft=fit(origin,held,q,target)

func release(id:int):
	if id==trial:trial=-99
	if id!=owner or held<0:return
	if not nudged:select(held)
	else:feedback()
	owner=-99
	target=-1
	held=-1

func feedback():
	if ui.a.vibration:ui.a.touch_feedback.play(ui.a.touch_feedback.TAP)

func select(k:int):
	if selected<0:
		selected=k
		return
	if selected!=k:
		draft=fit(draft,k,draft[selected],selected)
		feedback()
	selected=-1

func choose(index:int):
	if owner!=-99:return
	trial=-99
	if index==APPLY and legal(draft):
		ui.a.pad_points=draft.duplicate()
		ui.a.left_hand=flipped
		ui.a.save_settings()
		ui.a.toggle()
	elif index==SWAP:
		flipped=not flipped
		selected=-1
	elif index==RESET:
		draft=PackedVector2Array(HOME)
		flipped=false
		selected=-1
	elif index>=FIRST and index<FIRST+5:select(index-FIRST)
	elif index==0:ui.a.toggle()

func paint():
	var a=ui.a
	var head=Vector2(a.center.x,45.)
	ui.plate(Rect2(head-Vector2(385,0),Vector2(770,204)),ui.book.NIGHT)
	ui.sprite("crest",head)
	ui.book.title(head+Vector2(0,43),"Touch Layout",29)
	var line="Drag a button to move it. Tap two buttons to swap them."
	if selected>=0:line="Select a second button to swap with "+label(selected)+"."
	if held>=0:line=label(held)+"    ·    "+("Swap with "+label(target) if target>=0 else "Drag into position")
	ui.centered(head+Vector2(0,103),line,21,ui.PALE if held<0 else ui.TEAL)
	var row=head+Vector2(0,154)
	ui.button(row-Vector2(265,0),160,"Cancel",0)
	ui.button(row-Vector2(87,0),179,"Switch sides",SWAP)
	ui.button(row+Vector2(93,0),160,"Reset",RESET)
	ui.button(row+Vector2(267,0),160,"Save",APPLY,"primary")
	var scale=a.pad_scale
	var side=1 if flipped else -1
	var center=Vector2(a.center.x+side*(a.center.x*.529),a.bounds.y-181.)
	var fog=Color("090718")
	ui.glow(center,716.,516.,fog,.91)
	var demo=center-Vector2(0,7)
	var turn=Vector2(cos(ui.clock*1.1),sin(ui.clock*1.1))
	if trial!=-99:ui.stick_art(stick,thumb)
	else:ui.stick_art(demo,turn*.49)
	if trial==-99:
		ui.centered(center+Vector2(0,109),"Move",24,ui.GOLD,0,ui.TITLE)
		ui.centered(center+Vector2(0,140),"Drag anywhere on this side to walk or run",20,ui.PEARL)
	var outer=locate(Vector2.ZERO,a.bounds,scale,flipped)
	var inner=locate(EXTENT,a.bounds,scale,flipped)
	var box=Rect2(outer,inner-outer).abs()
	ui.glow(box.get_center(),box.size.x*1.9,box.size.y*2.,fog,.83)
	ui.draw_rect(box,Color("18112454"))
	for x in [box.position.x,box.end.x]:
		for y in [box.position.y,box.end.y]:
			var q=Vector2(x,y)
			ui.draw_line(q,q+Vector2(22*signf(box.get_center().x-x),0),ui.GOLD,1.4)
			ui.draw_line(q,q+Vector2(0,22*signf(box.get_center().y-y)),ui.GOLD,1.4)
			ui.gem(q,4.7,ui.GOLD)
	if held>=0:
		var old=locate(origin[held],a.bounds,scale,flipped)
		ui.draw_circle(old,ui.radius(held),Color(ui.TEAL,.47),false,1.9,true)
		ui.draw_dashed_line(old,button(held),Color(ui.TEAL,.73),2.,6.)
	for k in 5:
		var p=button(k)
		var r=ui.radius(k)
		var focus=k==selected or k==target or k==held or ui.key_focus==FIRST+k
		ui.controls.append([Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),FIRST+k])
		ui.glow(p,r*3.1,r*3.1,ui.TEAL if focus else ui.ACCENTS[k],.54 if focus else .32)
		ui.sprite(ui.READY[k],p,r*2.17)
		ui.sprite(a.armory.GLASS[a.painter.weapon] if k==0 else ui.GLASS[k],p,r*1.7)
		if focus:
			ui.draw_circle(p,r+3.5,ui.TEAL,false,2.,true)
			var pin=p+Vector2.from_angle(ui.clock*1.36)*(r+3.5)
			ui.glow(pin,37.,37.,ui.TEAL,.84)
			ui.gem(pin,6.,ui.PEARL)

func label(k:int)->String:
	return ui.a.armory.NAMES[ui.a.painter.weapon] if k==0 else ui.LABELS[k]
