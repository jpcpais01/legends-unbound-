extends Node2D
var a
var dock=preload("res://hud.gd").new()
const GOLD=Color("dfbd80")
const PEARL=Color("fff0d6")
const STEEL=Color("746354")
const SHADE=Color("0c0a18ed")
const TEAL=Color("72ebd9")
const FONT=preload("res://fonts/barlowcondensed.ttf")
const TITLE=preload("res://fonts/cinzel.ttf")
const BOSS=["Corrupted Bramble-Terror","Weaver of Thorns","The Cinder Warden","Keeper of the Crossing","The Hollow King"]
const LINES=[[0,1],[0,2],[1,3],[2,3],[3,4],[0,5]]
const LABELS=["Starcut","Veil step","Shard fan","Sunburst","Crimson flask"]
var mouse=Vector2(-1,-1)
var map_box=Rect2()
var pause_box=Rect2()
var dock_pos=Vector2.ZERO
var controls=[]

func label(p,s,size=19,c=PEARL,align=0,font=FONT):
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	p=(p-Vector2(w*(align+1)*.5,0)).round()
	draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("080715cc"))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func gem(p,r,c):
	draw_colored_polygon(PackedVector2Array([p-Vector2(0,r),p+Vector2(r*.74,0),p+Vector2(0,r),p-Vector2(r*.74,0)]),c)
func frame(box,c=SHADE):
	draw_rect(box.grow(2),Color("08070c"))
	draw_rect(box,c)
	draw_rect(box,STEEL,false,1.)
	for corner in [box.position,box.position+Vector2(box.size.x,0),box.end,box.position+Vector2(0,box.size.y)]:
		var s=(box.get_center()-corner).sign()
		draw_line(corner,corner+Vector2(14*s.x,0),GOLD,1.3)
		draw_line(corner,corner+Vector2(0,14*s.y),GOLD,1.3)
		gem(corner+s*3.,3.,GOLD)
func boss_bar():
	var chief=null
	for m in a.enemies:
		if m.boss and m.room==a.region and m.hp>0: chief=m
	if not chief: return
	var p=Vector2(a.center.x,41)
	var w=145.
	label(p-Vector2(0,14),BOSS[chief.room],20,Color("e9cfaa"))
	draw_rect(Rect2(p-Vector2(w,7),Vector2(w*2,15)),Color("080612"))
	draw_rect(Rect2(p-Vector2(w,7),Vector2(w*2,15)),STEEL,false,1.5)
	var size=Vector2((w*2-6)*chief.hp/chief.max,9.)
	draw_rect(Rect2(p-Vector2(w-3,4),size),Color("9b2829"))
	draw_rect(Rect2(p-Vector2(w-3,3),Vector2(size.x,2)),Color("ee6b52"))
	for s in [-1,1]:
		var corner=p+Vector2(w*s,0)
		for j in 3:
			gem(corner+Vector2(j*6*s,0),12-j*3,STEEL)
			gem(corner+Vector2(j*6*s,0),9-j*3,SHADE)
	gem(p+Vector2(0,9),5.,GOLD)
