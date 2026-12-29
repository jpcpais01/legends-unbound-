extends RefCounted

# A separate idle rig lets the adventurer stand in the gallery while
# the battlefield (including any mid-cut pose) remains exactly frozen.
const LIGHTS=preload("res://votives.gd")
const GALLERY=preload("res://art/alcove.png")
const SUN=Color("ffb550")
const LILAC=Color("d9a1ff")
const BLUE=Color("77ceff")
const NIGHT=Color("0c0a19fa")
const INK=Color("090718")
const BOON_HUES=[SUN,BLUE,LILAC]
const TRIPTYCH=preload("res://art/triptych.png")
const WINDOW=Vector2(336,194)
const CARD=Vector2(350,458)
const CENTRE=[Vector2(168,76),Vector2(172,54),Vector2(146,84)]
const COMBAT=[
	["Starcut","Hold for three cuts. The last is critical."],
	["Veil Step","Dodge a hit, then strike to leap back in."],
	["Shard Fan","Fire five shards from the sword point."],
	["Sunburst","Slam the ground to release a wave of fire."],
	["Crimson Flask","Recover up to 48% of your health."]
]
var ui
var actor
var likeness
var spin:=2.
var target:=INF
var angle:=2:
	set(value):
		angle=posmod(value,16)
		spin=angle
		target=INF
var turn_id=-99
const LOW_VIEW=-.43
const HIGH_VIEW=.327
var tilt:=.0
var elevation:=.0
var rise_start:=.0
var anchor_y:=.0
var turn_at=.0
var turn_from:=1.
var turn_drag=false
var dais=preload("res://orrery.gd").new()
var salon=preload("res://aviary.gd").new()
var visitors=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var visitor_scale=[1.,1.,1.]

func _init(canvas):
	ui=canvas

func refresh(dt):
	salon.open()
	if ui.a.panel=="dance":
		ui.wedding.refresh(dt)
		ui.a.companions.prepare(ui)
		ui.a.post.prepare(ui,ui.wedding.clock,true)
		ui.a.lumen.prepare_portrait(ui,ui.wedding.clock)
		return
	if ui.a.panel=="letters" or ui.a.panel=="map":
		ui.a.post.prepare(ui,ui.clock)
		if ui.a.panel=="map":ui.a.companions.prepare(ui)
		if ui.a.panel=="letters":ui.letters.age+=dt
		return
	if ui.a.panel=="field":
		if not ui.field.practicing:follow(dt)
		ui.field.refresh(dt)
		return
	if can_turn():follow(dt)
	if ui.a.panel=="armory":
		ui.a.armory.refresh(dt)
		return
	if ui.a.panel not in ["pause","victory","death","records","wardrobe"]:return
	ui.a.lumen.prepare_portrait(ui,ui.clock)
	ui.a.companions.prepare(ui)
	if not actor:
		actor=preload("res://hero.gd").new(likeness)
		actor.fabric.orbit=true
	actor.costume=ui.a.wardrobe.preview if ui.a.panel=="wardrobe" else ui.a.costume
	var face=heading()
	likeness.incline(tilt,portrait_zoom())
	var key=actor.pose(face,ui.clock,.0,0,-1.,0,.0)
	actor.show(face,key,ui.clock,.0)
	actor.stream(minf(dt,.07),Vector2.ZERO,face,Vector2.ZERO,-1.,.0,0,key)
	if ui.a.rescued.has(true):shepherd(dt)

