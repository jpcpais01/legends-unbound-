extends "res://battle.gd"

const MAPS = ["res://art/reach.png","res://art/vault.png"]
var grove = preload("res://grove.gd").new()
var ui_offset = Vector2.ZERO
var loaded_area = -1
const FIGURES = [preload("res://art/figures0.png"),preload("res://art/figures1.png"),preload("res://art/figures2.png"),preload("res://art/figures3.png"),
	preload("res://art/figures4.png"),preload("res://art/figures5.png")]
# Per-pose base indices in tools/draw.py, in equipment slot order.
const LAYERS = 18
const SLOT_START = [0,4,9,0,14]
var pages = PackedByteArray()
var hero_length = 0
var hero_start = {}
var mob_length = 0
var mob_start = {}
var magic = preload("res://magic.gd").new()
var falloff = GradientTexture2D.new()
const SEALS = preload("res://art/seals.png")
const TITLE = preload("res://Cinzel.ttf")
const INK = Color("101216")
const NAVY = Color("202329")
const CREAM = Color("f6ead1")
const BRASS = Color("846445")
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
	loaded_area = area
	ground.texture = load(MAPS[area])
	ground.position = world.ORIGIN+ground.texture.get_size()*.5
	ground.material.set_shader_parameter("dungeon",float(area))

func _draw():
	if loaded_area!=area: update_map()
	var view = Rect2(camera-extra,get_viewport_rect().size)
	var gate = world.data.exit
	ground.material.set_shader_parameter("gate", Vector3(gate.x,gate.y,float(world.unlocked and view.grow(160.).has_point(gate))))
	ground.material.set_shader_parameter("walker",Vector3(hero.x,hero.y,feet.speed/170.))
	material.set_shader_parameter("origin",position)
	material.set_shader_parameter("hero_at",hero)
	material.set_shader_parameter("time_of_day",clock)
	material.set_shader_parameter("dungeon",float(area))
	material.set_shader_parameter("flare_at",flash_at)
	ground.material.set_shader_parameter("flare_at",flash_at-ground.position)
	ground.material.set_shader_parameter("phase",clock)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("pulse",pulse)
		shader.set_shader_parameter("flare_color",Vector3(flash_color.r,flash_color.g,flash_color.b))
	var actors = mobs.filter(func(m): return view.grow(160.).has_point(m.p))
	magic.ground_pass(self,actors)
	for m in actors:
		if m.k>=0: monster(m,true)
	grove.gather(world,actors,view)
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
		var col = Gear.COLORS[Gear.TIERS[d.slot][d.item]]
		if d.slot==0:
			draw_at(d.p,0.,Vector2(1.,.36))
			halo(Vector2.ZERO,col,48.,.7)
			ring(Vector2.ZERO,28.+sin(d.t*9.)*3.,col,2.)
			draw_at(Vector2.ZERO)
		for width in [14.,6.,2.]:
			draw_line(d.p,d.p-Vector2(0,84.),Color(col,1.1/width),width)
	actors.append({"p":hero,"k":-1})
	actors.sort_custom(func(a,b): return a.p.y<b.p.y)
	for m in actors:
		if m.k==-1: draw_hero(false)
		elif m.k==-2: magic.paint(self,m)
		elif m.k==-3: magic.ribbon(self,m)
		elif m.k==-5: magic.contact(self,m.effect)
		elif m.k==-6:
			draw_polyline(m.path,Color(magic.GALE,.39*m.fade),7.)
			draw_polyline(m.path,Color(Color.WHITE,m.fade),2.)
		elif m.k==-4: grove.paint(self,m)
		else: monster(m,false)
	if world.wet(hero):
		draw_at(hero,0.,Vector2(1.,.38))
		draw_circle(Vector2.ZERO,21.,Color(.17,.61,.62,.49))
		draw_arc(Vector2.ZERO,22.+sin(clock*6.)*2.,0.,PI,18,Color(.7,1.,.93,.75),2.)
		draw_at(Vector2.ZERO)
	for f in effects:
		if f.kind=="ripple":
			var life = f.t/f.life
			draw_at(f.p,0.,Vector2(1.,.46))
			ring(Vector2.ZERO,6.+(1.-life)*33.,Color(ICE,life*.73),2.)
			draw_at(Vector2.ZERO)
		elif f.kind=="spark": magic.contact(self,f)
	for d in drops: draw_drop(d)
	for f in effects:
		if f.kind=="text": label(f.p,f.extra,18,Color(f.c,minf(1.,2.*f.t/f.life)))
	ambience()
	ui_offset = camera
	draw_at(Vector2.ZERO)
	hud()
	if screen: menu()
	ui_offset = Vector2.ZERO
	draw_at(Vector2.ZERO)

