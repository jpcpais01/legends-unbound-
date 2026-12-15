extends "res://battle.gd"

const HEADLAND = preload("res://art/headland.png")
const COAST_CHART = preload("res://art/strand_chart.png")
const CIVIC = preload("res://art/civic.png")
const RELIEF = preload("res://art/relief.png")
var scenery = {}
const HARVEST = preload("res://art/harvest.png")
const GROVE = preload("res://art/grove.png")
const Startup = preload("res://startup.gd")
const LIGHT_FIELDS = [preload("res://art/reach_light.png"),preload("res://art/vault_light.png"),preload("res://art/sunmeads_light.png"),preload("res://art/aurelis_light.png"),preload("res://art/strand_light.png")]
var ui_offset = Vector2.ZERO
var drawing_ui = false
var loaded_area = -1
var stage3d = preload("res://cast.gd").new()
var knight_tile: Rect2
var landscape
var vault
var magic = preload("res://magic.gd").new()
var falloff = GradientTexture2D.new()
const ENAMEL = preload("res://art/enamel.png")
const CHARTS = preload("res://art/charts.png")
const SEALS = preload("res://art/seals.png")
const TITLE = preload("res://Cinzel.ttf")
const INK = Color("101216")
const NAVY = Color("202329")
const CREAM = Color("f6ead1")
const BRASS = Color("846445")
var ground = Node2D.new()
var font = ThemeDB.fallback_font

func install(data):
	for key in data.models: stage3d.upload(key,data.models[key])
	scenery = preload("res://relief.gd").upload(data.masonry)
	frames = data.frames
	world = data.world
	grove = data.grove
	sound.bank = data.bank
	landscape = data.landscape
	landscape.finish()

func _ready():
	if frames==null:
		var data = Startup.new()
		if not data.prepare():
			push_error("Cannot prepare the arena")
			return
		install(data)
	super()
	add_child(stage3d)
	material = ShaderMaterial.new()
	material.shader = preload("res://art/actors.gdshader")
	material.set_shader_parameter("grove_sheet",GROVE)
	material.set_shader_parameter("relief_sheet",RELIEF)
	material.set_shader_parameter("livery",preload("res://art/livery.png"))
	falloff.width = 96
	falloff.height = 96
	falloff.gradient = Gradient.new()
	falloff.gradient.offsets = PackedFloat32Array([0.,.21,.56,1.])
	falloff.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.75),Color(1,1,1,.22),Color(1,1,1,0)])
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(.5,.5)
	falloff.fill_to = Vector2(1.,.5)
	ground.z_index = -1
	ground.draw.connect(draw_floor)
	ground.material = ShaderMaterial.new()
	ground.material.shader = preload("res://art/light.gdshader")
	add_child(ground)
	update_map()

func draw_floor():
	# Reflect a border of non-playable terrain into the corners of ultrawide
	# views. The grid remains finite and the camera never hits a diagonal seam.
	var size = Vector2(world.SIZE)*world.TILE
	for x in [-1,0,1]:
		for y in [-1,0,1]:
			ground.draw_set_transform(Vector2(x,y)*size,0.,Vector2(1-2*abs(x),1-2*abs(y)))
			if vault:
				ground.draw_texture(vault,-size*.5)
			else:
				landscape.draw(ground)
	ground.draw_set_transform(Vector2.ZERO)

func update_map():
	loaded_area = area
	material.set_shader_parameter("grove_sheet",HARVEST if area==world.MEADOW else GROVE)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("meadow",area==world.MEADOW)
		shader.set_shader_parameter("city",area==world.CITY)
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
		vault = load(["","res://art/vault.png","res://art/sunmeads.png","res://art/aurelis.png","res://art/strand.png"][area])
	var span = vault.get_size() if vault else landscape.span
	ground.queue_redraw()
	var spans = PackedVector4Array()
	for bridge in world.data.bridges:
		var width = bridge[1]-bridge[0]
		spans.append(Vector4(bridge[0],bridge[2],width,roundf(width/150.)))
	ground.material.set_shader_parameter("span_count",spans.size())
	spans.resize(5)
	ground.material.set_shader_parameter("spans",spans)
	material.set_shader_parameter("light_field",LIGHT_FIELDS[area])
	material.set_shader_parameter("map_origin",world.ORIGIN)
	material.set_shader_parameter("map_span",span)
	ground.transform = world.PLANE*Transform2D(0.,world.ORIGIN+span*.5)
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var inv = world.inverse
	material.set_shader_parameter("south",world.SOUTH)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("to_plan",Vector4(inv.x.x,inv.x.y,inv.y.x,inv.y.y))
		shader.set_shader_parameter("plan_offset",inv.origin)
	ground.material.set_shader_parameter("dungeon",float(area==1))

# Hold the simulation's normal focus while the camera visits the minster.
# Returning to the quay needs no long camera interpolation through the city.
var overlooking = false

