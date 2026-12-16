extends "res://battle.gd"

const Breezes = preload("res://breezes.gd")
const HEADLAND = preload("res://art/headland.png")
const HOUSES = preload("res://art/rillhouses.png")
const RILL_CHART = preload("res://art/rillhaven_chart.png")
const COAST_CHART = preload("res://art/strand_chart.png")
const CIVIC = preload("res://art/civic.png")
const RELIEF = preload("res://art/relief.png")
var scenery = {}
var plumage = preload("res://plumage.gd").new()
var courtyard = preload("res://courtyard.gd").new()
var facets = {}
const HARVEST = preload("res://art/harvest.png")
const GROVE = preload("res://art/grove.png")
const Startup = preload("res://startup.gd")
const LIGHT_FIELDS = [preload("res://art/reach_light.png"),preload("res://art/vault_light.png"),preload("res://art/sunmeads_light.png"),preload("res://art/aurelis_light.png"),preload("res://art/strand_light.png"),preload("res://art/rillhaven_light.png")]
var ui_offset = Vector2.ZERO
var drawing_ui = false
var loaded_area = -1
var lamplight = preload("res://lamplight.gd").new()
var stage3d = preload("res://cast.gd").new()
var cover = preload("res://occlusion.gd").new()
var knight_tile: Rect2
var landscape
var vault
var magic = preload("res://magic.gd").new()
var falloff = GradientTexture2D.new()
const CONTROLS = preload("res://art/controls.png")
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
	facets = preload("res://facets.gd").build(world.atlas,[HARVEST.get_size(),HEADLAND.get_size(),CIVIC.get_size(),HOUSES.get_size()])
	grove = data.grove
	sound.bank = data.bank
	sound.songs = data.songs
	landscape = data.landscape
	landscape.finish()

func _ready():
	if frames==null:
		var data = Startup.new()
		if not data.prepare():
			push_error("Cannot prepare the arena")
			return
		install(data)
	grove.chests.upload()
	super()
	material = ShaderMaterial.new()
	material.shader = preload("res://art/actors.gdshader")
	cover.install(self)
	material.set_shader_parameter(&"magic_texel",Vector2.ONE/magic.SHEET.get_size())
	material.set_shader_parameter("grove_sheet",GROVE)
	material.set_shader_parameter("relief_sheet",RELIEF)
	material.set_shader_parameter("houses",HOUSES)
	material.set_shader_parameter("civic",CIVIC)
	material.set_shader_parameter("headland",HEADLAND)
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
	lamplight.build(self)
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
		vault = load(["","res://art/vault.png","res://art/sunmeads.png","res://art/aurelis.png","res://art/strand.png","res://art/rillhaven.png"][area])
	var span = vault.get_size() if vault else landscape.span
	ground.queue_redraw()
	var spans = PackedVector4Array()
	for bridge in world.data.bridges:
		var width = bridge[1]-bridge[0]
		spans.append(Vector4(bridge[0],bridge[2],width,roundf(width/150.)))
	ground.material.set_shader_parameter("span_count",spans.size())
	spans.resize(5)
	ground.material.set_shader_parameter("spans",spans)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("light_field",LIGHT_FIELDS[area])
		shader.set_shader_parameter("map_origin",world.ORIGIN)
		shader.set_shader_parameter("map_span",span)
		shader.set_shader_parameter("clerestory",preload("res://art/clerestory.png"))
		shader.set_shader_parameter("sky_row",float(area))
		shader.set_shader_parameter("vault_night",area==1)
		shader.set_shader_parameter("coast",area==world.PROLOGUE)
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

const Tuft = preload("res://grove.gd").Tuft
var meter = preload("res://frame_meter.gd").new()

func _exit_tree():
	meter.disable()

