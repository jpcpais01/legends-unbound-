extends "res://battle.gd"

const GROVE = preload("res://art/grove.png")
const Startup = preload("res://startup.gd")
const LIGHT_FIELDS = [preload("res://art/reach_light.png"),preload("res://art/vault_light.png")]
var ui_offset = Vector2.ZERO
var drawing_ui = false
var loaded_area = -1
var figures = []
var landscape
var vault
# Per-pose base indices in tools/draw.py, in equipment slot order.
const LAYERS = 18
const SLOT_START = [0,4,9,0,14]
var pages = PackedByteArray()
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
var ground = Node2D.new()
var font = ThemeDB.fallback_font

func install(data):
	frames = data.frames
	world = data.world
	grove = data.grove
	sources = data.sources
	offsets = data.offsets
	pages = data.pages
	sound.bank = data.bank
	landscape = data.landscape
	landscape.finish()
	for i in int(frames.pages):
		figures.append(load("res://art/figures%d.png"%i))

func _ready():
	if frames==null:
		var data = Startup.new()
		if not data.prepare():
			push_error("Cannot prepare the arena")
			return
		install(data)
	super()
	material = ShaderMaterial.new()
	material.shader = preload("res://art/actors.gdshader")
	material.set_shader_parameter("grove_sheet",GROVE)
	material.set_shader_parameter("palette",preload("res://art/palette.png"))
	falloff.width = 96
	falloff.height = 96
	falloff.gradient = Gradient.new()
	falloff.gradient.offsets = PackedFloat32Array([0.,.21,.56,1.])
	falloff.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.75),Color(1,1,1,.22),Color(1,1,1,0)])
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(.5,.5)
	falloff.fill_to = Vector2(1.,.5)
	for state in frames.mob_clips:
		mob_start[state] = mob_length
		mob_length += int(frames.mob_clips[state])
	ground.z_index = -1
	ground.draw.connect(draw_floor)
	ground.material = ShaderMaterial.new()
	ground.material.shader = preload("res://art/light.gdshader")
	add_child(ground)
	update_map()

func draw_floor():
	if vault:
		ground.draw_texture(vault,-vault.get_size()*.5)
	else:
		landscape.draw(ground)

func update_map():
	loaded_area = area
	if area==0:
		vault = null
		if not landscape:
			landscape = Startup.Landscape.new()
			if not landscape.decode():
				push_error("Cannot load the Dawnwild")
				return
			landscape.finish()
	else:
		landscape = null
		vault = load("res://art/vault.png")
	var span = vault.get_size() if vault else landscape.span
	ground.queue_redraw()
	material.set_shader_parameter("light_field",LIGHT_FIELDS[area])
	material.set_shader_parameter("map_origin",world.ORIGIN)
	material.set_shader_parameter("map_span",span)
	ground.position = world.ORIGIN+span*.5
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
	if not started: feet.reset(hero,face)
	var held = current_pose(gear.equipped[0])
	draw_hero(true,held,actors)
	for m in mobs:
		if m.wind>0:
			if m.k==2:
				draw_dashed_line(m.p,m.aim,RED,2,6)
			else:
				var radius = [46,42,0,93][m.k]
				var warning = 1.-m.wind/(.74 if m.k==3 else .51)
				# Broken ground marks leave the floor readable. Each sliver
				# fills toward the next during the anticipation pose.
				for j in 8:
					var arc = j*PI*.25
					draw_arc(m.aim,radius,arc,arc+.69,8,Color("581124"),4.)
					draw_arc(m.aim,radius,arc,arc+.69*warning,8,RED,2.)
					draw_arc(m.aim,radius*(1.18-.18*warning),arc,arc+.28,5,Color(CREAM,warning),1.)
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
		var height = drop_height(d)
		shadow(d.p,clampf(15.-height*.11,5.,14.))
		draw_at(d.p,0.,Vector2(1.,.38))
		halo(Vector2.ZERO,Gear.COLORS[d.tier],28.+5.*d.tier,(.13+.095*d.tier)*(1.-smoothstep(26.,95.,height)))
		draw_at(Vector2.ZERO)
	actors.append({"p":hero,"k":-1})
	# Equal-depth foliage must retain the same order as neighbors enter
	# or leave the viewport. Godot's sort alone is unstable for ties.
	for i in actors.size(): actors[i].order = i
	actors.sort_custom(func(a,b): return a.p.y<b.p.y if a.p.y!=b.p.y else a.order<b.order)
	for m in actors:
		if m.k==-1: draw_hero(false,held,actors)
		elif m.k==-8:
			draw_set_transform_matrix(m.matrix)
			draw_texture_rect_region(figures[pages[m.id]],m.rect,m.src,m.tint)
			draw_at(Vector2.ZERO)
		elif m.k==-2: magic.paint(self,m)
		elif m.k==-3: magic.ribbon(self,m)
		elif m.k==-5: magic.contact(self,m.effect)
		elif m.k==-7: magic.blade_trail(self,m)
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
	var occupied = []
	for d in drops: drop_banner(d,occupied)
	for f in effects:
		if f.kind=="text": label(f.p,f.extra,18,Color(f.c,minf(1.,2.*f.t/f.life)))
	ambience()
	drawing_ui = true
	ui_offset = camera
	draw_at(Vector2.ZERO)
	hud()
	if screen: menu()
	drawing_ui = false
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

