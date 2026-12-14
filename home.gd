extends Node2D
# The title owns one Arena instance. Keep it suspended behind the menu so a
# trip home never respawns a camp or changes the player's position.
enum View { LOADING, HOME, OPTIONS, VAULT, PLAY, FAILED, MAPS }
# Turn this off to restore direct Begin Journey / Resume after playtesting.
const MAP_PICKER = true
const REGIONS = preload("res://art/regions.png")
const MAP_NAMES = ["The Dawnwild","Nightfall Vault","The Sunmeads"]
const RESUME = -1
const RETURN_TO_SAVE = -2
const BACK = -3
var start_choice = RESUME
const SCENE = "res://Arena.tscn"
const LOGO = preload("res://art/logotype.png")
const FACE = preload("res://Cinzel.ttf")
const GOLD = Color("e9b568")
const PALE = Color("fff3d4")
const INK = Color("0a1021")
const CENTER = Vector2(480,270)
var gear = preload("res://gear.gd").new()
var music = AudioStreamPlayer.new()
var prologue = AudioStreamPlayer.new()
var cross = 0.
var arena
var lettering: Sprite2D
var sky: Sprite2D
var woods: Sprite2D
var ridge: Sprite2D
var boughs: Sprite2D
var flowers: Sprite2D
var pennants = Node2D.new()
var leaves = Node2D.new()
var gust = 0.
var breath = Vector2.ZERO
var pending = []
var warmed = []
var stage = preload("res://startup.gd").new()
var worker = Thread.new()
var loading_path = ""
var packed_world
var resources_total = 0
var prepared = false
var knight: Sprite2D
var silk: Sprite2D
var view = View.LOADING
var next_view = View.HOME
var returning = false
var clock = 0.
var age = 0.
var reveal = 0.
var progress = 0.
var skip = false
var focus = 0
var pressed = -1
var finger = -1
var fade = 0.
var fading_out = false
var size = Vector2(960,540)
var title = Vector2(252,270)
var motes = []
var halo = GradientTexture2D.new()

func layer(texture, depth, shader=null):
	var sprite = Sprite2D.new()
	sprite.centered = false
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = depth
	if shader:
		sprite.material = ShaderMaterial.new()
		sprite.material.shader = shader
	add_child(sprite)
	return sprite

func _ready():
	gear.restore()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sky = layer(preload("res://art/horizon.png"),-4,preload("res://art/dawn.gdshader"))
	sky.material.set_shader_parameter("clouds",preload("res://art/clouds.png"))
	pennants.z_index = -4
	pennants.draw.connect(draw_pennants)
	add_child(pennants)
	var wind = preload("res://art/grove_wind.gdshader")
	woods = layer(preload("res://art/bluff.png"),-3,wind)
	ridge = layer(woods.texture,-3)
	ridge.material = woods.material
	boughs = layer(preload("res://art/boughs.png"),-3,wind)
	boughs.material.set_shader_parameter("near_layer",true)
	flowers = layer(boughs.texture,-3)
	flowers.material = boughs.material
	for node in [woods,ridge,boughs,flowers]:
		node.region_enabled = true
		node.region_rect = Rect2(0,0,840,720) if node in [woods,boughs] else Rect2(840,0,720,720)
	knight = layer(preload("res://art/sentinel.png"),-2,preload("res://art/sentinel.gdshader"))
	silk = layer(preload("res://art/mantle.png"),-1,preload("res://art/silk.gdshader"))
	leaves.z_index = -1
	leaves.draw.connect(windblown_leaves)
	add_child(leaves)
	lettering = layer(LOGO,-1,preload("res://art/gilding.gdshader"))
	lettering.scale = Vector2(.5,.5)
	lettering.visible = false
	halo.width = 64
	halo.height = 64
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1.,.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.,.17,.52,1.])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.48),Color(1,1,1,.12),Color(1,1,1,0)])
	var rng = RandomNumberGenerator.new()
	rng.seed = 73482
	for i in 117:
		motes.append(Vector4(rng.randf()*1950.,rng.randf()*850.,rng.randf_range(.28,1.),rng.randf()*TAU))
	add_child(music)
	add_child(prologue)
	AudioServer.set_bus_mute(0,gear.muted)
	prologue.stream = preload("res://audio/choir.ogg")
	music.stream = preload("res://audio/home.ogg")
	prologue.bus = &"Score"
	music.bus = &"Score"
	prologue.volume_db = -3.
	prologue.play()
	prologue.stream_paused = gear.muted
	get_viewport().size_changed.connect(layout)
	layout()
	# Give the opening its first frame before the loader starts. Jobs are
	# bounded to avoid a whole pile of texture uploads in a single frame.
	pending = ["res://art/grove.png","res://art/magic.png",
		"res://art/reach_light.png","res://art/vault_light.png","res://art/seals.png"]
	pending.append("res://art/livery.png")
	pending.append("res://art/relief.png")
	resources_total = pending.size()
	animate_scene()