func draw_at(p,angle=0.,size=Vector2.ONE):
	draw_set_transform(p+ui_offset,angle,size)

func halo(p,c,r,opacity):
	draw_texture_rect(falloff,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(c,opacity))

func ring(p,r,c,w=1.):
	draw_arc(p,r,0,TAU,64,c,w,true)

func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)

func direction_index(angle):
	return posmod(roundi((PI*.5-angle)*16./TAU),16)

func piece(id,p,scale_factor=1.,color=Color.WHITE,rot=0.,pivot=Vector2.ZERO):
	var src = sources[id]
	draw_at(p,rot,Vector2.ONE*scale_factor)
	draw_texture_rect_region(FIGURES[pages[id]],Rect2(offsets[id]-pivot,src.size),src,color)
	draw_at(Vector2.ZERO)

func shadow(p,r):
	# A feathered contact patch anchors each pair of feet.
	draw_at(p,0.,Vector2(1.,.36))
	halo(Vector2.ZERO,Color("080917"),r*1.65,.83)
	draw_at(Vector2.ZERO)

func shadow_plane(feet):
	var light = Vector2(.51,.29) if not area else Vector2(.32,.23)
	# Project away from each light on the floor plane. A light directly
	# overhead shortens the silhouette without flipping its direction.
	var from_fire = feet-flash_at
	var weight = pulse*maxf(0.,1.-from_fire.length()/215.)
	var cast = from_fire/maxf(49.,from_fire.length())*weight*.76
	for i in magic.count:
		var lamp = magic.lamps[i]
		var offset = feet-Vector2(lamp.x,lamp.y)
		var dist = (offset*Vector2(1.,1.55)).length()
		var falloff_sq = maxf(0.,1.-pow(dist*lamp.z,2))
		var strength = magic.hues[i].w*falloff_sq*falloff_sq*1.6
		cast += offset/maxf(dist,24.+lamp.w)*strength
		weight += strength
	light = (light+cast)/(1.+weight)
	return Transform2D(Vector2.RIGHT,-light,feet)

func cast_shadow(id,feet,point,z,opacity,angle=0.,pivot=Vector2.ZERO):
	var floor_plane = shadow_plane(feet)
	var pose = Transform2D(angle,Vector2.ONE*z,0.,point-feet)
	draw_set_transform_matrix(floor_plane*pose)
	var src = sources[id]
	draw_texture_rect_region(FIGURES[pages[id]],Rect2(offsets[id]-pivot,src.size),src,Color(0,0,0,opacity))
	draw_at(Vector2.ZERO)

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

func draw_drop(d):
	var col = Gear.COLORS[Gear.TIERS[d.slot][d.item]]
	var rise = 1.-pow(1.-minf(1.,d.t/.33),3.)
	var point = d.p-Vector2(0,12+rise*31.+sin(d.t*7.)*4.)
	if d.slot!=0:
		diamond(point,13,INK)
		diamond(point,11,col)
		diamond(point,7,NAVY)
		gear_icon(point,d.slot,d.item,.56)
		return
	# Reveal the actual reward inside a column of light, then fold the
	# ornament away as the weapon flies to the hero.
	var flight = smoothstep(.62,.95,d.t)
	var size = (.4+.6*rise)*(1.-.52*flight)
	halo(point,col,56.*size,.56)
	draw_at(point,0.,Vector2.ONE*size)
	diamond(Vector2.ZERO,30,Color(INK,.84))
	halo(Vector2.ZERO,col,25.,.57)
	for j in 4:
		var angle = j*PI*.5+clock*.88
		draw_arc(Vector2.ZERO,24.,angle,angle+1.15,12,col,1.5,true)
		diamond(Vector2.from_angle(angle)*24.,3,CREAM)
	for j in 9:
		var u = fposmod(d.t*1.35+j*.37,1.)
		var p = Vector2(sin(j*13.+u*2.)*31.,32.-u*83.)
		diamond(p,1.+sin(PI*u)*1.6,Color(col,sin(PI*u)))
	draw_at(Vector2.ZERO)
	var angle = .62+.14*sin(clock*3.)-(1.-rise)*1.3
	weapon_icon(point,d.item,50.*size,angle,Color(1.38,1.38,1.38))