func _process(elapsed):
	meter.configure(self,gear.meter_mode if screen=="" and not on_title else 0)
	if meter.mode: meter.start()
	super(elapsed)
	if screen in ["door","inside"]: return
	if screen=="": doors.update(self)
	if meter.mode==2: meter.mark(meter.SIM)
	if potions.hud.opened: return
	if area==world.PROLOGUE and screen=="":
		if started: arrival = 0.
		strand.fly(self,minf(elapsed,.05))
	if area in [0,world.CITY,world.RILL] and started: arrival = 0.
	var show = area==world.CITY and arrival>1.08 and screen=="" and not gear.reduced_motion
	if show:
		var facade = world.PLANE*Vector2(world.data.minster[0],world.data.minster[1])
		var sweep = smoothstep(.95,3.98,arrival)
		var pixels = get_viewport().get_screen_transform().get_scale()
		var frame = facade-Vector2(517.+sweep*233.,438.+sweep*542.)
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
	if meter.mode and (screen!="" or on_title): meter.disable()
	var timing = meter.mode==2
	if timing: meter.stamp = Time.get_ticks_usec()
	stage3d.begin_list()
	ground.visible = screen!="inside"
	if screen=="inside":
		drawing_ui = true
		ui_offset = camera
		draw_at(Vector2.ZERO)
		doors.draw_room(self)
		doors.curtain(self)
		stage3d.finish_list()
		drawing_ui = false
		ui_offset = Vector2.ZERO
		draw_at(Vector2.ZERO)
		return
	if loaded_area!=area: update_map()
	var view = Rect2(camera-extra,get_viewport_rect().size)
	var gate = world.pass_at if area==world.MEADOW else world.data.exit
	lamplight.gather(self,view)
	var gate_lit = world.unlocked and area!=world.MEADOW and view.grow(185.).has_point(gate)
	var threshold = Vector3(.55,.32,1.) if area==1 else (Vector3(1.,.51,.19) if area==world.CITY else Vector3(.19,.73,.83))
	for shader in [ground.material,material]:
		shader.set_shader_parameter("wind_light",not gear.reduced_motion)
		shader.set_shader_parameter("fixture_count",lamplight.count)
		if lamplight.count:
			shader.set_shader_parameter("fixtures",lamplight.lamps)
			shader.set_shader_parameter("tints",lamplight.hues)
		shader.set_shader_parameter("gate",Vector3(gate.x,gate.y,float(gate_lit)))
		shader.set_shader_parameter("threshold_hue",threshold)
	material.set_shader_parameter("origin",position)
	material.set_shader_parameter("eye",view.get_center())
	material.set_shader_parameter("hero_at",hero)
	material.set_shader_parameter("time_of_day",clock)
	material.set_shader_parameter("dungeon",float(area==1))
	material.set_shader_parameter("flare_at",flash_at)
	ground.material.set_shader_parameter("flare_at",flash_at)
	ground.material.set_shader_parameter("origin",position)
	ground.material.set_shader_parameter("phase",clock)
	ground.material.set_shader_parameter("full_detail",gear.detail)
	for shader in [ground.material,material]:
		shader.set_shader_parameter("pulse",pulse)
		shader.set_shader_parameter("flare_color",Vector3(flash_color.r,flash_color.g,flash_color.b))
	tracks.draw(self,view,gear.reduced_motion)
	if gear.detail: shoal.draw(self,view)
	Breezes.clearing(self,view)
	grove.crossings(self,view)
	if area==world.PROLOGUE:
		strand.marker(self)
		if strand.bird.is_finite(): strand.herald.shadow(self,strand.bird,strand.heading)
	elif area==world.RILL: world.CiderRoad.marker(self)
	if timing: meter.mark(meter.GROUND)
	var actor_view: Rect2 = view.grow(160.)
	var actors := []
	for mob: Dictionary in mobs:
		if actor_view.has_point(mob.p): actors.append(mob)
	magic.ground_pass(self,actors,view)
	lamplight.index_lights(view,magic,material,ground.material)
	if timing: meter.mark(meter.FX)
	for m in actors:
		if m.k>=0: monster(m,true)
	if timing: meter.mark(meter.FIGURES)
	if gear.detail: fauna.gather(self,actors,view)
	courtyard.gather(self,actors,view)
	roosts.gather(self,actors,view)
	if area==world.PROLOGUE: strand.gather(self,actors,view)
	if gear.detail: litter.gather(self,actors,view)
	if timing: meter.mark(meter.LIFE)
	if not started: feet.reset(hero,face)
	var held = current_pose(gear.equipped[0])
	draw_hero(true,held,actors)
	if timing: meter.mark(meter.FIGURES)
	for m in mobs:
		if m.has("species") and m.wind>0.:
			Bestiary.warning(self,m)
			continue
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
	for f in magic.secondary:
		if f.kind=="rootburst":
			var age = 1.-f.t/f.life
			var growth = smoothstep(0.,.24,age)*(1.-smoothstep(.54,1.,age))
			if growth>.05:
				for i in 3:
					var root = f.p+Vector2.from_angle(f.extra+i*TAU/3.)*19.
					magic.queue(actors,"briar",root,0.,f.extra+i,Vector2.ONE*growth,0.,1.-age*age)
		elif f.kind=="upwelling":
			Bestiary.pool(self,f.p,1.-f.t/f.life)
		elif f.kind=="ashes":
			var species = f.extra[2] if f.extra.size()>2 else -1
			var tile = stage3d.creature(self,f.extra[0],f.extra[1],clock,"recoil",1.-f.t/f.life,
					Patrol.SCALE[f.extra[0]],null,species)
			var a = f.t/f.life
			var at = f.p-Vector2(0,26*(1-a))
			cast_piece(tile,at,Color(.52,.34,.27,a*.68),1.,(1-a)*.49)
			for j in 17:
				var q = at+Vector2(21*sin(j*4.+a),-fmod(j*23.+(1-a)*50,87))
				draw_rect(Rect2(q,Vector2(2,3)),Color(GOLD,a))
	actors.append({"p":hero,"k":-1})
	for d in drops: gather_drop(d,actors)
	for key in chest_openings:
		var reveal = chest_openings[key]
		if reveal.t>=grove.chests.CLEAR_LIP: gather_drop(reveal,actors)
	potions.gather(self,actors,view.grow(110.))
	if timing: meter.mark(meter.FX)
	actors = grove.ordered(world,actors,view,gear.detail)
	var occupied = []
	cover.begin(self,view.get_center())
	if timing: meter.mark(meter.ORDER)
	# Adjacent tufts keep painter order and the original local transform.
	# Share the sheet, meter sample and transform reset until a layer cuts in.
	var sheet: Texture2D = HARVEST if area==world.MEADOW else GROVE
	var grass_run := 0
	var ribbon_run := false
	var ribbon_pose := Transform2D.IDENTITY
	var wave: Vector4 = magic.wave
	var insects_on: bool = gear.detail and not gear.reduced_motion
	for m: Dictionary in actors:
		# A crest can wrap behind an actor. Keep the sort intact, sharing
		# a transform only until another layer interrupts the sweep.
		if ribbon_run and m.k!=-3:
			draw_set_transform(Vector2.ZERO)
			ribbon_run = false
		var tuft: Tuft = m.get(&"tuft")
		if tuft:
			if not tuft.draw_wind(self,sheet,hero,clock,area,wave,insects_on,m):
				grove.active_grass(self,m,m.p,m.p-hero,clock)
			grass_run+=1
			continue
		if grass_run:
			draw_set_transform(Vector2.ZERO)
			if timing:
				meter.grass+=grass_run
				meter.mark(meter.GRASS)
			grass_run=0
		if m.k==-1:
			draw_hero(false,held,actors)
			cover.layers += 1
		elif m.k==-12: roosts.paint(self,m,plumage)
		elif m.k==-13: courtyard.paint(self,m)
		elif m.k==-14: roosts.branch(self,m.b)
		elif m.k==-10: fauna.paint(self,m)
		elif m.k==-11: litter.paint(self,m)
		elif m.k==-9:
			draw_drop(m.drop)
			# Labels share the item's depth so walls and foliage can cover them.
			drop_banner(m.drop,occupied)
		elif m.k==-15: potions.paint(self,m.bottle)
		elif m.k==-8:
			cast_piece(knight_tile,hero+Vector2.DOWN*wading.depth,m.tint)
			cover.layers += 1
		elif m.k==-2: magic.paint(self,m)
		elif m.k==-3:
			if not ribbon_run or ribbon_pose!=m.pose:
				ribbon_pose = m.pose
				draw_set_transform_matrix(ribbon_pose)
				ribbon_run = true
			draw_texture_rect_region(magic.SHEET,m.dst,m.src,Color(Color.WHITE,m.opacity))
		elif m.k==-5: magic.contact(self,m.effect)
		elif m.k==-7: magic.blade_trail(self,m)
		elif m.k==-6:
			draw_polyline(m.path,Color(magic.GALE,.39*m.fade),7.)
			draw_polyline(m.path,Color(Color.WHITE,m.fade),2.)
		elif m.k==-4:
			grove.paint(self,m,cover.layers>0)
			if m.name in doors.KINDS: doors.lamp(self,m.p)
		else:
			paint_monster(m)
			cover.fighter(m)
		if timing:
			match m.k:
				-4: meter.mark(meter.PROPS)
				-10,-11,-12,-13,-14: meter.mark(meter.LIFE)
				-1,-8,0,1,2,3: meter.mark(meter.FIGURES)
				_: meter.mark(meter.FX)
	if grass_run:
		draw_set_transform(Vector2.ZERO)
		if timing:
			meter.grass+=grass_run
			meter.mark(meter.GRASS)
	if ribbon_run: draw_set_transform(Vector2.ZERO)
	cover.finish(self)
	if gear.detail: grove.insects.airborne(self)
	# The active pose is shared with the river reflection. The shader
	# clips it to shallow water and breaks it up with the current.
	ground.material.set_shader_parameter("actor_sheet",stage3d.get_texture())
	ground.material.set_shader_parameter("actor_pivot",knight_tile.position+stage3d.PIVOT)
	ground.material.set_shader_parameter("actor_at",hero)
	# The river shader clips both wake and foot rings against the bank.
	var flow = Vector2.ZERO if gear.reduced_motion else wading.flow
	ground.material.set_shader_parameter("wade",Vector3(flow.x,flow.y,wading.depth))
	if timing: meter.mark(meter.GROUND)
	for f in magic.sparks:
		magic.contact(self,f)
	if area==world.PROLOGUE and strand.bird.is_finite():
		strand.herald.paint(self,strand.bird,strand.heading,strand.flourish)
	for f in magic.labels:
		if not f.has(&"width"): f.width = font.get_string_size(f.extra,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
		label(f.p,f.extra,18,Color(f.c,minf(1.,2.*f.t/f.life)),false,f.width)
	if timing: meter.mark(meter.FX)
	if gear.detail and not gear.reduced_motion: ambience()
	if gear.detail: preload("res://birds.gd").flight(self,view)
	if timing: meter.mark(meter.LIFE)
	drawing_ui = true
	ui_offset = camera
	draw_at(Vector2.ZERO)
	if screen!="pause" and (not overlooking or screen!=""): hud()
	if screen=="door": pass
	elif screen: menu()
	elif doors.near and notice<=0. and arrival<=0. and not potions.hud.opened: doors.prompt(self)
	elif area==world.PROLOGUE or (area==world.RILL and arrival>0.):
		var first = area==world.RILL
		if arrival>0.:
			var alpha = smoothstep(0.,.61,arrival)*(1.-smoothstep(3.35,3.8,arrival))
			draw_at(Vector2(480,top_left.y+130))
			var shape = PackedVector2Array([Vector2(-218,0),Vector2(-176,-45),Vector2(176,-45),Vector2(218,0),Vector2(176,45),Vector2(-176,45),Vector2(-218,0)])
			draw_colored_polygon(shape,Color(INK,alpha*.8))
			draw_polyline(shape,Color(GOLD,alpha),1.5,true)
			label(Vector2(0,-29),"C H A P T E R   I I" if first else "C H A P T E R   I",11,Color(GOLD,alpha))
			label(Vector2(0,-3),"Rillhaven" if first else "Starfall Strand",28,Color(CREAM,alpha),true)
			label(Vector2(0,25),"Three bridges. A silent bell. A river rising." if first else "Follow the swallow. Rekindle the beacon.",15,Color(GOLD,alpha))
		else: strand.ribbon(self)
	elif arrival>0. and area==0:
		var alpha = smoothstep(0.,.61,arrival)*(1.-smoothstep(3.35,3.8,arrival))
		draw_rect(Rect2(264,78,432,86),Color(INK,alpha*.8))
		label(Vector2(480,94),"C H A P T E R   I I I",11,Color(GOLD,alpha))
		label(Vector2(480,119),"The Dawnwild",27,Color(CREAM,alpha),true)
		label(Vector2(480,146),"Two shrines guard the road to the Briar King.",15,Color(GOLD,alpha))
	elif arrival>0. and area==world.CITY and not gear.reduced_motion: arrival_view()
	elif arrival>0.:
		var fade = smoothstep(0.,.9,arrival)*(1.-smoothstep(3.,3.8,arrival))
		if not gear.reduced_motion: draw_rect(Rect2(-extra,get_viewport_rect().size),Color(.99,.88,.62,smoothstep(3.,3.8,arrival)))
		draw_rect(Rect2(255,97,450,78),Color(INK,fade*.67))
		label(Vector2(480,122),"Aurelis" if area==world.CITY else "The Sunmeads",30,Color(CREAM,fade),true)
		label(Vector2(480,155),"Wake the three mirrors to summon the Sun Regent" if area==world.CITY else "Follow the river to Saffron Pass",15,Color(GOLD,fade))
	if screen=="": potions.hud.overlay(self)
	stage3d.finish_list()
	if timing: meter.mark(meter.HUD)
	if meter.mode and not potions.hud.opened and not overlooking: meter.draw(self)
	if doors.fade>0.:
		draw_at(Vector2.ZERO)
		doors.curtain(self)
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

func sun_plane(feet):
	return Transform2D(Vector2.RIGHT,-world.SUN_CAST,feet)

func shadow_plane(feet: Vector2) -> Transform2D:
	# A local light casts an additional silhouette. Keep the primary
	# shadow aligned with the scenery in tools/shadows.py.
	var light = world.SUN_CAST
	# Project away from each light on the floor plane. A light directly
	# overhead shortens the silhouette without flipping its direction.
	var local: Vector3 = lamplight.influence(feet)
	var cast := Vector2(local.x,local.y)
	var weight := local.z
	if pulse>0.:
		var from_fire: Vector2 = feet-flash_at
		var length := from_fire.length()
		var flash: float = pulse*maxf(0.,1.-length/215.)
		cast += from_fire/maxf(49.,length)*flash*.76
		weight += flash
	if world.unlocked and area!=world.MEADOW:
		var offset = feet-world.data.exit
		var strength = .87*(1.-smoothstep(19.,172.,offset.length()))
		cast += offset/maxf(offset.length(),64.)*strength
		weight += strength
	for i in magic.count:
		var lamp: Vector4 = magic.lamps[i]
		var offset := feet-Vector2(lamp.x,lamp.y)
		var dist_sq := offset.x*offset.x+offset.y*offset.y*2.4025
		var falloff := 1.-dist_sq*lamp.z*lamp.z
		if falloff<=0.: continue
		var strength: float = magic.hues[i].w*falloff*falloff*1.6
		cast += offset/maxf(sqrt(dist_sq),24.+lamp.w)*strength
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
	if m.get("variant",false) and m.slow<=0.:
		col *= [Color(1.18,1.04,.81),Color(1.22,.93,1.27),Color(.82,.93,1.33)][k]
	if area==1 and k==3: col *= Color(1.08,.93,1.04)
	if area==world.CITY and k==3: col *= Color(1.08,1.02,.94)
	var species = m.get("species",-1)
	if species==Bestiary.ABBESS: lift = 9.+4.*sin(t*2.7)
	var point = m.p-Vector2(0,lift)
	if m.wind>0 or m.recover>0:
		state = "strike"
		var wind = maxf(0.,m.wind)/m.get("warning_time",.74 if k==3 else .51)
		var recovery = maxf(m.recover/(.29 if k==3 else .22),0.)
		u = .625*(1.-wind) if m.wind>0 else 1.-.375*recovery
		point += Vector2.from_angle(facing)*(12.*smoothstep(.31,.625,u)*(1.-smoothstep(.625,1.,u))-sin(wind*PI)*8.)
		if species==Bestiary.ABBESS:
			col *= Color(.78,1.+.11*(1.-wind),1.24)
		else:
			col *= Color(1.+.62*(1.-wind),1.,.96)
	var flinch = clampf(m.flash/.125,0.,1.)
	col += Color(.76,.59,.42,0)*pow(flinch,3)
	if flinch>0.:
		if m.wind<=0. and m.recover<=0.:
			state = "recoil"
			u = 1.-flinch
		point += m.reaction*sin(flinch*PI)*(4. if k==3 else 8.)
	# Shadow and body share the exact same animated pose and hit flash.
	m.portrait = stage3d.creature(self,k,facing,t,state,u,z,m.patrol,species)
	m.draw_point = point
	m.draw_color = col
	if shadow_pass:
		shadow(m.p,[19,22,22,37][k])
		cast_silhouette(m.portrait,m.p,point,.35 if k!=1 else .24)
	else: paint_monster(m)

func paint_monster(m: Dictionary):
	var point: Vector2 = m.draw_point
	var k: int = m.k
	if k==3 and area==world.CITY:
		var t: float = clock+m.seed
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
	cast_piece(m.portrait,point,m.draw_color)
	if m.hp<m.max and k!=3:
		var z = Patrol.SCALE[k]
		var species = m.get("species",-1)
		var height = [99.,90.,111.][species] if species>=0 else [87.,64.,98.][k]
		var p = point+Vector2(-20,-height*z-7)
		draw_rect(Rect2(p-Vector2.ONE,Vector2(42,5)),INK)
		draw_rect(Rect2(p,Vector2(40*float(m.hp)/m.max,3)),RED)

func gather_drop(d,actors):
	var height = drop_height(d)
	var near_floor = 1.-smoothstep(20.,95.,height)
	shadow(d.p,clampf(15.-height*.11,5.,14.))
	draw_at(d.p,0.,Vector2(1.,.38))
	halo(Vector2.ZERO,Gear.COLORS[d.tier],28.+5.*d.tier,(.13+.095*d.tier)*near_floor)
	draw_at(Vector2.ZERO)
	actors.append({"k":-9,"p":d.p,"drop":d})

# All parts of the shower share the item's depth entry. Even a tall
# streak disappears behind the same branches and walls as its source.
func drop_glint(p,r,col,alpha):
	if r<.6 or alpha<.03: return
	p = p.round()
	var arm = Vector2.RIGHT*roundf(r)
	var spine = Vector2.UP*roundf(r*1.52)
	draw_line(p-spine,p+spine,Color(col,alpha),1.)
	draw_line(p-arm,p+arm,Color(col,alpha),1.)
	if r>=2.:
		diamond(p,r*.58,Color(col,alpha))
		draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),Color("fffbe4",alpha))

