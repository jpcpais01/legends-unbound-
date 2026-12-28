extends RefCounted

const INDEX=preload("res://frame_index.gd")
const SPRITES=preload("res://poses.gd")
const ACTOR=preload("res://hero.gd")
const FIRST=80
const EQUIP=83
const INSPECT=84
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
	["Rising cut","Backhand","Starcut","Reversal"],
	["Still water","Ripcurl","Undertow","Riposte"],
	["Forehand","Heave","Thunderhead","Stormturn"]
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
var stand
var inspect:=false
var playhead=preload("res://playhead.gd").new()
var exhibit=preload("res://exhibit.gd").new()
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
const FOOT=77.
const SCALE=1.257

func _init(world):
	a=world

func owns(index:int)->bool:
	return INDEX.owns(index,a.records)

func begin():
	selector=a.sword
	failure=-1
	present()

func leave():
	playhead.reset()
	inspect=false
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
	if inspect:exhibit.open(a.overlay,selector)
	curtain=.0
	playhead.program(self)
	course.clear()
	demo=null
	plate=null
	want_equip=false
	orientation=-1
	var motion={}
	if selector==equipped():
		motion=a.painter.book.track
		preview={}
	elif selector==ready.get("slot",-1):
		preview=ready
	elif selector!=preview.get("slot",-1):
		preview={}
	if not preview.is_empty():motion=preview
	if not motion.is_empty():
		plate=SPRITES.new(motion)
		plate.adopt(stand)
		plate.setup(a.overlay,true)
		plate.stage.resize(plate.STUDIO.SALON,Vector2(230,278),SCALE)
		plate.reveal(a.overlay.material)
		stand=plate
		demo=ACTOR.new(plate)
		demo.fabric.orbit=true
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
	elif index==playhead.HOLD and not inspect:playhead.pause()
	elif index==INSPECT:
		inspect=not inspect
		if inspect:exhibit.open(a.overlay,selector)
		else:curtain=.0
		a.sound("leaf",-9.5,1.12 if inspect else .89)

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
	if selector==equipped():preview={}

func activate():
	if ready.is_empty():return
	# Don't change a hit in progress or let a swap cancel the recovery.
	# Its living stroke and every projectile keep their original origins.
	if a.swing>=.0 or a.cast or a.dash>.0 or a.settle>.0 or a.vows.active.has("mirror"):return
	a.painter.wear(ready)
	ready={}
	a.blade_path.clear()
	a.chain=.0
	a.combo=0
	a.overlay.book.likeness=a.painter.gallery
	a.overlay.book.actor=null
	a.frozen_scene=false

func floor_y(tilt:float)->float:
	return roundf(FOOT-106.*tilt)

func scale_at(tilt:float)->float:
	return SCALE*(1.-.43*maxf(tilt,.0))

func refresh(dt):
	if inspect:
		exhibit.advance(dt,a.overlay.book.turn_id!=-99,a.calm)
		return
	if not plate:return
	var dial=a.overlay.book
	var direction=dial.heading()
	var raised=plate.incline(dial.tilt,scale_at(dial.tilt))
	if raised or orientation<0:
		a.overlay.material.set_shader_parameter("study_scale",plate.stage.scale)
		a.overlay.material.set_shader_parameter("study_floor",floor_y(dial.tilt))
	silk.eye=plate.stage.lens
	if playhead.held and not raised and not playhead.changed and direction==facing and orientation>=0 and curtain>=1.:
		return
	if facing!=direction or orientation<0:
		orientation=dial.angle
		facing=direction
		# Rotate the entire trail with the camera. Never leave a ghost
		# from the previous view hanging across the blade.
		for i in course.size():
			var sample=course[i]
			course[i]=demo.impression(Vector2.ZERO,facing,sample[2],stroke,-1,sample[2]>=ACTOR.LINK_START)
	curtain=minf(1.,curtain+dt*6.8)
	var delta=.0 if playhead.held else minf(.051,dt)
	elapsed+=delta*playhead.RATE
	var now=elapsed/playhead.RATE
	var previous=swing
	var old=stroke
	var which=playhead.sample(elapsed)
	stroke=int(which.x)
	swing=which.y
	moving=swing>=.0
	if not moving or old!=stroke or swing>.673 or swing<previous or playhead.changed:course.clear()
	var link=moving and stroke<2 and swing>=ACTOR.LINK_START
	pose=demo.pose(facing,now,.0,0,swing,stroke,.0,0,.0,link)
	if moving:
		var heat=smoothstep(.15,.38,swing)*(1.-smoothstep(.41,.69,swing))
		demo.show_cut(facing,pose,now,swing,stroke,heat,-1,link)
	else:demo.show(facing,pose,now,.0)
	if playhead.changed:
		retime()
		playhead.changed=false
	demo.stream(delta,Vector2.ZERO,facing,Vector2.ZERO,swing,.0,stroke,pose)
	if course and swing<=course[-1][2]:return
	if swing>=.175 and swing<.675:
		var from=maxf(.168,course[-1][2] if course else swing-.315)
		var count=maxi(1,ceili(27.*(swing-from)))
		for i in range(1,count+1):
			var phase=lerpf(from,swing,float(i)/count)
			var sample=demo.impression(Vector2.ZERO,facing,phase,stroke,-1,phase>=ACTOR.LINK_START)
			if course and absf(course[-1][2]-phase)<.008:course[-1]=sample
			else:course.append(sample)