func weapon_icon(p,weapon,height,angle=.785,tint=Color.WHITE):
	var id = int(frames.weapons)+weapon
	var pivot = offsets[id]+sources[id].size*.5
	piece(id,p,height/sources[id].size.y,tint,angle,pivot)

func carried(hand,weapon,row,angle,z,tint,shadow_pass=false,draw=0.,string_hand=Vector2.ZERO):
	var index = weapon*16+row
	var id = int(frames.held)+index
	var grip_data = frames.grips[index]
	var turn = angle-grip_data[0]
	var pivot = Vector2(0,-34)
	if shadow_pass:
		cast_shadow(id,hero,hand,z,.25,turn,pivot)
		return
	if weapon%Gear.FAMILIES==5:
		var tips = grip_data[1]
		var a = Vector2(tips[0][0],tips[0][1])
		var b = Vector2(tips[1][0],tips[1][1])
		var nock = (a+b)*.5
		if draw>0.:
			nock = nock.lerp(string_hand.rotated(-turn)/z,smoothstep(.15,.86,draw))
		draw_at(hand,turn,Vector2.ONE*z)
		draw_polyline(PackedVector2Array([a,nock,b]),Color(CREAM,.83),1.)
		draw_at(Vector2.ZERO)
	piece(id,hand,z,tint,turn,pivot)

func hero_pose(row,state,u):
	var count = int(frames.hero_clips[state])
	var frame = int(u*count) if state in ["idle","walk","jog","run"] else roundi(u*(count-1))
	return row*hero_length+hero_start[state]+clampi(frame,0,count-1)

func leg_piece(id,start,end,tint,plane):
	var axis = end-start
	var length = maxf(axis.length(),1.)
	var angle = axis.angle()-PI*.5
	var transform = Transform2D(angle,Vector2(1.,length/21.),0.,start.round())
	draw_set_transform_matrix(plane*transform)
	var src = sources[id]
	draw_texture_rect_region(FIGURES[pages[id]],Rect2(offsets[id]+Vector2(0,34),src.size),src,tint)

func draw_feet(boot,tint,shadow_pass):
	var plane = Transform2D.IDENTITY
	if shadow_pass:
		tint = Color(0,0,0,.24)
		plane = shadow_plane(hero)*Transform2D(0.,-hero)
	# Side views keep the nearer thigh in front as the feet pass each other.
	var depth = feet.hip[0].y-feet.hip[1].y+feet.sole[0].y-feet.sole[1].y
	var first = 0 if depth<=0. else 1
	var far_tint = tint if shadow_pass else tint.lerp(tint*Color(.68,.74,.84),smoothstep(0.,12.,absf(depth)))
	var thigh = int(frames.limbs)
	var views = int(frames.views)
	var shin = thigh+views+boot*views*3
	for i in [first,1-first]:
		var a = feet.ankle[i]
		var k = feet.knee[i]
		var shade = far_tint if i==first else tint
		var heading = direction_index(feet.heading[i]+(.16 if i==1 else -.16))
		var knee_view = direction_index(feet.facing)
		leg_piece(thigh+knee_view,feet.hip[i],k,shade,plane)
		leg_piece(shin+knee_view,k,a,shade,plane)
		leg_piece(shin+views+knee_view,k,k+Vector2.DOWN*21.,shade,plane)
		var toe = Vector2.DOWN.rotated(feet.pitch[i]*cos(feet.heading[i]))
		leg_piece(shin+2*views+heading,a,a+toe*21.,shade,plane)
	draw_at(Vector2.ZERO)

