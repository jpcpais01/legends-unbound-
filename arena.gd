extends "res://battle.gd"

const MAPS = [preload("res://art/garden.png"),preload("res://art/crypt.png")]
const FIGURES = preload("res://art/figures.png")
const SEALS = preload("res://art/seals.png")
const TITLE = preload("res://Cinzel.ttf")
const INK = Color("101216")
const NAVY = Color("202329")
const CREAM = Color("f6ead1")
const BRASS = Color("846445")
var frames = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames.json"))
var sources: Array[Rect2] = []
var offsets: Array[Vector2] = []
var ground = Sprite2D.new()
var font = ThemeDB.fallback_font

func _ready():
	super()
	for b in frames.boxes:
		sources.append(Rect2(b[0],b[1],b[2],b[3]))
		offsets.append(Vector2(b[4],b[5]))
	ground.z_index = -1
	ground.centered = true
	ground.material = ShaderMaterial.new()
	ground.material.shader = preload("res://art/light.gdshader")
	add_child(ground)
	update_map()

func update_map():
	ground.texture = MAPS[area]
	ground.material.set_shader_parameter("dungeon",float(area))

func _draw():
	if ground.texture != MAPS[area]: update_map()
	var offset = Vector2(sin(clock*135),cos(clock*169))*shake
	ground.position = DESIGN_SIZE*.5 + offset.round()
	var cover = get_viewport_rect().size/ground.texture.get_size()
	var zoom = maxf(1.,maxf(cover.x,cover.y))
	ground.scale = Vector2.ONE*zoom*(1.+shake*.004)
	ambience()
	for m in mobs:
		if m.wind>0:
			if m.k==2:
				draw_dashed_line(m.p,m.aim,RED,2,6)
			else:
				var radius = [46,42,0,93][m.k]
				draw_circle(m.aim,radius,Color(1,.1,.04,.22))
				ring(m.aim,radius,RED,2)
				ring(m.aim,radius*(1-m.wind/(.74 if m.k==3 else .51)),CREAM,2)
	for f in effects:
		if f.kind == "ashes":
			var id = int(frames.enemies)+f.extra[0]*128+direction_index(f.extra[1])*16+9
			var a = f.t/f.life
			var at = f.p-Vector2(0,26*(1-a))
			piece(id,at,[.92,.77,.94,1.27][f.extra[0]],Color(.52,.34,.27,a*.68),(1-a)*.49)
			for j in 17:
				var q = at+Vector2(21*sin(j*4.+a),-fmod(j*23.+(1-a)*50,87))
				draw_rect(Rect2(q,Vector2(2,3)),Color(GOLD,a))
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
		var p = s.p-Vector2(0,38)
		draw_line(p,p-s.v*.066,Color(s.c,.6),6)
		glow(p,s.c,17)
		star(p,10,s.c)
		diamond(p,4,CREAM)
	for f in effects: effect(f)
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

func direction_index(angle):
	return posmod(roundi((PI*.5-angle)*4/PI),8)

func piece(id,p,scale_factor=1.,color=Color.WHITE,rot=0.,pivot=Vector2.ZERO):
	var src = sources[id]
	draw_set_transform(p.round(),rot,Vector2.ONE*scale_factor)
	draw_texture_rect_region(FIGURES,Rect2(offsets[id]-pivot,src.size),src,color)
	draw_set_transform(Vector2.ZERO)

func shadow(p,r):
	# A long cast shadow and a compact occlusion shadow at the feet.
	draw_set_transform(p+Vector2(r*.74,r*.32),.39,Vector2(1,.24))
	draw_circle(Vector2.ZERO,r*1.6,Color(.04,.04,.08,.28))
	draw_set_transform(p,0,Vector2(1,.34))
	draw_circle(Vector2.ZERO,r,Color(.06,.04,.12,.33))
	draw_circle(Vector2.ZERO,r*.61,Color(.06,.04,.11,.21))
	draw_set_transform(Vector2.ZERO)

