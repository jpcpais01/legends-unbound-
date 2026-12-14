extends "res://battle.gd"

const MAPS = [preload("res://art/garden.png"),preload("res://art/crypt.png")]
const HERO = preload("res://art/hero.png")
const WEAPONS = preload("res://art/weapons.png")
const ENEMIES = preload("res://art/mobs.png")
const ANGLES = preload("res://art/angles.png")
# Bounds in a normalized 512 x 512 atlas. Down diagonals use the walk cycle.
const VIEWS = [
	[[18,15,99,102],[148,14,90,103],[273,14,90,103],[396,17,99,100]],
	[[1,149,130,76],[144,136,100,89],[261,140,110,85],[381,149,130,77]],
	[[11,243,108,113],[142,243,102,113],[273,243,96,113],[397,243,102,113]],
	[[1,361,129,130],[148,361,100,130],[259,361,111,132],[380,361,131,130]]
]
const TITLE = preload("res://Cinzel.ttf")
const INK = Color("101326")
const NAVY = Color("20263d")
const CREAM = Color("fff3c1")
const BRASS = Color("986038")
const FRAMES = [
	[[17,30,96,86],[145,15,96,102],[272,10,96,98],[400,25,98,94]],
	[[6,157,113,74],[128,137,126,87],[256,141,127,81],[391,155,114,80]],
	[[10,255,109,106],[135,248,112,107],[264,242,113,109],[393,254,110,107]],
	[[3,373,124,118],[128,367,125,120],[256,366,125,122],[386,373,124,119]]
]
var ground = Sprite2D.new()
var font = ThemeDB.fallback_font

func _ready():
	super()
	ground.z_index = -1
	ground.centered = false
	ground.material = ShaderMaterial.new()
	ground.material.shader = preload("res://art/light.gdshader")
	add_child(ground)
	update_map()

func update_map():
	ground.texture = MAPS[area]
	ground.scale = Vector2(970,550)/ground.texture.get_size()
	ground.material.set_shader_parameter("dungeon",float(area))

func _draw():
	if ground.texture != MAPS[area]: update_map()
	var offset = Vector2(sin(clock*135),cos(clock*169))*shake
	ground.position = Vector2(-5,-5)+offset
	draw_set_transform(offset)
	for m in mobs:
		if m.wind>0:
			if m.k==2:
				draw_dashed_line(m.p,m.aim,RED,2,6)
			else:
				var radius = [46,42,0,93][m.k]
				draw_circle(m.aim,radius,Color(1,.1,.04,.22))
				ring(m.aim,radius,RED,2)
				ring(m.aim,radius*(1-m.wind/(.74 if m.k==3 else .51)),CREAM,2)
	for d in drops:
		var col = GOLD if d.boss else ICE
		var point = d.p-Vector2(0,12+sin(clock*6)*4)
		draw_line(point,point-Vector2(0,48),Color(col,.36),5)
		diamond(point,13,INK)
		diamond(point,11,col)
		diamond(point,7,NAVY)
		gear_icon(point,d.slot,gear.equipped[d.slot],.56)
	var actors = mobs.duplicate()
	actors.append({"p":hero,"k":-1})
	actors.sort_custom(func(a,b): return a.p.y<b.p.y)
	for m in actors:
		if m.k==-1: draw_hero()
		else: monster(m)
	for s in shots:
		var p = s.p-Vector2(0,15)
		draw_line(p,p-s.v*.066,Color(s.c,.6),6)
		glow(p,s.c,17)
		draw_circle(p,8,s.c)
		draw_circle(p,4,CREAM)
	for f in effects: effect(f)
	for i in 44:
		var p = Vector2(fposmod(i*173.+clock*17,960),fposmod(i*99.-clock*(12+i%14),540))
		var c = Color(VIOLET if area else CREAM,.52+sin(i+clock*3)*.44)
		draw_rect(Rect2(p,Vector2(3,3)),c)
		if i%6==0: star(p,5,c)
	draw_set_transform(Vector2.ZERO)
	hud()
	if screen: menu()

func glow(p,c,r):
	for i in 4:
		draw_circle(p,r*(1-i*.2),Color(c,.09))