func _input(event):
	# A touch on the picture skips it. Movement and attack presses are
	# forwarded so the first gesture can also take control of the knight.
	if overlooking and screen=="" and (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		arrival = 0.
		overlooking = false
		follow(0.)
		# The top-corner menu buttons are hidden during the opening.
		var corner = event.position-extra-top_right
		if corner.y<86 and corner.x>765: return
	super(event)

func _process(elapsed):
	super(elapsed)
	if area==world.PROLOGUE and screen=="":
		if started: arrival = 0.
		strand.fly(self,minf(elapsed,.05))
	if area==world.CITY and started: arrival = 0.
	var show = area==world.CITY and arrival>1.08 and screen=="" and not gear.reduced_motion
	if show:
		var facade = world.PLANE*Vector2(world.data.minster[0],world.data.minster[1])
		var sweep = smoothstep(.95,3.98,arrival)
		var pixels = get_viewport().get_screen_transform().get_scale()
		var frame = facade-Vector2(517.+sweep*52.,438.+sweep*263.)
		camera = (frame*pixels).round()/pixels
		position = extra-camera
	elif overlooking:
		follow(0.)
	overlooking = show

func arrival_view():
	var viewport = Rect2(-extra,get_viewport_rect().size)
	if overlooking:
		var shade = Color("0d0e19")
		draw_rect(Rect2(viewport.position,Vector2(viewport.size.x,26)),shade)
		draw_rect(Rect2(viewport.position.x,viewport.end.y-86,viewport.size.x,86),shade)
		var y = viewport.end.y-86
		draw_line(Vector2(viewport.position.x,y),Vector2(viewport.end.x,y),BRASS,1.)
		for side in [-1,1]:
			draw_line(Vector2(480+side*97,y+32),Vector2(480+side*162,y+32),BRASS,1.)
			diamond(Vector2(480+side*102,y+32),4.,GOLD)
		label(Vector2(480,y+30),"Aurelis",33,CREAM,true)
		label(Vector2(480,y+62),"Wake the three mirrors to summon the Sun Regent",15,GOLD)
	if not gear.reduced_motion:
		var dissolve = maxf(smoothstep(3.41,3.8,arrival),1.-smoothstep(.015,.39,absf(arrival-1.08)))
		draw_rect(viewport,Color("fff1ce",dissolve))

func _draw():
	if loaded_area!=area: update_map()
	var view = Rect2(camera-extra,get_viewport_rect().size)
	var gate = world.pass_at if area==world.MEADOW else world.data.exit
	ground.material.set_shader_parameter("gate", Vector3(gate.x,gate.y,float(world.unlocked and view.grow(160.).has_point(gate))))
	material.set_shader_parameter("origin",position)
	material.set_shader_parameter("eye",view.get_center())
	material.set_shader_parameter("hero_at",hero)
	material.set_shader_parameter("time_of_day",clock)
	material.set_shader_parameter("dungeon",float(area==1))
	material.set_shader_parameter("flare_at",flash_at)
	ground.material.set_shader_parameter("flare_at",flash_at)
	ground.material.set_shader_parameter("origin",position)
	ground.material.set_shader_parameter("phase",clock)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("pulse",pulse)
		shader.set_shader_parameter("flare_color",Vector3(flash_color.r,flash_color.g,flash_color.b))
	grove.crossings(self,view)
	if area==world.PROLOGUE: strand.marker(self)
	var actors = mobs.filter(func(m): return view.grow(160.).has_point(m.p))
	magic.ground_pass(self,actors)
	for m in actors:
		if m.k>=0: monster(m,true)
	grove.gather(world,actors,view)
	if not started: feet.reset(hero,face)
	var held = current_pose(gear.equipped[0])
	draw_hero(true,held,actors)
	for m in mobs:
		if m.k==3 and m.surge>0.: warn_surge(m)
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
			var tile = stage3d.creature(self,f.extra[0],f.extra[1],clock,"recoil",1.-f.t/f.life,[.92,.77,.94,1.27][f.extra[0]])
			var a = f.t/f.life
			var at = f.p-Vector2(0,26*(1-a))
			cast_piece(tile,at,Color(.52,.34,.27,a*.68),1.,(1-a)*.49)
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
	# Sort across the threshold in the same direction as the stairs.
	# Otherwise the upper brazier and anyone approaching from the right
	# disappear behind a gate they are actually standing in front of.
	var threshold = view.grow(840.).has_point(gate)
	for i in actors.size():
		var entry = actors[i]
		entry.order = i
		entry.paint_y = entry.p.y
		if threshold:
			var delta = entry.p-gate
			var weight = (1.-smoothstep(205.,405.,absf(delta.x)))*(1.-smoothstep(172.,420.,absf(delta.y)))
			entry.paint_y -= delta.x*world.EAST.y*weight
	actors.sort_custom(func(a,b): return a.paint_y<b.paint_y if a.paint_y!=b.paint_y else a.order<b.order)
	for m in actors:
		if m.k==-1: draw_hero(false,held,actors)
		elif m.k==-8: cast_piece(knight_tile,hero,m.tint)
		elif m.k==-2: magic.paint(self,m)
		elif m.k==-3: magic.ribbon(self,m)
		elif m.k==-5: magic.contact(self,m.effect)
		elif m.k==-7: magic.blade_trail(self,m)
		elif m.k==-6:
			draw_polyline(m.path,Color(magic.GALE,.39*m.fade),7.)
			draw_polyline(m.path,Color(Color.WHITE,m.fade),2.)
		elif m.k==-4: grove.paint(self,m)
		else: monster(m,false)
	# The active pose is shared with the river reflection. The shader
	# clips it to shallow water and breaks it up with the current.
	ground.material.set_shader_parameter("actor_sheet",stage3d.get_texture())
	ground.material.set_shader_parameter("actor_pivot",knight_tile.position+stage3d.PIVOT)
	ground.material.set_shader_parameter("actor_at",hero)
	if world.wet(hero):
		# Water curls around each planted boot. Lifted heels shed
		# their meniscus before the next contact makes a fresh wake.
		for i in 2:
			var load_at_foot = 1.-smoothstep(1.,11.,feet.lift[i])
			if load_at_foot<.02: continue
			draw_at(feet.sole[i],0.,Vector2(1.,.45))
			draw_arc(Vector2.ZERO,9.+sin(clock*6.+i),-.37,3.55,14,Color("15586b",.73*load_at_foot),6.)
			draw_arc(Vector2.ZERO,12.+sin(clock*6.+i),.17,2.4,11,Color("d4ffff",.81*load_at_foot),2.6)
		draw_at(Vector2.ZERO)
	for f in effects:
		if f.kind=="ripple":
			var life = f.t/f.life
			var age = f.life-f.t
			draw_at(f.p+Vector2(11.,10.)*age,0.,Vector2(1.,.51))
			for j in 3:
				var start = f.p.x*.23+j*TAU/3.+age*.77
				draw_arc(Vector2.ZERO,6.+age*67.,start,start+.86*life+.18,9,Color("d8ffff",life*.64),1.6)
			draw_at(Vector2.ZERO)
		elif f.kind=="spark": magic.contact(self,f)
	if area==world.PROLOGUE and strand.bird.is_finite():
		strand.herald.paint(self,strand.bird,strand.heading,strand.flourish)
	for d in drops: draw_drop(d)
	var occupied = []
	for d in drops: drop_banner(d,occupied)
	for f in effects:
		if f.kind=="text": label(f.p,f.extra,18,Color(f.c,minf(1.,2.*f.t/f.life)))
	ambience()
	drawing_ui = true
	ui_offset = camera
	draw_at(Vector2.ZERO)
	if not overlooking or screen: hud()
	if screen: menu()
	elif area==world.PROLOGUE:
		if arrival>0.:
			var alpha = smoothstep(0.,.61,arrival)*(1.-smoothstep(3.35,3.8,arrival))
			draw_at(Vector2(480,top_left.y+130))
			var shape = PackedVector2Array([Vector2(-218,0),Vector2(-176,-45),Vector2(176,-45),Vector2(218,0),Vector2(176,45),Vector2(-176,45),Vector2(-218,0)])
			draw_colored_polygon(shape,Color(INK,alpha*.8))
			draw_polyline(shape,Color(GOLD,alpha),1.5,true)
			label(Vector2(0,-29),"P R O L O G U E",11,Color(GOLD,alpha))
			label(Vector2(0,-3),"Starfall Strand",28,Color(CREAM,alpha),true)
			label(Vector2(0,25),"Follow the swallow. Rekindle the beacon.",15,Color(GOLD,alpha))
		else: strand.ribbon(self)
	elif arrival>0. and area==world.CITY and not gear.reduced_motion: arrival_view()
	elif arrival>0.:
		var fade = smoothstep(0.,.9,arrival)*(1.-smoothstep(3.,3.8,arrival))
		if not gear.reduced_motion: draw_rect(Rect2(-extra,get_viewport_rect().size),Color(.99,.88,.62,smoothstep(3.,3.8,arrival)))
		draw_rect(Rect2(255,97,450,78),Color(INK,fade*.67))
		label(Vector2(480,122),"Aurelis" if area==world.CITY else "The Sunmeads",30,Color(CREAM,fade),true)
		label(Vector2(480,155),"Wake the three mirrors to summon the Sun Regent" if area==world.CITY else "Ring the three bells to open Goldgate",15,Color(GOLD,fade))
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

func monster(m,shadow_pass):
	var k = m.k
	var t = clock+m.seed
	var facing = m.dir
	var state = "run" if m.running or k==1 else "idle"
	var u = fposmod(m.stride,1.)
	if k==1: u = fposmod(t*2.35,1.)
	var z = Patrol.SCALE[k]
	var lift = [0,20+sin(t*TAU*2.35)*4,8+sin(t*3)*4,0][k]
	if k==1: lift += m.patrol.attention*(5.*sin(t*2.08)+2.5*sin(t*3.1))
	var col = (Color(.76,1.27,.85) if m.get("bound",false) else Color(.54,1.3,1.57)) if m.slow>0 else Color.WHITE
	if area==1 and k==3: col *= Color(1.35,.76,1.17)
	if area==world.CITY and k==3: col *= Color(1.36,1.15,.84)
	var point = m.p-Vector2(0,lift)
	if m.wind>0 or m.recover>0:
		state = "strike"
		var wind = maxf(0.,m.wind)/(.74 if k==3 else .51)
		var recovery = maxf(m.recover/(.29 if k==3 else .22),0.)
		u = .625*(1.-wind) if m.wind>0 else 1.-.375*recovery
		point += Vector2.from_angle(facing)*(12.*smoothstep(.31,.625,u)*(1.-smoothstep(.625,1.,u))-sin(wind*PI)*8.)
		col *= Color(1.+.62*(1.-wind),1.,.96)
	var flinch = clampf(m.flash/.125,0.,1.)
	col += Color(.76,.59,.42,0)*pow(flinch,3)
	if flinch>0.:
		if m.wind<=0. and m.recover<=0.:
			state = "recoil"
			u = 1.-flinch
		point += m.reaction*sin(flinch*PI)*(4. if k==3 else 8.)
	if shadow_pass or not m.has("portrait"):
		m.portrait = stage3d.creature(self,k,facing,t,state,u,z,m.patrol)
	if shadow_pass:
		shadow(m.p,[19,22,22,37][k])
		cast_silhouette(m.portrait,m.p,point,.35 if k!=1 else .24)
		return
	if k==3 and area==world.CITY:
		# A broken solar crown turns behind the Regent's head. Its outer
		# lancets open in the second phase, echoing the wider fan below.
		var center = point-Vector2(0,104.+2.*sin(t*3.))
		var heat = 1.-m.surge/surge_duration() if m.surge>0. else .14
		var r = (47. if m.hp*2>m.max else 53.)+4.*heat
		# Folded, enamelled vanes open with the fan. Sight lines to the
		# leading feet and the five or seven lanes remain unobstructed.
		for side in [-1,1]:
			for i in 4:
				var spread = .66+heat*.34+.05*sin(t*2.7+float(i))
				var root = center+Vector2(side*27.,32.+i*5.)
				var end = center+Vector2(side*(106.-i*9.)*spread,-39.+i*32.)
				var ridge = root.lerp(end,.48)
				var edge = (end-root).orthogonal().normalized()*side*(8.-.84*i)
				var vane = PackedVector2Array([root,ridge-edge,end,ridge+edge])
				draw_colored_polygon(vane,Color("3b7379"))
				draw_colored_polygon(PackedVector2Array([root,ridge+edge,end]),Color("172f42"))
				draw_polyline(PackedVector2Array([root,ridge-edge,end,ridge+edge,root]),INK,4.)
				draw_polyline(PackedVector2Array([root,ridge-edge,end,ridge+edge,root]),GOLD,1.8)
				draw_line(root,end,Color(CREAM,.63),1.)
				diamond(ridge,3.,GOLD)
		halo(center,GOLD,148.,.26+.2*heat)
		ring(center,r,Color("5e3028"),5.)
		ring(center,r,Color("ffd379"),2.)
		ring(center,r-6.,Color("b3863d"),1.)
		for i in 12:
			var dir = Vector2.from_angle(clock*.27+i*TAU/12.)
			var side = dir.orthogonal()*4.
			var base = center+dir*r
			var tip = base+dir*((16. if i%3==0 else 8.)+8.*heat)
			draw_colored_polygon(PackedVector2Array([base-side,tip,base+side,base-dir*6.]),Color("ae6329"))
			draw_colored_polygon(PackedVector2Array([base-side,tip,base-dir*6.]),CREAM)
	cast_piece(m.portrait,point,col)
	if m.hp<m.max and k!=3:
		var p = point+Vector2(-20,-[87.,64.,98.,118.][k]*z-7)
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
	var roll = TAU*(1.-u)*(1.-u)+.19*sin(age*4.)+.24*impact
	var rect = stage3d.exhibit(self,d.slot,d.item,roll,.56*sin(roll))
	var scale_factor = exhibit_size(d.slot,d.item)*(.63+.37*smoothstep(0.,.18,d.t))*(1.-.52*pickup)
	var tint = Color.WHITE+Color(col.r,col.g,col.b,0.)*bright
	cast_piece(rect,point,tint,scale_factor,angle)
	var sweep = fposmod(age*1.26+.04,1.)
	if age>=0. and sweep<.74:
		var strip = Rect2(rect.position+stage3d.PIVOT+Vector2(-56,60.-155.*sweep),Vector2(112,5./scale_factor))
		draw_at(point,angle,Vector2.ONE*scale_factor)
		var dest = Rect2(strip.position-rect.position-stage3d.PIVOT,strip.size)
		draw_texture_rect_region(stage3d.get_texture(),dest,strip,Color(2.,2.,1.85,shine))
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

func exhibit_size(kind,index):
	if kind==0: return 43./[88.,92.,123.,111.,117.,95.][index%6]
	return [0.,.55,.47,.86,.78][kind]

func weapon_icon(p,weapon,height,angle=.785):
	var rect = stage3d.exhibit(self,0,weapon)
	cast_piece(rect,p,Color(1,0,1),height/43.*exhibit_size(0,weapon),angle)

func cast_piece(rect,p,tint,z=1.,angle=0.):
	draw_at(p,angle,Vector2.ONE*z)
	draw_texture_rect_region(stage3d.get_texture(),Rect2(-stage3d.PIVOT,rect.size),rect,tint)
	draw_at(Vector2.ZERO)

func cast_silhouette(rect,anchor,point,opacity):
	draw_set_transform_matrix(shadow_plane(anchor)*Transform2D(0.,point-anchor))
	draw_texture_rect_region(stage3d.get_texture(),Rect2(-stage3d.PIVOT,rect.size),rect,cast_ink(opacity))
	draw_at(Vector2.ZERO)

func draw_hero(shadow_pass,held=null,actors=null):
	if not started: feet.reset(hero,face)
	if not held: held = current_pose(gear.equipped[0])
	var state = clip if swing>0 else stride_name()
	var t = progress() if swing>0 else feet.phase
	var body = upper_pose(state,t)
	if shadow_pass or actors==null:
		knight_tile = stage3d.knight(self,held,body,face)
	var tint = Color.WHITE.lerp(Color(1.26,1.19,1.11),minf(1.,maxf(invul-.39,0.)*4))
	if shadow_pass:
		shadow(hero,21)
		for i in 2: shadow(feet.sole[i],maxf(2.,10.-feet.lift[i]*.42))
		cast_silhouette(knight_tile,hero,hero,.34)
		# Sort exposed surfaces of the same depth-tested model around
		# intervening actors and props. The shader partitions in floor depth.
		if actors!=null:
			for i in [0,1,3,4]:
				actors.append({"k":-8,"p":hero+Vector2(0,[-38,-15,0,15,38][i]),"tint":Color(tint,.81+.02*i)})
		return
	cast_piece(knight_tile,hero,Color(tint,.85 if actors!=null else 1.))
	if pending and (action or attack_weapon>=4):
		var focus = weapon_socket() if attack_weapon>=4 and action!=2 else body*Arms.xy(held.grip)
		magic.charge(self,focus,progress()/CONTACT)
	if invul>.55: halo(hero-Vector2(0,51),ICE,52.,.37)

func meadow_air(size):
	# Chaff turns edge-on and settles as the road reaches the gate.
	var approach = world.threshold(hero)
	var span = size+Vector2(80,80)
	var light = Color("fff3b1").lerp(Color("ffb55d"),approach)
	for i in 59:
		var t = clock+i*13.
		var seed = Vector2(97.*i+t*(16.+i%17),113.*i+t*13.+10.*sin(t+i))
		var p = (seed-camera*(.82+.13*(i%4))).posmodv(span)+camera-extra-Vector2(40,40)
		var turn = sin(t*2.7+i)
		var blade = Vector2(3.4-approach,2.*turn)
		draw_line(p,p+blade,Color(light,.25+.54*absf(turn)),1.4)
	# Wingbeats alternate with short glides. The six larks share a
	# heading, with delayed banking as they cross each patch of wind.
	if approach>=1.: return
	var flock = grove.flock_origin(self,size)
	for i in 6:
		var t = clock+i*.31
		var q = flock+grove.flock_offset(t,i)
		if absf(q.x-camera.x-CENTER.x)>size.x*.5+22.: continue
		var lift = lerpf(sin(t*11.)*6.,1.5,smoothstep(.15,.55,sin(t*1.87)))
		var bank = 2.4*sin(t*2.)
		var ink = Color(INK,.78*(1.-approach)*smoothstep(42.,112.,q.distance_to(hero-Vector2(0,49))))
		var wing = 12.-absf(lift)*.42
		draw_polyline(PackedVector2Array([q+Vector2(-wing,-lift-bank),q+Vector2(-5,-lift*.61-2.-bank*.6),q,q+Vector2(6,-lift*.61-2.+bank*.6),q+Vector2(wing,-lift+bank)]),ink,1.7)
		draw_line(q-Vector2(4,1),q+Vector2(3,-1),ink,2.7)

func ambience():
	var size = get_viewport_rect().size
	if area==world.MEADOW:
		meadow_air(size)
		return
	# Ash curls upwards through the Vault. The larger cinders cool
	# into blue pinpoints. In the Dawnwild, copper leaves tumble on
	# the same prevailing wind as the banners and grass.
	var span = size+Vector2(48,48)
	for i in 69:
		var depth = .79 + .18*(i%4)
		var t = clock+i
		var wind = Vector2(i*173.+clock*27+13*sin(t),i*99.+clock*(8+i%16)+8*sin(i+clock*.61))
		if area==1:
			wind = Vector2(i*173.+clock*7.+18.*sin(.75*t),i*99.-clock*(8+i%16)+5.*sin(1.7*t))
		var p = (wind-camera*depth).posmodv(span)+camera-extra-Vector2(24,24)
		var fade = smoothstep(44.,125.,p.distance_to(hero-Vector2(0,51)))
		var pulse = .5+.5*sin(i+clock*2)
		if i%8==0 and area!=1:
			var u = Vector2.from_angle(t*2.2)*3.9
			var v = u.orthogonal()*(.07+.47*absf(sin(3.1*t)))
			draw_colored_polygon(PackedVector2Array([p-u,p+v,p+u,p-v]),Color("ba4b21",.79*fade))
			draw_line(p-u,p+u,Color("ffb64f",(.28+.55*pulse)*fade),1.)
		elif area==1 and i%6==0:
			halo(p,ICE,13.+6.*pulse,pulse*.21*fade)
			draw_line(p,p+Vector2(1,3),Color(ICE,pulse*.35*fade),1.)
			draw_rect(Rect2(p,Vector2(2,2)),Color("e2f6ff",pulse*fade))
		else:
			var c = Color(ICE if area==1 else GOLD,(.08+.55*pulse)*fade)
			if i%10==0: halo(p,c,9.,c.a*.29)
			draw_rect(Rect2(p,Vector2(1+i%2,2)),c)

func warn_surge(m):
	# Spear points show the exact firing lanes. The inner circle
	# closes at release, leaving the gaps between spokes unobstructed.
	var t = 1.-clampf(m.surge/surge_duration(),0.,1.)
	var c = GOLD.lerp(CREAM,t) if area==world.CITY else VIOLET.lerp(GOLD,smoothstep(.64,1.,t))
	ring(m.p,78.-47.*t,Color(c,.48),1.6)
	for angle in surge_angles(m):
		var dir = Vector2.from_angle(angle)
		var normal = dir.orthogonal()
		var tip = m.p+dir*(99.+47.*t)
		draw_line(m.p+dir*27.,tip,Color(INK,.7),5.)
		draw_line(m.p+dir*27.,tip,Color(c,.66),2.)
		if area==world.CITY:
			draw_colored_polygon(PackedVector2Array([tip+dir*4.,tip-dir*31.+normal*9.,tip-dir*22.,tip-dir*31.-normal*9.]),INK)
		for s in [-1,1]:
			draw_colored_polygon(PackedVector2Array([tip,tip-dir*28.+normal*s*6.,tip-dir*18.]),Color(c if s>0 else CREAM,.71+.29*t))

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

func emblem(p,r,index):
	var origin = Vector2(index%5,int(index/5))*160.
	draw_texture_rect_region(ENAMEL,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),Rect2(origin,Vector2(160,160)))