func draw_hero(shadow_pass):
	var e = gear.equipped
	if not started: feet.reset(hero,face)
	var row = direction_index(face)
	var stride = "walk" if feet.speed>11. else "idle"
	if feet.run_mix>.25: stride = "run" if feet.run_mix>.75 else "jog"
	var gait = feet.phase if stride!="idle" else fposmod(clock*.62,1.)
	var state = clip if swing>0 else stride
	var u = progress() if swing>0 else gait
	var pose = hero_pose(row,state,u)
	var base = pose*LAYERS
	var torso = base+SLOT_START[1]+e[1]
	var cape = base+SLOT_START[2]+e[2]
	var head = base+SLOT_START[4]+e[4]
	# Let the hem follow the stride while the shoulders aim independently.
	if moving and swing>0: cape = hero_pose(row,stride,gait)*LAYERS+SLOT_START[2]+e[2]
	var tint = Color.WHITE.lerp(Color(1.58,1.39,1.16),minf(1.,maxf(invul-.39,0.)*4))
	var wrist = frames.hands[pose]
	# Breathe continuously above the belt. The hand, shoulder, helm and
	# their shadows share one transform, even between baked cloth frames.
	var rest = 1.-smoothstep(0.,36.,feet.speed) if state=="idle" else 0.
	var breath = sin(clock*2.7)*rest
	var tilt = .018*sin(clock*1.35)*rest
	if swing<=0.:
		# Compensate for lean already baked into each of the three poses.
		var baked = 1. if stride=="run" else (.5 if stride=="jog" else 0.)
		tilt += (.105*feet.run_mix+.11*(feet.run_mix-baked))*cos(face)
	var waist = hero+feet.weight-Vector2(0,45)
	var body = waist+Vector2(0,45-1.42*breath).rotated(tilt)
	var hand = body+Vector2(wrist[0],wrist[1]).rotated(tilt)
	var angle = weapon_rotation(e[0])+tilt
	var length = .91 if e[0]%Gear.FAMILIES!=2 else 1.03
	var draw = progress()/CONTACT if pending and state=="draw" else 0.
	var string_hand = body+Vector2(wrist[3],wrist[4]).rotated(tilt)-hand
	if swing>0. and state in ["cut","return","drive"]:
		# Shorten a foreshortened stroke toward or away from the viewer.
		var extension = smoothstep(.14,CONTACT,u)*(1.-smoothstep(.53,.87,u))
		length *= 1.-.33*extension*pow(sin(attack_dir),2)
	if shadow_pass:
		shadow(hero,21)
		for i in 2:
			shadow(feet.sole[i],maxf(2.,10.-feet.lift[i]*.42))
		draw_feet(e[3],tint,true)
		for id in [cape,torso,head]:
			cast_shadow(id,hero,body,1.,.23,tilt)
		carried(hand,e[0],row,angle,length,tint,true)
		return
	var back = row>=5 and row<=11
	# The projected wrist can pass in front of the chest during a strike.
	var behind = wrist[2] < -1.
	if not back: piece(cape,body,1.,tint,tilt)
	if behind: carried(hand,e[0],row,angle,length,tint,false,draw,string_hand)
	draw_feet(e[3],tint,false)
	piece(torso,body,1.,tint,tilt)
	if back: piece(cape,body,1.,tint,tilt)
	piece(head,body,1.,tint,tilt)
	if not behind: carried(hand,e[0],row,angle,length,tint,false,draw,string_hand)
	if pending and e[0]%Gear.FAMILIES==4:
		var spark = hand+Vector2.UP.rotated(angle)*59.
		halo(spark,VIOLET,24.,.82)
	if pending: magic.charge(self,hand,progress()/CONTACT)
	if invul>.55: halo(hero-Vector2(0,51),ICE,52.,.37)