func _exit_tree():
	if worker.is_started(): worker.wait_to_finish()
	if is_instance_valid(arena) and arena.get_parent()==null: arena.free()

func layout():
	var window = get_viewport_rect().size
	scale = Vector2.ONE*maxf(1.,maxf(window.x/1390.,window.y/706.))
	size = window/scale
	position = window*.5-CENTER*scale
	title = Vector2(252.-maxf(0.,size.x-960.)*.22,270.)
	pressed = -1
	queue_redraw()

func poll_stage():
	if not prepared:
		if not worker.is_started():
			if worker.start(stage.prepare,Thread.PRIORITY_LOW)!=OK:
				view = View.FAILED
				return
		elif not worker.is_alive():
			prepared = worker.wait_to_finish()==true
			if not prepared:
				view = View.FAILED
				return
	if loading_path!="":
		match ResourceLoader.load_threaded_get_status(loading_path):
			ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				view = View.FAILED
				return
			ResourceLoader.THREAD_LOAD_LOADED:
				var resource = ResourceLoader.load_threaded_get(loading_path)
				warmed.append(resource)
				loading_path = ""
	if loading_path=="" and pending:
		loading_path = pending.pop_front()
		if ResourceLoader.load_threaded_request(loading_path)!=OK:
			view = View.FAILED

func load_world(dt):
	if arena==null:
		if age<.10: return
		poll_stage()
		if prepared and stage.landscape.images:
			stage.landscape.upload()
		var done = .46*warmed.size()/resources_total
		if prepared:
			done += .18+.30*stage.landscape.textures.size()/stage.landscape.regions.size()
		progress = lerpf(progress,done+.035,1.-exp(-dt*3.2))
		if not prepared or pending or loading_path!="" or stage.landscape.images or view==View.FAILED: return
		# Reuse the joined worker for parsing the scene after its texture
		# dependencies are cached. Only instantiate nodes on the main thread.
		if not packed_world:
			if not worker.is_started():
				if worker.start(ResourceLoader.load.bind(SCENE),Thread.PRIORITY_LOW)!=OK: view = View.FAILED
			elif not worker.is_alive():
				packed_world = worker.wait_to_finish()
				if not packed_world: view = View.FAILED
			return
		arena = packed_world.instantiate()
		arena.install(stage)
		stage = null
		packed_world = null
		arena.top_level = true
		arena.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		arena.on_title = true
		arena.visible = false
		arena.z_index = -10
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		arena.home_requested.connect(back_home)
		return
	if not arena.is_inside_tree():
		add_child(arena)
		warmed.clear()
		gear = arena.gear
	progress = move_toward(progress,1.,dt*.73)
	if skip or gear.reduced_motion:
		progress = 1.
		reveal = 1.
	elif progress>=1.:
		reveal = minf(1.,reveal+dt/1.82)
	if reveal>=1.:
		view = View.HOME
		age = 0.

func update_score(dt):
	if cross>=1. or (view==View.LOADING and reveal<.27): return
	if cross==0.:
		music.volume_db = -70.
		music.play()
		music.stream_paused = gear.muted
	cross = minf(1.,cross+dt*.72)
	prologue.volume_db = -3.+linear_to_db(maxf(.0001,cos(cross*PI*.5)))
	music.volume_db = -3.+linear_to_db(maxf(.0001,sin(cross*PI*.5)))
	if cross==1.: prologue.stop()

