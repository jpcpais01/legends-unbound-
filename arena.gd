extends "res://battle.gd"

const MAPS = [preload("res://art/garden.png"),preload("res://art/crypt.png")]
const FIGURES = [preload("res://art/figures0.png"),preload("res://art/figures1.png")]
var pages = PackedByteArray()
var hero_length = 0
var hero_start = {}
var mob_length = 0
var mob_start = {}
var falloff = GradientTexture2D.new()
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
	material = ShaderMaterial.new()
	material.shader = preload("res://art/actors.gdshader")
	material.set_shader_parameter("palette",preload("res://art/palette.png"))
	falloff.width = 96
	falloff.height = 96
	falloff.gradient = Gradient.new()
	falloff.gradient.offsets = PackedFloat32Array([0.,.21,.56,1.])
	falloff.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.75),Color(1,1,1,.22),Color(1,1,1,0)])
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(.5,.5)
	falloff.fill_to = Vector2(1.,.5)
	for state in frames.hero_clips:
		hero_start[state] = hero_length
		hero_length += int(frames.hero_clips[state])
	for state in frames.mob_clips:
		mob_start[state] = mob_length
		mob_length += int(frames.mob_clips[state])
	for b in frames.boxes:
		pages.append(int(b[6]))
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
	material.set_shader_parameter("origin",position)
	material.set_shader_parameter("dungeon",float(area))
	material.set_shader_parameter("flare_at",flash_at)
	ground.material.set_shader_parameter("flare_at",flash_at-DESIGN_SIZE*.5)
	ground.material.set_shader_parameter("phase",clock)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("pulse",pulse)
		shader.set_shader_parameter("flare_color",Vector3(flash_color.r,flash_color.g,flash_color.b))
	ambience()
	for m in mobs: monster(m,true)
	draw_hero(true)
	for m in mobs:
		if m.wind>0:
			if m.k==2:
				draw_dashed_line(m.p,m.aim,RED,2,6)
			else:
				var radius = [46,42,0,93][m.k]
				var warning = 1.-m.wind/(.74 if m.k==3 else .51)
				draw_circle(m.aim,radius,Color(.65,.05,.03,.19+.15*warning))
				ring(m.aim,radius,Color("641326"),4)
				ring(m.aim,radius,RED,2)
				ring(m.aim,radius*warning,Color(CREAM,.78),2)
				for i in 4:
					var v = Vector2.from_angle(i*PI*.5)
					var tip = m.aim+v*(radius+2.)
					var wing = tip+v*(11.-warning*4.)
					var w = v.orthogonal()*5.
					draw_polyline(PackedVector2Array([wing-w,tip,wing+w]),Color("ffb68a"),2.)
	for f in effects:
		if f.kind == "ashes":
			var id = mob_piece(f.extra[0],direction_index(f.extra[1]),"idle",.25)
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
		if m.k==-1: draw_hero(false)
		else: monster(m,false)
	for s in shots: bolt(s)
	for f in effects:
		if f.kind!="text": effect(f)
	for f in effects:
		if f.kind=="text": effect(f)
	hud()
	if screen: menu()

func halo(p,c,r,opacity):
	draw_texture_rect(falloff,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,opacity))

func glow(p,c,r):
	halo(p,c,r,.54)

func ring(p,r,c,w=1.):
	draw_arc(p,r,0,TAU,64,c,w,true)

func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

func star(p,r,c):
	if r<.75: return
	draw_line(p-Vector2(r,0),p+Vector2(r,0),c,1.5)
	draw_line(p-Vector2(0,r),p+Vector2(0,r),c,1.5)
	diamond(p,r*.52,c)

func direction_index(angle):
	return posmod(roundi((PI*.5-angle)*16./TAU),16)

func piece(id,p,scale_factor=1.,color=Color.WHITE,rot=0.,pivot=Vector2.ZERO):
	var src = sources[id]
	draw_set_transform(p.round(),rot,Vector2.ONE*scale_factor)
	draw_texture_rect_region(FIGURES[pages[id]],Rect2(offsets[id]-pivot,src.size),src,color)
	draw_set_transform(Vector2.ZERO)

