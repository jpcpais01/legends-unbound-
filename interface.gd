extends "res://cabinet.gd"

const LAYOUT=preload("res://thumbs.gd")
const RADII=LAYOUT.RADII
var layout=LAYOUT.new(self)
const ACCENTS=[Color("ffb879"),Color("ffe5a0"),Color("be94ff"),Color("ff9661"),Color("f17c92")]
const READY=["rim0","rim1","rim2","rim3","rim4"]
const GLASS=["glass0","glass1","glass2","glass3","glass4"]
const HP=Color("df4140")
const MAP=preload("res://chart.gd")
var chart=MAP.new(self)
var lessons=preload("res://lessons.gd").new(self)
var book=preload("res://menus.gd").new(self)
var wedding=preload("res://wedding.gd").new(self)
var letters=preload("res://letters.gd").new(self)
var field=preload("res://fieldbook.gd").new(self)
var depressed=[.0,.0,.0,.0,.0]
var glass_opacity=[1.,1.,1.,1.,1.]
var lit=[.0,.0,.0,.0,.0]
var cd=[.0,.0,.0,.0,.0]
var was_ready=[true,true,true,true,true]
var chief=null
var chief_tail=1.
var damage_tail=1.
var help_time=.0
var aim_id=-99

func panel_changed():
	super()
	book.turn_id=-99
	if a.panel=="":
		book.tilt=.0
		book.elevation=.0
	aim_id=-99
	depressed.fill(.0)
	lit.fill(.0)
	was_ready.fill(true)

func cancel_gestures():
	a.armory.playhead.seeking=false
	layout.cancel()
	field.cancel()
	if drag_field!="":end_slide()
	mouse=Vector2(-1,-1)
	aim_id=-99
	a.reset_input()

func button_center(k:int) -> Vector2:
	return LAYOUT.locate(a.pad_points[k],a.bounds,a.pad_scale,a.left_hand)

func radius(k:int) -> float:
	return roundf(RADII[k]*a.pad_scale)

func touch_pick(p:Vector2) -> int:
	# Solve nearby rims by normalized distance so the larger sword
	# never steals touches in a smaller skill's inner circle.
	var best=INF
	var slot=-1
	for k in 5:
		var r=radius(k)
		var d=p.distance_squared_to(button_center(k))/((r+9.)*(r+9.))
		if d<1. and d<best:
			slot=k
			best=d
	return slot

func clear_pad(k,dt):
	# A flanking attacker can pass behind the attack cluster on a narrow
	# display. Preserve the rim, tap radius and cooldown while revealing it.
	var pos=button_center(k)-a.position
	var r=radius(k)
	var near=1.
	for m in a.enemies:
		if m.hp<=0 or not a.active[m.room]:continue
		if absf(m.p.x-pos.x)>r+108.:continue
		var point=m.p-Vector2(0,73. if m.boss else 44.)
		var d=(point-pos)*Vector2(1.,.72)
		var distance=d.length()-(61. if m.boss else 31.)
		near=minf(near,smoothstep(.32*r,r+17.,distance))
	glass_opacity[k]=move_toward(glass_opacity[k],.38+.62*near,dt*4.3)

func available(k):
	if k==0:return true
	if cd[k]>.0 or a.energy<a.COST[k]:return false
	return k!=4 or a.potions>0

# When picking up the pad after touching a tab, start at that tab even
# if the first D-pad or confirm event arrives before the next frame.
func default_action()->int:
	if a.panel=="layout":return LAYOUT.APPLY
	if a.panel=="field" and field.practicing:return field.PLAY
	if a.panel=="victory" and a.posted==7:return 17
	if a.panel=="dance":return 1
	return 0

func controller_focus():
	if not a.controller.active or key_focus>=0 or a.panel=="":return
	key_focus=40+a.navigator.selected if a.panel=="map" else (60 if a.panel=="settings" else default_action())
	if a.panel=="wardrobe":key_focus=a.wardrobe.FIRST+a.wardrobe.preview
	if a.panel=="armory":key_focus=a.armory.FIRST+a.armory.selector
	if a.panel=="field":key_focus=field.FIRST+field.page
	if a.panel=="letters":key_focus=letters.FIRST+letters.page