func ring(p,r,c,w=1.):
	draw_arc(p,r,0,TAU,64,c,w,true)

func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

func star(p,r,c):
	draw_line(p-Vector2(r,0),p+Vector2(r,0),c,1.5)
	draw_line(p-Vector2(0,r),p+Vector2(0,r),c,1.5)
	diamond(p,r*.52,c)

func shadow(p,r):
	draw_set_transform(p,0,Vector2(1,.36))
	draw_circle(Vector2.ZERO,r,Color(.06,.04,.14,.29))
	draw_circle(Vector2.ZERO,r*.72,Color(.06,.04,.14,.22))
	draw_set_transform(Vector2.ZERO)

func monster(m):
	var k = m.k
	var t = clock+m.seed
	var f = int(t*[6,10,5,4][k])%4
	var look = m.p.direction_to(hero)
	var view = roundi(acos(clampf(look.y,-1,1))*4/PI)
	var atlas = ENEMIES if view==1 else ANGLES
	var src = FRAMES[k][f] if view==1 else VIEWS[k][[0,0,1,2,3][view]]
	var size = [56.,69.,63.,139.][k]
	var dim = Vector2(src[2],src[3])*size/float(src[2])
	if view!=1:
		dim *= [54.,49.,64.,132.][k]/dim.y
		var breath = sin(t*[8,12,4,6][k])
		dim *= Vector2(1-breath*(.12 if k==1 else .043),1+breath*.051)
	var jump = [absf(sin(t*4))*6,17+sin(t*5)*5,6+sin(t*3)*3,absf(sin(t*3))*4][k]
	var col = Color(1.95,1.8,1.65) if m.flash>0 else (Color(.45,1.3,1.55) if m.slow>0 else Color.WHITE)
	if area and k==3: col *= Color(1.5,.65,2.1)
	shadow(m.p,size*.41)
	var scale_x = -1 if m.p.x<hero.x else 1
	draw_set_transform((m.p-Vector2(0,jump)).round(),0,Vector2(scale_x,.89 if m.wind>0 else 1.))
	var factor = atlas.get_size()/512
	draw_texture_rect_region(atlas,Rect2(Vector2(-dim.x/2,-dim.y),dim),Rect2(Vector2(src[0],src[1])*factor,Vector2(src[2],src[3])*factor),col)
	draw_set_transform(Vector2.ZERO)
	if m.hp<m.max and k!=3:
		var w = 37
		var p = m.p-Vector2(w*.5,dim.y+jump+6)
		draw_rect(Rect2(p-Vector2.ONE,Vector2(w+2,6)),INK)
		draw_rect(Rect2(p,Vector2(w*float(m.hp)/m.max,4)),RED)


func layer(pos,part,row,z,flip,col=Color.WHITE):
	var dim = Vector2.ONE*z*40
	draw_set_transform(pos.round(),0,Vector2(flip,1))
	draw_texture_rect_region(HERO,Rect2(-dim*.5,dim),Rect2(part*40,row*40,40,40),col)
	draw_set_transform(Vector2.ZERO)

func blade(pos,weapon,angle,z):
	draw_set_transform(pos,angle,Vector2.ONE*z)
	draw_texture_rect_region(WEAPONS,Rect2(-20,-31,40,40),Rect2(weapon*40,0,40,40))
	draw_set_transform(Vector2.ZERO)