func shadow(p,r):
	# A feathered contact patch anchors each pair of feet.
	draw_set_transform(p,0.,Vector2(1.,.36))
	halo(Vector2.ZERO,Color("080917"),r*1.65,.83)
	draw_set_transform(Vector2.ZERO)

func cast_shadow(id,feet,point,z,opacity,angle=0.,pivot=Vector2.ZERO):
	var light = Vector2(.51,.29) if not area else Vector2(.32,.23)
	var from_fire = feet-flash_at
	var weight = pulse*maxf(0.,1.-from_fire.length()/215.)
	light = light.lerp(from_fire.normalized()*.76,weight)
	var floor_plane = Transform2D(Vector2.RIGHT,-light,feet)
	var pose = Transform2D(angle,Vector2.ONE*z,0.,point-feet)
	draw_set_transform_matrix(floor_plane*pose)
	var src = sources[id]
	draw_texture_rect_region(FIGURES[pages[id]],Rect2(offsets[id]-pivot,src.size),src,Color(0,0,0,opacity))
	draw_set_transform(Vector2.ZERO)

func mob_piece(k,row,animation,t):
	var count = int(frames.mob_clips[animation])
	return int(frames.enemies)+(k*16+row)*mob_length+mob_start[animation]+clampi(int(t*count),0,count-1)

func monster(m,shadow_pass):
	var k = m.k
	var t = clock+m.seed
	var facing = m.dir if started else m.p.angle_to_point(hero)
	var view = direction_index(facing)
	var state = "run" if m.running or k==1 else "idle"
	var u = fposmod(t*.82,1.) if state=="idle" else fposmod(m.stride,1.)
	if k==1: u = fposmod(t*2.35,1.)
	var z = [.92,.77,.94,1.27][k]
	var lift = [0,20+sin(t*TAU*2.35)*4,8+sin(t*3)*4,0][k]
	var col = Color(.54,1.3,1.57) if m.slow>0 else Color.WHITE
	if area and k==3: col *= Color(1.35,.76,1.17)
	var point = m.p-Vector2(0,lift)
	if m.wind>0 or m.recover>0:
		state = "strike"
		var wind = m.wind/(.74 if k==3 else .51)
		var recovery = maxf(m.recover/.19,0.)
		u = .44*(1.-wind) if m.wind>0 else 1.-.56*recovery
		point += Vector2.from_angle(facing)*(recovery*12.-sin(wind*PI)*8.)
		col *= Color(1.+.62*(1.-wind),1.,.96)
	var flinch = clampf(m.flash/.125,0.,1.)
	col += Color(.96,.75,.61,0)*pow(flinch,3)
	point -= Vector2.from_angle(facing)*sin(flinch*PI)*7.
	var id = mob_piece(k,view,state,u)
	if shadow_pass:
		shadow(m.p,[19,22,22,37][k])
		cast_shadow(id,m.p,point,z,.35 if k!=1 else .24)
		return
	piece(id,point,z,col)
	if m.hp<m.max and k!=3:
		var p = point+Vector2(-20,offsets[id].y*z-7)
		draw_rect(Rect2(p-Vector2.ONE,Vector2(42,5)),INK)
		draw_rect(Rect2(p,Vector2(40*float(m.hp)/m.max,3)),RED)

func grip(weapon):
	return Vector2(12,-35) if weapon==5 else Vector2(0,-34)

func blade(pos,weapon,angle,z):
	piece(int(frames.weapons)+weapon,pos,z,Color.WHITE,angle,grip(weapon))

func hero_pose(row,state,u):
	var count = int(frames.hero_clips[state])
	return row*hero_length+hero_start[state]+clampi(int(u*count),0,count-1)

