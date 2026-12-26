extends RefCounted

const INDEX=preload("res://frame_index.gd")
const SPRITES=preload("res://poses.gd")
const ACTOR=preload("res://hero.gd")
const FIRST=80
const EQUIP=83
const NAMES=["Starcut","Glassreed","Stormkeel"]
const SKILL=["Arming sword","Estoc","Storm falchion"]
const GLASS=["glass0","glass8","glass9"]
const THREAD=[Color("ffb55d"),Color("57f1e7"),Color("b8adff")]
const NEED=["","Echo Iona’s song in Bellwater.","Free Oryn at the Wreck of Dawn."]
const DESCRIPTION=[
	["Sweep across a group, then turn","through a wide critical cut."],
	["Lunge through a narrow opening.","A second point follows the first."],
	["Break a guard with heavy cuts.","The last blow calls down lightning."]
]
const NAMES_OF_CUTS=[
	["Rising cut","Backhand","Starcut"],
	["Still water","Ripcurl","Undertow"],
	["Forehand","Heave","Thunderhead"]
]
const CUT=preload("res://swordplay.gd")
const BEATS=CUT.BEATS
var a
var selector:int=0
var job:=Thread.new()
var loading:=-1
var preview={}
var ready={}
var plate
var demo
var orientation:=-1
var want_equip:=false
var failure:=-1
var elapsed:=.0
var curtain:=.0
var pose:=0
var swing:=-1.
var stroke:int=0
var facing:=Vector2.RIGHT
var moving:=false
var course=[]
var silk=preload("res://steel.gd").new()
const FOOT=116.
const SCALE=1.30

func _init(world):
	a=world

func owns(index:int)->bool:
	return INDEX.owns(index,a.records)

func begin():
	selector=a.sword
	failure=-1
	present()

func leave():
	want_equip=false
	preview={}
	plate=null
	demo=null
	course.clear()
	orientation=-1

func finish():
	if job.is_started():job.wait_to_finish()

func equipped():
	return a.painter.weapon

func present():
	curtain=.0
	elapsed=.0
	course.clear()
	demo=null
	plate=null
	want_equip=false
	orientation=-1
	if selector==equipped():
		plate=a.painter.book
		preview={}
	elif selector==ready.get("slot",-1):
		preview=ready
	elif selector!=preview.get("slot",-1):
		preview={}
	if plate==null and not preview.is_empty():
		var pages=[]
		pages.resize(INDEX.HEADINGS)
		plate=SPRITES.new(pages,preview.parts,preview.keys)
	if plate!=null:
		demo=ACTOR.new(plate)
		demo.costume=a.costume
		demo.weapon=selector
	elif not job.is_started() and failure!=selector:
		loading=selector
		var status=job.start(INDEX.decode.bind(loading))
		if status!=OK:
			failure=selector
			loading=-1

func complete():
	if not job.is_started() or job.is_alive():return
	var data=job.wait_to_finish()
	var chosen=loading
	loading=-1
	if a.panel!="armory":return
	if chosen!=selector and plate!=null:return
	if chosen==selector:
		if data.is_empty():
			failure=chosen
			want_equip=false
			return
		preview=data
	var select_after=want_equip
	present()
	if select_after:equip()

func choose(index:int):
	if index==0:a.toggle()
	elif index>=FIRST and index<EQUIP:
		var next=index-FIRST
		if selector==next:return
		selector=next
		a.sound("leaf",-9.5,.87+.11*selector)
		present()
	elif index==EQUIP:equip()

func equip():
	if not owns(selector) or selector==a.sword or failure==selector:return
	if selector!=equipped() and selector!=preview.get("slot",-1):
		want_equip=true
		return
	a.sword=selector
	ready=preview if selector!=equipped() else {}
	activate()
	a.sound("clasp",-6.,[1.,1.21,.85][selector])
	a.save_settings()
	a.overlay.key_focus=FIRST+selector if a.controller.active else -1
	if selector==equipped():
		plate=a.painter.book
		if demo:
			demo.book=plate
			demo.frames=plate.keys
		preview={}
		orientation=-1