func monster(m):
	var k = m.k
	var t = clock+m.seed
	var view = direction_index(m.p.angle_to_point(hero))
	var frame = int(t*[9,14,6,6][k])%8
	if k!=1 and (not started or m.p.distance_to(hero)<[39,38,274,90][k]):
		frame = 8+int(t*4)%4
	var scale_factor = [.92,.77,.94,1.27][k]
	var lift = [0,20+sin(t*5)*4,7+sin(t*3)*4,0][k]
	var col = Color(2.4,1.9,1.62) if m.flash>0 else (Color(.45,1.3,1.55) if m.slow>0 else Color.WHITE)
	if area and k==3: col *= Color(1.35,.76,1.17)
	shadow(m.p,[17,23,21,36][k])
	var point = m.p-Vector2(0,lift)
	if m.wind>0:
		var u = m.wind/(.74 if k==3 else .51)
		point -= m.p.direction_to(m.aim)*sin(u*PI)*7.
		col *= Color(1.56,1.,.95)
		frame = 12+clampi(int((1-u)*4),0,3)
	var id = int(frames.enemies)+k*128+view*16+frame
	var shadow_transform = Transform2D(Vector2(scale_factor,0),Vector2(-.49,-.23)*scale_factor,m.p)
	draw_set_transform_matrix(shadow_transform)
	draw_texture_rect_region(FIGURES,Rect2(offsets[id],sources[id].size),sources[id],Color(.12,.12,.19,.34))
	draw_set_transform(Vector2.ZERO)
	piece(id,point,scale_factor,col)
	if m.hp<m.max and k!=3:
		var p = point+Vector2(-20,offsets[id].y*scale_factor-7)
		draw_rect(Rect2(p-Vector2.ONE,Vector2(42,5)),INK)
		draw_rect(Rect2(p,Vector2(40*float(m.hp)/m.max,3)),RED)

func blade(pos,weapon,angle,z):
	piece(int(frames.weapons)+weapon,pos,z,Color.WHITE,angle,Vector2(0,-34))

func draw_hero():
	var e = gear.equipped
	var row = direction_index(face)
	var f = int(walk*4/PI)%8+4 if moving else int(clock*4)%4
	if swing>0: f = 12+clampi(int((.24-swing)*30),0,6)
	var pose = row*19+f
	var base = pose*11
	var tint = Color(1.55,1.35,1.2) if invul>.35 and int(clock*24)%2 else Color.WHITE
	var wrist = frames.hands[pose]
	var hand = hero+Vector2(wrist[0],wrist[1])
	var angle = 1.05 if row<=4 else -1.05
	if row==0 or row==4: angle = .92 if row==0 else -.92
	if swing>0:
		angle = attack_dir+PI*.5
		if e[0]<4: angle += (.5-swing/.24)*2.65*(1 if combo==1 else -1)
		if e[0]==5: angle = attack_dir
	shadow(hero,24)
	var back = row in [3,4,5]
	var behind = row in [2,3] and swing<=0
	if not back: piece(base+6+e[2],hero,1.,tint)
	if behind: blade(hand,e[0],angle,.91)
	piece(base+e[3],hero,1.,tint)
	piece(base+3+e[1],hero,1.,tint)
	if back: piece(base+6+e[2],hero,1.,tint)
	piece(base+9+e[4],hero,1.,tint)
	if not behind: blade(hand,e[0],angle,.91)
	if invul>.55: glow(hero-Vector2(0,51),ICE,36)

func ambience():
	for brazier in [Vector2(170,116),Vector2(790,116),Vector2(-96,315),Vector2(1056,315),Vector2(260,423),Vector2(700,423)]:
		brazier = ground.position + (brazier-DESIGN_SIZE*.5)*ground.scale
		if brazier.x < -extra.x-16 or brazier.x > 976+extra.x: continue
		for j in 9:
			var u = fposmod(clock*1.45+j*.111,1.)
			var x = sin(j*12.23+brazier.x+clock*3)*7
			var h = (1.-u)*18
			var q = brazier+Vector2(x,-u*13)
			draw_line(q,q+Vector2(sin(j+clock*7)*4,-h),Color(1.,.46+.47*u,.09,.55*(1.-u)),4.)
			if j%3==0: draw_rect(Rect2(q-Vector2(x,u*20),Vector2(1.5,2.5)),Color(GOLD,1.-u))
	for i in 56:
		var p = Vector2(fposmod(i*173.+clock*17+10*sin(clock+i),960+extra.x*2),fposmod(i*99.+clock*(12+i%14),540+extra.y*2))-extra
		var c = Color(ICE if area else GOLD,.48+sin(i+clock*3)*.44)
		if i%4==0 and not area:
			draw_line(p,p+Vector2(cos(clock*3+i),sin(clock*4+i))*5,Color(.83,.29,.07,.87),2)
		else: draw_rect(Rect2(p,Vector2(2,2)),c)