func ambience():
	var size = get_viewport_rect().size
	# Ash travels at several depths. Flecks crossing a shaft briefly catch firelight.
	for i in 74:
		var depth = .79 + .18*(i%4)
		var wind = Vector2(i*173.+clock*27+13*sin(clock+i),i*99.+clock*(8+i%16)+8*sin(i+clock*.61))
		var p = (wind-camera*depth).posmodv(size)+camera-extra
		var c = Color(ICE if area else GOLD,.39+sin(i+clock*2)*.36)
		if i%10==0: halo(p,c,9.,c.a*.29)
		if i%8==0 and not area:
			draw_line(p,p+Vector2(cos(clock*3+i),sin(clock*4+i))*5,Color(.79,.28,.08,.74),2)
		else: draw_rect(Rect2(p,Vector2(2,2)),c)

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
	draw_at(top_left)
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
	draw_at(Vector2(0,top_left.y-round(80.*smoothstep(.65,.97,gate_view))))
	var mantle = PackedVector2Array([Vector2(349,0),Vector2(611,0),Vector2(591,39),Vector2(554,43),Vector2(547,54),Vector2(413,54),Vector2(406,43),Vector2(369,39)])
	draw_colored_polygon(mantle,Color(INK,.87))
	draw_polyline(mantle,BRASS,2,true)
	if guardian!=null and guardian.hp>0 and hero.distance_to(guardian.p)<470.:
		label(Vector2(480,16),"Hollow King" if area else "Briar King",20,CREAM,true)
		for m in mobs:
			if m.k!=3: continue
			panel(Rect2(382,31,196,14))
			draw_rect(Rect2(386,35,188.*m.hp/m.max,6),Color("c42639"))
	else:
		label(Vector2(480,21),world.location,22,CREAM,true)
		label(Vector2(480,44),world.task(),12,GOLD)
		for s in [-1,1]:
			var p=Vector2(480+s*56,44)
			diamond(p,4,GOLD)
			draw_line(p,p+Vector2(s*52,0),GOLD)
	draw_at(top_right)
	for x in [798,860,921]: seal(Vector2(x,45),27,1)
	diamond(Vector2(798,45),14,GOLD)
	diamond(Vector2(798,45),12,INK)
	draw_colored_polygon(PackedVector2Array([Vector2(806,37),Vector2(795,44),Vector2(790,53),Vector2(801,46)]),CREAM)
	for x in [915,924]: draw_rect(Rect2(x,37,4,16),CREAM)
	draw_arc(Vector2(860,41),6,PI,TAU,12,GOLD,2)
	draw_rect(Rect2(850,40,20,16),BRASS)
	draw_rect(Rect2(850,40,20,16),GOLD,false,1)
	draw_line(Vector2(850,46),Vector2(870,46),GOLD,1)
	diamond(Vector2(860,47),3,CREAM)
	if unread:
		draw_circle(Vector2(878,26),8,RED)
		label(Vector2(878,26),"!",12)
	draw_at(bottom_left)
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
	draw_at(Vector2.ZERO)
	for i in 3:
		var p = BUTTONS[i]+bottom_right
		var r = RADII[i]
		seal(p,r+5,i+2)
		if i==0: weapon_icon(p,e[0],76.)
		if cooldown[i]>0:
			draw_circle(p,r-4,Color(INK,.7))
			draw_arc(p,r-5,-PI/2,TAU*(1-cooldown[i]/delay[i])-PI/2,48,GOLD,2)
			if i: label(p,str(ceili(cooldown[i])),21)
	if notice>0:
		panel(Rect2(361,478,238,34),Color(INK,.89))
		label(Vector2(480,495),news,16,GOLD)
	if hero.distance_to(world.destination)>265. and screen=="":
		var dir = hero.direction_to(world.waypoint(hero,world.route,13))
		var p = hero-camera+dir*Vector2(273,171)
		var side = dir.orthogonal()*7.
		var arrow = PackedVector2Array([p-dir*8+side,p+dir*5,p-dir*8-side])
		draw_polyline(arrow,INK,7.)
		draw_polyline(arrow,GOLD,3.)

func chart_point(p):
	return Vector2(480,269)+(p-ground.position)*.145