func back_home():
	if view in [View.PLAY,View.VAULT]: transition(View.HOME)

func transition(target):
	if fading_out or fade>0.: return
	next_view = target
	fading_out = true
	pressed = -1
	if arena:
		arena.set_process_input(false)
		arena.set_process(false)
		arena.sound.ui("journey" if target==View.PLAY else ("open" if target==View.VAULT else "close"))

func enter_region():
	if start_choice==RESUME:
		if not returning and gear.journey: arena.resume_journey()
	else:
		var profile = gear.campaign if gear.campaign else gear
		var test_run = start_choice>=0 and (start_choice!=0 or not profile.journey.is_empty())
		gear = profile.practice_copy() if test_run else profile
		arena.gear = gear
		if start_choice==RETURN_TO_SAVE:
			arena.resume_journey()
		else:
			arena.area = start_choice
			arena.reset()
			if arena.area==arena.world.MEADOW: arena.arrival = 3.8
			arena.remember_journey()
		arena.unread = false
	start_choice = RESUME
	returning = true
	arena.change_screen("")

func swap_view():
	view = next_view
	focus = 0
	age = 0.
	var in_game = view in [View.PLAY,View.VAULT]
	for node in [sky,pennants,woods,ridge,boughs,flowers,knight,silk,leaves,lettering]: node.visible = not in_game
	arena.visible = in_game
	arena.on_title = view!=View.PLAY
	arena.process_mode = Node.PROCESS_MODE_INHERIT if in_game else Node.PROCESS_MODE_DISABLED
	arena.sound.suspend(gear.muted or view!=View.PLAY)
	music.stream_paused = gear.muted or view==View.PLAY
	if view==View.PLAY:
		enter_region()
	elif view==View.VAULT:
		arena.change_screen("bag")
	else:
		arena.change_screen("pause")
	queue_redraw()

func animate_scene():
	# Settle the camera on the castle while the worker runs, then pull
	# through the foreground trees with zero velocity at both endpoints.
	var u = reveal*reveal*reveal*(10.+reveal*(-15.+6.*reveal))
	var zoom = lerpf(1.30+.1*exp(-age*1.12),1.,u)
	var drift = Vector2(3.*sin(clock*.21),2.*sin(clock*.34))
	var pan = Vector2(625,218).lerp(CENTER,u)+drift
	sky.scale = Vector2.ONE*zoom
	sky.position = CENTER-(pan+Vector2(300,90))*zoom
	sky.material.set_shader_parameter("reveal",u)
	sky.material.set_shader_parameter("time",clock)
	var front_u = smoothstep(.08,.98,reveal)
	var front_zoom = 1.+(1.-front_u)*.34
	var parallax = CENTER*(1.-front_zoom)-drift*1.9
	woods.scale = Vector2.ONE*front_zoom
	woods.position = parallax-Vector2(300,90)*front_zoom-Vector2((1.-front_u)*126.,0.)
	var offset = lerpf(size.x*.5-195.,(size.x-960.)*.16,front_u)
	var front = parallax+Vector2(offset,0.)
	ridge.scale = Vector2.ONE*front_zoom
	ridge.position = front+Vector2(540,-90)*front_zoom
	knight.scale = ridge.scale
	knight.position = front+Vector2(658,200)*front_zoom
	silk.scale = ridge.scale
	silk.position = knight.position
	boughs.transform = woods.transform
	flowers.transform = ridge.transform
	# All moving parts use the same pausable clock, even after returning from play.
	gust = .6+.27*sin(clock*1.52)+.13*sin(clock*2.7+.3)
	breath = Vector2(.88*sin(clock*1.58),-2.2*sin(clock*1.58+.6))
	for node in [woods,boughs,knight,silk]:
		node.material.set_shader_parameter("time",clock)
	for node in [woods,boughs,silk]:
		node.material.set_shader_parameter("gust",gust)
	for node in [knight,silk]:
		node.material.set_shader_parameter("breath",breath)
	pennants.scale = sky.scale
	pennants.position = sky.position+Vector2(300,90)*sky.scale
	pennants.queue_redraw()
	leaves.queue_redraw()
	var alpha = smoothstep(.47,.94,reveal)
	lettering.visible = view not in [View.OPTIONS,View.MAPS] and alpha>0.
	lettering.modulate.a = alpha
	lettering.position = title-Vector2(230,195)+Vector2(0,(1.-alpha)*22.)
	lettering.material.set_shader_parameter("time",clock if not gear.reduced_motion else 3.)