# Give the point, hood and moving hem room, including a pitched view.
# The flock flies beyond the figure, so even a fast swipe cannot draw
# a wing across the weapon. Each visitor keeps its own part of the arch.
func shepherd(dt:float):
	var frame=likeness.sight
	var foot:=Vector2(-1,portrait_floor())
	var gain:=portrait_zoom()
	var tip:=Vector2(frame[0],frame[1])*gain+foot
	var grip:=Vector2(frame[2],frame[3])*gain+foot
	var hood:=Vector2(frame[10],frame[11])*gain+foot
	var eye:Vector2=likeness.stage.lens
	var cloth=actor.fabric
	var tail:=PackedVector2Array()
	for j in range(0,cloth.RIBS+1,3):
		var rib:Vector3=likeness.stage.pin+cloth.center[j]
		tail.append(foot+Vector2(rib.x,rib.y*eye.x-rib.z*eye.y)*gain)
	for i in 3:
		if not ui.a.rescued[i]:continue
		var clock:float=ui.clock
		var seat:Vector2=[Vector2(-117,-144),Vector2(116,-155),Vector2(-5,-181)][i]
		var air:=seat+Vector2(12.*sin(1.47*clock+2.6*i),cos(clock*2.39+2.17*i)*7.)
		var edge:=Geometry2D.get_closest_point_to_segment(air,grip,tip)
		var dist:=minf(air.distance_to(edge),air.distance_to(hood)-23.)
		for q in tail:dist=minf(dist,air.distance_to(q)-8.)
		var evade:=1.-smoothstep(48.,109.,dist)
		var aim:=air
		if i<2:
			var side:=1. if i else -1.
			aim.y-=39.*evade
			aim.x+=side*clampf((air.x-edge.x)*side+5.,-14.,14.)*evade
			aim.x=side*clampf(side*aim.x,98.,134.)
		else:
			aim.y-=14.*evade
			aim.x+=evade*clampf(-edge.x*.24,-16.,16.)
		var pull:=1. if visitors[i]==Vector2.ZERO or ui.a.calm else 1.-exp(-dt*(5.+11.*evade))
		visitors[i]=visitors[i].lerp(aim,pull)
		visitor_scale[i]=lerpf(visitor_scale[i],1.-.2*evade,pull)

func can_turn()->bool:
	if ui.a.panel=="field":return not ui.field.practicing
	return ui.a.panel in ["pause","victory","death","records","wardrobe","armory"]

func heading()->Vector2:
	# A swipe controls the true azimuth. Only project it into floor
	# coordinates on the way out, so a turn has constant angular speed.
	return (Vector2.from_angle(PI*spin/8.)*Vector2(1.,.695)).normalized()

func pitch(value:float):
	elevation=clampf(value,LOW_VIEW,HIGH_VIEW)

func follow(dt:float):
	if ui.a.calm or absf(elevation-tilt)<.0008:tilt=elevation
	else:tilt=lerpf(tilt,elevation,1.-exp(-dt*(62. if turn_id!=-99 else 24.)))
	if target==INF:return
	var delta=fposmod(target-spin+8.,16.)-8.
	var gain=1.-exp(-dt*(62. if turn_id!=-99 else 27.))
	if absf(delta)<.002 or ui.a.calm:
		spin=target
		target=INF
	else:spin=fposmod(spin+gain*delta,16.)

func seek(azimuth:float):
	var old=spin
	angle=roundi(azimuth)
	if ui.a.panel=="field" and turn_id!=-99:
		spin=fposmod(azimuth,16.)
	else:
		spin=old
		target=fposmod(azimuth,16.)

func step(diff:int):
	var start=target if target!=INF else spin
	seek(roundf(start)+diff)

func steer(velocity:Vector2,dt:float):
	if turn_id!=-99 or not can_turn():return
	if velocity.length()<.194:return
	var force=velocity.normalized()*clampf((velocity.length()-.194)*1.28,.0,1.)
	if ui.a.armory.inspect:
		ui.a.armory.exhibit.turn(force.x*dt*3.14,-force.y*dt*3.14)
	elif ui.a.panel=="armory" and absf(force.y)>maxf(.175,1.43*absf(force.x)):
		var hand=ui.a.armory
		var list=hand.playhead
		list.scrub(hand,fposmod(hand.elapsed-dt*force.y*.618,list.period))
	else:
		var start=target if target!=INF else spin
		seek(start+dt*9.67*force.x)
		if ui.a.panel not in ["field","armory"] and absf(force.y)>.16:
			pitch(elevation+dt*1.14*force.y)

func turn_area():
	return Rect2(ui.a.center-Vector2(470.,215.),Vector2(440.,400.))

func grab(id,p):
	if turn_id!=-99:return
	turn_id=id
	turn_at=p.x
	anchor_y=p.y
	rise_start=tilt
	turn_drag=false
	turn_from=spin
	target=INF
	if ui.a.armory.inspect:ui.a.armory.exhibit.grab(p)