func drop_ray(d,point,col,age):
	if gear.reduced_motion: return
	var fall = smoothstep(.54,.91,d.t/d.fall)
	var fade = fall*(1.-smoothstep(.013,.18+.034*d.tier,age))
	if fade<.01: return
	var strength = fade*(.56+.14*d.tier)
	var length = (76.+39.*d.tier)*(.44+.56*fall)
	var width = 5.+2.6*d.tier
	var base = point.lerp(drop_floor(d,d.fall),smoothstep(-.05,0.,age))
	var crown = base+Vector2.UP*length
	var warm = col.lerp(Color.WHITE,.78)
	# A narrow white cut in a translucent, faceted shaft of light.
	for layer in 3:
		var half_width = maxf(.77,width*[1.,.34,.105][layer])
		var edge = Vector2.RIGHT*half_width
		var tint = warm if layer==2 else col
		var high = Color(tint,0.)
		var low = Color(tint,strength*[.34,.67,1.][layer])
		var outline = PackedVector2Array([base-edge,base+edge,crown+edge*1.45,crown-edge*1.45])
		draw_polygon(outline,PackedColorArray([low,low,high,high]))
	for i in d.tier*2:
		var side = -1. if i%2 else 1.
		var t = fposmod(d.t*3.1+i*.38,1.)
		var q = base+Vector2(side*(width+i*1.6),-length*(1.-t))
		draw_line(q,q+Vector2.UP*(9.+i*2.),Color(col,t*strength),1.)
		drop_glint(q,3.8*t,col,strength)
	drop_glint(base,4.+2.2*d.tier,warm,strength)