func activate():
	if ready.is_empty():return
	# Don't change a hit in progress or let a swap cancel the recovery.
	# Its living stroke and every projectile keep their original origins.
	if a.swing>=.0 or a.cast or a.dash>.0 or a.settle>.0:return
	a.painter.wear(ready)
	ready={}
	a.blade_path.clear()
	a.chain=.0
	a.combo=0
	a.overlay.book.likeness=a.painter.gallery
	a.overlay.book.actor=null
	a.frozen_scene=false

func refresh(dt):
	if not plate:return
	var angle=a.overlay.book.angle
	# A preview only needs one side of the weapon, even on a locked
	# blade. Release its last preview texture as the visitor turns it.
	if angle!=orientation:
		if plate!=a.painter.book and not preview.is_empty():
			if orientation>=0:plate.pages[orientation]=null
			plate.pages[angle]=ImageTexture.create_from_image(preview.sheets[0][angle])
		course.clear()
		orientation=angle
		facing=Vector2.from_angle(PI*angle/8.)
	curtain=minf(1.,curtain+dt*6.8)
	elapsed+=minf(.051,dt)*.655
	# Play the actual hand-offs between the three swings. Idle at both
	# ends and give each sword its real relative recovery time.
	var beats=BEATS[selector]
	var total=beats[0]+beats[1]+beats[2]-CUT.seconds(selector,beats[1],.19)-CUT.seconds(selector,beats[2],.19)
	var t=fposmod(elapsed,total+1.063)-.449
	var previous=swing
	var old=stroke
	var front=.0
	stroke=0
	swing=-1.
	moving=t>=.0 and t<total
	if moving:
		while stroke<2 and t>=beats[stroke]-front:
			t-=beats[stroke]-front
			stroke+=1
			front=CUT.seconds(selector,beats[stroke],.19)
		swing=CUT.position(selector,beats[stroke],front+t)
	if not moving or old!=stroke or swing>.673 or swing<previous:course.clear()
	var link=moving and stroke<2 and swing>=.57
	pose=demo.pose(facing,a.overlay.clock,.0,0,swing,stroke,.0,0,.0,link)
	demo.stream(minf(dt,.06),Vector2.ZERO,facing,Vector2.ZERO,swing,.0,stroke)
	if swing>=.175 and swing<.675:
		var from=maxf(.168,course[-1][2] if course else swing-.315)
		var count=maxi(1,ceili(27.*(swing-from)))
		for i in range(1,count+1):
			var phase=lerpf(from,swing,float(i)/count)
			var key=demo._hit(phase,stroke)
			var item=plate.keys[demo._row(facing)+key]
			var sample=[Vector2(item[0],item[1]),Vector2(item[2],item[3]),phase,key,lerpf(item[7],item[9],.86)]
			if course and course[-1][3]==key:course[-1]=sample
			else:course.append(sample)

func gleam(ui,at,indices):
	if indices.is_empty():return
	ui.draw_set_transform(at,.0,Vector2.ONE*SCALE)
	silk.draw(ui,indices)
	ui.draw_set_transform(Vector2.ZERO)