func turn(to):
	if ui.a.armory.playhead.seeking:
		ui.a.armory.playhead.seek(ui.a.armory,to)
		return
	if ui.field.seeking:
		ui.field.seek(to)
		return
	if ui.a.armory.inspect:
		if turn_drag or ui.a.armory.exhibit.anchor.distance_squared_to(to)>36.:
			turn_drag=true
			ui.a.armory.exhibit.move(to)
		return
	var x=to.x-turn_at
	var y:float=to.y-anchor_y if ui.a.panel!="field" else .0
	if absf(x)>5. or absf(y)>7.:turn_drag=true
	if turn_drag:
		var distance=x*smoothstep(5.,17.,absf(x))
		seek(turn_from+distance/22.)
		if ui.a.panel!="field":
			var slack=7.+minf(absf(x)*.16,19.)
			var travel=y*smoothstep(slack,slack+17.,absf(y))
			pitch(rise_start+travel*.00389)

func let_go():
	if ui.a.armory.playhead.seeking:
		ui.a.armory.playhead.seeking=false
		turn_id=-99
		return
	if ui.field.seeking:
		ui.field.cancel()
		return
	if not turn_drag:
		if ui.a.armory.inspect:ui.a.armory.exhibit.flip()
		else:step(1)
	turn_id=-99

# Framing is a function of the lens alone. As the view rises the
# projecting point takes up more space below the feet. Leave room
# for its entire orbit above the lettering, even on Glassreed.
func portrait_floor()->float:
	return roundf(133.-45.*minf(tilt,.0)-207.*maxf(tilt,.0))

func portrait_zoom()->float:
	return 2.*(1.-.26*maxf(tilt,.0))

func gallery(at,won):
	var a=ui.a
	var rect=Rect2(at-Vector2(232,285),Vector2(464,570))
	ui.draw_texture_rect_region(GALLERY,rect,Rect2(928 if a.panel=="armory" else 464*int(won),0,464,570))
	var light=SUN if won else ui.a.wardrobe.THREAD[ui.a.wardrobe.preview] if ui.a.panel=="wardrobe" else BLUE
	var time=ui.clock
	var origin=rect.position
	if won and a.posted:LIGHTS.morning(ui,at)
	for j in 35:
		var t=fposmod(j*.881-time*(.017+.007*(j%3)),1.)
		var p=origin+Vector2(228.+sin(13.*j)*155.+7*sin(j+time*1.7),54.+341.*t)
		var pulse=(.51+.48*sin(87*j+time*1.72))*sin(t*PI)
		if j%4==0:ui.glow(p,35.,35.,light,pulse*.41)
		ui.gem(p,2.4,Color(ui.PEARL,pulse))
	for k in [-1,1]:
		var intensity=.48+.061*sin(10.*time+4*k)+.04*sin(17.*time)
		var p=at+Vector2(k*195,83 if a.panel=="armory" else 116)
		ui.glow(p,179.,168.,Color("ff974e"),intensity)
		ui.glow(at+Vector2(k*190.,38.),69.,76.,Color("69ffd7"),intensity*.78)
	if a.panel=="armory":
		if not a.armory.inspect:dais.display(ui,at,a.armory.floor_y(tilt),tilt,spin,true)
		a.armory.sample(ui,at)
		ui.nine("gilt",rect.grow(6.))
		return
	var foot=at+Vector2(-1,portrait_floor())
	var zoom=portrait_zoom()
	dais.display(ui,at,portrait_floor(),tilt,spin,false)
	ui.glow(foot+Vector2(-13,6),306.,57.,INK,.53)
	ui.glow(foot,162.,39.,INK,.62)
	ui.glow(foot-Vector2(0,125),335.,350.,light,.23)
	if not actor or likeness.sight.is_empty():refresh(.016)
	var frame=likeness.sight
	var col=Color(1.19,1.12,1.16) if won else Color(1.13,1.11,1.22)
	likeness.pedestal(ui,foot,zoom)
	var tip=foot+Vector2(frame[0],frame[1])*zoom
	ui.glow(tip,86.,86.,light,.48+.073*sin(time*4.))
	for i in 3:
		if not a.rescued[i]:continue
		var m=at+visitors[i]
		var size=visitor_scale[i]
		ui.glow(m,116.*size,119.*size,a.companions.HUES[i],.43)
		a.companions.gallery[i].present(ui,m,size)
	likeness.draw(ui,foot,col,zoom)
	a.lumen.portrait(ui,foot,time)
	ui.nine("gilt",rect.grow(6.))
	if a.panel=="wardrobe":
		ui.centered(at+Vector2(0,231),"The Courier",25,ui.PEARL,0,ui.TITLE)
		var twist="LB or RB to rotate" if a.controller.active else "Drag to turn and tilt"
		ui.centered(at+Vector2(0,258),twist+"   ·   Cosmetic only",19,ui.GOLD)
		return
	ui.centered(at+Vector2(0,230),"The Spire at Dawn" if won else ui.chart.name_of(a.navigator.nearest()),26,ui.PEARL,0,ui.TITLE)
	var message="Level %d    ·    %d Ruin Shards    ·    %s"%[a.level,a.loot_count,ui.timecode(a.run_time)]
	ui.centered(at+Vector2(0,258),message,20,ui.GOLD)