func chart(pos,z,large):
	var points=[]
	for p in a.centers: points.append(pos+(p-Vector2(82,-400))*z)
	for i in LINES:
		var on=a.seen[i[0]] and a.seen[i[1]]
		draw_line(points[i[0]],points[i[1]],Color("5b5352"),142*z,true)
		draw_line(points[i[0]],points[i[1]],Color("525b63" if on else "282735"),110*z,true)
	if a.cleared[0] and a.goal()!=a.region:
		var step=a.goal()
		for j in 5:
			var u=fposmod(j*.2+a.time*.37,1.)
			var pin=points[a.region].lerp(points[step],u)
			draw_circle(pin,2.4 if large else 1.5,Color(GOLD,sin(u*PI)))
	for i in 6:
		var p=points[i]
		var r=a.ISLES[i].z*z
		var poly=PackedVector2Array([p+Vector2(-1.9*r,0),p+Vector2(0,-r),p+Vector2(1.9*r,0),p+Vector2(0,r),p+Vector2(-1.9*r,0)])
		draw_colored_polygon(poly,Color("34484b") if a.seen[i] else Color("1d202c"))
		draw_polyline(poly,Color("a08455") if a.region==i else Color("575562"),1.,true)
		if a.cleared[i]:
			label(p+Vector2(0,6),"✓",16,TEAL,0,ThemeDB.fallback_font)
		elif i!=5 or a.seen[i]:
			gem(p,10 if large else 5,a.HUES[i])
			gem(p,6 if large else 2,SHADE)
		if large:
			label(p+Vector2(0,26),a.TITLES[i],18,GOLD if a.goal()==i else PEARL)
	var player=pos+(a.hero-Vector2(82,-400))*z
	draw_circle(player,7.+sin(a.time*4.),Color(TEAL,.25))
	draw_circle(player,3.8,TEAL)
	draw_circle(player,1.6,Color.WHITE)
	if not large:
		for m in a.enemies:
			if m.room==a.region: draw_circle(pos+(m.p-Vector2(82,-400))*z,1.7,Color("fb6552"))
func mini_map():
	map_box=Rect2(a.bounds.x-(164+a.bounds.x*.032 if a.touch else 184.),14,164,154)
	var p=map_box.get_center()
	frame(map_box,Color("07070fdb"))
	chart(p,.040,false)
	pause_box=Rect2(map_box.position-Vector2(48,0),Vector2(34,34))
	frame(pause_box)
	for i in [-1,1]: draw_rect(Rect2(pause_box.get_center()+Vector2(4*i-1.6,-7),Vector2(3.2,14)),GOLD)
	var x=map_box.end.x
	gem(Vector2(x-6,194),7,GOLD)
	gem(Vector2(x-6,194),4,SHADE)
	label(Vector2(x-21,199),"Quest",19,GOLD,1)
	draw_line(Vector2(x-204,206),Vector2(x,206),Color("92784e"))
	label(Vector2(x,229),a.quest(),19,PEARL,1)
func button(x,y,w,title,index):
	var box=Rect2(x-w*.5,y-23,w,46)
	controls.append([box,index])
	var on=box.has_point(mouse)
	draw_rect(box,Color("392443") if on else Color("1c192a"))
	draw_rect(box,GOLD if on else STEEL,false,1.)
	for side in [-1,1]: gem(Vector2(x+side*(w*.5-14),y),4.,GOLD)
	label(Vector2(x,y+7),title,21,GOLD if on else PEARL)