func drop_impact(d,col,age):
	var t = age/(.31+.041*d.tier)
	if t<0. or t>=1.: return
	var fade = 1.-smoothstep(.06,1.,t)
	var reach = 25.+11.*d.tier
	if gear.reduced_motion: reach *= .62
	var contact = drop_floor(d,d.fall)
	var wet = world.wet(contact)
	var stone = Color("98e7ff") if wet else Color("af8a65")
	var count = 6+3*d.tier
	draw_at(contact,0.,Vector2(1.,.4))
	halo(Vector2.ZERO,col,reach*(.62+sqrt(t)),.81*fade*fade)
	if gear.reduced_motion:
		draw_at(Vector2.ZERO)
		return
	# Broken arcs of reflected light expand across the contact plane.
	var reflected = Color(stone if wet else col.lerp(CREAM,.63),.88*fade)
	for j in 3:
		var start = j*TAU/3.+t*.4
		draw_arc(Vector2.ZERO,reach*(.15+sqrt(t)),start,start+1.86,15,reflected,2.)
	draw_at(Vector2.ZERO)
	# A low fan skims the paving. Flecks follow separate ballistic
	# paths, with the brightest fragments leaving a short hot trail.
	for i in count:
		var axis = Vector2.from_angle(i*2.4+d.item*.81)
		var drift = axis*Vector2(1.,.41)*reach*(.82+.24*sin(i*7.7))
		var spark = i%3!=1
		var tint = col if spark else stone
		var land = contact+drift*t
		var lift = reach*(1.+1.8*absf(sin(i*3.71)))
		var height = t*(1.-t)*lift
		var head = land+Vector2.UP*height
		var tail = head-(drift+Vector2.UP*lift*(1.-2.*t))*minf(t,.11)*fade
		draw_line(tail,head,Color(tint,fade),2.)
		draw_rect(Rect2(head.round(),Vector2(2,2)),Color(CREAM if spark else stone,fade))
		if t<.58:
			var u = t/.58
			var root = contact+drift*u*u
			var edge = contact+drift*sqrt(u)
			draw_line(root,edge,Color(tint,.42*(1.-u)),4.)
			draw_line(root,edge,Color(CREAM,1.-u),1.)
	if t<.48:
		var span = Vector2.RIGHT*reach*(.44+sqrt(t))
		var p = contact+Vector2.UP*3.
		draw_line(p-span,p+span,Color(col,.88*(1.-t/.48)),2.)

# Sample the same flight curve backwards. No frame history or per-frame
# random offsets, even when the item and recipient are moving together.
func drop_trail(d,point,col):
	if gear.reduced_motion: return
	var returning = d.t>d.pickup
	if not returning and d.t>=d.fall: return
	var length = minf(.14,d.t-d.pickup) if returning else minf(.115,d.t)
	var strength = smoothstep(0.,.09,length)
	if not returning: strength *= 1.-smoothstep(.85,1.,d.t/d.fall)
	if strength<.03: return
	var head = point
	var pale = col.lerp(CREAM,.68)
	for j in 6:
		var at = d.t-length*((j+1.)/6.)
		var tail = drop_floor(d,at)
		if returning:
			var u = maxf(0.,(at-d.pickup)/d.pull)
			tail = d.landing.lerp(hero,u*u)
		tail.y -= drop_altitude(d,at)
		var taper = (1.-j/6.)*strength
		draw_line(head,tail,Color(col,.38*taper),maxf(1.,(6.+d.tier)*taper))
		draw_line(head,tail,Color(pale,.84*taper),1.6)
		if j%2==1:
			var wing = 7.*sin(at*25.+j)
			drop_glint(tail+Vector2(wing,0),2.+.6*d.tier,pale,.82*taper)
		head = tail

func draw_drop(d):
	var col = Gear.COLORS[d.tier]
	var age = d.t-d.fall
	var u = minf(1.,d.t/d.fall)
	var pickup = smoothstep(0.,d.pull,d.t-d.pickup)
	var point = d.p-Vector2(0,drop_height(d))
	var pulse = .5+.5*sin(age*(6.3+d.tier))
	var shine = .24+.13*d.tier
	var impact = exp(-age*10.) if age>=0. else 0.
	var bright = shine*(.66+.3*pulse+impact)
	var show = smoothstep(0.,.21,d.t)
	var scale_in = lerpf(.36 if d.from_case else .51,1.12,show)
	drop_trail(d,point,col)
	halo(point,INK,34.,.6*show)
	halo(point,col,27.+7.*d.tier,bright*show)
	drop_ray(d,point,col,age)
	drop_impact(d,col,age)
	var resting = .76 if d.slot==0 else .03
	var motion = 0. if gear.reduced_motion else 1.
	var side = signf(d.landing.x-d.origin.x)
	# Roll the actual mesh broadside at the apex. A slight nose-down
	# pitch leads contact, then the weight rocks back around that edge.
	var spin = (1.-smoothstep(.04,.51,u))*side
	var dip = smoothstep(.57,1.,u)
	var rock = (.26+.07*d.tier)*dip*exp(-maxf(age,0.)*10.)*cos(maxf(age,0.)*31.)
	var angle = resting+motion*(side*rock-spin*1.72+sin(age*4.)*.073+side*.37*pickup)
	var roll = motion*(spin*PI*1.31+.25*sin(age*4.)+.24*rock)
	var rect = stage3d.exhibit(self,d.slot,d.item,roll,.56*sin(roll))
	var scale_factor = exhibit_size(d.slot,d.item)*scale_in*(1.-.7*pickup)
	var tint = Color.WHITE+Color(col.r,col.g,col.b,0.)*(bright+.44*pickup)
	cast_piece(rect,point,tint,scale_factor,angle)
	if gear.reduced_motion: return
	var sweep = fposmod(age*1.26+.04,1.)
	if age>=0. and sweep<.74 and pickup<.01:
		var strip = Rect2(rect.position+stage3d.PIVOT+Vector2(-56,60.-155.*sweep),Vector2(112,5./scale_factor))
		draw_at(point,angle,Vector2.ONE*scale_factor)
		var dest = Rect2(strip.position-rect.position-stage3d.PIVOT,strip.size)
		draw_texture_rect_region(stage3d.get_texture(),dest,strip,Color(2.,2.,1.85,shine))
		draw_at(Vector2.ZERO)
	if age<.06: return
	var glow = smoothstep(.06,.27,age)*(1.-pickup)
	for i in 3+d.tier*2:
		var t = fposmod(age*(1.22+.12*d.tier)+i*.381,1.)
		var phase = i*1.77+age*(1.42+.32*d.tier)*motion+d.item*.47
		var q = point+Vector2(cos(phase)*(15.+3.*d.tier),18.-37.*t+sin(phase)*5.)
		var radius = sin(PI*t)*(1.92+.84*d.tier)
		if radius>3.1: halo(q,col,radius*2.7,.45*glow)
		drop_glint(q,radius,col.lerp(CREAM,.34),glow*sin(PI*t))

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
	if d.tier<2 and not d.from_case: return
	var fade = smoothstep(.015,.16,d.t-d.fall)*(1.-smoothstep(-.13,0.,d.t-d.pickup))
	if fade<=0.: return
	var name_text = gear.item_name(d.slot,d.item)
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
	var primary = sun_plane(anchor)
	var secondary = shadow_plane(anchor)
	var offset = Transform2D(0.,point-anchor)
	var bounds = Rect2(-stage3d.PIVOT,rect.size)
	draw_set_transform_matrix(primary*offset)
	draw_texture_rect_region(stage3d.get_texture(),bounds,rect,cast_ink(opacity))
	var separation = secondary.y.distance_to(primary.y)
	if separation>.01:
		draw_set_transform_matrix(secondary*offset)
		draw_texture_rect_region(stage3d.get_texture(),bounds,rect,Color(0,1,1,opacity*smoothstep(.01,.08,separation)))
	draw_at(Vector2.ZERO)