func retime():
	# Reconstruct the last half-second of the scarf on a seek. Running
	# the spring forwards from the same history avoids a backward lash
	# or a different pose every time the playhead crosses the mark.
	var cloth=demo.fabric
	cloth.set_up=false
	var step=1./36.
	var prior=elapsed/playhead.RATE-step*20.
	cloth.gust=fposmod(prior*1.72,TAU)
	cloth.beat=fposmod(prior*3.46*cloth.WEIGHT[demo.costume],TAU*4.)
	for j in 21:
		var tick=prior+j*step
		var segment=playhead.sample(tick*playhead.RATE)
		var phase=segment.y
		var band=int(segment.x)
		var key
		if phase>=.0:key=demo.cut_key(Vector2.RIGHT,phase,band,-1,phase>=ACTOR.LINK_START)
		else:key=demo.key_at(Vector2.RIGHT,demo.pose(Vector2.RIGHT,tick,.0,0,-1.,0,.0))
		var pin=Vector2(key[4],key[5])
		cloth.advance(step if j else .0,Vector2.ZERO,pin,Vector2.RIGHT,Vector2.ZERO,
			phase,.0,band,selector,demo.costume)

func gleam(ui,at,indices):
	if indices.is_empty():return
	ui.draw_set_transform(at.round(),.0,Vector2.ONE*plate.stage.scale)
	silk.draw(ui,indices)
	ui.draw_set_transform(Vector2.ZERO)

func sample(ui,at:Vector2):
	if inspect:
		exhibit.paint(ui,at,THREAD[selector],NAMES[selector])
		return
	if not demo or orientation<0:
		for i in 7:
			var u=TAU*i/7.+ui.clock*4.
			ui.gem(at+Vector2.from_angle(u)*29.,4.,Color(ui.GOLD,.6+.38*sin(u)))
		return
	var tint=THREAD[selector]
	var amount=smoothstep(.0,1.,curtain)
	var zoom=plate.stage.scale
	var foot=at+Vector2(.0,floor_y(ui.book.tilt))
	var key=plate.sight
	var tip=Vector2(key[0],key[1])
	ui.glow(foot+Vector2(0,7),274.,56.,ui.SHADE,.56*amount)
	plate.pedestal(ui,foot,zoom,amount)
	ui.glow(foot-Vector2(0,106),296.,324.,tint,.29*amount)
	silk.layout(a,course,selector,stroke,swing,.0,demo.hood(pose,facing),true,amount)
	var wash=Color(1.11,1.08,1.21,amount)
	var edge=foot+tip*zoom
	var glow=amount*(.38+.53*float(moving)*exp(-108.*(swing-.38)*(swing-.38)))
	ui.glow(edge,88.,88.,tint,glow)
	ui.gem(edge,3.8,Color(Color.WHITE,glow))
	plate.draw(ui,foot,wash,zoom)
	gleam(ui,foot,silk.path_behind)
	gleam(ui,foot,silk.path_front)
	var stage=NAMES_OF_CUTS[selector][stroke] if moving else NAMES[selector]
	ui.centered(at-Vector2(0,214),stage,27,ui.PEARL,0,ui.TITLE)
	playhead.ruler(ui,at,self)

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
	var mode="Moves" if inspect else "Inspect"
	if not selected and owns(i) and failure!=selector:
		ui.button(p+Vector2(-144,229),117,"Back",0,"button",21)
		ui.button(p+Vector2(-7,229),140,mode,INSPECT,"button",21)
		ui.button(p+Vector2(141,229),140,"Equip" if not want_equip else "Drawing…",EQUIP,"primary",21)
	else:
		ui.button(p+Vector2(-93,229),163,"Back",0)
		ui.button(p+Vector2(89,229),184,mode,INSPECT)