func title(p,text,size=32):
	ui.glow(p,472.,140.,Color("99568e"),.12)
	ui.centered(p,text,size,ui.PEARL,0,ui.TITLE)
	ui.sprite("ornament",p+Vector2(0,37))

func side():
	var a=ui.a
	var p=a.center
	var win=a.panel=="victory"
	ui.plate(Rect2(p-Vector2(487,296),Vector2(974,592)),NIGHT)
	gallery(p-Vector2(244,0),win)
	var m=p+Vector2(235,0)
	ui.sprite("crest",m-Vector2(0,294))
	if a.panel=="pause":
		title(m-Vector2(0,223),"Starfall",39)
		var txt="Ascent %d"%a.ascension if a.ascension else "The Shattered Spire"
		ui.centered(m-Vector2(0,150),txt,23,ui.GOLD)
		ui.button(m-Vector2(0,85),342,"Resume",0,"primary",24)
		ui.button(m-Vector2(0,19),342,"Chart the Isles",5)
		ui.button(m+Vector2(-88,47),170,"Journey",6,"button",21)
		ui.button(m+Vector2(88,47),170,"Wardrobe",13,"button",21)
		ui.button(m+Vector2(-88,113),170,"How to play",1,"button",21)
		ui.button(m+Vector2(88,113),170,"Settings",7,"button",21)
		ui.button(m+Vector2(-88,183),170,"Armory",14,"button",21)
		ui.button(m+Vector2(88,183),170,"New journey",4,"danger",21)
		var rest="Clear the stair to save a checkpoint."
		if a.cleared[0]:rest="Checkpoint   ·   "+ui.chart.name_of(a.checkpoint if a.roost<0 else a.roost+a.WORLD.FIRST_AERIE)
		ui.centered(m+Vector2(0,245),rest,19,ui.PALE)
	elif a.panel=="armory":
		a.armory.paint(ui,m)
	elif a.panel=="wardrobe":
		a.wardrobe.paint(ui,m)
	elif a.panel=="records":
		title(m-Vector2(0,232),"Journey")
		records(m)
	else:
		title(m-Vector2(0,220),"Daybreak" if win else "A Falling Star",35)
		if not win and a.elegy.source!="":a.elegy.caption(ui,m)
		else:ui.centered(m-Vector2(0,141),"All three moths fly free." if win and a.records.full>0 and a.rescued.count(true)==3 else "Light returns to the Spire." if win else "The stars remember where you fell.",23,ui.GOLD)
		var stats=[["Foes slain",a.kills],["Perfect steps",a.feats.steps],["Blows turned",a.feats.returns+a.feats.binds],["Guards broken",a.feats.breaks]]
		table(m-Vector2(0,84),stats,308,36)
		if win and a.posted==7:
			ui.centered(m+Vector2(0,97),"A wedding invitation awaits you.",21,ui.GOLD)
			ui.button(m+Vector2(0,160),358,"The First Dance",17,"primary",24)
			ui.button(m+Vector2(-94,230),180,"Ascend   ·   %d"%(a.ascension+1),0,"button",21)
			ui.button(m+Vector2(94,230),180,"Fresh journey",1,"button",21)
		elif win:
			ui.centered(m+Vector2(0,99),"Ascend with your blessings to face stronger foes.",20,ui.PALE)
			ui.button(m+Vector2(0,163),340,"Ascend   ·   %d"%(a.ascension+1),0,"primary")
			ui.button(m+Vector2(0,230),340,"Fresh journey",1)
		else:
			var spot=a.roost+a.WORLD.FIRST_AERIE if a.roost>=0 else a.checkpoint
			ui.centered(m+Vector2(0,105),"Return to "+ui.chart.name_of(spot).replace("The ","the "),23,ui.TEAL)
			ui.button(m+Vector2(0,165),340,"Rise again",0,"primary")
			ui.button(m+Vector2(0,230),340,"Study "+a.elegy.source if a.elegy.page>=0 else "Field guide",15, "button",21)