func refresh(dt):
	if a.elegy.age>=.0:a.elegy.advance(dt)
	if a.armory.loading>=0:a.armory.complete()
	if a.controller.active:a.controller.tick(dt)
	clock+=dt
	age+=dt
	if a.panel!=last_panel:
		panel_changed()
		last_panel=a.panel
	if a.panel!="":
		controller_focus()
		book.refresh(dt)
		return
	help_time=help_time+dt if not a.started and a.dispatch.age<.0 else .0
	for k in 5:
		if a.touch:clear_pad(k,dt)
		cd[k]=clampf(a.cooldown[k]/a.DUR[k],0.,1.)
		depressed[k]=move_toward(depressed[k],float(a.down[k]),dt*(20. if a.down[k] else 7.))
		var ready=available(k)
		lit[k]=1. if ready and not was_ready[k] else maxf(.0,lit[k]-dt*2.7)
		was_ready[k]=ready
	lessons.tick(dt)
	var prev=chief
	chief=null
	for m in a.enemies:
		if m.boss and m.room==a.region and m.hp>0:
			chief=m
			break
	if chief:
		var now=chief.hp/chief.max
		if prev!=chief:chief_tail=now
		chief_tail=move_toward(maxf(now,chief_tail),now,dt*.47)
	var hp=a.hero_hp/a.maximum()
	damage_tail=move_toward(maxf(hp,damage_tail),hp,dt*.61)

func engraved_bar(at,f,tail,length,h,palette):
	var w=roundf(length*clampf(f,0.,1.))
	if tail>f:
		draw_rect(Rect2(at,Vector2(roundf(length*tail),h)),Color("d9a25c"))
	if w<=0:return
	draw_texture_rect_region(dock.ATLAS,Rect2(at,Vector2(w,h)),Rect2(0,374+palette*18,204.*w/length,6. if palette==2 else 14.))
	if w<length:draw_rect(Rect2(at+Vector2(w-1,0),Vector2(1,h)),PEARL)

func touch_health():
	var pos=Vector2(a.bounds.x*.032,a.bounds.y*.022).round()
	var fraction=clampf(a.hero_hp/a.maximum(),.0,1.)
	sprite("health",pos+Vector2(180,62))
	engraved_bar(pos+Vector2(107,46),fraction,damage_tail,211.,14.,0)
	engraved_bar(pos+Vector2(107,69),a.energy*.01,.0,181.,14.,1)
	engraved_bar(pos+Vector2(107,90),a.renown.fraction(),.0,141.,6.,2)
	var ratio=.925
	draw_set_transform(pos+Vector2(66,57)-Vector2(113,70)*ratio,0.,Vector2.ONE*ratio)
	dock.orb(self,0,a.time,fraction)
	draw_set_transform(Vector2.ZERO)
	sprite("briar",pos+Vector2(69,61))
	a.blessings.dew(self,pos+Vector2(107,53),211.)
	a.renown.glint(self,pos+Vector2(107,93),141.,pos+Vector2(67,100))
	centered(pos+Vector2(67,100),str(a.renown.displayed),17,PEARL)
	var hp_color=PEARL if fraction>.34 else Color("ff9b8a")
	label(pos+Vector2(128,36),"%d / %d"%[ceili(maxf(a.hero_hp,.0)),a.maximum()],20,hp_color,-1)
	if a.loot_count>0:
		label(pos+Vector2(312,36),str(a.loot_count),20,Color("f3d9ff"),1)
		var x=292.-size_of(str(a.loot_count),20)
		gem(pos+Vector2(x+9,29),10,Color("441256"))
		gem(pos+Vector2(x+9,29),7,Color("dc95ff"))
		gem(pos+Vector2(x+8,28),3,Color("fff3ff"))
		a.finds.receipt(self,0,pos+Vector2(308,29),Vector2(36,0))

func veil(p,r,remaining,opacity):
	var steps=ceili(40*remaining)
	if steps<=0:return
	if remaining>=.9999:
		draw_circle(p,r,Color("080815",.408*opacity))
		return
	var pts=PackedVector2Array([p])
	for i in range(steps+1):
		pts.append(p+Vector2.from_angle(1.5*PI-TAU*remaining*i/steps)*r)
	draw_colored_polygon(pts,Color("080815",.408*opacity))