func draw_hero(shadow_pass,held=null,actors=null):
	if not started: feet.reset(hero,face)
	if not held: held = current_pose(gear.equipped[0])
	var sink = Vector2.DOWN*wading.depth
	var charging = pending and (action or attack_weapon>=4)
	var body: Transform2D
	if shadow_pass or actors==null or charging:
		var state = clip if swing>0 else stride_name()
		var t = progress() if swing>0 else feet.phase
		body = upper_pose(state,t)
	if shadow_pass or actors==null:
		# The upper pose already includes immersion for blade and socket
		# alignment. Shift the whole figure once, including the leg rig.
		var upright = body
		upright.origin -= sink
		material.set_shader_parameter("waterline",wading.depth)
		material.set_shader_parameter("water_time",0. if gear.reduced_motion else clock)
		stage3d.paint.set_shader_parameter("soak",wading.soak/feet.stature)
		knight_tile = stage3d.knight(self,held,upright,face)
	var tint = Color.WHITE.lerp(Color(1.26,1.19,1.11),minf(1.,maxf(invul-.39,0.)*4))
	if shadow_pass:
		var opacity = 1.-smoothstep(0.,19.,wading.depth)
		if opacity>0.:
			shadow(hero,21.*opacity*feet.stature)
			for i in 2: shadow(feet.sole[i],maxf(2.,10.-feet.clearance(i)*.42)*opacity*feet.stature)
			cast_silhouette(knight_tile,hero,hero,.34*opacity)
		# Sort exposed surfaces of the same depth-tested model around
		# intervening actors and props. The shader partitions in floor depth.
		if actors!=null:
			for i in [0,1,3,4]:
				actors.append({"k":-8,"p":hero+Vector2(0,[-38,-15,0,15,38][i]),"tint":Color(tint,.81+.02*i)})
		return
	cast_piece(knight_tile,hero+sink,Color(tint,.85 if actors!=null else 1.))
	if charging:
		var focus = weapon_socket() if attack_weapon>=4 and action!=2 else body*Arms.xy(held.grip)
		magic.charge(self,focus,progress()/CONTACT)
	if invul>.55: halo(hero-Vector2(0,51)*feet.stature,ICE,52.*feet.stature,.37)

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

func ambience():
	var size = get_viewport_rect().size
	if area==world.MEADOW:
		meadow_air(size)
		return
	# Sparse dust between the crowns. Fallen leaves belong to real trees.
	var span = size+Vector2(48,48)
	for i in (54 if area==1 else 40):
		var depth = .79 + .18*(i%4)
		var t = clock+i
		var wind = Vector2(i*173.+clock*27+13*sin(t),i*99.+clock*(8+i%16)+8*sin(i+clock*.61))
		if area==1:
			wind = Vector2(i*173.+clock*7.+18.*sin(.75*t),i*99.-clock*(8+i%16)+5.*sin(1.7*t))
		var p = (wind-camera*depth).posmodv(span)+camera-extra-Vector2(24,24)
		var fade = smoothstep(44.,125.,p.distance_to(hero-Vector2(0,51)))
		var pulse = .5+.5*sin(i+clock*2)
		if area==1 and i%6==0:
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

func label(p,s,size=16,c=CREAM,title=false,width=-1.):
	var ft = TITLE if title else font
	if width<0.: width = ft.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos = (p+Vector2(-width*.5,(ft.get_ascent(size)-ft.get_descent(size))*.5)).round()
	draw_string_outline(ft,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,c.a*.92))
	draw_string(ft,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func panel(rect,c=INK):
	draw_rect(rect.grow(5),Color("070c14b8"))
	draw_rect(rect,c)
	pause_menu.frame_rim(self,rect)

func seal(p,r,k):
	draw_texture_rect_region(SEALS,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),Rect2(160*k,0,160,160))

func emblem(p,r,index,tint=Color.WHITE):
	var origin = Vector2(index%5,int(index/5))*160.
	draw_texture_rect_region(ENAMEL,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),Rect2(origin,Vector2(160,160)),tint)

func divider(p,half):
	for side in [-1,1]:
		draw_line(p+Vector2(side*6,0),p+Vector2(side*half,0),BRASS,1.)
		diamond(p+Vector2(side*half,0),2,GOLD)
	diamond(p,4,GOLD)
	diamond(p,2,INK)

const MENU_Y = 29
const HONEY = Color("ffda91")

var gauge_frame := PackedVector2Array([Vector2(0,0),Vector2(161,0),Vector2(171,19),Vector2(161,38),Vector2(0,38),Vector2(-9,19),Vector2(0,0)])
var gauge_values := Vector3i(-1,-1,-1)
var gauge_health := ""
var gauge_rank := ""
var gauge_width := 0.