func _process(elapsed):
	if view==View.PLAY and not fading_out and fade==0.: return
	# Keep late frames from jerking the panorama forward during texture uploads.
	var dt = minf(elapsed,1./30. if view==View.LOADING else .08)
	age += dt
	if view==View.LOADING: load_world(dt)
	if view!=View.FAILED: update_score(dt)
	if fading_out or fade>0.:
		fade = move_toward(fade,1. if fading_out else 0.,dt*(8. if gear.reduced_motion else 3.2))
		if fade>=1. and fading_out:
			swap_view()
			fading_out = false
		if fade==0. and not fading_out and view in [View.PLAY,View.VAULT]:
			arena.set_process_input(true)
			arena.set_process(view==View.PLAY)
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Score"),-fade*23.)
	if view not in [View.PLAY,View.VAULT]:
		if not gear.reduced_motion: clock += dt
		animate_scene()
	queue_redraw()

func map_choices():
	var choices = []
	if returning or gear.journey: choices.append(RESUME)
	if gear.campaign and gear.campaign.journey: choices.append(RETURN_TO_SAVE)
	choices.append_array([0,1,2,BACK])
	return choices

func buttons():
	if view==View.MAPS:
		var choices = map_choices()
		var rows = []
		var y = -109 if choices.front()==RESUME else -127
		for action in choices:
			if action==BACK:
				rows.append(Rect2(-85,y+4,170,44))
			elif action<0:
				if RETURN_TO_SAVE in choices:
					rows.append(Rect2(-170 if action==RESUME else 4,y-44,166,43))
				else:
					rows.append(Rect2(-170,y-44,340,43))
			else:
				rows.append(Rect2(-170,y+6,340,68))
				y += 77
		return rows
	if view==View.OPTIONS:
		return [Rect2(-141,-26,282,48),Rect2(-141,29,282,48),Rect2(-141,91,282,52)]
	return [Rect2(-152,45,304,58),Rect2(-162,111,172,54),Rect2(10,111,152,54)]

func hit(at):
	var p = to_local(at)-title
	var list = buttons()
	for i in list.size():
		if list[i].has_point(p): return i
	return -1

func activate(index):
	if view==View.MAPS:
		var action = map_choices()[index]
		if action==BACK:
			view = View.HOME
			focus = 0
			pressed = -1
			arena.sound.ui("close")
		else:
			start_choice = action
			transition(View.PLAY)
	elif view==View.OPTIONS:
		if index==0:
			gear.muted = not gear.muted
			music.stream_paused = gear.muted
			prologue.stream_paused = gear.muted
			arena.sound.muted = gear.muted
		elif index==1:
			gear.reduced_motion = not gear.reduced_motion
		else:
			view = View.HOME
			focus = 0
			arena.sound.ui("close")
			return
		arena.sound.ui("select")
		gear.save()
	elif index==0:
		if MAP_PICKER:
			view = View.MAPS
			focus = 0
			arena.sound.ui("open")
		else:
			transition(View.PLAY)
	elif index==1:
		transition(View.VAULT)
	else:
		view = View.OPTIONS
		arena.sound.ui("open")
		focus = 0

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressed = -1
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and not fading_out:
		if view in [View.OPTIONS,View.MAPS]: activate(buttons().size()-1)
		elif view==View.LOADING: skip = true
		elif view in [View.HOME,View.FAILED]: get_tree().quit()