func divider(p,half):
	for side in [-1,1]:
		draw_line(p+Vector2(side*6,0),p+Vector2(side*half,0),BRASS,1.)
		diamond(p+Vector2(side*half,0),2,GOLD)
	diamond(p,4,GOLD)
	diamond(p,2,INK)

func hud():
	var e = gear.equipped
	draw_at(top_left)
	# Health gauge set into a tapered metal rail.
	var points = PackedVector2Array([Vector2(45,24),Vector2(250,24),Vector2(228,58),Vector2(45,58)])
	draw_colored_polygon(points,INK)
	draw_polyline(points,BRASS,3,true)
	draw_line(Vector2(50,25),Vector2(248,25),GOLD)
	var w = 151.*clampf(float(hp)/gear.max_hp(),0.,1.)
	draw_rect(Rect2(80,30,151,15),Color("2d1318"))
	for j in 15:
		var c = Color("80101b").lerp(Color("ed4840"),.8*exp(-pow(j-4.,2)/8.))
		draw_rect(Rect2(80,30+j,w,1.3),c)
	if w>2.:
		draw_line(Vector2(80+w,31),Vector2(80+w,44),Color("ffb890"),1.5)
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
		label(Vector2(480,16),"The Sun Regent" if area==world.CITY else ("Hollow King" if area else "Briar King"),20,CREAM,true)
		for m in mobs:
			if m.k!=3: continue
			panel(Rect2(382,31,196,14))
			draw_rect(Rect2(386,35,188.*m.hp/m.max,6),Color("c42639"))
	else:
		label(Vector2(480,21),world.location,22,CREAM,true)
		var task = "TO TREASURE" if world.pinned in world.data.caches else world.task()
		label(Vector2(480,44),task,12,GOLD)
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
		var ability = e[0] if i==1 else 12+e[2]
		seal(p,r+5,2 if i==0 else 5)
		if i==0: weapon_icon(p,e[0],76.)
		else: emblem(p,r+5,ability)
		if cooldown[i]>0 and delay[i]>0.:
			var recharge = clampf(1.-cooldown[i]/delay[i],0.,1.)
			var end = TAU*recharge-PI*.5
			draw_circle(p,r-5,Color(INK,.55 if i else .29))
			if recharge>.01: draw_arc(p,r-5,-PI*.5,end,48,GOLD,2.2,true)
			if i:
				diamond(p+Vector2.from_angle(end)*(r-5.),2.5,CREAM)
				var seconds = str(ceili(cooldown[i])) if cooldown[i]>=1. else "%.1f"%maxf(.1,cooldown[i])
				label(p,seconds,19)
		if i==guard_button and guard_flash>0.:
			var light = guard_flash/.55
			ring(p,r+4.+(1.-light)*10.,Color(GOLD,light),2.)
			for j in 8: diamond(p+Vector2.from_angle(j*PI*.25)*(r+6),1.5+1.5*light,Color(CREAM,light))
	if notice>0:
		var half = maxf(119,ceilf(font.get_string_size(news,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5)+19)
		panel(Rect2(480-half,478,half*2.,34),Color(INK,.89))
		label(Vector2(480,495),news,16,GOLD)
	if area!=world.PROLOGUE and hero.distance_to(world.destination)>265. and screen=="":
		var dir = hero.direction_to(world.waypoint(hero,world.route,13))
		var p = hero-camera+dir*Vector2(273,171)
		var side = dir.orthogonal()*7.
		if world.pinned!=Vector2.INF:
			diamond(p-dir*17,6,INK)
			diamond(p-dir*17,4,Color("ffae59"))
		var arrow = PackedVector2Array([p-dir*8+side,p+dir*5,p-dir*8-side])
		draw_polyline(arrow,INK,7.)
		draw_polyline(arrow,GOLD,3.)

func overview():
	panel(Rect2(156,21,648,498))
	if area==world.PROLOGUE: draw_texture_rect(COAST_CHART,Rect2(160,59,640,420),false)
	else: draw_texture_rect_region(CHARTS,Rect2(160,59,640,420),Rect2(0,area*840,1280,840))
	label(Vector2(480,45),["The Dawnwild","Nightfall Vault","The Sunmeads","Aurelis","Starfall Strand"][area],23,CREAM,true)
	label(Vector2(775,45),"×",26)
	for bridge in world.data.bridges:
		var start = world.chart_point(world.PLANE*Vector2(bridge[0],bridge[2]))
		var end = world.chart_point(world.PLANE*Vector2(bridge[1],bridge[2]))
		draw_line(start,end,Color("483934"),9.)
		for offset in [-4.,4.]:
			var v = world.SOUTH*offset
			draw_line(start+v,end+v,GOLD,1.)
		for i in 8:
			var p = start.lerp(end,(i+.5)/8.)
			draw_line(p-world.SOUTH*3,p+world.SOUTH*3,BRASS,2.)
	var compass = Vector2(215,416)
	ring(compass,19.,BRASS)
	for i in 8:
		var v = Vector2.from_angle(PI*i/4.)
		var h = v.orthogonal()*4.
		var tip = compass+v*(25. if i%2==0 else 13.)
		draw_colored_polygon(PackedVector2Array([compass,compass+h,tip]),BRASS)
		draw_colored_polygon(PackedVector2Array([compass,compass-h,tip]),GOLD)
	label(compass-Vector2(0,35),"N",14,GOLD,true)
	for i in range(0,world.route.size(),3):
		var spot = world.chart_point(world.route[i])
		draw_circle(spot,3.,Color(INK,.79))
		draw_circle(spot,1.65,CREAM)
	if area==world.PROLOGUE:
		strand.chart(self)
		return
	var marked = world.pinned!=Vector2.INF
	for p in world.data.caches:
		var q = world.chart_point(p)
		diamond(q,8,INK)
		diamond(q,6,Color("ff9c43") if p not in world.opened else BRASS)
		if p in world.opened: diamond(q,4,INK)
	for p in world.data.shrines:
		var q = world.chart_point(p)
		diamond(q,9,INK)
		diamond(q,7,ICE if p in world.lit else GOLD)
		diamond(q,3,INK)
		label(q-Vector2(0,19),("Rung" if p in world.lit else "Bell") if area==world.MEADOW else ("Lit" if p in world.lit else ("Mirror" if area==world.CITY else "Shrine")),13)
	var boss = world.chart_point(world.data.exit if world.unlocked else world.data.boss)
	diamond(boss,10,INK)
	diamond(boss,8,RED if area!=world.MEADOW and not world.unlocked else ICE)
	label(boss-Vector2(0,21),"Aurelis" if area==world.MEADOW else ("Gate" if world.unlocked else ("Regent" if area==world.CITY else "King")),14)
	if marked:
		var q = world.chart_point(world.pinned)
		ring(q,13,INK,4)
		ring(q,13,CREAM,2)
	var you = world.chart_point(hero)
	var facing = Vector2.from_angle(face)
	draw_circle(you,9,INK)
	draw_circle(you,6,ICE)
	draw_colored_polygon(PackedVector2Array([you+facing*14,you+facing.orthogonal()*4,you-facing.orthogonal()*4]),Color.WHITE)
	label(Vector2(240,86),world.location,17,GOLD,true)
	label(Vector2(240,108),world.task(),13,CREAM)
	label(Vector2(231,496),"●  You",14,ICE)
	label(Vector2(480,496),"Tap the ring to clear your route" if marked else "Tap a gold or amber marker to set a route",14)
	label(Vector2(730,496),"◆  Treasure",14,Color("ffac60"))

func gear_icon(p,s,i,z):
	if s==0:
		weapon_icon(p,i,40.*z)
	else:
		cast_piece(stage3d.exhibit(self,s,i),p,Color(1,0,1),z*exhibit_size(s,i))

func equipped_preview():
	var e = gear.equipped
	draw_texture_rect_region(ENAMEL,Rect2(39,93,174,300),Rect2(0,640,196,312))
	var p = Vector2(128,367)
	var z = [1.50,1.44,1.21,1.47,1.43,1.52][e[0]%6]
	var yaw = inspect_yaw
	var held = Arms.pose(self,e[0],"idle",0.,yaw,true)
	# Keep the point in the portrait column, even broadside with a pike.
	var reach = held.tip.x*z
	p.x -= signf(reach)*maxf(0.,absf(reach)-76.)
	shadow(p,39)
	cast_piece(stage3d.knight(self,held,Transform2D.IDENTITY,yaw,true),p,Color(1,0,1),z)
	label(Vector2(130,130),"Drag to rotate",13,GOLD)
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
		panel(Rect2(28,58,817,424),Color("10141d"))
		draw_rect(Rect2(36,67,180,374),Color("111923"))
		halo(Vector2(125,215),ICE,120,.11)
		divider(Vector2(130,390),64)
		divider(Vector2(328,160),70)
		draw_line(Vector2(221,153),Vector2(221,437),BRASS)
		equipped_preview()
		label(Vector2(437,88),"Relic Vault",26,CREAM,true)
		for s in [-1,1]: divider(Vector2(437+172*s,88),60)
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
			if not r: draw_rect(Rect2(p,Vector2(354,45)),Color(INK,.44))
			if inspected==i or active:
				draw_rect(Rect2(p,Vector2(354,45)),Color(tint,.08))
				draw_rect(Rect2(p,Vector2(354,45)),Color(tint,.78),false,1.)
			if slot in [0,2]:
				emblem(p+Vector2(232,22),22,i if slot==0 else i+12)
			draw_rect(Rect2(p,Vector2(3,45)),tint)
			gear_icon(p+Vector2(25,21),slot,i,1.08)
			label(p+Vector2(122,13),Gear.NAMES[slot][i]+("  +"+str(r) if r else ""),14,tint)
			var skill = ""
			if slot==0: skill = Gear.SKILLS[i]
			if slot==2: skill = Gear.SUPERS[i]
			label(p+Vector2(126,32),skill+"   "+gear.stats(slot,i),12,CREAM if r else Color.LIGHT_SLATE_GRAY)
			label(p+Vector2(295,13),Gear.RARITY[tier],12,tint)
			label(p+Vector2(295,31),("Active" if active else "Equip") if r else "Locked",13,CREAM if r else Color.LIGHT_SLATE_GRAY)
		var tip = "Chests and guardians favor rare finds. Duplicates raise rank."
		if slot in [0,2]:
			tip = "Tap an item to see its ability. Unlocked items equip on tap."
			if inspected>=0:
				tip = (Gear.SKILLS[inspected]+"  ·  "+Gear.SKILL_TEXT[inspected] if slot==0
					else Gear.SUPERS[inspected]+"  ·  "+Gear.SUPER_TEXT[inspected])
		label(Vector2(437,463),tip,14,GOLD if inspected>=0 else CREAM)
		return
	var can_return = screen=="pause" and home_requested.has_connections()
	var height = 416 if can_return else 369
	panel(Rect2(216,79,528,height),Color("10131d"))
	draw_rect(Rect2(224,87,512,89),Color("171e29"))
	var paused = screen=="pause"
	var won = screen=="won"
	var accent = GOLD if paused else (ICE if won else Color("f49e78"))
	halo(Vector2(480,116),accent,118,.13)
	var crest = Vector2(480,78)
	seal(crest,33,0)
	divider(Vector2(480,165),170)
	label(Vector2(480,135),world.location if paused else ("First Light" if won else "Fallen"),29,CREAM,true)
	if paused:
		label(Vector2(480,192),"Perfect Guard",18,GOLD,true)
		label(Vector2(480,217),"Tap a skill just before a hit to recover 35% of its cooldown.",15)
		for i in 2:
			var origin = Vector2(277+211*i,260)
			var id = gear.equipped[i*2]
			seal(origin,26,5)
			emblem(origin,26,id if not i else id+12)
			var ability = Gear.SUPERS[id] if i else Gear.SKILLS[id]
			label(origin+Vector2(105,-8),ability,16,CREAM,true)
			label(origin+Vector2(105,12),"Cape  ·  L" if i else "Weapon  ·  K",13,GOLD)
	else:
		var lines = ["Level %d    ·    %d foes slain" % [level,gear.kills],"Your relics are safe.",news]
		if won:
			lines = ["One by one, the windows of Aurelis kindle.","Far across the water, a fourth mirror answers.","Begin a new cycle or linger in the city."]
		for i in 3: label(Vector2(480,200+i*34),lines[i],16)
	divider(Vector2(480,297),112)
	panel(Rect2(354,310,252,55),Color("51402c"))
	label(Vector2(480,337),"Resume" if paused else ("Next Cycle" if won else ("Revive" if world.lit else "Try Again")),20,CREAM,true)
	label(Vector2(480,398),("Sound off" if gear.muted else "Sound on") if paused else ("Keep exploring" if won else "Equip Relics"),17,GOLD)
	if can_return:
		panel(Rect2(354,426,252,48),NAVY)
		label(Vector2(480,450),"Home",18,CREAM,true)