func draw_vitals():
	# One small enamel gauge. A gilded point caps the health bar, and a
	# second, finer line tracks progress to the next level.
	# Ease aside for the gate statues at the left edge. Ignore camera shake
	# and keep this passive display anchored when motion is reduced.
	var inset = 0.
	if not gear.reduced_motion:
		for mask in grove.watch_faces:
			var offset = mask-focus_point-top_left-Vector2(28,28)
			inset = maxf(inset,72.*(1.-smoothstep(42.,172.,offset.length())))
	draw_at(top_left+Vector2(26+roundf(inset),9))
	var values = Vector3i(hp,gear.max_hp(),level)
	if values!=gauge_values:
		gauge_values = values
		gauge_health = "%d / %d" % [values.x,values.y]
		gauge_rank = "Lv. %d"%level
		gauge_width = font.get_string_size(gauge_health,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	var fraction = clampf(float(hp)/values.y,0.,1.)
	var warning = fraction<=.25
	var rim = Color("ff977c") if warning else GOLD
	draw_colored_polygon(gauge_frame,Color(pause_menu.BASE,.91))
	draw_polyline(gauge_frame,Color(INK,.78),3.,true)
	draw_polyline(gauge_frame,rim,1.,true)
	pause_menu.left(self,5,11,gauge_rank,15,HONEY)
	label(Vector2(156-gauge_width*.5,11),gauge_health,15,rim if warning else CREAM,false,gauge_width)
	var fill = roundf(152.*fraction)
	draw_rect(Rect2(5,22,152,8),Color("54232e"))
	draw_rect(Rect2(5,22,fill,8),Color("c63746"))
	draw_rect(Rect2(5,22,fill,2),Color("ff8368"))
	for j in range(1,4):
		draw_rect(Rect2(5+j*38,22,1,8),Color(INK,.54))
	draw_rect(Rect2(5,32,152,2),Color("454047"))
	draw_rect(Rect2(5,32,roundf(152*(gear.kills%12)/12.),2),HONEY)
	diamond(Vector2(165,19),3.,rim)
	draw_at(Vector2.ZERO)

# Keep each rim, underpainting and fill in one atlas quad. Crop transparent
# margins so the thumb stick and small controls share a single sheet.
func plate(p,index,radius,opacity=1.):
	var extent = Vector2.ONE*(radius+4.)
	var center = Vector2(index%4,int(index/4))*240.+Vector2(120,120)
	draw_texture_rect_region(CONTROLS,Rect2(p-extent,extent*2.),Rect2(center-extent*2.,extent*4.),Color(Color.WHITE,opacity))

func draw_shortcuts():
	draw_at(top_right+Vector2(0,MENU_Y))
	for x in [798,860,921]:
		plate(Vector2(x,0),4,21)
	pause_menu.icon(self,Vector2(798,0),"Map",CREAM)
	pause_menu.icon(self,Vector2(860,0),"Gear",CREAM)
	for x in [915,924]: draw_rect(Rect2(x,-7,4,14),CREAM)
	if unread:
		draw_circle(Vector2(877,-16),8,RED)
		label(Vector2(877,-16),"!",12)
	draw_at(Vector2.ZERO)

func control_radius(i):
	# Drawing size is independent of the larger thumb targets in battle.gd.
	return RADII[i]-(11. if i==0 else 8.)

func draw_controls():
	var active = stick_id!=-10
	var center = STICK+bottom_left
	var editing = screen=="controls"
	var alpha = 1. if active or editing else .81
	# Scale the large atlas cell without sampling into adjacent plates.
	draw_at(center,0.,Vector2.ONE*(STICK_RADIUS/56.))
	plate(Vector2.ZERO,1,56.,alpha)
	draw_at(center+stick*STICK_TRAVEL,0.,Vector2.ONE*1.5)
	plate(Vector2.ZERO,3 if active else 2,16.,alpha)
	if active and stick.length()>.12:
		var angle = stick.angle()
		draw_arc(Vector2.ZERO,16.,angle-.64,angle+.64,16,INK,3.,true)
		draw_arc(Vector2.ZERO,16.,angle-.64,angle+.64,16,HONEY,1.6,true)
		diamond(stick.normalized()*16.,2.8,CREAM)
	draw_at(Vector2.ZERO)
	var e = gear.equipped
	var held = touches.values()
	var gate = world.data.exit-camera
	for i in 3:
		var p = BUTTONS[i]+bottom_right
		var r = control_radius(i)
		var pressed = held.has(i) or Input.is_key_pressed(KEYS[i])
		# Make room for the gate and its figures at the edge of the view.
		var opacity = 1.
		if not editing and not pressed and area!=world.MEADOW and absf(p.x-gate.x)<212.:
			var distance = p.distance_to(Geometry2D.get_closest_point_to_segment(p,gate,gate-Vector2(0,307)))
			opacity = lerpf(.46,1.,smoothstep(133.,212.,distance))
		plate(p,(8 if pressed else 6)+(0 if i==0 else 1),r,opacity)
		if i==0: weapon_icon(p,e[0],56.)
		else:
			var tint = Color.WHITE if pressed else Color(.88,.86,.81,.82*opacity)
			var kind = 0 if i==1 else 2
			emblem(p,r*1.24,Gear.emblem_index(kind,e[kind]),tint)
		if editing: continue
		if cooldown[i]>0 and delay[i]>0.:
			var recharge = clampf(1.-cooldown[i]/delay[i],0.,1.)
			draw_circle(p,r,Color(INK,.58 if i else .29),true,-1.,true)
			if recharge>.01: draw_arc(p,r,-PI*.5,TAU*recharge-PI*.5,48,GOLD,2.5,true)
			if i:
				if recharge>.01:
					diamond(p+Vector2.from_angle(TAU*recharge-PI*.5)*r,3.,HONEY)
				var seconds = str(ceili(cooldown[i])) if cooldown[i]>=1. else "%.1f"%maxf(.1,cooldown[i])
				label(p,seconds,19)
		if i==guard_button and guard_flash>0.:
			var light = guard_flash/.55
			ring(p,r+4.+(1.-light)*10.,Color(GOLD,light),2.)

	potions.hud.button(self)

func route_caption():
	if world.pinned.is_finite():
		var destination = doors.destination(world.pinned)
		if destination: return destination
	if world.pinned in world.data.caches: return "Treasure"
	if area==world.RILL: return world.CiderRoad.cue(self)
	if world.unlocked: return "Enter the gate"
	var city = area==world.CITY
	var progress = world.lit.size()
	var total = world.data.shrines.size()
	var goal = "Defeat the Regent" if city else "Defeat the king"
	if progress<total:
		goal = ("Mirrors" if city else "Shrines")+"  %d/%d"%[progress,total]
	var gate = world.data.exit-camera
	if Rect2(-extra,get_viewport_rect().size).has_point(gate-Vector2(0,128)):
		return "Gate sealed  ·  "+goal
	return goal

func draw_bearing(p,direction):
	# Keep the compass needle in the HUD. A turn at the water's edge can
	# never be mistaken for permission to step onto a patch of deep water.
	plate(p,5,16)
	var side = direction.orthogonal()*6.
	var tip = p+direction*11.
	var notch = p-direction*4.
	draw_colored_polygon(PackedVector2Array([p+side-direction*8.,tip,notch]),CREAM)
	draw_colored_polygon(PackedVector2Array([p-side-direction*8.,tip,notch]),GOLD)

# Only cache the current caption. The compass and boss health still move
# independently every frame, and the backing follows their presence.
var objective_title := ""
var objective_detail := ""
var title_width := 0.
var detail_width := 0.
var detail_size := 16
var objective_extent := Vector2.ZERO
var objective_frame := PackedVector2Array()

func draw_objective(title,detail="",bearing=Vector2.ZERO,life=-1.):
	# Leave the centre of the playfield clear all the way up to the skyline.
	# At the gate use one short line below the knight's boots.
	var y = 494.+bottom_left.y
	if gate_view>.55:
		if detail!="": title = ""
		y += 29.
	if title!=objective_title:
		objective_title = title
		title_width = TITLE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	if detail!=objective_detail:
		objective_detail = detail
		detail_size = 16
		detail_width = font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,detail_size).x
		while detail_width>395. and detail_size>12:
			detail_size -= 1
			detail_width = font.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,detail_size).x
	var compass = bearing!=Vector2.ZERO
	var half = ceilf(maxf(detail_width,title_width)*.5)+(23. if compass else 0.)
	var two_lines = (title!="" and detail!="") or life>=0.
	var h = 24. if two_lines else 17.
	draw_at(Vector2(480,y))
	if objective_extent!=Vector2(half,h):
		objective_extent = Vector2(half,h)
		objective_frame = PackedVector2Array([Vector2(-half-20.,0),Vector2(-half-8.,-h),Vector2(half+8.,-h),Vector2(half+20.,0),Vector2(half+8.,h),Vector2(-half-8.,h),Vector2(-half-20.,0)])
	draw_colored_polygon(objective_frame,Color(pause_menu.BASE,.91))
	draw_polyline(objective_frame,Color(INK,.78),3.,true)
	draw_polyline(objective_frame,GOLD,1.,true)
	for side in [-1,1]:
		var point = Vector2(side*(half+20.),0)
		diamond(point,3.,INK)
		diamond(point,2.,GOLD)
	if compass: draw_bearing(Vector2(-half+13.,0),bearing)
	var x = 21. if compass else 0.
	if title!="": label(Vector2(x,-9 if two_lines else 0),title,18,CREAM,true,title_width)
	if detail!="": label(Vector2(x,10 if two_lines else 0),detail,detail_size,HONEY,false,detail_width)
	if life>=0.:
		draw_rect(Rect2(-half,7.,half*2.,7.),Color("552631"))
		var fill = roundf(half*2.*clampf(life,0.,1.))
		draw_rect(Rect2(-half,7.,fill,7.),Color("c63746"))
		draw_rect(Rect2(-half,7.,fill,2.),Color("ff8368"))
	draw_at(Vector2.ZERO)