func _input(e):
	if fading_out or fade>0. or view in [View.PLAY,View.VAULT]: return
	var key = e is InputEventKey and e.pressed and not e.echo
	var click = e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)
	if view==View.LOADING:
		if key or (click and e.pressed): skip = true
		return
	if view==View.FAILED:
		if key or (click and e.pressed): get_tree().reload_current_scene()
		return
	var was = focus
	if key:
		match e.keycode:
			KEY_LEFT,KEY_UP: focus = posmod(focus-1,buttons().size())
			KEY_RIGHT,KEY_DOWN,KEY_TAB: focus = (focus+1)%buttons().size()
			KEY_ENTER,KEY_SPACE: activate(focus)
			KEY_ESCAPE:
				if view in [View.OPTIONS,View.MAPS]: activate(buttons().size()-1)
			KEY_I:
				if view==View.HOME: activate(1)
	elif e is InputEventMouseMotion:
		var hover = hit(e.position)
		if hover>=0: focus = hover
	elif click:
		var id = e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			finger = id
			pressed = hit(e.position)
			if pressed>=0: focus = pressed
		elif finger==id:
			var index = pressed
			pressed = -1
			if index>=0 and hit(e.position)==index: activate(index)
	if focus!=was and not click and not fading_out: arena.sound.ui("select",1.,-11.)

func glow(at,r,c):
	draw_texture_rect(halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2.),false,c)

func diamond(at,r,c):
	var points = PackedVector2Array()
	for d in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
		points.append(at+d*r)
	draw_colored_polygon(points,c)

func label(at,text,px,c,alpha=1.,font=FACE):
	var width = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var start = at+Vector2(-width*.5,(font.get_ascent(px)-font.get_descent(px))*.5)
	draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(c,alpha))

func flare(at,r,alpha):
	glow(at,r*2.,Color(1.,.51,.09,.48*alpha))
	for d in [Vector2.UP, Vector2.RIGHT]:
		var perp=d.orthogonal()
		draw_colored_polygon([at-d*r,at+perp*1.35,at+d*r,at-perp*1.35],Color(PALE,alpha))
	diamond(at,2.,Color.WHITE*Color(1.,1.,1.,alpha))

# Visible spire finials in the coordinates of tools/horizon.py.
# Store length with each pole so nearer flags have a broader silhouette.
const FLAGS = [
	Vector3(499,265,14),Vector3(517,235,17),Vector3(547,210,19),
	Vector3(595,163,16),Vector3(610,162,13),Vector3(620,150,12),
	Vector3(642,86,33),Vector3(664,155,21),Vector3(683,164,18),
	Vector3(705,191,22),Vector3(609,171,20),Vector3(678,184,19),
	Vector3(588,215,16),Vector3(699,223,20),Vector3(722,231,20),
	Vector3(577,224,15),Vector3(596,198,16),Vector3(685,219,16),
	Vector3(611,245,16),Vector3(667,243,21)
]

func draw_pennants():
	for pole in FLAGS:
		var top = PackedVector2Array()
		var hem = PackedVector2Array()
		var colors = PackedColorArray()
		var phase = clock*6.6-pole.x*.084+pole.y*.12
		var length = pole.z*(.83+.14*gust+.04*cos(phase))
		for i in 11:
			var u = i*.1
			var wave = phase-u*7.
			var dy = u*((2.-4.*gust)+(1.6+3.*gust)*sin(wave)+sin(wave*1.8))
			var at = Vector2(pole.x+u*length,pole.y+dy)
			var width = pole.z*.26*(1.-.78*u*u)
			top.append(at)
			hem.append(at+Vector2(0,width))
			colors.append(Color("730e2b").lerp(Color("f53226"),.52+.44*cos(wave)))
		hem.reverse()
		var underside = colors.duplicate()
		underside.reverse()
		pennants.draw_polygon(top+hem,colors+underside)
		pennants.draw_polyline(top,Color(GOLD,.024*pole.z),.65,true)
		pennants.draw_circle(Vector2(pole.x,pole.y-1),1.,PALE)