func piece(id,p,scale_factor=1.,color=Color.WHITE,rot=0.,pivot=Vector2.ZERO):
	var src = sources[id]
	# Inventory figures use neutral studio light, independent of the camera.
	if drawing_ui: color = Color(1,0,1)
	draw_at(p,rot,Vector2.ONE*scale_factor)
	draw_texture_rect_region(figures[pages[id]],Rect2(offsets[id]-pivot,src.size),src,color)
	draw_at(Vector2.ZERO)

func shadow(p,r):
	# A feathered contact patch anchors each pair of feet.
	draw_at(p,0.,Vector2(1.,.36))
	halo(Vector2.ZERO,Color("080917"),r*1.65,.83)
	draw_at(Vector2.ZERO)

func shadow_plane(feet):
	# Use the same projection as the trees and pillars in tools/wilds.py.
	var light = Vector2(.38,.38)
	# Project away from each light on the floor plane. A light directly
	# overhead shortens the silhouette without flipping its direction.
	var from_fire = feet-flash_at
	var weight = pulse*maxf(0.,1.-from_fire.length()/215.)
	var cast = from_fire/maxf(49.,from_fire.length())*weight*.76
	# These static fires have baked pools. Leave the four dynamic light
	# slots available for attacks, even at a shrine.
	for point in grove.braziers:
		var offset = feet-point
		if offset.length_squared()>19600.: continue
		var dist = (offset*Vector2(1.,1.45)).length()
		var strength = 1.18*(1.-smoothstep(25.,140.,dist))
		cast += offset/maxf(40.,dist)*strength
		weight += strength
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

# Green distinguishes projected silhouettes from flat black icon outlines.
func cast_ink(opacity):
	return Color(0,1,0,opacity)

