extends RefCounted

# A ruler for three connected strikes, then a short rest and the
# weapon's separate counter. All values are combat seconds, including
# the transition which takes the place of the second and third wind-up.
const CUT=preload("res://swordplay.gd")
const ACTOR=preload("res://hero.gd")
const HOLD=85
const RATE=.655
const READY=.449
const REST=.358
const END=.493
const LEFT=-127.
const WIDTH=314.
const HIGH=229.
var weapon:=-1
var beats:Array
var start=PackedFloat64Array()
var clips=PackedFloat64Array()
var period:=1.
var held:=false
var seeking:=false
var changed:=false

func program(arm):
	# A held study can change swords without losing the point in
	# the move. Match phase, including each weapon's own tempo.
	if weapon==arm.selector:return
	var compare=held and weapon>=0 and arm.moving
	var progress=fposmod(arm.elapsed,period)/period
	weapon=arm.selector
	beats=CUT.BEATS[weapon]
	start.resize(4)
	clips.resize(4)
	var t=READY
	for i in 4:
		if i==3:t+=REST
		clips[i]=t
		if i in [1,2]:t-=CUT.seconds(weapon,beats[i],ACTOR.LINK_END)
		start[i]=t
		t+=beats[i]
	period=t+END
	arm.elapsed=moment(arm.stroke,arm.swing) if compare else (progress*period if held else .0)
	changed=held

func reset():
	weapon=-1
	held=false
	seeking=false
	changed=false

func moment(beat:int,phase:float)->float:
	return start[beat]+CUT.seconds(weapon,beats[beat],phase)

func sample(at:float)->Vector2:
	var t=fposmod(at,period)
	for i in 4:
		if t<clips[i]:break
		if t<start[i]+beats[i]:
			return Vector2(i,CUT.position(weapon,beats[i],t-start[i]))
	return Vector2(0.,-1.)

static func area(center:Vector2)->Rect2:
	return Rect2(center+Vector2(-244.+LEFT-17.,HIGH-29.),Vector2(WIDTH+34.,58.))

func grab(arm,id:int,where:Vector2)->bool:
	if arm.inspect or not area(arm.a.center).has_point(where):return false
	arm.a.overlay.book.turn_id=id
	seeking=true
	seek(arm,where)
	return true

func seek(arm,where:Vector2):
	var bar=area(arm.a.center)
	var px=clampf(where.x-bar.position.x-17.,.0,WIDTH)
	var t=px*period/WIDTH
	# A small detent at each contact. The rest of the line remains
	# continuous so even the frames either side can be inspected.
	for i in 4:
		var strike=moment(i,ACTOR.CONTACT)
		var d=t-strike
		if absf(d)<.055:
			t=strike+d*smoothstep(.011,.055,absf(d))
			break
	scrub(arm,t)

func scrub(arm,t:float):
	held=true
	arm.elapsed=clampf(t,.0,period-.000001)
	changed=true

func jog(arm,direction:int):
	# One 120 Hz tick for careful keyboard stepping.
	scrub(arm,fposmod(arm.elapsed+float(direction)/120.,period))

func pause():
	held=not held

func ruler(ui,at:Vector2,arm):
	var p=at+Vector2(LEFT,HIGH)
	var rail=Vector2(WIDTH,.0)
	var button=at+Vector2(-179.,HIGH)
	var box=Rect2(button-Vector2(29,29),Vector2(58,58))
	ui.controls.append([box,HOLD])
	var focus=ui.active(box,HOLD)
	ui.glow(at+Vector2(0,HIGH),552.,72.,Color("080515"),.97)
	ui.glow(at+Vector2(0,HIGH),514.,80.,Color("080515"),.91)
	var gold=ui.TEAL if focus else ui.GOLD
	ui.sprite("rim0",button,56.)
	ui.draw_circle(button,18.,Color("110e1f"))
	ui.glow(button,48.,48.,gold,.22 if focus else .075)
	if held:
		ui.draw_colored_polygon(PackedVector2Array([button+Vector2(-5,-9),button+Vector2(10,0),
			button+Vector2(-5,9)]),gold)
	else:
		for i in [-1,1]:
			ui.draw_rect(Rect2(button+Vector2(4*i-1.6,-7.4),Vector2(3.2,14.8)),gold)
	var t=fposmod(arm.elapsed,period)
	ui.draw_line(p,p+rail,Color("0c0a19"),13.)
	for j in [-1,1]:
		var d=Vector2(0.,j*5.)
		ui.draw_line(p+d,p+rail+d,Color("65503b"),1.)
	for where in [p,p+rail]:
		ui.gem(where,9.7,Color("715244"))
		ui.gem(where,6.1,Color("100c1e"))
		ui.gem(where,3.,ui.GOLD)
	ui.draw_line(p,p+rail,Color("372e48"),2.)
	for i in 4:
		var low=p+rail*(clips[i]/period)
		var high=p+rail*((start[i]+beats[i])/period)
		var ink=arm.THREAD[weapon]
		var point=p+rail*(moment(i,ACTOR.CONTACT)/period)
		var active=arm.moving and arm.stroke==i
		ui.draw_line(low+Vector2.RIGHT,high-Vector2.RIGHT,Color(ink,.78 if active else .36),5.)
		ui.draw_line(low+Vector2.RIGHT,high-Vector2.RIGHT,Color(ink,.92 if active else .45),2.)
		ui.gem(point,8.5,ui.SHADE)
		ui.gem(point,6.6,ui.GOLD)
		ui.gem(point,3.8,ui.TEAL if active else ui.SHADE)
	var head=p+rail*(t/period)
	ui.glow(head,54.,54.,ui.TEAL,.42 if held else .21)
	ui.gem(head,14.,ui.SHADE)
	ui.gem(head,11.4,ui.TEAL)
	ui.gem(head,6.7,ui.PEARL)
	var prompt="Drag to turn and tilt   ·   Slide to study"
	if ui.a.controller.active:prompt="LB RB   Turn     Y   Play / pause     X   Inspect"
	elif not ui.a.touch:prompt="A D   Turn     W S   Step     Space   Play / pause"
	elif held:prompt="Drag to turn   ·   Gold marks show contact"
	elif arm.moving and arm.stroke==3:prompt="Counterstrike   ·   Hold a gold mark to study"
	ui.centered(at+Vector2(0,264),prompt,19,ui.GOLD)