func windblown_leaves():
	# Detached leaves tumble across the vista in front of the treetops.
	for i in 32:
		var seed_phase = i*2.417
		var age_s = fposmod(clock*(.09+.018*(i%4))+i*.38197,1.)
		var t = clock+seed_phase
		var right = i%3==0
		var anchor = flowers.position+Vector2(320,135)*flowers.scale
		if not right: anchor = boughs.position+Vector2(290,130)*boughs.scale
		var x = 70.*sin(seed_phase)+age_s*(215. if right else 460.)+17.*sin(t*1.8)
		var y = 55.*cos(seed_phase)+age_s*420.+17.*sin(t*2.1)+12.*cos(t*.84)
		var at = anchor+Vector2(x,y)*woods.scale
		var alpha = smoothstep(0.,.1,age_s)*(1.-smoothstep(.76,1.,age_s))
		var axis = Vector2.from_angle(t*1.8+sin(t*2.7))*(2.5+i%4)*woods.scale
		var side = axis.orthogonal()*(.09+.34*absf(sin(t*4.)))
		var c = Color("7c1930").lerp(Color("f06624"),.5+.5*cos(t*3.))
		leaves.draw_colored_polygon([at-axis,at+side,at+axis,at-side],Color(c,alpha))
		leaves.draw_line(at-axis,at+side,Color(GOLD,alpha*.67),.65,true)

func atmosphere():
	# A migrating flock with independent wing beats and depth.
	var origin = sky.position+Vector2(300,90)*sky.scale
	for point in [Vector2(641,215),Vector2(638,311)]:
		var shine = .35+.15*sin(clock*1.6+point.y)
		glow(origin+point*sky.scale,28.*sky.scale.x,Color(1.,.51,.08,shine))
	for i in 9:
		var t = clock+i*1.7
		var x = 415.+fposmod(clock*13.+122.,502.)+i*10.
		var at = origin+Vector2(x,144.-i*4.4+sin(t*.77)*8.-absf(i-4)*1.5)*sky.scale
		var wing = sin(t*5.)*2.35
		var c = Color(INK,.84*smoothstep(415.,455.,x-i*10.)*(1.-smoothstep(792.,905.,x)))
		draw_polyline([at+Vector2(-4,wing),at+Vector2(-1,-1),at,at+Vector2(2,-1),at+Vector2(4,wing)],c,1.,true)
	for m in motes:
		var t = clock*m.z
		var at = Vector2(fposmod(m.x+t*21.,1950.)-475.+12.*sin(t+m.w),
			fposmod(m.y-t*30.,850.)-150.+4.*sin(2.*t+m.w))
		if absf(at.x-480.)>size.x*.5+12.: continue
		var a = (.58+.41*sin(2.1*t+m.w))*smoothstep(100.,390.,at.y)
		var r = .55+m.z*1.7
		glow(at,6.*r,Color(1.,.25,.04,a*.43))
		draw_line(at,at+Vector2(r,-r*1.35),Color(1.,.62,.11,a),r*.78,true)
		draw_circle(at,r*.52,Color(1.,.93,.56,a))
	var tip = knight.position+(Vector2(78,157)+breath)*knight.scale
	flare(tip,11.,.12+.78*pow(maxf(0.,cos(clock*1.26)),14))

func plate(center,half,cut,c):
	var points = PackedVector2Array()
	for xy in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var a = center+xy*(half-Vector2(cut,0))
		var b = center+xy*(half-Vector2(0,cut))
		points.append(a if xy.x!=xy.y else b)
		points.append(b if xy.x!=xy.y else a)
	draw_colored_polygon(points,c)

func primary(at,text,alpha):
	var active = focus==(2 if view==View.OPTIONS else 0)
	var down = pressed==focus and active
	var half = Vector2(148,26) if view!=View.OPTIONS else Vector2(139,23)
	var light = .5+.5*sin(clock*2.)
	if active: glow(at,118.,Color(1.,.47,.07,alpha*(.23+light*.12)))
	plate(at+Vector2(0,3),half+Vector2(3,3),15,Color(INK,alpha))
	plate(at,half+Vector2(2,2),15,Color(GOLD,alpha))
	plate(at,half+Vector2(1,1),15,Color("3c2016",alpha))
	plate(at,half-Vector2(2,2),13,Color("f7c26a" if active else "cc9753",alpha))
	plate(at-Vector2(0,1),half-Vector2(4,4),12,Color("ffdc91" if active else "ecbb78",alpha))
	var w = half.x-16.
	var tint = Color("bc5c14",alpha*.49)
	draw_polygon([at+Vector2(-w,0),at+Vector2(w,0),at+Vector2(w,half.y-4),at+Vector2(-w,half.y-4)],
		[Color(tint,0),Color(tint,0),tint,tint])
	draw_line(at+Vector2(-w,4.-half.y),at+Vector2(w,4.-half.y),Color(PALE,alpha),1.5)
	if down: plate(at,half,15,Color(.18,.06,.02,.22*alpha))
	for side in [-1,1]:
		var gem = at+Vector2(side*(half.x-4.),0.)
		diamond(gem,12.,Color(GOLD,alpha))
		diamond(gem,10.,Color(INK,alpha))
		diamond(gem,6.,Color("b84919",alpha))
		diamond(gem,3.5,Color(PALE,alpha))
		if active: flare(gem,8.,alpha*(.37+light*.58))
	label(at+Vector2(0.,1. if down else 0.),text,21,Color("2a160f"),alpha)