func button_face(k):
	var p=button_center(k)
	var r=radius(k)
	var ready=available(k)
	var col=ACCENTS[k] if ready else STEEL
	var strength=depressed[k]
	var opacity=glass_opacity[k]
	var size=r*(1.-strength*.075)
	var flare=sin(lit[k]*PI) if not a.soft_light else .0
	glow(p,r*3.49,r*3.49,col,((.44 if ready else .11)+.24*strength+.27*flare)*opacity)
	var hue=Color.WHITE if ready else Color("a6a2b3")
	sprite(READY[k],p,size*2.17,Color(hue,.56+.44*opacity))
	var glass_color=Color(1.05,1.05,1.05) if ready else Color("b4a6c1")
	if k==4 and a.hero_hp>=a.maximum() and ready:glass_color=Color("dbcedd")
	sprite(a.armory.GLASS[a.painter.weapon] if k==0 else GLASS[k],p,size*1.7,Color(glass_color,opacity))
	if k>0 and cd[k]>0.:
		veil(p,size*.85,cd[k],opacity)
		var end=1.5*PI-TAU*cd[k]
		if cd[k]<.99:
			draw_arc(p,size*.861,-PI*.5,end,52,Color(ACCENTS[k],.65+.35*opacity),2.6,true)
			var pin=p+Vector2.from_angle(end)*size*.861
			glow(pin,18.,18.,ACCENTS[k],.61)
			gem(pin,3.8,PEARL)
		if k in [2,3] and cd[k]*a.DUR[k]>=.05:
			var base=p+Vector2(0,size*.448)
			sprite("timer",base,size*1.41,Color(Color.WHITE,.8+.2*opacity))
			centered(base,"%.1f"%(cd[k]*a.DUR[k]),roundi(size*.467),PEARL)
	elif not ready and k in [1,2,3]:
		var lack=p+Vector2(0,size*.452)
		sprite("timer",lack,size*1.32)
		gem(lack-Vector2(13.,0.),6.,Color("d285ff"))
		centered(lack+Vector2(4.,0.),str(int(a.COST[k])),19,Color("f7caff"))
	if k==4:
		var number=p+Vector2(1,1)*roundf(r*.66)
		draw_circle(number,16,Color("0c0a18"),true,-1.,true)
		draw_circle(number,15,Color("caad71"),false,1.25,true)
		centered(number,str(a.potions),21)
		a.finds.receipt(self,1,p,Vector2(-r-24.,-16.))
		if ready and lessons.current!=4 and a.hero_hp<=a.maximum()*.38:
			draw_circle(p,r+3,Color(ACCENTS[k],.55+.21*sin(clock*5.)),false,2.1,true)
	if k==0 and ready and a.vows.active.has("mirror"):
		a.vows.unsent.invite(self,p,r)
	if k==0 and a.counter>0.:
		var end=TAU*clampf(a.counter/a.CUT.VIGIL,.0,1.)-.5*PI
		draw_arc(p,size*.87,-.5*PI,end,77,TEAL,3.8,true)
		var pin=p+Vector2.from_angle(end)*size*.87
		glow(pin,45.,45.,TEAL,.93)
		gem(pin,6.,PEARL)
		glow(p,r*2.,r*2.,TEAL,.32)
	if flare>.02:
		draw_circle(p,r*(.83+(1.-lit[k])*.23),Color(col,flare*.71),false,1.8,true)
		glow(p,r*1.92,r*1.92,col,.27*flare)

func joystick():
	if a.stick_id>=0:stick_art(a.finger,a.stick)

func stick_art(finger:Vector2,stick:Vector2):
	var factor=a.pad_scale
	var point=stick*67.*factor
	var power=stick.length()
	# The needle extends beyond a thumb so its bearing stays readable.
	# Its travel and the socket both follow the actual input vector.
	sprite("wind",finger,184.*factor,Color(1.,1.,1.,.79))
	if power>.08:
		var u=stick.normalized()
		var authority=smoothstep(.06,.32,power)
		var pin=finger+u*factor*(83.+power*18.+maxf(.0,power-.47)*37.)
		var tint=GOLD.lerp(TEAL,smoothstep(.46,1.,power))
		var back=finger-u*factor*76.
		var tail=u.angle()+PI
		var span=.16+power*.231
		draw_arc(finger,76.*factor,tail-span,tail+span,16,Color(tint,.79*authority),2.3*factor,true)
		glow(back,factor*46.,factor*46.,tint,.62*authority)
		gem(back,factor*5.2,Color(PEARL,authority))
		draw_line(finger,finger+point,Color(tint,.34),2.3*factor)
		glow(pin,factor*83.,factor*83.,tint,.46*authority)
		draw_set_transform(pin,u.angle())
		sprite("needle",Vector2.ZERO,39.*factor,Color(Color.WHITE,authority))
		draw_set_transform(Vector2.ZERO)
	sprite("helm",finger+point,81.*factor,Color(1.,1.,1.,.88))