func weapon_rotation(facing,weapon,state,t):
	# Follow the strike through its target, then ease back to guard.
	var side = tanh(1.95*cos(facing)+.87*sin(facing))
	var guard = side*(.74+.39*absf(cos(facing))+.09*sin(walk)*float(moving))
	if weapon==5: guard = facing
	if state=="idle" or state=="run": return guard
	var base_angle = facing+PI*.5
	var sweep = -1. if state=="return" else 1.
	if state=="cut" or state=="return":
		base_angle += sweep*lerpf(-1.75,1.72,smoothstep(.15,.52,t))
	elif state=="draw": base_angle = attack_dir
	elif state=="cast":
		base_angle = lerp_angle(side*.23,base_angle,smoothstep(.14,CONTACT,t))
	var blend = smoothstep(0.,.16,t)*(1.-smoothstep(.59,1.,t))
	return lerp_angle(guard,base_angle,blend)

func draw_hero(shadow_pass):
	var e = gear.equipped
	var row = direction_index(face)
	var gait = fposmod(walk/TAU,1.)
	var state = "run" if moving else "idle"
	var u = gait if moving else fposmod(clock*.72,1.)
	if swing>0:
		state = clip
		u = progress()
	var pose = hero_pose(row,state,u)
	var base = pose*11
	var legs = base+e[3]
	# Continue stepping through a moving attack instead of skating on planted feet.
	if moving and swing>0 and dash_time<=0:
		legs = hero_pose(direction_index(travel_face),"run",gait)*11+e[3]
	var torso = base+3+e[1]
	var cape = base+6+e[2]
	var head = base+9+e[4]
	var tint = Color.WHITE.lerp(Color(1.58,1.39,1.16),minf(1.,maxf(invul-.39,0.)*4))
	var wrist = frames.hands[pose]
	var hand = hero+Vector2(wrist[0],wrist[1])
	var angle = weapon_rotation(face,e[0],state,u)
	var length = .91
	if state=="drive": length += .22*sin(u*PI)
	if shadow_pass:
		shadow(hero,26)
		for id in [legs,cape,torso,head]:
			cast_shadow(id,hero,hero,1.,.23)
		cast_shadow(int(frames.weapons)+e[0],hero,hand,length,.25,angle,grip(e[0]))
		return
	var back = row>=5 and row<=11
	var behind = back or (row in [3,4] and swing<=0)
	if not back: piece(cape,hero,1.,tint)
	if behind: blade(hand,e[0],angle,length)
	piece(legs,hero,1.,tint)
	piece(torso,hero,1.,tint)
	if back: piece(cape,hero,1.,tint)
	piece(head,hero,1.,tint)
	if not behind: blade(hand,e[0],angle,length)
	if pending:
		var charge = progress()/CONTACT
		var hue = ICE if action else GOLD
		if state=="draw":
			var aim = Vector2.from_angle(angle)
			var nock = hand-aim*(17.+14.*charge)
			draw_line(nock,hand+aim*17.,CREAM,2.)
			for side in [-1,1]:
				draw_line(nock,hand-aim*17.+aim.orthogonal()*side*43.,Color(CREAM,.83),1.)
		elif e[0]==4:
			halo(hand+Vector2.UP.rotated(angle)*59.,VIOLET,24.,.82)
		halo(hand,hue,12.+14.*charge,.68)
		if action or e[0]==4:
			for i in 5:
				var pos = hand+Vector2.from_angle(i*TAU/5.+charge)*(36.-charge*31.)
				star(pos,charge*6.,hue)
	if invul>.55: halo(hero-Vector2(0,51),ICE,52.,.37)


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

# A pointed streak with a translucent outer edge and a hot centre.
func streak(p,v,length,width,c):
	if width<.25 or length<.25: return
	var w = v.orthogonal()*width
	var tail = p-v*length
	var tip = p+v*width*2.
	draw_colored_polygon(PackedVector2Array([tail,p+w,tip,p-w]),Color(c,c.a*.64))
	draw_colored_polygon(PackedVector2Array([tail.lerp(p,.25),p+w*.31,tip,p-w*.31]),Color(CREAM,c.a))