func effect(f):
	var a = f.t/f.life
	var c = Color(f.c,clampf(a*2,0,1))
	match f.kind:
		"spark":
			draw_line(f.p,f.p+f.v*.035+Vector2.ONE,c,maxf(1.,f.extra*.6*a))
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
				draw_arc(f.p,r,minf(start,end),maxf(start,end),4,Color(c,.54*c.a),2+sin(u*PI)*13)
				draw_arc(f.p,r+4,minf(start,end),maxf(start,end),4,Color(CREAM,c.a),2)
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
			if f.extra>200:
				for j in 24:
					var v = Vector2.from_angle(j*PI/12+a*.25)
					var w = v.orthogonal()
					var q = f.p+v*r*.82
					draw_line(q-w*6,q+v*13,Color(CREAM,a),2)
					draw_line(q+v*13,q+w*6,Color(CREAM,a),2)
					draw_line(q-v*7,q+v*17,c,2)
				for j in 8:
					var v = Vector2.from_angle(j*PI/4-a*.2)
					draw_line(f.p+v*r*.85,f.p+v.rotated(PI*.75)*r*.85,Color(c,a*.54),2)
			for i in 12:
				star(f.p+Vector2.from_angle(i*PI/6+1-a)*r,a*14,c)

func label(p,s,size=16,c=CREAM,title=false):
	var ft = TITLE if title else font
	var pos = (p+Vector2(-ft.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,(ft.get_ascent(size)-ft.get_descent(size))*.5)).round()
	draw_string_outline(ft,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,c.a*.92))
	draw_string(ft,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func panel(rect,c=INK):
	draw_rect(rect,c)
	draw_rect(rect,Color("090b10"),false,4)
	draw_rect(rect,BRASS,false,2)
	draw_rect(rect.grow(-4),Color(BRASS,.56),false,1)
	for p in [rect.position,rect.end,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y)]:
		diamond(p,4,GOLD)
		diamond(p,2,INK)

func seal(p,r,k):
	draw_texture_rect_region(SEALS,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),Rect2(160*k,0,160,160))

func hud():
	var e = gear.equipped
	draw_set_transform(top_left)
	# Health gauge set into a tapered metal rail.
	var points = PackedVector2Array([Vector2(45,24),Vector2(250,24),Vector2(228,58),Vector2(45,58)])
	draw_colored_polygon(points,INK)
	draw_polyline(points,BRASS,3,true)
	draw_line(Vector2(50,25),Vector2(248,25),GOLD)
	var w = 151.*hp/gear.max_hp()
	draw_rect(Rect2(80,30,151,15),Color("2d1318"))
	for j in 15:
		var c = Color("80101b").lerp(Color("ed4840"),.8*exp(-pow(j-4.,2)/8.))
		draw_rect(Rect2(80,30+j,w,1.3),c)
	draw_rect(Rect2(80,50,145,3),Color("34333b"))
	draw_rect(Rect2(80,50,145*(gear.kills%12)/12.,3),GOLD)
	label(Vector2(156,37),"%d / %d" % [hp,gear.max_hp()],13,CREAM)
	seal(Vector2(52,43),40,0)
	diamond(Vector2(52,79),13,GOLD)
	diamond(Vector2(52,79),12,INK)
	label(Vector2(52,79),str(level),13)
	draw_set_transform(Vector2(0,top_left.y))
	var mantle = PackedVector2Array([Vector2(349,0),Vector2(611,0),Vector2(591,39),Vector2(554,43),Vector2(547,54),Vector2(413,54),Vector2(406,43),Vector2(369,39)])
	draw_colored_polygon(mantle,Color(INK,.87))
	draw_polyline(mantle,BRASS,2,true)
	label(Vector2(480,21),"Nightfall Vault" if area else "Sunspire Ruins",22,CREAM,true)
	label(Vector2(480,44),"WAVE   %d  /  3" % wave if wave!=3 else "B O S S",12,GOLD)
	for s in [-1,1]:
		var p=Vector2(480+s*56,44)
		diamond(p,4,GOLD)
		draw_line(p,p+Vector2(s*52,0),GOLD)
	if wave==3:
		for m in mobs:
			if m.k!=3: continue
			panel(Rect2(382,59,196,20))
			draw_rect(Rect2(386,63,188.*m.hp/m.max,12),Color("98182a"))
			label(Vector2(480,69),"Hollow King" if area else "Briar King",13,CREAM,true)
	draw_set_transform(top_right)
	for x in [860,921]: seal(Vector2(x,45),27,1)
	for x in [915,924]: draw_rect(Rect2(x,37,4,16),CREAM)
	draw_arc(Vector2(860,41),6,PI,TAU,12,GOLD,2)
	draw_rect(Rect2(850,40,20,16),BRASS)
	draw_rect(Rect2(850,40,20,16),GOLD,false,1)
	draw_line(Vector2(850,46),Vector2(870,46),GOLD,1)
	diamond(Vector2(860,47),3,CREAM)
	if unread:
		draw_circle(Vector2(878,26),8,RED)
		label(Vector2(878,26),"!",12)
	draw_set_transform(bottom_left)
	draw_circle(STICK,65,Color(INK,.52))
	ring(STICK,64,Color(INK,.86),4)
	ring(STICK,65,Color(CREAM,.63),1)
	ring(STICK,59,Color(BRASS,.93),1)
	ring(STICK,42,Color(CREAM,.28),1)
	for i in 32:
		var v = Vector2.from_angle(i*PI/16)
		if i%4: draw_line(STICK+v*54,STICK+v*57,Color(CREAM,.59))
		else:
			var u = v.orthogonal()
			draw_polyline(PackedVector2Array([STICK+v*48-u*4,STICK+v*56,STICK+v*48+u*4]),GOLD,1.5,true)
	var knob = STICK+stick*43
	seal(knob,30,1)
	diamond(knob,10,GOLD)
	diamond(knob,8,NAVY)
	diamond(knob,3,CREAM)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var p = BUTTONS[i]+bottom_right
		var r = RADII[i]
		seal(p,r+5,i+2)
		if i==0: blade(p+Vector2(-17,17),e[0],.785,.92)
		if cooldown[i]>0:
			draw_circle(p,r-4,Color(INK,.7))
			draw_arc(p,r-5,-PI/2,TAU*(1-cooldown[i]/delay[i])-PI/2,48,GOLD,2)
			if i: label(p,str(ceili(cooldown[i])),21)
	if notice>0:
		panel(Rect2(361,478,238,34),Color(INK,.89))
		label(Vector2(480,495),news,16,GOLD)
	if next_wave>0:
		label(Vector2(480,115),"Wave cleared" if wave!=3 else "Guardian defeated",24,CREAM,true)