func draw_hero():
	var e = gear.equipped
	var row = roundi(acos(clampf(sin(face),-1,1))*4/PI)
	var flip = -1 if cos(face)<-.01 else 1
	var stride = sin(walk) if moving else 0.
	var bob = absf(stride)*4 if moving else sin(clock*3)*1.5
	var p = hero-Vector2(0,35)
	var torso = p-Vector2(0,bob)
	var tint = Color(1.65,1.45,1.35) if invul>.35 and int(clock*24)%2 else Color.WHITE
	shadow(hero,26)

	var cape = torso+Vector2((-flip)*(2+sin(clock*5)*2),-absf(stride)*2)
	if row<3: layer(cape,e[2],row,2,flip)
	for i in [-1,1]:
		layer(p+Vector2(i*(7 if row%4==0 else 4)+i*stride*cos(face)*9,i*stride*sin(face)*4-maxf(0,i*stride)*4),6+e[3],row,2,flip,tint)
	layer(torso,3+e[1],row,2,flip,tint)
	if row>=3: layer(cape,e[2],row,2,flip)
	layer(torso,9,row,2,flip,tint)
	layer(torso,10+e[4],row,2,flip,tint)
	var angle = flip*.77
	var hand = torso+Vector2(16*flip,11)
	if swing>0:
		angle = attack_dir+PI*.5
		if e[0]<4: angle += (swing/.24-.5)*2.65*(1 if combo==1 else -1)
		hand = torso+Vector2.from_angle(attack_dir)*21+Vector2(0,7)
	blade(hand,e[0],angle,1.43)
	if invul>.55: glow(torso,ICE,38)

func effect(f):
	var a = f.t/f.life
	var c = Color(f.c,clampf(a*2,0,1))
	match f.kind:
		"spark":
			draw_rect(Rect2(f.p,Vector2.ONE*f.extra),c)
		"text": label(f.p,f.extra,18,c)
		"slash":
			var angle = f.extra[0]
			var reach = f.extra[1]
			var dir = 1 if f.extra[2]==1 else -1
			for i in 16:
				var u = i/16.
				var start = angle+dir*(u*1.95-1.6*a-.25)
				var end = start+dir*.14
				var r = reach*(.75+.27*(1-a))
				draw_arc(f.p,r,minf(start,end),maxf(start,end),4,c,2+sin(u*PI)*11)
				draw_arc(f.p,r+4,minf(start,end),maxf(start,end),4,Color(Color.WHITE,c.a),3)
		"flare":
			var v = Vector2.from_angle(f.extra+.35*(1-a))
			var q = f.p+v*(1-a*a)*265.
			var side = v.orthogonal()*11*a
			draw_colored_polygon(PackedVector2Array([q-v*93,q+side,q+v*60,q-side]),Color(c,.6*a))
			draw_line(q-v*66,q+v*45,Color(CREAM,a),3)
			star(q,10*a,CREAM)
		"dash":
			var v = Vector2.from_angle(f.extra)
			for i in [-1,0,1]:
				var q = f.p+v.orthogonal()*i*14
				draw_line(q,q+v*209,c,9*a)
				draw_line(q,q+v*209,Color(CREAM,a),4*a)
		"shard":
			var q = f.p-Vector2(0,82*sin(PI*a))
			draw_colored_polygon(PackedVector2Array([f.p-Vector2(14,0),q,f.p+Vector2(14,0)]),c)
			draw_line(f.p,q,Color(Color.WHITE,a),4)
		"nova":
			var r = f.extra*(1-a*a)
			draw_circle(f.p,r,Color(c,a*.23))
			ring(f.p,r,c,2+6*a)
			ring(f.p,r*.92,Color(CREAM,a),2)
			for i in 12:
				star(f.p+Vector2.from_angle(i*PI/6+1-a)*r,a*14,c)

func label(p,s,size=16,c=CREAM,title=false):
	var ft = TITLE if title else font
	var pos = (p+Vector2(-ft.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,(ft.get_ascent(size)-ft.get_descent(size))*.5)).round()
	draw_string_outline(ft,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,c.a*.92))
	draw_string(ft,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func panel(rect,c=INK):
	draw_rect(rect,c)
	draw_rect(rect,BRASS,false,3)
	draw_rect(rect.grow(-2),GOLD,false,1)
	for p in [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y)]:
		diamond(p,5,GOLD)

func disc(p,r,c):
	draw_circle(p+Vector2(0,3),r+3,Color(INK,.7))
	draw_circle(p,r+2,INK)
	draw_circle(p,r,GOLD)
	draw_circle(p,r-2,BRASS)
	draw_circle(p,r-4,INK)
	draw_circle(p,r-7,c)
	ring(p,r-6,CREAM,1)
	draw_arc(p,r-9,-2.76,-.81,30,Color(1,1,1,.32),2,true)
	for i in 4:
		var q = p+Vector2.from_angle(i*PI/2)*(r-2)
		diamond(q,4,GOLD)
		diamond(q,2,CREAM)

