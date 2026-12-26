extends RefCounted

# Experience and health change on the contact tick. The display is free
# to catch up a fraction later, passing through a full gauge once even
# when a single swing takes several opponents across a level boundary.
const GOAL=75
const HEALTH=60
const POWER=11
const FILL=236.
const HOLD=.093
const LIFE=2.37
const FRAME=Vector2(353.,84.)
const STRIP=Vector2(298.,48.)
var a
var displayed:=1
var points:=.0
var full:=.0
var lit:=-10.
var title:=-10.
var awards:=0
var slim:=false
var sparks:=PackedVector2Array()

func _init(world):
	a=world

func reset():
	displayed=a.level
	points=a.xp
	lit=-10.
	title=-10.
	awards=0
	slim=false
	full=.0
	sparks.clear()

func earn(amount:int):
	a.xp+=amount
	lit=a.time
	while a.xp>=GOAL:
		a.xp-=GOAL
		a.level+=1
		a.hero_hp=minf(a.maximum(),a.hero_hp+HEALTH+22.)
		if a.time-title>.79:
			awards=0
			slim=a.started and a.active[a.region] and not a.cleared[a.region] and a.region not in [5,a.BELLWATER]
		awards+=1
		title=a.time
		a.sound("level",-6.,1.)
		sparks.clear()
		for i in 12:
			var w=a.hero+Vector2.from_angle(2.4*i)*Vector2(53,26)
			sparks.append(w)

func tick(dt:float):
	if displayed==a.level and points==a.xp:return
	if displayed>a.level:
		reset()
		return
	while displayed<a.level:
		var remain=(GOAL-points)/FILL
		if dt<remain:
			points+=dt*FILL
			return
		points=GOAL
		dt-=remain
		if full+dt<HOLD:
			full+=dt
			return
		dt-=HOLD-full
		full=.0
		displayed+=1
		points=.0
	points=move_toward(points,float(a.xp),dt*FILL)

func fraction()->float:
	return points/GOAL

func age()->float:
	return a.time-title

func light():
	if age()>.81:return
	var v=age()
	var wake=smoothstep(.03,.24,v)*(1.-smoothstep(.26,.8,v))
	a.bounce(a.hero,a.GOLD,191.,.47*wake)

func orbit():
	# Rising filings begin on the ground, then follow the moving
	# Courier in a loose spiral. Leave the hands and face clear.
	if age()>.94 or a.threshold.age>=.0:return
	var glow=.46 if a.soft_light else 1.
	for i in sparks.size():
		var u=(age()-i*.014)/.742
		if u<=.0 or u>=1.:continue
		var b=2.4*i+u*(2.76 if i%2 else 1.65)
		var center=sparks[i].lerp(a.hero,smoothstep(.0,.48,u))
		var v=(1.-pow(1.-u,1.8))
		var h=(102.+(i%4)*19.)*v
		var pos=center+Vector2(72.*cos(b),31.*sin(b))*sin(u*PI)
		pos.y-=h
		var strength=sin(PI*u)*smoothstep(27.,67.,pos.distance_to(a.eye_line))
		var hue=a.IVORY if i%3==0 else a.GOLD
		a.halo(pos,hue,23.,.56*strength*glow)
		a.flare(pos,hue,14.+6.*float(i%3),b,strength*glow)
		a.draw_line(pos.round(),pos.round()+Vector2(-3.*sin(b),6.),Color(hue,strength),1.85)

func box()->Rect2:
	var left=roundf(a.bounds.x*.032)
	var top=roundf(a.bounds.y*.022)+(120. if a.touch else 8.)
	left+=24. if a.touch else 4.
	var y=top+8.*(1.-smoothstep(.022,.24,age()))-7.*smoothstep(2.,LIFE,age())
	return Rect2(Vector2(left,roundf(y)),STRIP if slim else FRAME)