func modal():
	var mid=a.center
	var x=mid.x
	var y=mid.y
	draw_rect(Rect2(Vector2.ZERO,a.bounds),Color("06051aa2"))
	var box=Rect2(mid-Vector2(346,237),Vector2(692,474))
	frame(box,Color("0e0c1bf8"))
	draw_rect(box.grow(-6),Color("413650"),false)
	var title={"pause":"Starfall","help":"The Art of the Blade","death":"Return to the Stars","boon":"Choose a Blessing","map":"The Shattered Spire","victory":"Daybreak","reset":"Start Anew"}[a.panel]
	label(mid-Vector2(0,170),title,36,GOLD,0,TITLE)
	for s in [-1,1]:
		draw_line(mid+Vector2(s*12,-145),mid+Vector2(s*206,-145),STEEL)
	gem(mid+Vector2(0,-145),7.,TEAL)
	match a.panel:
		"pause":
			label(mid-Vector2(0,106),"%s    ·    Level %d    ·    %d Ruin Shards"%[a.TITLES[a.region],a.level,a.loot_count])
			button(x,y-49,388,"Resume",0)
			button(x,y+9,388,"How to play",1)
			button(x-101,y+67,186,"Sound off" if a.muted else "Sound on",2)
			button(x+101,y+67,186,"Shake off" if a.calm else "Shake on",3)
			button(x,y+143,388,"New journey",4)
			label(mid+Vector2(0,202),"Clearing a court saves your progress.",18,STEEL)
		"reset":
			label(mid-Vector2(0,18),"Leave this journey behind and reset your checkpoint?",23)
			button(x-123,y+108,220,"Keep playing",0)
			button(x+123,y+108,220,"Start anew",1)
		"help":
			var guide=["Move with WASD or the arrow keys. Hold J or click to strike.","Space to dodge. K fires a fan of shards. L unleashes Sunburst.","Q drinks a flask. Press M for the map and Esc to pause."] if not a.touch else ["Move on the left. On the right, hold to strike or swipe to dodge.","Tap the arrow to dash, bottle to heal, violet blade for shards or star for Sunburst.","Tap the map to see the route. Tap the twin bars to pause."]
			guide.append_array(["Land three swings for a critical hit. Hits restore energy.","Dash through an impact to charge your next sword hit.","Each Ruin Shard you collect strengthens every attack."])
			for j in guide.size(): label(Vector2(x,y-91+40*j),guide[j],20,PEARL if j<3 else TEAL)
			button(x,y+176,307,"Back to the Spire",0)
		"boon":
			for i in 3:
				button(x,y-95+i*111,390,a.BOONS[i][0],i)
				label(Vector2(x,y-41+i*111),a.BOONS[i][1],20,PEARL)
		"death","victory":
			var win=a.panel=="victory"
			label(Vector2(x,y-61),"The seals are whole. Light returns to the Spire." if win else "The stars remember your last sanctuary.",23)
			label(Vector2(x,y+5),"%d slain    ·    %d shards    ·    %d:%02d"%[a.kills,a.loot_count,int(a.run_time/60),int(a.run_time)%60],24,TEAL)
			if win:
				label(Vector2(x,y+57),"Ascend with your blessings to face stronger enemies.",18)
				button(x-124,y+145,222,"Ascend",0)
				button(x+124,y+145,222,"Fresh journey",1)
			else: button(x,y+133,326,"Rise again",0)
		"map":
			chart(mid+Vector2(0,8),.123,true)
			button(x,y+190,304,"Return",0)
# Touch and rendering share one layout in logical viewport units. The outer
# margin leaves room for Android's navigation gestures and display cutouts.
const PADS=[Vector2(89,101),Vector2(220,60),Vector2(207,174),Vector2(97,236),Vector2(330,68)]
const RADII=[64.,47.,48.,48.,42.]
const ACCENTS=[Color("ffb879"),Color("ffe5a0"),Color("be94ff"),Color("ff9661"),Color("f17c92")]
func button_center(k:int) -> Vector2:
	return (a.bounds*.966-PADS[k]).round()
func touch_pick(p:Vector2) -> int:
	for k in 5:
		if p.distance_to(button_center(k))<RADII[k]+9.: return k
	return -1