# Navigation is fixed within a region. A new route replaces the packed path,
# including when a marker is tapped without moving the knight.
var compass_origin := Vector2.INF
var compass_path := PackedVector2Array()
var compass_bearing := Vector2.ZERO

func route_bearing():
	if hero.distance_to(world.destination)<=75.: return Vector2.ZERO
	if hero!=compass_origin or not is_same(world.route,compass_path):
		compass_origin = hero
		compass_path = world.route
		compass_bearing = hero.direction_to(world.waypoint(hero,compass_path,9))
	return compass_bearing

func hud():
	if screen!="": return
	draw_vitals()
	draw_shortcuts()
	draw_controls()
	if doors.near and notice<=0. and arrival<=0.: return
	if guardian!=null and guardian.hp>0 and hero.distance_to(guardian.p)<470.:
		var title = "The Sun Regent" if area==world.CITY else ("Hollow King" if area else "Briar King")
		draw_objective(guardian.get("title",title),"",Vector2.ZERO,float(guardian.hp)/guardian.max)
	elif notice>0.:
		draw_objective("",news)
	elif area==world.MEADOW:
		if world.pinned.is_finite(): draw_objective(world.location,route_caption(),route_bearing())
		else: draw_objective(world.location)
	elif area!=world.PROLOGUE:
		var direction = route_bearing()
		if area==world.RILL:
			var hint = world.CiderRoad.hint(self)
			draw_objective(world.location,hint[1],direction)
			if arrival<=0.: strand.highlight(self,hint[0])
		else:
			draw_objective(world.location,route_caption(),direction)

func chart_player():
	var p = world.chart_point(hero)
	var facing = Vector2.from_angle(face)
	var side = facing.orthogonal()
	draw_circle(p,9,INK)
	draw_circle(p,6,ICE)
	draw_colored_polygon(PackedVector2Array([p+facing*15,p+side*6,p-side*6]),INK)
	draw_colored_polygon(PackedVector2Array([p+facing*12,p+side*4,p-side*4]),CREAM)

func chart_treasure(p,opened):
	var trim = BRASS if opened else Color("ffac60")
	draw_rect(Rect2(p-Vector2(9,7),Vector2(18,14)),Color("361f13"))
	draw_rect(Rect2(p-Vector2(7,5),Vector2(14,3)),trim)
	draw_rect(Rect2(p-Vector2(7,0),Vector2(14,5)),trim)
	if opened:
		draw_rect(Rect2(p-Vector2(5,0),Vector2(10,3)),INK)
	else:
		draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),INK)
		diamond(p,2,CREAM)

func overview():
	panel(Rect2(156,21,648,498))
	if area==world.RILL: draw_texture_rect(RILL_CHART,Rect2(160,59,640,420),false)
	elif area==world.PROLOGUE: draw_texture_rect(COAST_CHART,Rect2(160,59,640,420),false)
	else: draw_texture_rect_region(CHARTS,Rect2(160,59,640,420),Rect2(0,area*840,1280,840))
	label(Vector2(480,45),["The Dawnwild","Nightfall Vault","The Sunmeads","Aurelis","Starfall Strand","Rillhaven"][area],23,CREAM,true)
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
	doors.chart(self)
	if area==world.RILL:
		world.CiderRoad.chart(self)
		return
	if area==world.PROLOGUE:
		strand.chart(self)
		return
	var marked = world.pinned!=Vector2.INF
	for p in world.data.caches:
		chart_treasure(world.chart_point(p),p in world.opened)
	for p in world.data.shrines:
		var q = world.chart_point(p)
		diamond(q,9,INK)
		diamond(q,7,ICE if p in world.lit else GOLD)
		diamond(q,3,INK)
		label(q-Vector2(0,19),("Lit" if p in world.lit else ("Mirror" if area==world.CITY else "Shrine")),13)
	var boss = world.chart_point(world.data.exit if world.unlocked else world.data.boss)
	diamond(boss,10,INK)
	diamond(boss,8,RED if area!=world.MEADOW and not world.unlocked else ICE)
	label(boss-Vector2(0,21),"Aurelis" if area==world.MEADOW else ("Gate" if world.unlocked else ("Regent" if area==world.CITY else "King")),14)
	if marked:
		var q = world.chart_point(world.pinned)
		ring(q,13,INK,4)
		ring(q,13,CREAM,2)
	chart_player()
	label(Vector2(240,86),world.location,17,GOLD,true)
	label(Vector2(240,108),world.task(),13,CREAM)
	label(Vector2(231,496),"●  You",14,ICE)
	if area==world.MEADOW:
		label(Vector2(480,496),"Tap the same mill to clear your route" if marked else "Visit a mill or cross Saffron Pass to Aurelis",14)
		return
	var target = "mirror" if area==world.CITY else "shrine"
	var route_tip = "Tap a chest or unlit "+target+" to set a route"
	if world.lit.size()==world.data.shrines.size():
		route_tip = "Tap a chest to set a route" if world.opened.size()<world.data.caches.size() else route_caption()
	elif world.opened.size()==world.data.caches.size():
		route_tip = "Tap an unlit "+target+" to set a route"
	label(Vector2(480,496),"Tap the ring to clear your route" if marked else route_tip,14)
	chart_treasure(Vector2(687,496),false)
	label(Vector2(737,496),"Treasure",14,Color("ffac60"))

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
	var limit = 54. if e[0]==Gear.Weapon.BELL else 76.
	p.x -= signf(reach)*maxf(0.,absf(reach)-limit)
	shadow(p,39)
	cast_piece(stage3d.knight(self,held,Transform2D.IDENTITY,yaw,true),p,Color(1,0,1),z)
	pause_menu.stroke(self,Vector2(126,82),[-62,-4,-66,0,-62,4],GOLD)
	pause_menu.stroke(self,Vector2(126,82),[62,-4,66,0,62,4],GOLD)
	label(Vector2(126,82),"Drag to rotate",14,pause_menu.SOFT)
	label(Vector2(130,405),"Level "+str(level),18,CREAM,true)
	label(Vector2(130,429),str(hp)+" / "+str(gear.max_hp())+" HP",14,GOLD)