func table(p,rows,w,h):
	for j in rows.size():
		var origin=p+Vector2(0,j*h)
		var q=origin+Vector2(-w*.5,h*.47)
		ui.draw_line(q,q+Vector2(w,0),Color("312d45"))
		ui.centered(origin-Vector2(w*.5,0),rows[j][0],21,ui.PALE,-1)
		ui.centered(origin+Vector2(w*.5,0),str(rows[j][1]),22,ui.PEARL,1)

func records(p):
	var a=ui.a
	for i in 3:
		var m=p+Vector2((i-1)*131,-131)
		ui.sprite("rim0",m,64.)
		ui.sprite("glass"+str(i+5),m,50.,Color.WHITE if a.skills[i] else Color("524966"))
		ui.centered(m+Vector2(0,46),a.blessings.NAMES[i]+"  "+str(a.skills[i]),19,ui.PEARL if a.skills[i] else ui.PALE)
	var fastest=ui.timecode(a.records.fastest) if a.records.wins else "–"
	var rows=[
		["Foes slain",str(a.kills)],["Perfect steps",a.feats.steps],["Blows turned",a.feats.returns+a.feats.binds],
		["Companions",str(a.rescued.count(true))+" / 3"],["Journeys completed",a.records.wins],
		["Fastest time",fastest],["All moths rescued",a.records.full]]
	table(p-Vector2(0,39),rows,339,33)
	ui.button(p+Vector2(148,232),102,"Back",0,"button",21)
	ui.button(p+Vector2(-126,232),146,"Field guide",15,"primary",21)
	ui.button(p+Vector2(22,232),138,"Letters",16,"button",21)

func promise(i:int,rank:int)->Array:
	var b=ui.a.blessings
	match i:
		0:return ["+%d%% sword damage"%(rank*b.STEEL),"Finish a chain or counter to send","a wave of fire for %d damage."%(rank*b.CARVING)]
		1:return ["+%d HP and +%d energy per sword hit"%[rank*b.SAP,rank*b.MANA],"Each foe hit by a spell sends","a swallow to restore %d HP."%(rank*b.HEAL)]
		_:return ["%d base damage on contact"%(rank*b.EMBER),"Dash through foes to call a","comet for %d more damage."%(rank*b.METEOR)]

func sanctuary(at:Vector2,i:int,tint:Color,on:bool):
	var t=ui.clock
	var pin=at+CENTRE[i]
	var lamp=.22+.093*cos(t*1.83+i)
	var pulse=smoothstep(.04+i*.06,.84+i*.06,ui.age)
	var strength=.2 if on else -.09+.09*pulse
	var ink=1.+strength*.67
	ui.draw_texture_rect_region(TRIPTYCH,Rect2(at.round(),WINDOW),Rect2(Vector2(WINDOW.x*i,0.),WINDOW),Color(ink,ink,ink))
	ui.glow(pin,151.,153.,tint,lamp*(.76 if ui.a.soft_light else 1.))
	if i==1:
		for j in 3:
			var u=fposmod(t*.091+j*.103,1.)
			var offset=Vector2(15.+303.*u,92.+17.*sin(4.5*u+j)-25.*u-13*j)
			var pos=at+offset
			var rect=Rect2(0,648+76*(floori(t*46.+j*3.)%16),80,76)
			var extent=Vector2(23.,22.)*(1.-.219*j)
			var color=Color(Color.WHITE,minf(1.,sin(PI*u)*1.6))
			ui.draw_texture_rect_region(ui.a.blessings.INK,Rect2((pos-extent*.5).round(),extent.round()),rect,color)
	if i==2:
		for j in 4:
			var u=fposmod(.51*t+.28*j,1.)
			var origin=at+Vector2(104.+63*j,4.+j*6.)
			var tip=origin+Vector2(-71.,53.)*u
			var weight=sin(PI*u)
			var end=tip+Vector2(17.,-13.)*weight
			ui.draw_line(end,tip,Color(tint,.81*weight),1.)
			ui.gem(tip,3.*weight,Color(ui.PEARL,weight))
	for j in 22:
		var u=fposmod(j*.63+t*(.15 if not i else .073),1.)
		var pos=at+Vector2(168.+146.*sin(j*3.1+u*.44),22.+139.*(1.-u))
		var glow=sin(PI*u)
		if j%4==0:ui.glow(pos,21.,24.,tint,.6*glow)
		ui.gem(pos,1.81+.85*sin(5.3*j),Color(tint,.84*glow))
	var side_color=Color(tint,.51)
	var edge=at+Vector2(168.,184.)
	for side in [-1,1]:
		var pen=edge+Vector2(42*side,0)
		var end=edge+Vector2(side*149,0)
		ui.draw_line(pen,end,side_color)
		ui.gem(pen+Vector2(25*side,0),4.,tint)
		ui.gem(end,3.,side_color)