func cast_shadow(id,feet,point,z,opacity,angle=0.,pivot=Vector2.ZERO):
	var floor_plane = shadow_plane(feet)
	var pose = Transform2D(angle,Vector2.ONE*z,0.,point-feet)
	draw_set_transform_matrix(floor_plane*pose)
	var src = sources[id]
	draw_texture_rect_region(figures[pages[id]],Rect2(offsets[id]-pivot,src.size),src,cast_ink(opacity))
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
		var wind = maxf(0.,m.wind)/(.74 if k==3 else .51)
		var recovery = maxf(m.recover/(.29 if k==3 else .22),0.)
		u = .625*(1.-wind) if m.wind>0 else 1.-.375*recovery
		point += Vector2.from_angle(facing)*(recovery*12.-sin(wind*PI)*8.)
		col *= Color(1.+.62*(1.-wind),1.,.96)
	var flinch = clampf(m.flash/.125,0.,1.)
	col += Color(.76,.59,.42,0)*pow(flinch,3)
	if flinch>0.:
		if m.wind<=0. and m.recover<=0.:
			state = "recoil"
			u = 1.-flinch
		point += m.reaction*sin(flinch*PI)*(4. if k==3 else 8.)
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
	var col = Gear.COLORS[d.tier]
	var age = d.t-d.fall
	var u = minf(1.,d.t/d.fall)
	var pickup = smoothstep(0.,.19,d.t-d.pickup)
	var point = d.p-Vector2(0,drop_height(d))
	var pulse = .5+.5*sin(age*6.3)
	var shine = .16+.14*d.tier
	var impact = exp(-age*10.) if age>=0. else 0.
	var bright = shine*(.66+.3*pulse+impact)
	halo(point,INK,33.,.53)
	halo(point,col,22.+6.*d.tier,bright)
	if age>=0. and age<.35:
		# Short flecks fan out from the landing, close to the floor.
		var t = age/.35
		for i in 4+d.tier*3:
			var dir = Vector2.from_angle(i*2.4)
			var spread = (16.+6.*d.tier)*(1.-pow(1.-t,2))
			var p = d.p+dir*Vector2(1.,.4)*spread-Vector2.DOWN*(sin(PI*t)*(6.+i%5*2.))
			draw_line(p,p+dir*3.,Color(col,1.-t),1.4)
	var resting = .76 if d.slot==0 else .03
	var spin = (1.-u)*(1.-u)*(1.55+.6*d.tier)
	var angle = resting-spin+sin(age*4.)*.057+impact*.19
	# Tumble in depth as well as across the screen. Settle into a
	# readable broadside, with a small rock as the item hovers.
	var id
	var view = 0
	var roll = TAU*(1.-u)*(1.-u)+.19*sin(age*4.)+.24*impact
	if d.slot==0:
		view = item_view(roll,.56*sin(roll))
		id = held_id(d.item,view)
	else:
		var row = direction_index(PI*.5-roll)
		id = hero_pose(row,"idle",0.)*LAYERS+SLOT_START[d.slot]+d.item
	var src = sources[id]
	var height = 43. if d.slot==0 else 31.
	var scale_factor = height/maxf(src.size.x,src.size.y)*(.63+.37*smoothstep(0.,.18,d.t))*(1.-.52*pickup)
	var pivot = offsets[id]+src.size*.5
	var tint = Color.WHITE+Color(col.r,col.g,col.b,0.)*bright
	for side in [-1,1]:
		piece(id,point+Vector2(side,1.),scale_factor,Color(0,0,0,.79),angle,pivot)
	if d.slot==0 and d.item%Gear.FAMILIES==5:
		var tips = frames.armory.nocks[view]
		var grip = Vector2(0,-34)-pivot
		draw_at(point,angle,Vector2.ONE*scale_factor)
		draw_line(grip+Vector2(tips[0][0],tips[0][1]),grip+Vector2(tips[1][0],tips[1][1]),Color(CREAM,.72),1.)
		draw_at(Vector2.ZERO)
	piece(id,point,scale_factor,tint,angle,pivot)
	# A narrow pass of light follows the actual sprite silhouette.
	var sweep = fposmod(age*1.26+.04,1.)
	if age>=0. and sweep<.74:
		var strip = src
		strip.size.y = minf(src.size.y,4./scale_factor)
		strip.position.y += (src.size.y-strip.size.y)*(1.-sweep/.74)
		draw_at(point,angle,Vector2.ONE*scale_factor)
		var dest = Rect2(strip.position-src.position-src.size*.5,strip.size)
		draw_texture_rect_region(figures[pages[id]],dest,strip,Color(2.,2.,1.85,shine))
		draw_at(Vector2.ZERO)
	for i in d.tier+1:
		var t = fposmod(age*1.9+i*.43,1.)
		var p = point+Vector2(sin(i*11.+age*2.)*16.,12.-32.*t)
		var radius = pow(sin(PI*t),5)*(1.4+.68*d.tier)
		if radius<.35: continue
		draw_line(p-Vector2.UP*radius,p+Vector2.UP*radius,Color(CREAM,.83),1.)
		draw_line(p-Vector2.RIGHT*radius,p+Vector2.RIGHT*radius,col,1.)

