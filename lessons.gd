extends RefCounted

# The first useful moment is more informative than a fifth line of help
# at the landing. No input, combat time or focus belongs to this layer.
const COMPLETE=28 # bits 2, 3 and 4 match Shard Fan, Sunburst and Flask
const SPAN=3.12
const GAP=7.6
const WORDS=["","","Strike from afar","Hit nearby foes","Restore health"]
var ui
var current:=-1
var age:=.0
var rest:=.0
var next:=.0
var retiring:=false
var visible_for:=.0

func _init(overlay):
	ui=overlay

func reset():
	current=-1
	age=.0
	rest=.0
	next=.0
	retiring=false
	visible_for=.0

func learned(k:int):
	# A checkpoint or normal settings write persists this. Never stop
	# a sword combo to save the preferences file.
	var a=ui.a
	var known=a.records.get("lessons",0)
	if known is not int:known=0
	if (known & (1<<k))==0:a.records["lessons"]=known|(1<<k)
	if current==k:
		current=-1
		rest=GAP

func suggest(known:int)->int:
	var a=ui.a
	if (known & 16)==0 and ui.available(4) and a.hero_hp<=a.maximum()*.47:return 4
	if rest>.0 or a.cleared[a.region] or a.cast or a.dash>.0:return -1
	var area=(known & 8)==0 and ui.available(3)
	var far=(known & 4)==0 and ui.available(2)
	if not area and not far:return -1
	var close=0
	var nearest=INF
	var target=Vector2.ZERO
	for m in a.enemies:
		if m.room!=a.region or not a.can_hit(m):continue
		var d=a.ground_distance(a.hero,m.p)
		if d<nearest:
			nearest=d
			target=m.p
		if d<a.SUN_RADIUS-74.:close+=1
	if area and close>=2:return 3
	if far and nearest>=251. and nearest<=491. and a.visible_line(a.hero,target):return 2
	return -1

func relevant()->bool:
	var a=ui.a
	if not ui.available(current):return false
	if current==4:return a.hero_hp<=a.maximum()*.72
	if a.cleared[a.region] or a.hero_hp<a.maximum()*.39:return false
	for m in a.enemies:
		if m.room!=a.region or not a.can_hit(m):continue
		var distance=a.ground_distance(m.p,a.hero)
		if current==2 and distance<548. and a.visible_line(a.hero,m.p):return true
		if current==3 and distance<a.SUN_RADIUS-28.:return true
	return false

func tick(dt:float):
	var a=ui.a
	var known=a.records.get("lessons",0)
	if known is not int:known=0
	if not a.hints or (known & COMPLETE)==COMPLETE or a.ascension or a.records.wins>0 or not a.started:
		if current>=0:reset()
		return
	rest=maxf(.0,rest-dt)
	# Leave the first approach, counters, story beats and musician alone.
	var free=a.run_time>1.82 and a.counter<=.0 and a.message_time<=.0 and a.dispatch.age<.0 and a.elegy.age<.0
	free=free and a.region<5 and a.post.target<0 and a.post.showing<0 and a.blessing_delay<=.0
	if not a.touch and ui.dock.pick(ui.mouse,ui.dock_pos)>=0:free=false
	if not free:
		if current>=0:
			if visible_for>1.38:learned(current)
			current=-1
		next=.42
		return
	if current>=0:
		age+=dt
		next-=dt
		if not retiring:
			visible_for+=dt
			if next<=.0:
				next=.136
				if not relevant():
					retiring=true
					age=maxf(age,SPAN-.26)
		if age>=SPAN:
			if retiring and visible_for<1.38:
				current=-1
				next=.58
			else:learned(current)
		return
	next-=dt
	if next>.0:return
	next=.14
	current=suggest(known)
	if current>=0:
		age=.0
		visible_for=.0
		retiring=false

func words(k:int)->String:
	var binding=""
	if ui.a.controller.active:binding=ui.a.controller.LABELS[k]+"   "
	elif not ui.a.touch:binding=ui.KEYS[k]+"   "
	return binding+ui.LABELS[k]+"   ·   "+WORDS[k]

func caption(p:Vector2):
	var a=ui.a
	var opacity=smoothstep(.0,.21,age)*(1.-smoothstep(SPAN-.26,SPAN,age))
	if opacity<.001:return
	var k=current
	var hue=ui.ACCENTS[k].lightened(.28)
	var title=words(k)
	var width=ui.size_of(title,21)
	var left=p-Vector2(width*.5+22.,.0)
	var ribbon=Vector2(0.,3.5*(1.-opacity)) if not a.calm else Vector2.ZERO
	var tint=Color(hue,opacity)
	var middle=p+ribbon
	ui.glow(middle,maxf(499.,2.05*width),106.,Color("090718"),opacity)
	ui.glow(middle,maxf(371.,1.4*width),63.,Color("090718"),opacity*.76)
	ui.sprite("rim"+str(k),left+ribbon,44.,Color(Color.WHITE,opacity))
	ui.sprite(ui.GLASS[k],left+ribbon,34.,Color(Color.WHITE,opacity))
	ui.centered(middle+Vector2(22.,0.),title,21,Color(ui.PEARL,opacity))
	for s in [-1,1]:
		var root=middle+Vector2(s*(.5*width+57.),0.)
		ui.gem(root,4.7,tint)
		ui.draw_line(root,root+Vector2(23.*s,.0),Color(hue,opacity*.62),1.3)
	var swing=.5 if a.soft_light else .5-.5*cos(age*6.4)
	if a.touch:
		var at=ui.button_center(k)
		var radius=ui.radius(k)+4.
		var alpha=opacity*ui.glass_opacity[k]
		var phase=-.5*PI+(.0 if a.calm else .54*age)
		for j in 2:
			var begin=phase+PI*j
			ui.draw_arc(at,radius,begin-1.026,begin+1.026,29,Color(hue,alpha*(.69+.22*swing)),1.9,true)
			var glint=at+Vector2.from_angle(begin)*radius
			ui.glow(glint,57.,57.,hue,alpha*(.25+.41*swing))
			ui.gem(glint,4.5+swing,Color(ui.PEARL,alpha))
	else:
		var at=ui.dock_pos-ui.dock.OFFSET+Vector2(ui.dock.ACTIONS[k],85)
		ui.draw_rect(Rect2(at-Vector2(29,25),Vector2(58,50)),Color(hue,.78*opacity),false,1.9)
		for side in [-1,1]:
			var peak=at+Vector2(29*side,-25)
			ui.glow(peak,41.,41.,hue,opacity*(.33+.36*swing))
			ui.gem(peak,4.2,tint)