func touch_hud(cd):
	var anchor=Vector2(a.bounds.x*.035,18).round()
	var health=a.hero_hp/a.maximum()
	# Single glass orb with twin enamel rails leaves the lower screen open.
	for i in 3:
		var y=anchor.y+24+i*22
		var length=[217.,188.,159.][i]
		var f=[health,a.energy*.01,a.xp/75.][i]
		var h=15 if i!=2 else 5
		var p=Vector2(anchor.x+76,y)
		draw_rect(Rect2(p,Vector2(length,h)).grow(4),Color("0b0918"))
		draw_rect(Rect2(p,Vector2(length,h)).grow(3),STEEL,false,1.5)
		draw_rect(Rect2(p,Vector2(length,h)),Color("241a2d"))
		if f>0.:
			draw_texture_rect_region(dock.ATLAS,Rect2(p,Vector2(length*f,h)),Rect2(0,374+18*i,204*f,h))
		gem(p+Vector2(length+3,h*.5),7. if i<2 else 5.,GOLD)
	label(anchor+Vector2(96,15),"LEVEL  %d"%a.level,16,GOLD,-1)
	label(anchor+Vector2(289,15),"%d / %d"%[ceili(a.hero_hp),a.maximum()],17,PEARL,1)
	draw_set_transform(anchor-Vector2(43,4),0,Vector2.ONE*.82)
	draw_circle(Vector2(113,70),55,Color("140e23"))
	draw_circle(Vector2(113,70),53,STEEL,false,2.)
	draw_circle(Vector2(113,70),49,GOLD,false,1.)
	dock.orb(self,0,a.time,health)
	dock.paint(self,13,6,13,142,112,128)
	draw_set_transform(Vector2.ZERO)
	for k in 5:
		var p=button_center(k)
		var r=RADII[k]
		var ready=(cd[k]<=0 or k==0) and a.energy>=a.COST[k] and (k!=4 or a.potions>0)
		var col=ACCENTS[k] if ready else STEEL
		var strength=1. if a.down[k] else (.62 if ready else .26)
		draw_texture_rect(a.SOFT,Rect2(p-Vector2.ONE*r*1.53,Vector2.ONE*r*3.06),false,Color(col,strength*.52))
		draw_circle(p,r+4,Color("080613df"),true,-1,true)
		draw_circle(p,r,Color("19152bf6"),true,-1,true)
		draw_arc(p,r,0,TAU,64,Color("88704f"),2.,true)
		draw_arc(p,r-4,0,TAU,64,Color(col,strength),1.5,true)
		draw_arc(p,r,-2.67,-1.22,32,Color("ffe0a6"),2.,true)
		var side=roundf(r*(1.45 if a.down[k] else 1.61))
		draw_texture_rect_region(dock.ATLAS,Rect2((p-Vector2.ONE*side*.5).round(),Vector2.ONE*side),Rect2(536+54*k,367,50,50),Color.WHITE if ready else Color("787083"))
		for j in [-1,1]:
			var q=p+Vector2(0,r*j)
			gem(q,6,GOLD)
			gem(q,4,col.darkened(.5))
		if cd[k]>0.:
			draw_arc(p,r-6,-PI*.5,TAU*(1.-cd[k])-.5*PI,60,col.lightened(.5),3.,true)
			if k in [2,3] and cd[k]*a.DUR[k]>=.05:
				draw_circle(p,21,Color("0b0719dc"))
				label(p+Vector2(0,8),"%.1f"%(cd[k]*a.DUR[k]),23)
		if k==4:
			var number=p+Vector2(28,27)
			draw_circle(number,14,Color("0c0a18"))
			draw_circle(number,14,GOLD,false,1.)
			label(number+Vector2(0,7),str(a.potions),20)

func _draw():
	if not a: return
	var cd=[]
	for i in 5: cd.append(clampf(a.cooldown[i]/a.DUR[i],0.,1.))
	dock_pos=Vector2(a.center.x,a.bounds.y)
	if a.touch: touch_hud(cd)
	else: dock.draw(self,dock_pos,a.time,a.hero_hp/a.maximum(),a.energy*.01,a.xp/75.,cd,a.potions,a.touch)
	boss_bar()
	mini_map()
	if a.stick_id>=0 and a.touch:
		draw_circle(a.finger,78,Color("0f152f55"))
		draw_arc(a.finger,78,0,TAU,54,Color(GOLD,.61),2.,true)
		draw_circle(a.finger+a.stick*67.,29.,Color(PEARL,.63))
	if a.counter>0.:
		label(Vector2(a.center.x,a.bounds.y-163),"Counterstrike ready",21,TEAL)
	elif a.message_time>0.:
		var p=Vector2(a.center.x,a.bounds.y-(86 if a.touch else 175))
		draw_texture_rect(a.SOFT,Rect2(p-Vector2(269,45),Vector2(538,90)),false,Color("08070ef7"))
		label(p+Vector2(0,5),a.notice,23,GOLD)
	elif not a.started and a.time>2.8:
		var p=Vector2(a.center.x,a.bounds.y-(49 if a.touch else 170))
		label(p,"Drag on the left to move    ·    Hold on the right to attack    ·    Swipe to dodge" if a.touch else "WASD   Move      ·      Hold J   Attack      ·      Space   Dodge      ·      Esc   Menu",18,PEARL)
	elif not a.touch and dock.pick(mouse,dock_pos)>=0:
		label(dock_pos-Vector2(0,155),LABELS[dock.pick(mouse,dock_pos)],22,GOLD)
	if a.hurt>0: draw_rect(Rect2(Vector2.ZERO,a.bounds),Color(a.RED,a.hurt*.36))
	controls.clear()
	if a.panel!="": modal()