# Reserve the full ribbon, including its end caps. Jump to the edge of
# each obstruction even when the drops landed at different elevations.
func banner_box(at,w,view,occupied):
	var center = (at-Vector2(0,61.)).round()
	center.x = clampf(center.x,view.position.x+w+4.,view.end.x-w-4.)
	center.y = maxf(view.position.y+12.,center.y)
	var half = Vector2(w+3.,10.)
	for upwards in [true,false]:
		var box = Rect2(center-half,half*2.)
		for pass_index in occupied.size()+1:
			var free = true
			for rect in occupied:
				if not rect.intersects(box): continue
				free = false
				box.position.y = rect.position.y-box.size.y-2. if upwards else rect.end.y+2.
			if not view.encloses(box): break
			if free: return box
	return Rect2()

func drop_banner(d,occupied):
	if d.tier<2: return
	var fade = smoothstep(.015,.16,d.t-d.fall)*(1.-smoothstep(-.13,0.,d.t-d.pickup))
	if fade<=0.: return
	var name_text = Gear.NAMES[d.slot][d.item]
	var col = Gear.COLORS[d.tier]
	var w = ceilf(TITLE.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*.5)+12.
	var view = Rect2(camera-extra,get_viewport_rect().size)
	if not view.has_point(d.p): return
	var bounds = banner_box(d.p,w,view,occupied)
	if not bounds.has_area(): return
	occupied.append(bounds)
	var p = bounds.get_center()
	var ribbon = PackedVector2Array([p+Vector2(-w,0),p+Vector2(-w+7,-9),p+Vector2(w-7,-9),p+Vector2(w,0),p+Vector2(w-7,9),p+Vector2(-w+7,9)])
	draw_colored_polygon(ribbon,Color(INK,.84*fade))
	for side in [-1,1]:
		var edge = p+Vector2(0,side*9)
		draw_line(edge-Vector2(w-7,0),edge+Vector2(w-7,0),Color(col,.68*fade),1.)
		diamond(p+Vector2(w*side,0),2.6,Color(col,fade))
	label(p,name_text,12,Color(col.lerp(CREAM,.32),fade),true)

func weapon_icon(p,weapon,height,angle=.785,tint=Color.WHITE):
	var id = int(frames.weapons)+weapon
	var pivot = offsets[id]+sources[id].size*.5
	piece(id,p,height/sources[id].size.y,tint,angle,pivot)

# Every solid is upright in the atlas. The chest plane therefore splits
# the item at one local height, even when the wrist turns across the body.
# At steep inclinations the atlas already contains part of the shortening.
# Undo just that part. A near end-on crossguard keeps its full thickness.
func shaft_scale(view,length):
	var bank = frames.armory
	var band = int(view/bank.rolls)-int(bank.tilts*.5)
	var factor = cos(deg_to_rad(band*bank.step))
	return maxf(.105,length)*maxf(.5,factor)/factor

# Place the exposed blade into the same depth list as monsters. Split at
# actual floor crossings. The hilt stays between the palm and knuckles.
func queue_blade(actors,held,item,view,hand,angle,tint):
	var id = held_id(item,view)
	var z = shaft_scale(view,held.view.z)
	var matrix = Transform2D(angle,Vector2(Arms.SIZE[item%6],z),0.,hand)
	var base = offsets[id]+Vector2(0,34)
	var top = -base.y
	var slope = .5*held.shaft.z*z/maxf(.001,held.view.z)
	var grip = hero.y+.5*held.grip.z
	var cuts = [12.,top]
	if absf(slope)>.001:
		for actor in actors:
			if actor.k<0 or absf(actor.p.x-hand.x)>132.: continue
			var cut = roundf((actor.p.y-grip)/slope)
			if cut>12. and cut<top and not cuts.has(cut): cuts.append(cut)
		var center = roundf((hero.y-grip)/slope)
		if center>12. and center<top and not cuts.has(center): cuts.append(center)
		cuts.sort()
	for i in range(1,cuts.size()):
		var low = cuts[i-1]
		var high = cuts[i]
		var src = sources[id]
		src.position.y += top-high
		src.size.y = high-low
		var rect = Rect2(Vector2(base.x,-high),src.size)
		var y = grip+slope*.5*(low+high)
		actors.append({"k":-8,"p":Vector2(hand.x,y),"matrix":matrix,"id":id,
			"rect":rect,"src":src,"tint":tint})