func hud():
	var e = gear.equipped
	# Portrait and progress bars
	panel(Rect2(54,24,181,47),Color(INK,.9))
	draw_rect(Rect2(75,31,151,19),Color("591b32"))
	var width = 151.*hp/gear.max_hp()
	draw_rect(Rect2(75,31,width,19),Color("cf263c"))
	draw_rect(Rect2(75,33,width,6),Color("ff5948"))
	draw_rect(Rect2(75,56,151,7),Color("153453"))
	draw_rect(Rect2(75,56,151*(gear.kills%12)/12.,7),ICE)
	label(Vector2(155,40),"%d / %d" % [hp,gear.max_hp()],14,Color.WHITE)
	disc(Vector2(54,49),35,Color("236282"))
	layer(Vector2(54,66),9,0,1.96,1)
	layer(Vector2(54,66),10+e[4],0,1.96,1)
	diamond(Vector2(54,82),15,GOLD)
	diamond(Vector2(54,82),13,INK)
	label(Vector2(54,82),str(level),14)
	var points = PackedVector2Array([Vector2(349,0),Vector2(611,0),Vector2(584,48),Vector2(480,58),Vector2(376,48)])
	draw_colored_polygon(points,Color(INK,.9))
	draw_polyline(points,GOLD,2,true)
	label(Vector2(480,20),"Nightfall Vault" if area else "Sunspire Ruins",21,CREAM,true)
	label(Vector2(480,41),"WAVE   %d / 3" % wave if wave!=3 else "B O S S",12,GOLD)
	if wave==3:
		for m in mobs:
			if m.k!=3: continue
			panel(Rect2(382,59,196,20))
			draw_rect(Rect2(386,63,188.*m.hp/m.max,12),Color("bf253e"))
			label(Vector2(480,69),"Hollow King" if area else "Briar King",13,CREAM,true)
	for x in [388,572]: star(Vector2(x,26),7,GOLD)
	for x in [860,921]:
		disc(Vector2(x,45),25,NAVY)
	for x in [915,924]: draw_rect(Rect2(x,37,5,16),CREAM)
	draw_arc(Vector2(860,41),6,PI,TAU,12,GOLD,3)
	draw_rect(Rect2(850,40,20,16),BRASS)
	draw_rect(Rect2(850,40,20,16),GOLD,false,2)
	draw_line(Vector2(850,46),Vector2(870,46),GOLD,2)
	diamond(Vector2(860,47),4,CREAM)
	if unread:
		draw_circle(Vector2(878,26),8,RED)
		label(Vector2(878,26),"!",12)
	draw_circle(STICK,65,Color(INK,.45))
	ring(STICK,65,Color(CREAM,.82),2)
	ring(STICK,60,Color(GOLD,.61),1)
	ring(STICK,39,Color(INK,.43),2)
	for i in 8:
		var v = Vector2.from_angle(i*PI/4)
		diamond(STICK+v*51,5 if i%2==0 else 2,Color(CREAM,.86))
	var knob = STICK+stick*43
	draw_circle(knob,28,Color(INK,.83))
	ring(knob,27,GOLD,2)
	ring(knob,23,Color(CREAM,.5))
	diamond(knob,11,GOLD)
	diamond(knob,8,NAVY)
	diamond(knob,4,CREAM)
	for i in 3:
		var p = BUTTONS[i]
		var r = RADII[i]
		var c = [Color("ad4224"),Color("096997"),[Color("b6720a"),Color("007895"),Color("8024b0")][e[2]]][i]
		disc(p,r,c)
		glow(p,c.lightened(.5),r*.8)
		if i==0:
			blade(p+Vector2(-13,13),e[0],.785,1.78)
			star(p+Vector2(-12,-13),6,CREAM)
		elif i==1:
			for j in 3:
				var q = p+Vector2(-17+j*9,8+j*4)
				draw_colored_polygon(PackedVector2Array([q,q+Vector2(5,-16),q+Vector2(19,-26),q+Vector2(10,-14)]),[ICE,Color.WHITE,ICE][j])
		else:
			for j in 8:
				var v = Vector2.from_angle(j*PI/4)
				draw_line(p+v*11,p+v*(21 if j%2==0 else 17),CREAM,3)
			diamond(p,12,CREAM)
			diamond(p,8,c)
			diamond(p,5,Color.WHITE)
		if cooldown[i]>0:
			draw_circle(p,r-5,Color(INK,.68))
			draw_arc(p,r-6,-PI/2,TAU*(1-cooldown[i]/delay[i])-PI/2,48,ICE,3)
			if i: label(p,str(ceili(cooldown[i])),21)
	if notice>0:
		panel(Rect2(361,478,238,34),Color(INK,.89))
		label(Vector2(480,495),news,16,GOLD)
	if next_wave>0:
		label(Vector2(480,115),"Wave cleared" if wave!=3 else "Guardian defeated",24,CREAM,true)