func press(p,id,mobile):
	if a.panel!="":
		if a.click_lock<=0:
			for pair in controls:
				if pair[0].has_point(p):
					a.choose(pair[1])
					return
		return
	if pause_box.grow(8).has_point(p): a.set_panel("pause");return
	if map_box.has_point(p): a.set_panel("map");return
	var k=touch_pick(p) if a.touch else dock.pick(p,dock_pos)
	if not a.touch and k<0 and dock.contains(p,dock_pos): return
	if k<0 and mobile and p.x<a.center.x:
		if a.stick_id<0:
			a.stick_id=id
			a.finger=p
			a.stick=Vector2.ZERO
		return
	if k<0:
		k=0
		a.active_mouse=true
		a.pointer=p
		if a.swing<0. and a.dash<=0.:
			a.face=(p-a.center).normalized()
			if a.face==Vector2.ZERO: a.face=Vector2.RIGHT
	if k==0 and mobile and a.swipe_id<0:
		a.swipe_id=id
		a.swipe_origin=p
		a.swipe_time=a.time
	a.touch_ids[id]=k
	a.down[k]=true
	a.trigger(k)
func release(id):
	if id==a.swipe_id: a.swipe_id=-1
	if id==a.stick_id and id>=0:
		a.stick_id=-1
		a.stick=Vector2.ZERO
	if id in a.touch_ids:
		var k=a.touch_ids[id]
		a.touch_ids.erase(id)
		a.down[k]=k in a.touch_ids.values()
		if k==0: a.active_mouse=a.down[0]
func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_P]:
			if a.panel=="map": a.set_panel("")
			else: a.toggle()
			return
		if e.keycode==KEY_M and a.panel in ["","map"]:
			a.set_panel("map" if a.panel=="" else "")
			return
		if a.panel!="":
			if a.click_lock<=0.:
				if e.keycode==KEY_ENTER: a.choose(0)
				if e.keycode in [KEY_1,KEY_2,KEY_3] and a.panel=="boon": a.choose(e.keycode-KEY_1)
			return
		var key={KEY_J:0,KEY_F:0,KEY_SPACE:1,KEY_K:2,KEY_L:3,KEY_Q:4}
		if e.keycode in key: a.trigger(key[e.keycode])
	elif e is InputEventScreenTouch:
		a.touch=true
		if e.pressed: press(e.position,e.index,true)
		else: release(e.index)
	elif e is InputEventScreenDrag:
		if e.index==a.stick_id:
			var delta=e.position-a.finger
			if delta.length()>94: a.finger=e.position-delta.limit_length(94.)
			a.stick=(delta/69.).limit_length()
		elif a.touch_ids.get(e.index,-1)==0:
			a.pointer=e.position
			if e.index==a.swipe_id and a.time-a.swipe_time<.26 and e.position.distance_to(a.swipe_origin)>73.:
				a.trigger(1)
				a.swipe_direction=a.swipe_origin.direction_to(e.position)
				a.swipe_id=-1
	elif e is InputEventMouseMotion and e.device!=-1:
		mouse=e.position
		a.pointer=mouse
	elif e is InputEventMouseButton and e.device!=-1:
		mouse=e.position
		if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
			a.pointer=e.position
			if a.walk.length()<.1 and e.position.distance_to(a.center)>10.:
				a.trigger(1)
				a.swipe_direction=a.center.direction_to(e.position)
			else: a.trigger(1)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: press(mouse,-2,false)
			else: release(-2)