func item_slice(id,tint,pivot,depth,slope,near,hilt_only):
	var source = sources[id]
	var dest = Rect2(offsets[id]-pivot,source.size)
	if hilt_only:
		var trim = -12.-dest.position.y
		source = source.grow_side(SIDE_TOP,-trim)
		dest = dest.grow_side(SIDE_TOP,-trim)
	if is_zero_approx(slope):
		if (depth>=0.)!=near: return
	else:
		var cut = clampf(depth/slope-dest.position.y,0.,source.size.y)
		if (slope>0.)==near:
			source.size.y = cut
			dest.size.y = cut
		else:
			source = source.grow_side(SIDE_TOP,-cut)
			dest = dest.grow_side(SIDE_TOP,-cut)
	if source.has_area():
		draw_texture_rect_region(figures[pages[id]],dest,source,tint)

func carried(hand,weapon,view,angle,z,tint,shadow_pass=false,draw=0.,string_hand=Vector2.ZERO,near=false,depth=0.,slope=0.,hilt_only=false):
	var id = held_id(weapon,view)
	var pivot = Vector2(0,-34)
	var family = weapon%Gear.FAMILIES
	var width = Arms.SIZE[family]
	if drawing_ui:
		width = z
		tint = Color(1,0,1)
	var size = Vector2(width,shaft_scale(view,z))
	var matrix = Transform2D(angle,size,0.,hand+ui_offset)
	if shadow_pass:
		matrix.origin -= hero
		matrix = shadow_plane(hero)*matrix
		tint = cast_ink(.25)
	draw_set_transform_matrix(matrix)
	if family==5 and not shadow_pass:
		# Nocks are projected from the same vertices as both limb tips.
		var tips = frames.armory.nocks[view]
		var a = Vector2(tips[0][0],tips[0][1])
		var b = Vector2(tips[1][0],tips[1][1])
		var nock = (a+b)*.5
		var forward = Vector2.from_angle(attack_dir-angle)
		if draw>0.:
			nock = nock.lerp(string_hand.rotated(-angle)/size,smoothstep(.05,.94,draw))
			draw_line(nock,forward*9.,Color("d4b674",draw),2.)
			draw_line(forward*9.,forward*14.,Color(CREAM,draw),3.)
		elif not drawing_ui and swing>0. and clip=="draw" and progress()>=CONTACT:
			var elapsed = (progress()-CONTACT)*duration
			nock += forward*sin(158.*elapsed)*exp(-25.*elapsed)*8.
		draw_polyline(PackedVector2Array([a,nock,b]),Color(CREAM,.83),1.)
	if shadow_pass or drawing_ui or family==5:
		draw_texture_rect_region(figures[pages[id]],Rect2(offsets[id]-pivot,sources[id].size),sources[id],tint)
	else:
		item_slice(id,tint,pivot,depth,slope*size.y,near,hilt_only)
	draw_at(Vector2.ZERO)

func leg_piece(id,start,end,tint,plane):
	var axis = end-start
	var length = maxf(axis.length(),1.)
	var angle = axis.angle()-PI*.5
	var transform = Transform2D(angle,Vector2(1.,length/21.),0.,start.round())
	draw_set_transform_matrix(plane*transform)
	var src = sources[id]
	draw_texture_rect_region(figures[pages[id]],Rect2(offsets[id]+Vector2(0,34),src.size),src,tint)

func draw_feet(boot,tint,shadow_pass):
	var plane = Transform2D.IDENTITY
	if shadow_pass:
		tint = cast_ink(.24)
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
		var knee_view = direction_index(lerp_angle(feet.facing,feet.heading[i],.35)+feet.hip_turn*.4)
		leg_piece(thigh+knee_view,feet.hip[i],k,shade,plane)
		leg_piece(shin+knee_view,k,a,shade,plane)
		leg_piece(shin+views+knee_view,k,k+Vector2.DOWN*21.,shade,plane)
		var toe = Vector2.DOWN.rotated(feet.pitch[i]*cos(feet.heading[i]))
		leg_piece(shin+2*views+heading,a,a+toe*21.,shade,plane)
	draw_at(Vector2.ZERO)