func glint(ui,start:Vector2,width:float,coin:Vector2):
	var u=a.time-lit
	if u>.73:return
	var amount=(1.-smoothstep(.18,.73,u))*(.55 if a.soft_light else 1.)
	var p=start+Vector2(roundf(fraction()*width),.0)
	ui.glow(p,64.,24.,a.GOLD,.56*amount)
	ui.gem(p,5.,Color(a.IVORY,amount))
	if age()>.73:return
	ui.glow(coin,76.,62.,a.GOLD,.5*amount)
	var active=clampf(age()/.61,.0,1.)
	for j in 8:
		var d=Vector2.from_angle(PI*j/4.+active*.53)
		var q=coin+d*(14.+active*31.)
		ui.draw_line(q,q+d*4.,Color(a.GOLD,amount),1.42)

func boosts()->String:
	return "+%d max HP  ·  +%d%% base damage"%[awards*HEALTH,awards*POWER]

func ribbon(ui,v:float):
	var appear=smoothstep(.04,.31,v)
	var gain=(1.-smoothstep(1.81,LIFE,v))*appear
	var ink=Color("fbd78f",gain)
	var p=box().position
	var crest=p+Vector2(25.,24.)
	var region=ui.frames.rising
	region.size.x=roundf(36.+(region.size.x-36.)*appear)
	var width=roundf(region.size.x*STRIP.x/FRAME.x)
	ui.draw_texture_rect_region(ui.PANELS,Rect2(p,Vector2(width,STRIP.y)),region,Color(Color.WHITE,gain))
	ui.glow(crest,66.,49.,ink,.21)
	ui.sprite("compass",crest,48.,Color(Color.WHITE,gain))
	ui.draw_set_transform(crest,-.74*(1.-appear))
	ui.sprite("northstar",Vector2.ZERO,24.,Color(Color.WHITE,gain))
	ui.draw_set_transform(Vector2.ZERO)
	var reveal=gain*smoothstep(.16,.33,v)
	if reveal<.001:return
	ui.centered(p+Vector2(53,24),"Lv. %d"%a.level,18,Color(ink,reveal),-1,ui.TITLE)
	ui.gem(p+Vector2(116,24),3.,Color(ink,.64*reveal))
	var info="+%d HP    +%d%% damage"%[awards*HEALTH,awards*POWER]
	ui.centered(p+Vector2(128,24),info,18,Color(ui.PEARL,reveal),-1)

func banner(ui):
	if age()>LIFE:return
	var v=age()
	if slim:
		ribbon(ui,v)
		return
	var first=smoothstep(.012,.19,v)
	var unveil=smoothstep(.033,.32,v)
	var k=1.-smoothstep(1.922,LIFE,v)
	var fade=k*smoothstep(.246,.383,v)
	var p=box().position
	var crest=p+Vector2(43.,42.)
	var gold=Color("fbd78f")
	var sky=Color("8affeb")
	var w=roundf(36.+(FRAME.x-36.)*unveil)
	var clip=ui.frames.rising
	clip.size.x=w
	ui.draw_texture_rect_region(ui.PANELS,Rect2(p,clip.size),clip,Color(Color.WHITE,k*first))
	ui.glow(crest,118.,97.,gold,.38*k*first)
	ui.sprite("compass",crest,78.+8.*first,Color(Color.WHITE,k*first))
	ui.draw_set_transform(crest,-1.1*(1.-unveil))
	ui.sprite("northstar",Vector2.ZERO,39.+4.*sin(v*3.4),Color(Color.WHITE,k*first))
	ui.draw_set_transform(Vector2.ZERO)
	if fade>.0:
		ui.centered(p+Vector2(87,31),"Level %d"%a.level,24,Color(gold,fade),-1,ui.TITLE)
		var info=boosts()
		ui.centered(p+Vector2(88,56),info,18,Color(ui.PEARL,fade),-1)
	if v<.73:
		var q=smoothstep(.07,.673,v)
		var tip=p+Vector2(44.+269.*q,13.)
		var hot=sin(PI*q)*(.49 if a.soft_light else 1.)
		ui.glow(tip,86.,18.,gold,.66*hot)
		ui.gem(tip,5.,Color(a.IVORY,hot))
		ui.glow(crest,66.,60.,sky,.54*hot)