func vault_slot(s):
	var p = Vector2(231,177+s*52)
	var i = gear.equipped[s]
	if slot==s:
		draw_rect(Rect2(p,Vector2(187,48)),Color("36332f"))
		draw_rect(Rect2(p,Vector2(3,48)),HONEY)
	else:
		draw_rect(Rect2(p,Vector2(187,48)),Color("192432"))
	gear_icon(p+Vector2(26,24),s,i,1.)
	pause_menu.left(self,p.x+50,p.y+14,gear.item_name(s,i),15,Gear.COLORS[Gear.TIERS[s][i]],false,134)
	pause_menu.left(self,p.x+50,p.y+33,gear.stats(s,i),14,pause_menu.SOFT)

func vault_item(i,first):
	var p = Vector2(442,155+49*(i-first))
	var row = Rect2(p,Vector2(354,46))
	var rank = gear.ranks[slot][i]
	var current = gear.equipped[slot]
	var active = current==i
	var tier = Gear.TIERS[slot][i]
	var tint = Gear.COLORS[tier]
	var muted = pause_menu.SOFT
	draw_rect(row,Color("303530") if active else Color("1b2837") if rank else Color("141e2b"))
	if inspected==i:
		draw_rect(row,Color(tint,.72),false,1.)
	gear_icon(p+Vector2(25,23),slot,i,1.)
	var name_text = gear.item_name(slot,i)+("  +"+str(rank) if rank else "")
	var skill = ""
	if slot==0: skill = Gear.SKILLS[i]
	if slot==2: skill = Gear.SUPERS[i]
	if skill!="": emblem(p+Vector2(236,23),22,Gear.emblem_index(slot,i))
	var width = 168 if skill!="" else 208
	pause_menu.left(self,p.x+51,p.y+13,name_text,15,tint,false,width)
	var stats = gear.stats(slot,i)
	if skill!="": stats = skill+"  ·  "+stats
	pause_menu.left(self,p.x+51,p.y+32,stats,13,CREAM if rank else muted,false,width)
	var state = p+Vector2(307,32)
	label(p+Vector2(307,13),Gear.RARITY[tier],13,tint)
	if active:
		pause_menu.stroke(self,state,[-29,0,-26,3,-20,-4],pause_menu.JADE,2.)
		label(state+Vector2(8,0),"Active",14,pause_menu.JADE)
	elif rank:
		label(state,"Equip",14,CREAM)
	else:
		var lock = state-Vector2(28,0)
		draw_arc(lock,3,PI,TAU,8,muted,1.5,true)
		draw_rect(Rect2(lock-Vector2(4,0),Vector2(8,6)),muted)
		label(state+Vector2(7,0),"Locked",13,muted)

func vault_menu():
	panel(Rect2(28,58,817,424),pause_menu.BASE)
	draw_rect(Rect2(36,67,180,374),Color("111c2a"))
	halo(Vector2(125,215),ICE,120,.11)
	equipped_preview()
	draw_line(Vector2(429,121),Vector2(429,443),pause_menu.RULE)
	label(Vector2(437,87),"Relic Vault",26,CREAM,true)
	for side in [-1,1]: divider(Vector2(437+142*side,87),46)
	label(Vector2(695,89),str(gear.coins)+" gold",15,HONEY)
	label(Vector2(801,91),"×",28)
	label(Vector2(324,134),"Equipped",19,GOLD,true)
	divider(Vector2(324,160),70)
	if slot==0:
		for i in Gear.WEAPON_PAGES.size():
			var p = Vector2(442+i*Gear.TAB_WIDTH,112)
			var box = Rect2(p,Vector2(Gear.TAB_WIDTH-2,37))
			pause_menu.tab_face(self,box,page==i)
			label(box.get_center(),Gear.WEAPON_PAGES[i],16,HONEY if page==i else pause_menu.SOFT)
	else:
		label(Vector2(620,135),"Choose "+Gear.SLOTS[slot],18,GOLD,true)
	for s in Gear.SLOTS.size(): vault_slot(s)
	var first = page*Gear.PAGE_SIZE
	for i in range(first,mini(gear.ranks[slot].size(),first+Gear.PAGE_SIZE)):
		vault_item(i,first)
	# The two chapter weapons have fixed sources outside the random pool.
	if slot==0 and first==Gear.Weapon.POMMEL:
		var vista = Rect2(442,270,354,73)
		draw_texture_rect_region(pause_menu.REGIONS,vista,Rect2(0,136*world.RILL,680,136))
		draw_line(Vector2(442,343),Vector2(796,343),BRASS)
		pause_menu.left(self,458,307,"The Cider Road",18,CREAM,true)
		for j in 2:
			var y = 372+j*39
			var item = first+j
			pause_menu.left(self,448,y,gear.item_name(0,item),15,Gear.COLORS[Gear.TIERS[0][item]])
			diamond(Vector2(594,y),3,GOLD)
			var stop = world.CiderRoad.KEEPER if j==0 else world.CiderRoad.ABBESS
			pause_menu.left(self,614,y,world.CiderRoad.OBJECTIVES[stop],15,pause_menu.SOFT)
	var tip = "Find gear in chests and battles. Duplicates raise its rank."
	if slot==3 and inspected==Gear.MILLRACE:
		tip = "Millrace Boots halve the speed you lose while wading."
	if slot in [0,2]:
		tip = "Tap to equip an item or inspect a locked ability."
		if inspected>=0:
			tip = (Gear.SKILLS[inspected]+"  ·  "+Gear.SKILL_TEXT[inspected] if slot==0
				else Gear.SUPERS[inspected]+"  ·  "+Gear.SUPER_TEXT[inspected])
	label(Vector2(437,463),tip,15,HONEY if inspected>=0 else CREAM)

func menu():
	if screen=="controls":
		touch_editor.draw(self)
		return
	if screen=="pause":
		pause_menu.draw(self)
		return
	draw_rect(Rect2(-extra,get_viewport_rect().size),Color(.02,.025,.09,.68))
	if screen=="map":
		overview()
		return
	if screen=="bag":
		ui_offset += BAG_OFFSET
		draw_at(Vector2.ZERO)
		vault_menu()
		return
	panel(Rect2(216,79,528,369),Color("10131d"))
	draw_rect(Rect2(224,87,512,89),Color("171e29"))
	var horizon = screen=="horizon"
	var won = screen=="won" or horizon
	halo(Vector2(480,116),ICE if won else Color("f49e78"),118,.13)
	seal(Vector2(480,78),33,0)
	divider(Vector2(480,165),170)
	label(Vector2(480,135),"Beyond Highwatch" if horizon else ("First Light" if won else "Fallen"),29,CREAM,true)
	var lines = ["Level %d    ·    %d foes slain" % [level,gear.kills],"Your relics are safe.","Return to the last checkpoint." if world.checkpoint!=world.START else "Return to the start of the area."]
	if horizon:
		lines = ["The Briar King has fallen. The road falls quiet.",
			"%d homes visited    ·    %d gold in your purse"%[gear.visits.size(),gear.coins],
			"Return to the world map to revisit an earlier road."]
	elif won:
		lines = ["One by one, the windows of Aurelis kindle.","Far across the water, a fourth mirror answers.","Begin a new cycle or linger in the city."]
	for i in 3: label(Vector2(480,200+i*34),lines[i],16)
	divider(Vector2(480,297),112)
	var action_label = "World Map" if horizon else "Next Cycle" if won else ("Revive" if world.checkpoint!=world.START else "Try Again")
	pause_menu.button(self,Rect2(354,310,252,55),action_label,true,false)
	pause_menu.button(self,Rect2(354,373,252,50),"Keep exploring" if won else "Equip Relics",false,false)