func map_menu(at):
	var choices = map_choices()
	var rows = buttons()
	var has_resume = choices.front()==RESUME
	var half = Vector2(189,216 if has_resume else 192)
	plate(at,half,20,GOLD)
	plate(at,half-Vector2(2,2),19,Color("0c1222",.98))
	var profile = gear.campaign if gear.campaign else gear
	var hint = "Map tests leave your save unchanged." if profile.journey else "Start in the Dawnwild to save your journey."
	label(at+Vector2(0,half.y-21),hint,13,Color("d9cfb8"),1.,ThemeDB.fallback_font)
	var header = at-Vector2(0,half.y-33)
	label(header,"Choose a Map",25,PALE)
	for s in [-1,1]:
		var ornament = header+Vector2(139*s,0)
		draw_line(ornament-Vector2(27,0),ornament+Vector2(27,0),GOLD)
		diamond(ornament,6,GOLD)
		diamond(ornament,4,INK)
		diamond(ornament,2,PALE)
	for i in choices.size():
		var action = choices[i]
		var rect = Rect2(at+rows[i].position,rows[i].size)
		var center = rect.get_center()
		var active = i==focus
		var trim = GOLD if active else Color("83633f")
		if action>=0:
			draw_rect(rect.grow(1.),trim)
			draw_texture_rect_region(REGIONS,rect,Rect2(0,136*action,680,136))
			if active:
				draw_rect(rect.grow(-2),Color(GOLD,.47),false,1.)
				flare(rect.position+Vector2(0,34),10,.9)
			var line_at = rect.position+Vector2(15,27)
			draw_string(FACE,line_at,MAP_NAMES[action],HORIZONTAL_ALIGNMENT_LEFT,-1,17,PALE)
			var detail = ["Shrines and ruins","The Hollow King","Fields and rivers"][action]
			if action==0 and not profile.journey: detail = "Start campaign"
			draw_string(ThemeDB.fallback_font,line_at+Vector2(0,22),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,13,GOLD)
		else:
			plate(center,rect.size*.5,10,trim)
			plate(center,rect.size*.5-Vector2(1.5,1.5),9,Color("402931" if active else "141d2e"))
			var text = "Back"
			if action==RESUME:
				text = "Resume Test" if gear.campaign else "Resume"
				if not gear.campaign:
					text += "  ·  "+MAP_NAMES[arena.area if returning else gear.journey.area]
			elif action==RETURN_TO_SAVE:
				text = "Load Save"
			label(center,text,16,PALE if active else GOLD)
		if i==pressed: draw_rect(rect,Color(INK,.34))