func boss_bar():
	if not chief:return
	var p=Vector2(a.center.x,55. if a.touch else 46.).round()
	var broken=chief.broken>0.
	var c=TEAL if broken else Color("ffa677") if chief.enraged else Color("f6dcab")
	sprite("heading",p-Vector2(0,23))
	sprite("boss",p+Vector2(0,7))
	var x=p-Vector2(178,7)
	engraved_bar(x,chief.hp/chief.max,chief_tail,356.,14.,0)
	var yoke=chief.room==a.WRECK
	if yoke:
		for j in [1,2]:
			var q=x+Vector2(roundf(356.*j/3.),7.)
			draw_line(q-Vector2(0,7),q+Vector2(0,7),a.INK,4.)
			gem(q,6.,a.INK)
			gem(q,3.,TEAL if chief.loose<3-j else Color("4b3b58"))
	elif chief.room==4:
		var q=x+Vector2(roundf(356.*.59),7.)
		draw_line(q-Vector2(0,7),q+Vector2(0,7),a.INK,3.)
		gem(q,7.,a.INK)
		gem(q,4.6,Color("ffe5a0") if not chief.enraged else Color("97334e"))
	else:
		for j in [1,2,3]:
			draw_line(x+Vector2(89*j,0),x+Vector2(89*j,5),Color("2a0812d0"),2.)
	var length=a.storm.REEL_TIME if yoke and chief.reel>.0 else 1.16
	var width=roundf(clampf(chief.broken/length if broken else chief.crack,.0,1.)*356.)
	if width>0:
		var pts=Rect2(p+Vector2(-178,11),Vector2(width,5))
		draw_rect(pts,TEAL if broken else Color("348c99"))
		draw_line(pts.position,pts.position+Vector2(width,0),Color("a7fffb"),1.)
	var title="Oryn’s Storm Yoke" if yoke else BOSS[chief.room]
	label(p-Vector2(0,16),title,22,c)
	var cue=p+Vector2(0,34)
	if broken:
		var reveal="Chain severed" if yoke and chief.reel>.0 else "Yoke exposed" if yoke else "Guard broken"
		announcement(cue,reveal,TEAL)
	elif yoke:
		if chief.verb<0:
			announcement(cue,"1 chain remains" if chief.loose==2 else "%d chains remain"%(3-chief.loose),TEAL)
		else:
			var progress=clampf(chief.action_time/chief.delay,.0,1.)
			announcement(cue,a.storm.NAMES[chief.verb],Color("ffbf86"),progress)
	elif chief.vow and a.vows.active:
		var s=a.vows.active
		var opacity=smoothstep(.0,.116,s.age)*(1.-smoothstep(.096,.331,s.age-s.delay))
		if s.has("mirror"):
			var window=Vector2(1.-a.vows.unsent.OPEN/s.delay,1.-a.vows.unsent.CLOSE/s.delay)
			if not s.dealt:announcement(cue,s.name,s.hue.lightened(.31),clampf(s.age/s.delay,.0,1.),opacity,window)
			elif s.reply>=.0 and not s.returned:announcement(cue,"Returned",TEAL)
		else:announcement(cue,s.name,s.hue.lightened(.31),clampf(s.age/s.delay,.0,1.),opacity)
	elif chief.enraged:
		for signum in [-1,1]:
			var mark=p+Vector2(signum*(.5*size_of(title,22)+17.),-24)
			gem(mark,8.,Color("7e262e"))
			gem(mark,4.,Color("ffb53d"))