func overview():
	panel(Rect2(173,24,614,491))
	draw_texture_rect(world.chart,Rect2(chart_point(world.ORIGIN),Vector2(world.SIZE)*16.*.145),false)
	label(Vector2(480,48),"Nightfall Vault" if area else "The Dawnwild",24,GOLD,true)
	label(Vector2(756,47),"×",26)
	# Use the actual land links for the faint road network.
	for link in world.data.links:
		var start = chart_point(world.data.nodes[int(link[0])])
		var end = chart_point(world.data.nodes[int(link[1])])
		draw_line(start,end,Color(GOLD,.42),2.,true)
	for bridge in world.data.bridges:
		var start = chart_point(Vector2(bridge[0],bridge[2]))
		var end = chart_point(Vector2(bridge[1],bridge[2]))
		draw_line(start,end,Color("58473a"),11.)
		for offset in [-5.,5.]:
			var v = Vector2(0,offset)
			draw_line(start+v,end+v,GOLD,1.)
		for i in 12:
			var p = start.lerp(end,(i+.5)/12.)
			draw_line(p-Vector2(0,4),p+Vector2(0,4),BRASS,2.)
	var compass = Vector2(215,416)
	ring(compass,19.,BRASS)
	for i in 8:
		var v = Vector2.from_angle(PI*i/4.)
		var h = v.orthogonal()*4.
		var tip = compass+v*(25. if i%2==0 else 13.)
		draw_colored_polygon(PackedVector2Array([compass,compass+h,tip]),BRASS)
		draw_colored_polygon(PackedVector2Array([compass,compass-h,tip]),GOLD)
	label(compass-Vector2(0,35),"N",14,GOLD,true)
	for i in ([0,3,6] if area else [0,2,6]):
		label(chart_point(world.data.nodes[i])-Vector2(0,22),world.data.names[i],13,CREAM,true)
	for i in range(0,world.route.size(),3):
		draw_circle(chart_point(world.route[i]),3.,Color(INK,.66))
		draw_circle(chart_point(world.route[i]),1.8,CREAM)
	for p in world.data.caches:
		if p not in world.opened:
			diamond(chart_point(p),8,INK)
			diamond(chart_point(p),6,Color("ff9942"))
	for p in world.data.shrines:
		var q = chart_point(p)
		diamond(q,9,INK)
		diamond(q,7,ICE if p in world.lit else GOLD)
		label(q-Vector2(0,18),"Lit" if p in world.lit else "Shrine",13)
	var boss = chart_point(world.data.exit if world.unlocked else world.data.boss)
	diamond(boss,10,INK)
	diamond(boss,8,RED if not world.unlocked else ICE)
	label(boss-Vector2(0,21),"Gate" if world.unlocked else "King",14)
	var you = chart_point(hero)
	draw_circle(you,8,INK)
	draw_circle(you,6,Color.WHITE)
	label(Vector2(309,489),"●  You",15)
	label(Vector2(479,489),world.task(),15,GOLD)
	label(Vector2(648,489),"◆  Treasure",15,Color("ff9942"))

func gear_icon(p,s,i,z):
	if s==0:
		weapon_icon(p,i,40.*z)
	else:
		var id = SLOT_START[s]+i
		var src = sources[id]
		piece(id,p,z*minf(1.2,35./maxf(src.size.x,src.size.y)),Color.WHITE,0.,offsets[id]+src.size*.5)

func equipped_preview():
	var e = gear.equipped
	var p = Vector2(128,371)
	var z = 1.64
	var pose = hero_pose(2,"idle",0.)
	var base = pose*LAYERS
	var wrist = frames.hands[pose]
	shadow(p,39)
	piece(base+SLOT_START[2]+e[2],p,z)
	# Hold long items more upright to clear the equipment column.
	var angle = minf(.48,carry_angle(e[0],PI*.25))
	carried(p+Vector2(wrist[0],wrist[1])*z,e[0],2,angle,z*.82,Color.WHITE)
	for idx in [e[3],SLOT_START[1]+e[1],SLOT_START[4]+e[4]]:
		piece(base+idx,p,z)
	label(Vector2(130,405),"Level "+str(level),18,CREAM,true)
	label(Vector2(130,429),str(hp)+" / "+str(gear.max_hp())+" HP",14,GOLD)