# Arm tiles pivot at the elbow or grip. Only the long bones shorten into
# depth. The gauntlet stays the same size as the wrist turns on the haft.
func arm_tile(id,point,angle,size,tint,plane):
	var matrix = Transform2D(angle,size,0.,point)
	draw_set_transform_matrix(plane*matrix)
	var src = sources[id]
	draw_texture_rect_region(figures[pages[id]],Rect2(offsets[id]+Vector2(0,34),src.size),src,tint)

func draw_arms(rig,body,armor,tint,near,shadow_pass=false):
	var plane = Transform2D(0.,ui_offset)*body
	if shadow_pass:
		plane = shadow_plane(hero)*Transform2D(0.,-hero)*body
		tint = cast_ink(.24)
	elif drawing_ui:
		tint = Color(1,0,1)
	var id = int(frames.arms)+armor*4
	for i in 2:
		var arm = rig[i]
		var root = Arms.xy(arm[0])
		var elbow = Arms.xy(arm[1])
		var hand = Arms.xy(arm[2])
		var upper = elbow-root
		var lower = hand-elbow
		if shadow_pass or (arm[0].z+arm[1].z>=0.)==near:
			# Start the exposed sleeve at the lower edge of the pauldron.
			var start = root+upper.limit_length(6.)
			if start.distance_to(elbow)>.5:
				arm_tile(id,start,upper.angle()-PI*.5,Vector2(1.,start.distance_to(elbow)/16.),tint,plane)
		if shadow_pass or (arm[1].z+arm[2].z>=0.)==near:
			arm_tile(id+1,elbow,lower.angle()-PI*.5,Vector2(1.,maxf(.04,lower.length()/16.)),tint,plane)
			arm_tile(id+2,elbow,0.,Vector2.ONE,tint,plane)
	draw_at(Vector2.ZERO)

func draw_hands(rig,body,armor,tint,angle,near,shadow_pass=false):
	var plane = Transform2D(0.,ui_offset)*body
	if shadow_pass:
		plane = shadow_plane(hero)*Transform2D(0.,-hero)*body
		tint = cast_ink(.24)
	elif drawing_ui:
		tint = Color(1,0,1)
	var id = int(frames.arms)+armor*4+3
	for i in [1,0]:
		var arm = rig[i]
		if shadow_pass or (arm[2].z>=0.)==near:
			var hand = Arms.xy(arm[2])
			var turn = angle if i==0 else lerp_angle(.44*(hand-Arms.xy(arm[1])).angle(),angle,rig[2])
			arm_tile(id,hand,turn,Vector2(1. if i==0 else -1.,1.),tint,plane)
	draw_at(Vector2.ZERO)