func announcement(p:Vector2,text:String,hue:Color,fraction:=-1.,opacity:=1.,window:=Vector2.ZERO):
	if opacity<.01:return
	var pad=ceil(size_of(text,20)*.5)+15.
	var pulse=smoothstep(.73,1.,fraction)
	sprite("canticle",p,.0,Color(1.,1.,1.,opacity))
	centered(p,text,20,Color(hue.lightened(.47*pulse),opacity))
	for side in [-1,1]:
		var pen=p+Vector2(side*pad,0)
		var end=p+Vector2(side*150.,0)
		draw_line(pen,end,Color(hue,.37*opacity),1.)
		if fraction<.0:
			gem(pen,4.,Color(hue,.83*opacity))
		else:
			var tip=end.lerp(pen,fraction)
			if fraction>.01:draw_line(end,tip,Color(hue,opacity),2.)
			if window!=Vector2.ZERO:
				var early=end.lerp(pen,window.x)
				var late=end.lerp(pen,window.y)
				draw_line(early,late,Color(GOLD,opacity),5.)
				if fraction>=window.x and fraction<=window.y:
					glow(tip,98.,42.,GOLD,.83*opacity)
					tip=tip.round()
			glow(tip,34.+pulse*15.,21.,hue,opacity*(.33+.27*pulse))
			gem(tip,6.,Color(hue,opacity))
			gem(tip,3.,Color(PEARL,opacity))

func desktop_hud():
	dock.draw(self,dock_pos,a.time,a.hero_hp/a.maximum(),a.energy*.01,a.renown.fraction(),cd,a.potions,a.controller.active)
	var p=dock_pos-dock.OFFSET
	var hp=clampi(ceili(a.hero_hp),0,int(a.maximum()))
	if a.controller.active:
		for i in 5:
			var at=p+Vector2(dock.ACTIONS[i],113)
			draw_rect(Rect2(at-Vector2(16,9),Vector2(32,18)),SHADE)
			draw_rect(Rect2(at-Vector2(16,9),Vector2(32,18)),STEEL,false)
			centered(at,a.controller.LABELS[i],16)
	centered(p+Vector2(278,50),"%d / %d"%[hp,int(a.maximum())],16)
	centered(p+Vector2(581,50),"%d / 100"%floori(a.energy),16)
	a.blessings.dew(self,p+Vector2(dock.BARS[0],50),205.)
	a.renown.glint(self,p+Vector2(170,125),520.,p+Vector2(113,121))
	centered(p+Vector2(113,121),str(a.renown.displayed),14)
	if a.vows.active.has("mirror") and available(0):
		a.vows.unsent.invite(self,p+Vector2(dock.ACTIONS[0],85),25.)
	if a.loot_count>0:centered(p+Vector2(747,121),str(a.loot_count),14,Color("f6caff"))
	a.finds.receipt(self,0,p+Vector2(747,121),Vector2(39.,-13.))
	a.finds.receipt(self,1,p+Vector2(dock.ACTIONS[4]+17,71),Vector2(19.,-29.))
	for k in range(1,4):
		if cd[k]<=.0 and a.energy<a.COST[k]:
			draw_rect(Rect2(p+Vector2(dock.ACTIONS[k]-25,64),Vector2(50,41)),Color("100721ab"))
			centered(p+Vector2(dock.ACTIONS[k],85),str(int(a.COST[k])),19,Color("eaaaee"))
		elif cd[k]>.0 and k>1:
			centered(p+Vector2(dock.ACTIONS[k],85),"%.1f"%(cd[k]*a.DUR[k]),19)

func caption(p,text,tint,size=23,alpha=1.):
	var w=size_of(text,size)
	glow(p,maxf(w*1.7,408.),96.,Color("080614"),.96*alpha)
	centered(p,text,size,Color(tint,alpha))
	for s in [-1,1]:
		var start=p+Vector2(s*(w*.5+16.),0.)
		gem(start,5.,Color(tint,alpha))
		draw_line(start,start+Vector2(32.*s,0),Color(tint,.44*alpha),1.)