func menu():
	draw_rect(Rect2(-extra,get_viewport_rect().size),Color(.02,.025,.09,.68))
	if screen=="map":
		overview()
		return
	if screen=="bag":
		ui_offset += BAG_OFFSET
		draw_at(Vector2.ZERO)
		panel(Rect2(28,58,817,424),Color("14161b"))
		draw_line(Vector2(221,153),Vector2(221,437),BRASS)
		equipped_preview()
		label(Vector2(437,93),"Relic Vault",29,CREAM,true)
		label(Vector2(801,91),"×",28)
		label(Vector2(331,141),"Equipped",19,GOLD,true)
		if slot==0:
			for i in 2:
				var p = Vector2(442+i*177,114)
				panel(Rect2(p,Vector2(174,35)),Color("53402e") if page==i else NAVY)
				label(p+Vector2(87,17),["Arsenal","Relic weapons"][i],15,GOLD if page==i else CREAM,true)
		else:
			label(Vector2(620,135),"Choose "+Gear.SLOTS[slot],18,GOLD,true)
		for s in 5:
			var p = Vector2(236,177+s*52)
			var i = gear.equipped[s]
			panel(Rect2(p,Vector2(182,46)),Color("53402e") if slot==s else NAVY)
			gear_icon(p+Vector2(27,22),s,i,1.05)
			label(p+Vector2(111,14),Gear.NAMES[s][i],14,Gear.COLORS[Gear.TIERS[s][i]])
			label(p+Vector2(111,32),gear.stats(s,i),12,ICE)
		var first = page*Gear.PAGE_SIZE
		for i in range(first,mini(gear.ranks[slot].size(),first+Gear.PAGE_SIZE)):
			var p = Vector2(442,155+49*(i-first))
			var r = gear.ranks[slot][i]
			var active = gear.equipped[slot]==i
			var tier = Gear.TIERS[slot][i]
			var tint = Gear.COLORS[tier]
			draw_rect(Rect2(p,Vector2(354,45)),Color("493824") if active else NAVY)
			if inspected==i: draw_rect(Rect2(p,Vector2(354,45)),tint,false,1.)
			draw_rect(Rect2(p,Vector2(3,45)),tint)
			gear_icon(p+Vector2(25,21),slot,i,1.08)
			label(p+Vector2(122,13),Gear.NAMES[slot][i]+("  +"+str(r) if r else ""),14,tint)
			var skill = ""
			if slot==0: skill = Gear.SKILLS[i]
			if slot==2: skill = Gear.SUPERS[i]
			label(p+Vector2(148,32),skill+"   "+gear.stats(slot,i),12,CREAM if r else Color.LIGHT_SLATE_GRAY)
			label(p+Vector2(295,13),Gear.RARITY[tier],12,tint)
			label(p+Vector2(295,31),("Active" if active else "Equip") if r else "Locked",13,CREAM if r else Color.LIGHT_SLATE_GRAY)
		var tip = "Chests and guardians favor rare finds. Duplicates raise rank."
		if slot in [0,2]:
			tip = "Tap an item to see its ability. Unlocked items equip on tap."
			if inspected>=0:
				tip = (Gear.SKILLS[inspected]+"  ·  "+Gear.SKILL_TEXT[inspected] if slot==0
					else Gear.SUPERS[inspected]+"  ·  "+Gear.SUPER_TEXT[inspected])
		label(Vector2(437,463),tip,13)
		return
	panel(Rect2(244,98,472,345))
	label(Vector2(480,143),{"pause":"Legends Unbound","won":"Victory","lost":"Fallen"}[screen],32,GOLD,true)
	var lines = ["Move   ·   Left stick or WASD     Map   ·   M","Hold attack   ·   J      "+Gear.SKILLS[gear.equipped[0]]+"   ·   K",Gear.SUPERS[gear.equipped[2]]+"   ·   L      Relic Vault   ·   I"]
	if screen!="pause":
		lines = ["Level %d    ·    %d foes slain" % [level,gear.kills],"All collected relics are yours to keep.",news]
	for i in 3: label(Vector2(480,200+i*34),lines[i],16)
	panel(Rect2(354,310,252,55),Color("51402c"))
	label(Vector2(480,337),{"pause":"Resume","won":"Next Cycle","lost":"Revive at Shrine" if world.lit else "Try Again"}[screen],20,CREAM,true)
	label(Vector2(480,398),("Sound off" if gear.muted else "Sound on") if screen=="pause" else "Equip Relics",17,GOLD)