func card(i:int):
	return Rect2(ui.a.center+Vector2((i-1)*365.,58.)-CARD*.5,CARD)

func choices():
	var a=ui.a
	var p=a.center
	var place=a.TITLES[a.checkpoint]
	ui.plate(Rect2(p-Vector2(566,310),Vector2(1132,620)),NIGHT)
	ui.sprite("crest",p-Vector2(0,308))
	title(p-Vector2(0,257),"Choose a blessing",34)
	ui.centered(p-Vector2(0,197),place+"   ·   Keep these blessings when you ascend.",21,ui.PALE)
	for i in 3:
		var tint=BOON_HUES[i]
		var b=card(i)
		var mid=b.get_center()
		ui.controls.append([b,i])
		var on=ui.active(b,i)
		var skin="gilt" if on else "edge"
		ui.plate(b,Color("0e0c1a"),skin)
		if on:ui.glow(mid+Vector2(0,131),359.,244.,tint,.142)
		sanctuary(b.position+Vector2(7,7),i,tint,on)
		ui.nine(skin,b)
		var q=mid-Vector2(0,39+2*sin(1.7*ui.clock+i))
		ui.glow(q,273.,258.,tint,.21 if on else .16)
		for j in 3:
			var t=ui.clock*.22+TAU*j/3.
			ui.draw_arc(q,53.,t,t+1.79,30,Color(tint,.62),1.,true)
			ui.gem(q+Vector2.from_angle(t)*53.,4,tint)
		ui.sprite("rim0",q,105.)
		ui.sprite("glass"+str(i+5),q,82.)
		ui.centered(mid+Vector2(0,36),a.blessings.NAMES[i],26,tint,0,ui.TITLE)
		var next=a.skills[i]+1
		var copy=promise(i,next)
		ui.centered(mid+Vector2(0,70),copy[0],21,tint.lightened(.48))
		for j in 2:
			ui.centered(mid+Vector2(0,102+25*j),copy[j+1],20,ui.PALE)
		var text=("Rank " if next==1 else "Upgrade to rank ")+str(next)
		if not a.touch and not a.controller.active:text=str(i+1)+"    ·    "+text
		ui.button(mid+Vector2(0,179),266,text,i,"primary" if on else "button",21)

func settings():
	var a=ui.a
	var p=a.center
	ui.plate(Rect2(p-Vector2(442,300),Vector2(884,600)),NIGHT)
	ui.sprite("crest",p-Vector2(0,297))
	title(p-Vector2(0,240),"Settings")
	var l=p-Vector2(151,62)
	var r=p+Vector2(256,-62)
	ui.slide(l-Vector2(0,101),490,"Music",60,"music_level")
	ui.slide(l-Vector2(0,36),490,"Sound effects",61,"effects_level")
	ui.slide(l+Vector2(0,29),490,"Touch size",62,"pad_scale")
	ui.switch(r-Vector2(0,101),287,"Sound",2,not a.muted)
	ui.switch(r-Vector2(0,36),287,"Camera shake",3,not a.calm)
	ui.switch(r+Vector2(0,29),287,"Softer flashes",8,a.soft_light)
	ui.switch(r+Vector2(0,94),287,"Hints & trail",9,a.hints)
	ui.switch(r+Vector2(0,159),287,"Vibration",18,a.vibration)
	if a.touch:
		for j in 5:
			var at=l+Vector2((j-2)*74.,94.)
			ui.sprite("rim"+str(j),at,52.*a.pad_scale)
			ui.sprite(a.armory.GLASS[a.painter.weapon] if j==0 else "glass"+str(j),at,41.*a.pad_scale)
	else:ui.centered(l+Vector2(0,98),"Touch size affects the joystick and action buttons.",21,ui.PALE)
	ui.button(l+Vector2(0,159),486,"Arrange touch controls",a.THUMBS.CHANGE)
	ui.switch(l+Vector2(-125,224),238,"Frame times",a.METER.TIMINGS,a.frame_times)
	ui.switch(l+Vector2(125,224),238,"Safe sprites",a.COURIER_SPRITES,a.safe_sprites)
	ui.switch(r+Vector2(0,224),287,"High refresh",a.METER.REFRESH,a.high_refresh)
	ui.button(p+Vector2(-126,240),232,"Back",0,"primary")
	ui.button(p+Vector2(126,240),232,"Defaults",11)