func gear_icon(p,s,i,z):
	if s==0:
		blade(p+Vector2(-9,9)*z,i,.785,z*.43)
	else:
		var id = [0,3,6,0,9][s]+i
		var src = sources[id]
		piece(id,p,z*minf(1.2,35./maxf(src.size.x,src.size.y)),Color.WHITE,0.,offsets[id]+src.size*.5)

func equipped_preview():
	var e = gear.equipped
	var p = Vector2(128,371)
	var z = 1.64
	var pose = 19
	var base = pose*11
	var wrist = frames.hands[pose]
	shadow(p,39)
	for idx in [6+e[2],e[3],3+e[1],9+e[4]]:
		piece(base+idx,p,z)
	blade(p+Vector2(wrist[0],wrist[1])*z,e[0],.46,z*.82)
	label(Vector2(130,405),"Level "+str(level),18,CREAM,true)
	label(Vector2(130,429),str(hp)+" / "+str(gear.max_hp())+" HP",14,GOLD)

func menu():
	draw_rect(Rect2(-extra,get_viewport_rect().size),Color(.02,.025,.09,.68))
	if screen=="bag":
		panel(Rect2(28,58,817,424),Color("14161b"))
		draw_line(Vector2(221,153),Vector2(221,437),BRASS)
		equipped_preview()
		label(Vector2(437,93),"Relic Vault",29,CREAM,true)
		label(Vector2(801,91),"×",28)
		label(Vector2(331,141),"Equipped",19,GOLD,true)
		label(Vector2(620,135),"Choose "+Gear.SLOTS[slot],18,GOLD,true)
		for s in 5:
			var p = Vector2(236,177+s*52)
			var i = gear.equipped[s]
			panel(Rect2(p,Vector2(182,46)),Color("53402e") if slot==s else NAVY)
			gear_icon(p+Vector2(27,22),s,i,1.05)
			label(p+Vector2(111,14),Gear.NAMES[s][i],15)
			label(p+Vector2(111,32),gear.stats(s,i),12,ICE)
		for i in gear.ranks[slot].size():
			var p = Vector2(442,155+49*i)
			var r = gear.ranks[slot][i]
			var active = gear.equipped[slot]==i
			draw_rect(Rect2(p,Vector2(354,45)),Color("493824") if active else NAVY)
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
	panel(Rect2(354,310,252,55),Color("51402c"))
	label(Vector2(480,337),{"pause":"Resume","won":"Enter Vault" if !area else "Next Cycle","lost":"Try Again"}[screen],20,CREAM,true)
	label(Vector2(480,398),("Sound off" if gear.muted else "Sound on") if screen=="pause" else "Equip Relics",17,GOLD)