func lower():
	var p=Vector2(a.center.x,a.bounds.y-(62 if a.touch else 168))
	if a.touch:
		for i in 5:
			var pad=button_center(i)
			var r=radius(i)
			if absf(pad.y-p.y)>r+40.:continue
			if a.left_hand:p.x=maxf(p.x,pad.x+r+264.)
			else:p.x=minf(p.x,pad.x-r-264.)
	if a.dispatch.age>=.0:return
	if a.post.caption(self,p):return
	if a.counter>0.:
		caption(p,"Strike to counter",TEAL,22,clampf(a.counter*7.,.0,1.))
	elif a.hints and a.vows.active.has("mirror") and not a.vows.active.dealt:
		var s=a.vows.active
		var strength=smoothstep(.0,.148,s.age)*(1.-smoothstep(.0,.174,s.age-s.delay))
		caption(p,"Strike on gold or dodge the cut",GOLD,21,strength)
	elif a.message_time>0.:
		var s=21 if a.touch and size_of(a.notice,23)>397. else 23
		caption(p,a.notice,GOLD,s,clampf(a.message_time*3.,.0,1.))
	elif lessons.current>=0:
		lessons.caption(p)
	elif a.hints and not a.started and help_time>1.3:
		var prompt="Drag on the left   ·   Hold to strike   ·   Swipe to dodge" if a.touch else "WASD    Move       ·       Hold  J    Attack       ·       Space    Dodge       ·       Esc    Menu"
		if a.left_hand and a.touch:prompt="Drag on the right   ·   Hold to strike   ·   Swipe to dodge"
		if a.cleared[0]:prompt="Tap the map to choose a path" if a.touch else "Press M to choose a path"
		if a.controller.active:
			prompt="View    Chart the Isles" if a.cleared[0] else "Left stick    Move       ·       X or RT    Strike       ·       A    Dodge       ·       Start    Menu"
		caption(p,prompt,PEARL,19,smoothstep(1.3,1.72,help_time))
	elif not a.touch:
		var k=dock.pick(mouse,dock_pos)
		if k>=0:
			var title=a.armory.NAMES[a.painter.weapon] if k==0 else LABELS[k]
			if a.COST[k]>0:title+="   ·   %d energy"%int(a.COST[k])
			caption(p,title,GOLD,21)

func prologue():
	var t=a.dispatch.age
	var show=smoothstep(.329,.863,t)*(1.-smoothstep(3.07,3.54,t))
	var p=Vector2(a.center.x,67.-9.*smoothstep(.31,1.128,t)).round()
	glow(p,565.,133.,Color("080614"),.94*show)
	sprite("heading",p,.0,Color(1.,1.,1.,show))
	centered(p-Vector2(0,8),"The Broken Stair",28,Color(GOLD,show),0,TITLE)
	for s in [-1,1]:
		var pen=p+Vector2(145.*s,-6.)
		gem(pen,6.,Color(GOLD,show*.84))
		draw_line(pen,pen+Vector2(28.*s,0),Color(GOLD,show*.58),1.)
	var alpha=smoothstep(.76,1.24,t)*(1.-smoothstep(3.14,3.59,t))
	centered(p+Vector2(0,24),"Carry the last sunrise home.",23,Color(PEARL,alpha))

func _draw():
	if not a:return
	dock_pos=Vector2(a.center.x,a.bounds.y)
	controls.clear()
	sliders.clear()
	if a.panel!="" and a.threshold.crossing():
		if a.threshold.age>=a.threshold.VEIL:
			draw_rect(Rect2(Vector2.ZERO,a.bounds),Color("050518b8"))
			book.paint()
		a.threshold.veil(self)
		return
	if a.panel!="":
		if a.panel!="death" or a.elegy.age<.0 or a.elegy.age>=a.elegy.CLOSE:
			draw_rect(Rect2(Vector2.ZERO,a.bounds),Color("050518b8"))
			book.paint()
		if a.elegy.age>=.0:a.elegy.paint(self)
		return
	var stamp:=Time.get_ticks_usec() if a.meter.running else 0
	if a.touch:
		touch_health()
		joystick()
		for k in 5:button_face(k)
	else:desktop_hud()
	if a.dispatch.age>=.0:prologue()
	else:boss_bar()
	a.renown.banner(self)
	a.music_box.concert(self)
	chart.miniature()
	lower()
	if a.elegy.age>=.0:a.elegy.paint(self)
	if a.hurt>0:draw_rect(Rect2(Vector2.ZERO,a.bounds),Color(a.RED,a.hurt*(.11 if a.soft_light else .34)))
	if a.meter.running:
		a.meter.mark(a.METER.HUD,stamp)
		a.meter.paint(self)