func bolt(s):
	var p = s.p-Vector2(0,38)
	var v = s.v.normalized()
	if not s.enemy:
		# Emerge from the raised hand and settle onto the target line.
		var age = 2.1-s.t
		var distance = 33. if s.c==GOLD else 59.
		p += (v*distance+Vector2.UP*17.)*maxf(0.,1.-age/.16)
	var size = 10. if s.enemy else 7.
	halo(s.p,s.c,26.,.28)
	halo(p,s.c,size*3.,.57)
	streak(p,v,40. if s.enemy else 54.,size*.67,s.c)
	if s.enemy:
		draw_circle(p,size*.81,Color("42192c"))
		ring(p,size*.83,s.c,2.)
		star(p,size*.87,CREAM)
	elif s.c==GOLD:
		var w = v.orthogonal()*4.
		draw_polyline(PackedVector2Array([p+w,p+v*11.,p-w]),CREAM,2.)
	else:
		star(p,size*1.65,CREAM)

# Follow the cutting edge with a shrinking, tapered band.
func crescent(p,angle,r,signum,c,t):
	var ease = 1.-pow(1.-t,3)
	var tip = angle+signum*(.19+1.6*ease)
	var sweep = signum*(1.68+sin(t*PI)*.74)*(1.-.56*t)
	r *= .94+.15*ease
	var head = p+Vector2.from_angle(tip)*r
	halo(head,c,32.,c.a*.56)
	for layer in 4:
		var path = PackedVector2Array()
		path.resize(42)
		var offset = [-6.,-3.,1.,8.][layer]
		var thickness = [24.,12.,3.,1.4][layer]*clampf(r/93.,1.,1.45)
		for j in 21:
			var u = j/20.
			var v = Vector2.from_angle(tip-sweep*(1.-u))
			var width = thickness*sqrt(sin(u*PI)*u+.0002)
			var radius = r+offset-12.*(1.-u)
			path[j] = p+v*radius
			path[41-j] = p+v*(radius-width)
		var tint = [c.darkened(.32),c,Color.WHITE,CREAM][layer]
		draw_colored_polygon(path,Color(tint,c.a*[.28,.82,1.,.72][layer]))
	star(head,11.*c.a,Color(CREAM,c.a))