func menu(alpha):
	var at = title+Vector2(0,(1.-alpha)*22.)
	if view==View.MAPS:
		map_menu(at)
		return
	if view==View.OPTIONS:
		plate(at,Vector2(179,178),25,Color(GOLD,.84))
		plate(at,Vector2(177,176),24,Color(INK,.98))
		label(at-Vector2(0,112),"Options",32,GOLD)
		diamond(at-Vector2(0,72),5,GOLD)
		for j in 2:
			var row = at+buttons()[j].get_center()
			plate(row,Vector2(141,23),7,Color("383043" if j==focus else "161e30"))
			label(row-Vector2(45,0),"Sound" if j==0 else "Motion",17,PALE)
			label(row+Vector2(81,0),("Off" if gear.muted else "On") if j==0 else ("Reduced" if gear.reduced_motion else "Full"),15,GOLD)
		primary(at+buttons()[2].get_center(),"Back",1.)
		return
	var logo = at-Vector2(0,85.)
	flare(logo-Vector2(0,73),14.,alpha*(.78+.22*sin(clock*2.)))
	primary(at+buttons()[0].get_center(),"Resume" if not MAP_PICKER and (returning or gear.journey) else "Begin Journey",alpha)
	for j in [1,2]:
		var pos = at+buttons()[j].get_center()
		var tint = Color(PALE if j==focus else GOLD,alpha)
		var sign_at = pos-Vector2(65 if j==1 else 45,0)
		if j==1:
			diamond(sign_at,10,tint)
			diamond(sign_at,8,Color(INK,alpha))
			diamond(sign_at,5,tint)
		else:
			draw_arc(sign_at,7,0.,TAU,24,tint,2.,true)
			for k in 8:
				var v = Vector2.from_angle(k*PI/4.)
				draw_line(sign_at+v*6.,sign_at+v*10.,tint,2.,true)
			draw_circle(sign_at,2.,tint)
		label(pos+Vector2(11,0),"Relic Vault" if j==1 else "Options",16,PALE,alpha)
		if j==focus:
			draw_line(pos+Vector2(-54,18),pos+Vector2(54,18),tint)
	diamond(at+Vector2(7,138),2.5,Color(GOLD,alpha))

func loading(rect):
	var u = smoothstep(0.,.55,reveal)
	var alpha = 1.-u
	var height = size.y*.067*alpha
	draw_rect(Rect2(rect.position,Vector2(size.x,height)),INK)
	draw_rect(Rect2(rect.end-Vector2(size.x,height),Vector2(size.x,height)),INK)
	var at = Vector2(480,rect.end.y-size.y*.14+u*24.)
	draw_texture_rect(halo,Rect2(at-Vector2(340,103),Vector2(680,176)),false,Color(INK,alpha))
	if view==View.FAILED:
		label(at,"Unable to load the world. Tap to retry.",19,PALE)
		return
	var span = Vector2(167,0)
	draw_line(at-span,at+span,Color(GOLD,.44*alpha),2.)
	draw_line(at-span,at+span*(2.*progress-1.),Color(GOLD,alpha),2.)
	for side in [-1,1]:
		diamond(at+side*span,5.,Color(GOLD,alpha))
		diamond(at+side*span,3.,Color(INK,alpha))
	flare(at+span*(progress*2.-1.),11.,alpha)
	label(at-Vector2(0,23),"Infinite Kingdom" if progress>=1. else "Loading the kingdom",16,PALE,alpha)

func _draw():
	var rect = Rect2(CENTER-size*.5,size)
	if view not in [View.PLAY,View.VAULT]:
		atmosphere()
		# A brief sun bloom bridges the skyline and the gilded title.
		if reveal>0. and reveal<1.:
			var sun = sky.position+Vector2(905,247)*sky.scale
			var bloom = smoothstep(.10,.43,reveal)*(1.-smoothstep(.43,.79,reveal))
			glow(sun,420.,Color(1.,.72,.28,.35*bloom))
			draw_texture_rect(halo,Rect2(sun-Vector2(546,14),Vector2(1092,28)),false,Color(1.,.92,.59,.56*bloom))
		# Feather the lower edge over the lake and the embers.
		var top = rect.end.y-size.y*(.46-.14*reveal)
		var shade = Color(INK,.94-.49*reveal)
		draw_polygon([Vector2(rect.position.x,top),Vector2(rect.end.x,top),rect.end,Vector2(rect.position.x,rect.end.y)],
			[Color(INK,0),Color(INK,0),shade,shade])
		if view in [View.LOADING,View.FAILED]: loading(rect)
		if reveal>.55: menu(smoothstep(.55,1.,reveal))
		if view==View.LOADING and age<.5 and not gear.reduced_motion:
			draw_rect(rect,Color(INK,1.-smoothstep(0.,.5,age)))
	if fade>0.: draw_rect(rect,Color(INK,smoothstep(0.,1.,fade)))