func sample(ui,at:Vector2):
	if not demo or orientation<0:
		for i in 7:
			var u=TAU*i/7.+ui.clock*4.
			ui.gem(at+Vector2.from_angle(u)*29.,4.,Color(ui.GOLD,.6+.38*sin(u)))
		return
	var tint=THREAD[selector]
	var amount=smoothstep(.0,1.,curtain)
	var zoom=SCALE
	var foot=at+Vector2(.0,FOOT)
	var key=plate.keys[pose]
	var tip=Vector2(key[0],key[1])
	var knot=foot+Vector2(key[4],key[5])*zoom
	ui.glow(foot+Vector2(0,7),274.,56.,ui.SHADE,amount)
	ui.glow(foot-Vector2(0,106),296.,324.,tint,.29*amount)
	silk.layout(a,course,selector,stroke,swing,.0,demo.hood(pose),true,amount)
	gleam(ui,foot,silk.path_behind)
	var wash=Color(1.11,1.08,1.21,amount)
	if facing.y>=-.45:
		ui.draw_set_transform(knot,.0,Vector2.ONE*zoom)
		demo.scarf(ui,Vector2.ZERO,wash)
		ui.draw_set_transform(Vector2.ZERO)
	plate.draw(ui,pose,foot,wash,zoom)
	if facing.y<-.45:
		ui.draw_set_transform(knot,.0,Vector2.ONE*zoom)
		demo.scarf(ui,Vector2.ZERO,wash)
		ui.draw_set_transform(Vector2.ZERO)
	gleam(ui,foot,silk.path_front)
	var edge=foot+tip*zoom
	var glow=amount*(.38+.53*float(moving)*exp(-108.*(swing-.38)*(swing-.38)))
	ui.glow(edge,88.,88.,tint,glow)
	ui.gem(edge,3.8,Color(Color.WHITE,glow))
	var stage=NAMES_OF_CUTS[selector][stroke] if moving else NAMES[selector]
	ui.centered(at-Vector2(0,202),stage,27,ui.PEARL,0,ui.TITLE)
	for i in 3:
		var p=at+Vector2(27*(i-1),-163)
		ui.gem(p,6,ui.GOLD)
		ui.gem(p,4,ui.TEAL if moving and i==stroke else ui.SHADE)
	var twist="LB or RB to rotate" if a.controller.active else "Drag to rotate" if a.touch else "Drag or use A and D to rotate"
	ui.centered(at+Vector2(0,257),twist,20,ui.GOLD)

func paint(ui,p):
	ui.book.title(p-Vector2(0,236),"Armory",36)
	for i in 3:
		var id=FIRST+i
		var at=p+Vector2(136*(i-1),-112)
		var box=Rect2(at-Vector2(62,60),Vector2(124,120))
		var current=selector==i
		ui.controls.append([box,id])
		var on=ui.active(box,id)
		if current or on:ui.glow(at,167.,174.,THREAD[i],.19+.052*sin(ui.clock*3.1))
		ui.sprite("rim0",at,114.,Color.WHITE if on or current else Color(.6,.62,.65))
		ui.sprite(GLASS[i],at,91.,Color.WHITE if current or owns(i) else Color(.53,.54,.67))
		if on or current:ui.nine("gilt",box,17,ui.TEAL if on else Color.WHITE)
		if i==a.sword:
			ui.gem(at+Vector2(0,52),8,ui.TEAL)
			ui.gem(at+Vector2(0,52),3.7,ui.PEARL)
		elif not owns(i):
			var q=at+Vector2(0,40)
			ui.draw_arc(q-Vector2(0,4),5.,PI,TAU,10,ui.PALE,2.,true)
			ui.draw_rect(Rect2(q-Vector2(8,3),Vector2(16,12)),ui.STEEL)
			ui.draw_rect(Rect2(q-Vector2(1.5,2),Vector2(3,6)),ui.SHADE)
	var i=selector
	var title=NAMES[i]
	ui.centered(p-Vector2(0,9),title,29,THREAD[i],0,ui.TITLE)
	ui.centered(p+Vector2(0,26),SKILL[i],20,ui.GOLD)
	for j in 2:
		ui.centered(p+Vector2(0,71+27*j),DESCRIPTION[i][j],23,ui.PEARL)
	var selected=selector==a.sword
	var hint=NEED[i] if not owns(i) else "Equipped" if selected else "Ready to equip"
	if selected and equipped()!=selector:hint="Ready after your current move"
	if failure==selector:hint="Couldn’t load the blade"
	ui.centered(p+Vector2(0,158),hint,21,ui.TEAL if selected else ui.GOLD)
	if not selected and owns(i) and failure!=selector:
		ui.button(p+Vector2(-91,229),158,"Back",0)
		ui.button(p+Vector2(91,229),181,"Equip" if not want_equip else "Drawing…",EQUIP,"primary")
	else:ui.button(p+Vector2(0,229),318,"Back",0)