func press(p,id,mobile):
	last_touch=mobile
	key_focus=-1
	if a.panel!="":
		if a.click_lock>0 or drag_field!="" or book.turn_id!=-99:return
		if a.panel=="layout" and layout.grab(id,p):return
		if a.panel=="field" and field.grab(id,p):return
		if a.panel=="armory" and a.armory.playhead.grab(a.armory,id,p):return
		if a.panel!="field" and book.can_turn() and book.turn_area().has_point(p):
			book.grab(id,p)
			return
		for pair in controls:
			if not pair[0].has_point(p):continue
			var index=pair[1]
			if index in sliders:
				drag_id=id
				drag_field=sliders[index][0]
				move_slide(p.x)
			else:a.choose(index)
			return
		if a.panel=="dance":wedding.release(p)
		return
	if pause_box.grow(8).has_point(p): a.set_panel("pause");return
	if map_box.has_point(p): a.set_panel("map");return
	var k=touch_pick(p) if a.touch else dock.pick(p,dock_pos)
	if not a.touch and k<0 and dock.contains(p,dock_pos): return
	if k<0 and mobile and (p.x<a.center.x)!=a.left_hand:
		if a.stick_id<0:
			a.stick_id=id
			a.finger=p
			a.stick=Vector2.ZERO
		return
	if k<0:
		k=0
		a.active_mouse=true
		aim_id=id
		a.pointer=p
	if k==0 and mobile and a.swipe_id<0:
		a.swipe_id=id
		a.swipe_origin=p
		a.swipe_time=a.time
	a.touch_ids[id]=k
	a.down[k]=true
	a.trigger(k)
func release(id):
	if a.panel=="layout":layout.release(id)
	if book.turn_id==id:book.let_go()
	if id==drag_id:end_slide()
	if id==a.swipe_id: a.swipe_id=-1
	if id==a.stick_id and id>=0:
		a.stick_id=-1
		a.stick=Vector2.ZERO
	if id in a.touch_ids:
		var k=a.touch_ids[id]
		a.touch_ids.erase(id)
		a.down[k]=k in a.touch_ids.values()
		if id==aim_id:
			a.active_mouse=false
			aim_id=-99