func effect(f):
	var a = f.t/f.life
	# Skip subpixel geometry at the end of a fade.
	if a<.01: return
	var t = 1.-a
	var c = Color(f.c,clampf(a*2,0,1))
	match f.kind:
		"spark":
			draw_line(f.p,f.p+f.v*.035+Vector2.ONE,c,maxf(1.,f.extra*.6*a))
		"text": label(f.p,f.extra,18,c)
		"claw":
			for i in [-1,0,1]:
				var v = Vector2.from_angle(f.extra+.88)
				var p = f.p+v.orthogonal()*i*9.+v*(41.-78.*a*a)
				streak(p,v,57.,a*5.,c)
		"impact":
			var burst = 1.48 if f.extra[1] else 1.
			halo(f.p,c,43.*burst,a*.76)
			star(f.p,20.*a*burst,Color(Color.WHITE,c.a))
			for j in 7:
				var v = Vector2.from_angle(f.extra[0]+j*2.39)
				var reach = (1.-a*a)*burst*(34.+j*3.)
				streak(f.p+v*reach,v,reach*.71,3.8*a*burst,Color(c,a))
		"slash":
			crescent(f.p,f.extra[0],f.extra[1],1 if f.extra[2]==1 else -1,c,t)
		"pierce":
			var v = Vector2.from_angle(f.extra[0])
			var reach = f.extra[1]*(1.18-.32*a*a)
			var tip = f.p+v*reach
			halo(tip,c,34.,a*.69)
			streak(tip,v,reach*.84,9.*a,c)
			for side in [-1,1]:
				streak(tip+v.orthogonal()*side*(18.-a*12.)-v*24.,v,reach*.62,2.*a,c)
		"echo":
			var pose = hero_pose(direction_index(f.extra[0]),f.extra[1],f.extra[2])
			var e = gear.equipped
			for layer in [6+e[2],e[3],3+e[1],9+e[4]]:
				piece(pose*11+layer,f.p,1.,Color(.64,1.42,1.95,a*.4))
		"flare":
			var v = Vector2.from_angle(f.extra+.35*t)
			var q = f.p+v*(1.-a*a)*292.
			halo(q,c,44.,a*.74)
			streak(q,v,112.,12.*a,c)
			star(q,13.*a,Color(CREAM,c.a))
		"dash":
			var v = Vector2.from_angle(f.extra)
			for i in [-1,0,1]:
				var q = f.p+v.orthogonal()*i*(14.+t*18.)
				streak(q+v*(185.-abs(i)*31.),v,163.,6.*a,c)
		"shard":
			var q = f.p-Vector2(0,82*sin(PI*a))
			var w = Vector2(14,0)
			halo(f.p,c,35.,.36*c.a)
			draw_colored_polygon(PackedVector2Array([f.p-w,q,f.p+w]),Color("5485b6",.88*c.a))
			draw_colored_polygon(PackedVector2Array([f.p-w,q,f.p+w*.23]),c)
			draw_line(f.p+w*.23,q,Color(Color.WHITE,c.a),2)
			star(q,8.*a,Color(CREAM,a))
		"tide":
			var radius = f.extra*(1.-a*a)
			halo(f.p,Color("2ad6c9"),radius,.3*a)
			for i in 6:
				var turn = i*PI/3.+t*1.95
				var r = radius*(.94+.06*sin(turn*3.))
				var q = f.p+Vector2.from_angle(turn)*r
				draw_arc(f.p,r,turn-.98,turn,20,Color("1c9aaf",a*.67),11.*a)
				draw_arc(f.p,r+4.,turn-.98,turn,20,Color(CREAM,c.a),2.)
				draw_arc(f.p,r*.91,turn-.56,turn,12,c,3.)
				star(q,10.*a,c)
				var bubble = hero+Vector2(cos(turn*2.+i)*32.,-t*152.-i*6.)
				halo(bubble,ICE,20.,a*.75)
				star(bubble,9.*a,Color(Color.WHITE,c.a))
		"storm":
			var radius = f.extra*(1.-a*a)
			draw_circle(f.p,radius,Color("1c0c36",a*.29))
			ring(f.p,radius,Color("762eb6",a*.5),14.*a)
			ring(f.p,radius,c,2.)
			for i in 7:
				var angle = i*TAU/7.-t
				var path = PackedVector2Array()
				for j in 10:
					var v = Vector2.from_angle(angle+.26*(1.-j/9.))
					var jitter = sin(i*31.+j*23.+floor(t*14.))*9.
					path.append(f.p+v*radius*(.21+j*.088)+v.orthogonal()*jitter)
				draw_polyline(path,Color("9e54fd",a*.72),6.)
				draw_polyline(path,Color("ffdeff",c.a),1.6)
				halo(path[-1],VIOLET,35.,a*.86)
				star(path[-1],11.*a,c)
		"nova":
			var r = f.extra*(1.-a*a)
			draw_circle(f.p,r,Color(c,a*.14))
			ring(f.p,r,Color(c,.31*c.a),6+16*a)
			ring(f.p,r,c,2+4*a)
			ring(f.p,r*.95,Color(CREAM,a),2)
			if f.extra>210:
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
	if wave==3:
		label(Vector2(480,16),"Hollow King" if area else "Briar King",20,CREAM,true)
		for m in mobs:
			if m.k!=3: continue
			panel(Rect2(382,31,196,14))
			draw_rect(Rect2(386,35,188.*m.hp/m.max,6),Color("c42639"))
	else:
		label(Vector2(480,21),"Nightfall Vault" if area else "Sunspire Ruins",22,CREAM,true)
		label(Vector2(480,44),"WAVE   %d  /  3" % wave,12,GOLD)
		for s in [-1,1]:
			var p=Vector2(480+s*56,44)
			diamond(p,4,GOLD)
			draw_line(p,p+Vector2(s*52,0),GOLD)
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
	var pose = hero_pose(2,"idle",0.)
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