func gear_icon(p,s,i,z):
	if s==0:
		blade(p+Vector2(-8,8)*z,i,.785,z)
	else:
		layer(p+Vector2(0,[0,-4,-6,-12,12][s])*z,[0,3,0,6,10][s]+i,0,z*1.2,1)

func menu():
	draw_rect(Rect2(0,0,960,540),Color(.02,.025,.09,.68))
	if screen=="bag":
		panel(Rect2(130,58,700,424),Color("13172b"))
		label(Vector2(480,93),"Relic Vault",29,CREAM,true)
		label(Vector2(801,91),"×",28)
		label(Vector2(290,141),"Equipped",19,GOLD,true)
		label(Vector2(620,135),"Choose "+Gear.SLOTS[slot],18,GOLD,true)
		for s in 5:
			var p = Vector2(168,177+s*52)
			var i = gear.equipped[s]
			panel(Rect2(p,Vector2(238,46)),Color("335075") if slot==s else NAVY)
			gear_icon(p+Vector2(27,22),s,i,1.05)
			label(p+Vector2(130,14),Gear.NAMES[s][i],15)
			label(p+Vector2(130,32),gear.stats(s,i),12,ICE)
		for i in gear.ranks[slot].size():
			var p = Vector2(442,155+49*i)
			var r = gear.ranks[slot][i]
			var active = gear.equipped[slot]==i
			draw_rect(Rect2(p,Vector2(354,45)),Color("235060") if active else NAVY)
			gear_icon(p+Vector2(25,21),slot,i,1.1)
			label(p+Vector2(146,13),Gear.NAMES[slot][i]+("  +"+str(r) if r else ""),15,CREAM if r else Color.LIGHT_SLATE_GRAY)
			var skill = ""
			if slot==0: skill = Gear.SKILLS[i]
			if slot==2: skill = Gear.SUPERS[i]
			label(p+Vector2(146,32),skill+("   "+gear.stats(slot,i) if r else ""),12,ICE)
			label(p+Vector2(304,22),("Active" if active else "Equip") if r else "Locked",14,GOLD if r else Color.LIGHT_SLATE_GRAY)
		label(Vector2(480,463),"Defeat enemies to find relics. Duplicates raise their rank.",13)
		return
	panel(Rect2(244,98,472,345))
	label(Vector2(480,143),{"pause":"Legends Unbound","won":"Victory","lost":"Fallen"}[screen],32,GOLD,true)
	var lines = ["Move   ·   Left stick or WASD","Hold attack   ·   J      "+Gear.SKILLS[gear.equipped[0]]+"   ·   K",Gear.SUPERS[gear.equipped[2]]+"   ·   L      Relic Vault   ·   I"]
	if screen!="pause":
		lines = ["Level %d    ·    %d foes slain" % [level,gear.kills],"All collected relics are yours to keep.",news]
	for i in 3: label(Vector2(480,200+i*34),lines[i],16)
	panel(Rect2(354,310,252,55),Color("22516a"))
	label(Vector2(480,337),{"pause":"Resume","won":"Enter Vault" if !area else "Next Cycle","lost":"Try Again"}[screen],20,CREAM,true)
	label(Vector2(480,398),("Sound off" if gear.muted else "Sound on") if screen=="pause" else "Equip Relics",17,GOLD)