func _input(e):
	if e is InputEventJoypadButton:
		a.controller.on_button(e)
		return
	if e is InputEventJoypadMotion:
		a.controller.on_axis(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		a.controller.leave()
		if e.keycode in [KEY_ESCAPE,KEY_P]:
			a.toggle()
			return
		if e.keycode==KEY_M and a.panel in ["","map"]:
			a.set_panel("map" if a.panel=="" else a.map_parent)
			return
		if a.panel!="":
			if a.click_lock<=0.:navigate(e.keycode,e.shift_pressed)
			return
		var key={KEY_J:0,KEY_F:0,KEY_SPACE:1,KEY_K:2,KEY_L:3,KEY_Q:4}
		if e.keycode in key: a.trigger(key[e.keycode])
	elif e is InputEventScreenTouch:
		if e.pressed:a.controller.leave()
		a.touch=true
		if e.pressed: press(e.position,e.index,true)
		else: release(e.index)
	elif e is InputEventScreenDrag:
		if a.panel=="layout":layout.drag(e.index,e.position)
		elif e.index==drag_id:move_slide(e.position.x)
		elif e.index==book.turn_id:book.turn(e.position)
		elif e.index==a.stick_id:
			var delta=e.position-a.finger
			if delta.length()>94.*a.pad_scale: a.finger=e.position-delta.limit_length(94.*a.pad_scale)
			a.stick=(delta/(69.*a.pad_scale)).limit_length()
		elif a.touch_ids.get(e.index,-1)==0:
			if e.index==aim_id:a.pointer=e.position
			if e.index==a.swipe_id and a.time-a.swipe_time<.26 and e.position.distance_to(a.swipe_origin)>73.:
				var heading=a.swipe_origin.direction_to(e.position)
				# This gesture is now a dodge, not a held slash.
				release(e.index)
				a.orders.cancel_cut()
				a.trigger(1)
				a.swipe_direction=heading
	elif e is InputEventMouseMotion and e.device!=-1 and not a.controller.active:
		last_touch=false
		key_focus=-1
		mouse=e.position
		a.pointer=mouse
		if a.panel=="layout":layout.drag(-2,mouse)
		elif drag_id==-2:move_slide(mouse.x)
		elif book.turn_id==-2:book.turn(mouse)
	elif e is InputEventMouseButton and e.device!=-1:
		if e.pressed:a.controller.leave()
		mouse=e.position
		if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and a.panel=="":
			a.pointer=e.position
			a.trigger(1)
			if a.walk.length()<.1:a.swipe_direction=a.orders.from_body(e.position)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: press(mouse,-2,false)
			else: release(-2)
# Mouse, keyboard and touch activate the same actions. The chart and
# blessing cards each register several hit areas for a single option.
func navigate(key,reverse=false):
	if controls.is_empty() or drag_id!=-99 or book.turn_id!=-99:return
	var ids=[]
	for entry in controls:
		if entry[1] not in ids:ids.append(entry[1])
	controller_focus()
	var ix=ids.find(key_focus)
	var horizontal=key in [KEY_LEFT,KEY_RIGHT]
	if a.panel=="armory":
		if key==KEY_X:
			a.armory.choose(a.armory.INSPECT)
			return
		if not a.armory.inspect:
			if key in [KEY_SPACE,KEY_Y]:
				a.armory.playhead.pause()
				return
			if key in [KEY_W,KEY_S]:
				a.armory.playhead.jog(a.armory,1 if key==KEY_W else -1)
				return
		if a.armory.inspect and key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Y]:
			if key==KEY_Y:a.armory.exhibit.flip()
			else:a.armory.exhibit.turn((int(key==KEY_D)-int(key==KEY_A))*PI*.125,
				(int(key==KEY_W)-int(key==KEY_S))*PI*.125)
			return
	if book.can_turn() and a.panel!="field" and not a.armory.inspect and key in [KEY_Q,KEY_E,KEY_R]:
		book.pitch(.0 if key==KEY_R else book.elevation+(.122 if key==KEY_E else -.122))
		return
	if a.panel=="field" and field.practicing and key in [KEY_A,KEY_D]:return
	if a.panel=="field" and (key in [KEY_SPACE,KEY_X] or (field.practicing and key==KEY_J and field.page in field.duel.CUTS)):
		a.choose(field.PLAY)
		return
	if (a.panel=="field" or book.can_turn()) and key in [KEY_A,KEY_D]:
		book.step(1 if key==KEY_D else -1)
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		var chosen=key_focus if ix>=0 else default_action()
		if chosen in sliders:return
		if a.panel=="map" and chosen>=40 and a.navigator.selected==chosen-40 and 10 in ids:
			chosen=10
		a.choose(chosen)
		return
	if a.panel=="boon" and key in [KEY_1,KEY_2,KEY_3]:
		a.choose(key-KEY_1)
		return
	if key in [KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP,KEY_TAB]:
		var diff=-1 if key in [KEY_LEFT,KEY_UP] or (key==KEY_TAB and reverse) else 1
		if horizontal and key_focus in sliders:
			var field=sliders[key_focus][0]
			var t=a.get(field)
			if field=="pad_scale":t=(t-.82)/.40
			scroll_setting(field,clampf(t+.05*diff,.0,1.))
			a.save_settings()
			return
		var node=-1
		if ix>=0 and key!=KEY_TAB:
			var dir=Vector2(diff,0) if horizontal else Vector2(0,diff)
			node=adjacent(dir)
			if node<0 and horizontal and book.can_turn():
				book.step(diff)
				return
		if ix<0:ix=-1 if diff>0 else 0
		key_focus=node if node>=0 else ids[posmod(ix+diff,ids.size())]
		if a.panel=="field" and key_focus>=field.FIRST and key_focus<field.PLAY:
			field.choose(key_focus)
		if a.panel=="map" and key_focus>=40:a.navigator.selected=key_focus-40
		if a.panel=="letters" and key_focus>=letters.FIRST and key_focus<letters.SHOW:
			letters.choose(key_focus)
		if a.panel=="wardrobe" and key_focus>=a.wardrobe.FIRST and key_focus<a.wardrobe.WEAR:
			a.wardrobe.choose(key_focus)
		if a.panel=="armory" and key_focus>=a.armory.FIRST and key_focus<a.armory.EQUIP:
			a.armory.choose(key_focus)

# A card and its caption can share an id. Use only its first, main box
# when travelling across a row or between map sites with the D-pad.
func adjacent(dir:Vector2):
	var nodes={}
	for item in controls:
		if not nodes.has(item[1]):nodes[item[1]]=item[0].get_center()
	if not nodes.has(key_focus):return -1
	var here=nodes[key_focus]
	var best=INF
	var choice=-1
	for id in nodes:
		var step=nodes[id]-here
		var forward=step.dot(dir)
		if forward<15.:continue
		var side=absf(step.cross(dir))
		if dir.x!=.0 and side>forward*.88:continue
		var penalty=forward+.98*side+minf(179.,side*side/(forward+58.))
		if a.panel=="pause" and dir.y!=.0:penalty=forward+.33*side
		if penalty<best:
			choice=id
			best=penalty
	return choice