func draw_hero(shadow_pass,held=null,actors=null):
	var e = gear.equipped
	if not started: feet.reset(hero,face)
	var row = direction_index(face)
	var stride = stride_name()
	var gait = feet.phase if stride!="idle" else fposmod(clock*.62,1.)
	var state = clip if swing>0 else stride
	var u = progress() if swing>0 else gait
	var pose = hero_pose(row,state,u)
	var base = pose*LAYERS
	var torso = base+SLOT_START[1]+e[1]
	var cape = base+SLOT_START[2]+e[2]
	var head = base+SLOT_START[4]+e[4]
	var tint = Color.WHITE.lerp(Color(1.58,1.39,1.16),minf(1.,maxf(invul-.39,0.)*4))
	# Opaque hero layers have separate pivots. Mark them so the shader
	# uses a single floor height for the body, carried item and moving feet.
	tint.a = .875
	if not held: held = Arms.pose(self,e[0],state,u,face)
	var angle = held.rotation
	var rig = held.rig
	var transform_at_pose = upper_pose(state,u)
	var tilt = transform_at_pose.get_rotation()
	var body = transform_at_pose.origin
	var hand = transform_at_pose*Arms.xy(rig[0][2])
	var orientation = held.view
	var view = item_view(orientation.x,orientation.y)
	var length = orientation.z
	angle += tilt
	var finish = tint
	if swing>0. and action!=2:
		var glint = exp(-absf(u-CONTACT)*18.)
		var color = Gear.COLORS[Gear.TIERS[0][e[0]]]
		finish = tint+Color(color.r,color.g,color.b,0.)*glint*.42
	var draw = progress()/CONTACT if pending and state=="draw" else 0.
	var string_hand = transform_at_pose*Arms.xy(rig[1][2])-hand
	if shadow_pass:
		shadow(hero,21)
		for i in 2:
			shadow(feet.sole[i],maxf(2.,10.-feet.lift[i]*.42))
		draw_feet(e[3],tint,true)
		for id in [cape,torso,head]:
			cast_shadow(id,hero,body,1.,.23,tilt)
		draw_arms(rig,transform_at_pose,e[1],tint,false,true)
		draw_hands(rig,transform_at_pose,e[1],tint,angle-tilt,false,true)
		carried(hand,e[0],view,angle,length,tint,true)
		if actors!=null and e[0]%6!=5:
			queue_blade(actors,held,e[0],view,hand,angle,finish)
		return
	var back = row>=5 and row<=11
	# The projected wrist can pass in front of the chest during a strike.
	var depth = rig[0][2].z
	var family = e[0]%Gear.FAMILIES
	var slope = held.shaft.z/maxf(.001,length)
	if not back: piece(cape,body,1.,tint,tilt)
	for near in [false,true]:
		draw_arms(rig,transform_at_pose,e[1],tint,near)
		if family!=5 or (depth>=0.)==near:
			carried(hand,e[0],view,angle,length,finish,false,draw,string_hand,near,depth,slope,actors!=null)
		draw_hands(rig,transform_at_pose,e[1],tint,angle-tilt,near)
		if not near:
			draw_feet(e[3],tint,false)
			piece(torso,body,1.,tint,tilt)
			if back: piece(cape,body,1.,tint,tilt)
			piece(head,body,1.,tint,tilt)
	if pending and (action or attack_weapon>=4):
		var focus = launch_point(hand,e[0],angle,length) if attack_weapon>=4 and action!=2 else hand
		magic.charge(self,focus,progress()/CONTACT)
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
	var body = Transform2D(0.,Vector2.ONE*z,0.,p)
	var held = Arms.pose(self,e[0],"idle",0.,PI*.25,true)
	var angle = held.rotation
	var rig = held.rig
	var hand = body*Arms.xy(rig[0][2])
	var view = item_view(held.view.x,held.view.y)
	shadow(p,39)
	piece(base+SLOT_START[2]+e[2],p,z)
	for near in [false,true]:
		draw_arms(rig,body,e[1],Color.WHITE,near)
		if (rig[0][2].z>=0.)==near: carried(hand,e[0],view,angle,z*held.view.z,Color.WHITE)
		draw_hands(rig,body,e[1],Color.WHITE,angle,near)
		if not near:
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
	var can_return = screen=="pause" and home_requested.has_connections()
	panel(Rect2(244,98,472,390 if can_return else 345))
	if can_return:
		panel(Rect2(354,426,252,48),NAVY)
		label(Vector2(480,450),"Home",18,CREAM,true)
	label(Vector2(480,143),{"pause":"Legends Unbound","won":"Victory","lost":"Fallen"}[screen],32,GOLD,true)
	var lines = ["Move   ·   Left stick or WASD     Map   ·   M","Hold attack   ·   J      "+Gear.SKILLS[gear.equipped[0]]+"   ·   K",Gear.SUPERS[gear.equipped[2]]+"   ·   L      Relic Vault   ·   I"]
	if screen!="pause":
		lines = ["Level %d    ·    %d foes slain" % [level,gear.kills],"All collected relics are yours to keep.",news]
	for i in 3: label(Vector2(480,200+i*34),lines[i],16)
	panel(Rect2(354,310,252,55),Color("51402c"))
	label(Vector2(480,337),{"pause":"Resume","won":"Next Cycle","lost":"Revive at Shrine" if world.lit else "Try Again"}[screen],20,CREAM,true)
	label(Vector2(480,398),("Sound off" if gear.muted else "Sound on") if screen=="pause" else "Equip Relics",17,GOLD)