func guide():
	var a=ui.a
	var p=a.center
	ui.plate(Rect2(p-Vector2(539,302),Vector2(1078,604)),NIGHT)
	ui.sprite("crest",p-Vector2(0,299))
	title(p-Vector2(0,241),"The Art of the Blade",31)
	var l=p-Vector2(491,0)
	for i in 5:
		var q=l+Vector2(22,-149+i*80)
		ui.sprite("rim"+str(i),q,72.)
		var blade=a.painter.weapon
		ui.sprite(a.armory.GLASS[blade] if i==0 else "glass"+str(i),q,56.)
		var key=["Hold sword","Swipe or tap the bird","Tap the violet shards","Tap the sun","Tap the bottle"][i] if a.touch else ["J or left click","Space or right click","K","L","Q"][i]
		if a.controller.active:key=["X or RT","A or LT","RB","Y","LB"][i]
		var add="   ·   %d energy"%int(a.COST[i]) if a.COST[i]>0 else ""
		var caption=a.armory.NAMES[blade] if i==0 else COMBAT[i][0]
		ui.centered(q+Vector2(53,-15),caption+"   ·   "+key+add,21,ui.GOLD,-1)
		ui.centered(q+Vector2(53,14),COMBAT[i][1],21,ui.PEARL,-1)
	var x=p.x+23
	ui.draw_line(Vector2(x,p.y-183),Vector2(x,p.y+196),Color("634731"),1.)
	for k in [-1,1]:ui.gem(Vector2(x,p.y+5+189*k),7.,ui.GOLD)
	var entries=[
		["Movement",("Drag on the right. Reach farther to run." if a.left_hand else "Drag on the left. Reach farther to run.") if a.touch else "WASD or arrows to run. Hold Shift to walk."],
		["Blade","Meet a shot mid-swing to return it."],
		["Guard","Break the teal gauge with critical hits and","counters. Exposed bosses take 27% extra damage."],
		["Shards","Ruin Shards strengthen all your attacks."],
		["Isles","Tap the map to mark a destination." if a.touch else "Press M to mark a destination on the map."]]
	if a.controller.active:
		entries[0][1]="Move with the left stick. Aim with the right."
		entries[4][1]="Press View to mark a destination on the map."
	var y=p.y-166
	for row in entries:
		ui.centered(Vector2(x+35,y),row[0],22,ui.TEAL,-1)
		for j in range(1,row.size()):
			ui.centered(Vector2(x+35,y+j*25),row[j],21,ui.PEARL,-1)
		y+=71+(row.size()-2)*26
	ui.button(p+Vector2(137,249),260,"Back",0)
	ui.button(p+Vector2(-137,249),260,"Field guide",15,"primary")

func reset_dialog():
	var p=ui.a.center
	ui.plate(Rect2(p-Vector2(348,190),Vector2(696,380)),NIGHT)
	title(p-Vector2(0,109),"Start anew?")
	ui.centered(p-Vector2(0,18),"This replaces your checkpoint, blessings and companions.",23,ui.PEARL)
	ui.centered(p+Vector2(0,18),"Your records and settings will stay.",21,ui.PALE)
	ui.button(p+Vector2(-143,112),259,"Keep playing",0,"primary")
	ui.button(p+Vector2(143,112),259,"Start anew",1,"danger")

func paint():
	match ui.a.panel:
		"pause","victory","death","records","wardrobe","armory":side()
		"settings":settings()
		"layout":ui.layout.paint()
		"boon":choices()
		"map":ui.chart.detail()
		"help":guide()
		"field":ui.field.paint()
		"letters":ui.letters.paint()
		"dance":ui.wedding.paint()
		"reset":reset_dialog()
