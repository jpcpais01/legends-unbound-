extends Node2D
# The title owns one Arena instance. Keep it suspended behind the menu so a
# trip home never respawns a camp or changes the player's position.
enum View { LOADING, HOME, OPTIONS, VAULT, PLAY, FAILED, MAPS, UPDATES, ATLAS }
const Updates = preload("res://updates.gd")
const Birds = preload("res://birds.gd")
var updates = Updates.new()
var atlas = preload("res://world_atlas.gd").new()
var travel_target := -1
var swap_hero := false
const REGIONS = preload("res://art/regions.png")
const MAP_NAMES = ["The Dawnwild","Nightfall Vault","The Sunmeads","Aurelis","Starfall Strand","Rillhaven"]
const MAP_ORDER = [5,4,0,1,2,3]
const RESUME = -1
const RETURN_TO_SAVE = -2
const BACK = -3
var start_choice = RESUME
const SCENE = "res://Arena.tscn"
const INLAYS = preload("res://art/title_inlays.png")
const LOGO = preload("res://art/logotype.png")
const FACE = preload("res://Cinzel.ttf")
const GOLD = Color("e9b568")
const PALE = Color("fff3d4")
const INK = Color("0a1021")
const CENTER = Vector2(480,270)
var display_face = FontVariation.new()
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
var skiff = Node2D.new()
var flock = Node2D.new()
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
var silk: MeshInstance2D
var view = View.LOADING
var next_view = View.HOME
var returning = false
var clock = 0.
var age = 0.
var reveal = 0.
var progress = 0.
# Shorten the opening on request, but never cut straight from loading to the menu.
const PULLBACK_SECONDS = 1.48
const DISSOLVE_SECONDS = .92
const SHORT_SECONDS = .62
var skip = false
var suspended = false
var focus = 0
var pressed = -1
var finger = -1
var pressed_state = Updates.State.IDLE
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
	# Use Cinzel’s weight axis for the fine stems on small phone screens.
	display_face.base_font = FACE
	display_face.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"):580.}
	add_child(updates)
	gear.restore()
	gear.apply_settings()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sky = layer(preload("res://art/horizon.png"),-4,preload("res://art/dawn.gdshader"))
	sky.material.set_shader_parameter("clouds",preload("res://art/clouds.png"))
	skiff.z_index = -4
	skiff.draw.connect(draw_skiff)
	add_child(skiff)
	flock.z_index = -4
	flock.draw.connect(draw_flock)
	add_child(flock)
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
	# Keep local origins and atlas UVs intact. Trim empty margins outside
	# the maximum wind excursion so phones shade fewer transparent pixels.
	for node in [woods,ridge,boughs,flowers]:
		node.region_enabled = true
	woods.region_rect = Rect2(0,0,812,720)
	woods.offset = Vector2.ZERO
	ridge.region_rect = Rect2(892,87,668,633)
	ridge.offset = Vector2(52,87)
	boughs.region_rect = Rect2(42,0,434,352)
	boughs.offset = Vector2(42,0)
	flowers.region_rect = Rect2(1006,0,482,625)
	flowers.offset = Vector2(166,0)
	knight = layer(preload("res://art/sentinel.png"),-2,preload("res://art/sentinel.gdshader"))
	silk = preload("res://mantle.gd").new()
	silk.z_index = -1
	add_child(silk)
	leaves.z_index = -1
	leaves.draw.connect(windblown_leaves)
	add_child(leaves)
	lettering = layer(LOGO,-1,preload("res://art/gilding.gdshader"))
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
	# Keep the entire wordmark (including its shadow) and the picker
	# inside the side inset on near-square foldable displays.
	title.x = maxf(title.x,CENTER.x-size.x*.47+209.)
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
	# Present a completed bar before the first transition frame. A slow
	# arena initialization must never eat into the pullback or dissolve.
	if progress<1.:
		progress = 1. if skip else move_toward(progress,1.,dt*1.65)
		return
	var duration = DISSOLVE_SECONDS if gear.reduced_motion else PULLBACK_SECONDS
	reveal = minf(1.,reveal+dt/(SHORT_SECONDS if skip else duration))
	if reveal>=1.:
		view = View.HOME
		age = 0.

func update_score():
	# One timeline for picture and sound. Even the shortest opening must
	# retire the choir before a player can start or resume an encounter.
	if cross>=1. or reveal<=.08: return
	if cross==0.:
		music.volume_db = -70.
		music.play()
		music.stream_paused = gear.muted
	cross = smoothstep(.08,1.,reveal)
	prologue.volume_db = -3.+linear_to_db(maxf(.0001,cos(cross*PI*.5)))
	music.volume_db = -3.+linear_to_db(maxf(.0001,sin(cross*PI*.5)))
	if cross==1.: prologue.stop()

func back_home():
	if view in [View.PLAY,View.VAULT]:
		transition(View.ATLAS if arena.screen=="horizon" else View.HOME)

func can_visit(region: int) -> bool:
	var profile = gear.campaign if gear.campaign else gear
	var index = profile.ROAD.find(region)
	var progress = profile.atlas_progress()
	return index>=0 and (index<=progress.chapter or progress.journal.has(region))

func visit_area(region: int):
	if not can_visit(region) or fading_out or fade>0.: return
	travel_target = region
	transition(View.PLAY)

func leave_atlas():
	atlas.cancel()
	transition(View.HOME)


func transition(target):
	if fading_out or fade>0.: return
	next_view = target
	fading_out = true
	pressed = -1
	if arena:
		arena.set_process_input(false)
		arena.set_process(false)
		arena.sound.ui("journey" if target==View.PLAY else ("open" if target==View.VAULT else "close"))

# Practice borrows equipment and settings. The road and the purse
# always belong to the selected profile, never to its practice copy.
func practice_map(action,_profile):
	return action>=0

func enter_region():
	var profile = gear.campaign if gear.campaign else gear
	var changing = swap_hero or travel_target>=0 or start_choice!=RESUME
	if changing and returning and gear==profile:
		arena.collect_all()
		arena.remember_journey()
	if swap_hero or (travel_target>=0 and not profile.traveler):
		profile = profile.other_hero()
		gear = profile
		arena.gear = gear
		returning = false
		swap_hero = false
		if travel_target<0 and not gear.journey: travel_target = arena.world.PROLOGUE if gear.traveler else 0
		arena.unread = false
		gear.save()
	if travel_target>=0:
		var same = returning and gear==profile and arena.area==travel_target
		gear = profile
		arena.gear = gear
		if not same:
			if gear.journal.has(travel_target):
				gear.journey = gear.journal[travel_target]
				arena.resume_journey()
			else:
				arena.area = travel_target
				arena.reset()
			arena.arrival = 3.8
			arena.remember_journey()
			arena.unread = false
		travel_target = -1
	elif start_choice==RESUME:
		if not returning and gear.journey: arena.resume_journey()
	elif start_choice==RETURN_TO_SAVE:
		gear = profile
		arena.gear = profile
		arena.resume_journey()
		arena.unread = false
	else:
		gear = profile.practice_copy(start_choice in [arena.world.RILL,arena.world.PROLOGUE])
		arena.gear = gear
		arena.area = start_choice
		arena.reset()
		if arena.area!=1: arena.arrival = 3.8
		arena.remember_journey()
		arena.unread = false
	start_choice = RESUME
	returning = true
	arena.change_screen("")

func swap_view():
	view = next_view
	focus = 0
	age = 0.
	if view==View.ATLAS: atlas.open(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if view==View.ATLAS else CanvasItem.TEXTURE_FILTER_LINEAR
	var in_game = view in [View.PLAY,View.VAULT]
	for node in [sky,skiff,flock,pennants,woods,ridge,boughs,flowers,knight,silk,leaves,lettering]: node.visible = not in_game and view!=View.ATLAS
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
	# Reduced and Still dissolve the light and menu in place.
	# Camera and foreground are already at their final positions.
	var camera_u = 1. if gear.reduced_motion else u
	var zoom = lerpf(1.30+.1*exp(-age*1.12),1.,camera_u)
	var drift = Vector2.ZERO if gear.reduced_motion else Vector2(5.*sin(clock*.36),2.8*sin(clock*.45))
	var pan = Vector2(625,239).lerp(CENTER,camera_u)+drift
	sky.scale = Vector2.ONE*zoom
	sky.position = CENTER-(pan+Vector2(300,90))*zoom
	sky.material.set_shader_parameter("reveal",u)
	# Weather moves faster than breathing, camera drift and interface glints.
	var wind_time = clock*(.82 if gear.reduced_motion else 1.45)
	sky.material.set_shader_parameter("time",wind_time)
	var front_u = 1. if gear.reduced_motion else smoothstep(.08,.98,reveal)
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
	var strength = .46 if gear.reduced_motion else 1.
	gust = (.62+.25*sin(wind_time*1.52)+.13*sin(wind_time*2.7+.3))
	silk.material.set_shader_parameter("strength",strength)
	breath = Vector2(1.23*sin(clock*1.58),-2.7*sin(clock*1.58+.6))*strength
	knight.material.set_shader_parameter("time",clock)
	for node in [woods,boughs,silk]:
		node.material.set_shader_parameter("time",wind_time)
	silk.material.set_shader_parameter("gust",gust)
	for node in [woods,boughs]:
		node.material.set_shader_parameter("gust",gust*strength)
		node.material.set_shader_parameter("dawn",u)
	for node in [knight,silk]:
		node.material.set_shader_parameter("breath",breath)
	pennants.scale = sky.scale
	pennants.position = sky.position+Vector2(300,90)*sky.scale
	skiff.transform = pennants.transform
	skiff.queue_redraw()
	flock.transform = pennants.transform
	flock.queue_redraw()
	pennants.queue_redraw()
	leaves.queue_redraw()
	var alpha = smoothstep(.23 if gear.reduced_motion else .40,.89,reveal)
	lettering.visible = view not in [View.OPTIONS,View.MAPS,View.UPDATES] and alpha>0.
	lettering.modulate.a = alpha
	var z = title_scale()
	lettering.scale = Vector2.ONE*(.46*z)
	lettering.position = menu_origin(alpha)-Vector2(211.6,228)*z
	lettering.material.set_shader_parameter("time",clock if not gear.reduced_motion else 3.)

func _process(elapsed):
	if suspended: return
	if view==View.PLAY and not fading_out and fade==0.: return
	# Use elapsed seconds even below 30 FPS. Only discard long gaps such
	# as the app resuming, so a stall cannot consume the entire reveal.
	var dt = minf(elapsed,.125)
	age += dt
	if view==View.LOADING: load_world(dt)
	if view!=View.FAILED: update_score()
	if fading_out or fade>0.:
		fade = move_toward(fade,1. if fading_out else 0.,dt*(8. if gear.reduced_motion else 3.2))
		if fade>=1. and fading_out:
			swap_view()
			fading_out = false
		if fade==0. and not fading_out and view in [View.PLAY,View.VAULT]:
			arena.set_process_input(true)
			arena.set_process(view==View.PLAY)
		gear.apply_level(0,-fade*23.)
	if view not in [View.PLAY,View.VAULT]:
		# Reduced motion omits camera moves and flying particles. The
		# landscape keeps breathing unless Still was explicitly selected.
		if not gear.still_title: clock += dt
		if view!=View.ATLAS: animate_scene()
	queue_redraw()

func map_choices():
	var choices = []
	if returning or gear.journey: choices.append(RESUME)
	if gear.campaign and gear.campaign.journey: choices.append(RETURN_TO_SAVE)
	choices.append_array(MAP_ORDER)
	choices.append(BACK)
	return choices

func map_scale():
	# Preserve the full illustrations at normal phone widths. On unusually
	# long screens scale the whole frame together with its hit targets.
	return minf(1.,size.y*.935/496.)

func map_rows():
	var choices = map_choices()
	var rows = []
	var has_resume = choices.front()==RESUME
	var y = -146 if has_resume else -192
	for action in choices:
		if action==BACK:
			rows.append(Rect2(-85,y+1,170,44))
		elif action<0:
			if RETURN_TO_SAVE in choices:
				rows.append(Rect2(-170 if action==RESUME else 4,y-51,166,43))
			else:
				rows.append(Rect2(-170,y-51,340,43))
		else:
			var height = 44 if has_resume else 52
			if action==arena.world.RILL: height += 6
			rows.append(Rect2(-170,y,340,height))
			y += height+5
	return rows

func title_scale():
	# Match the crest, typography and touch areas on ultrawide displays.
	return minf(1.,size.y*.935/478.)

func title_rows():
	var rows = [Rect2(-158,21,316,58),Rect2(-162,144,162,46),Rect2(0,144,162,46),
		Rect2(-152,87,304,48),Rect2(-151,194,302,43)]
	if has_other_hero():
		rows[4] = Rect2(-174,194,174,43)
		rows.append(Rect2(0,194,174,43))
	return rows

func buttons():
	if view==View.MAPS:
		var rows = map_rows()
		var z = map_scale()
		for i in rows.size(): rows[i] = Rect2(rows[i].position*z,rows[i].size*z)
		return rows
	if view==View.OPTIONS:
		return [Rect2(-141,-78,282,48),Rect2(-141,-23,282,48),Rect2(-141,32,282,48),Rect2(-141,95,282,52)]
	if view==View.UPDATES:
		var back = Rect2(-141,103,282,48)
		if updates.busy(): return [back]
		return [Rect2(-151,37,302,54),back]
	var rows = title_rows()
	var z = title_scale()
	for i in rows.size(): rows[i] = Rect2(rows[i].position*z,rows[i].size*z)
	return rows

func has_other_hero():
	var profile = gear.campaign if gear.campaign else gear
	return not profile.traveler or not profile.alternate.is_empty()

func hit(at):
	var p = to_local(at)-title
	var list = buttons()
	for i in list.size():
		if list[i].has_point(p): return i
	return -1

func activate(index):
	# A keyboard shortcut or Android Back can change pages during a touch.
	pressed = -1
	if view==View.UPDATES:
		if index==buttons().size()-1:
			if updates.busy(): updates.cancel()
			view = View.OPTIONS
			focus = 2
			arena.sound.ui("close")
		else:
			arena.sound.ui("select")
			match updates.state:
				Updates.State.AVAILABLE: updates.download()
				Updates.State.READY: updates.install()
				_: updates.check_release()
	elif view==View.MAPS:
		var action = map_choices()[index]
		if action==BACK:
			view = View.HOME
			focus = 0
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
			gear.set_motion((gear.motion_mode()+1)%3)
		elif index==2:
			view = View.UPDATES
			arena.sound.ui("open")
			focus = 0
			if updates.state!=Updates.State.READY: updates.check_release()
			return
		else:
			view = View.HOME
			focus = 2
			arena.sound.ui("close")
			return
		arena.sound.ui("select")
		gear.save()
	elif index==0:
		var profile = gear.campaign if gear.campaign else gear
		if profile.journey:
			start_choice = RETURN_TO_SAVE if gear.campaign else RESUME
			transition(View.PLAY)
		else:
			visit_area(arena.world.PROLOGUE)
	elif index==1:
		transition(View.VAULT)
	elif index==3:
		transition(View.ATLAS)
	elif index==5 and has_other_hero():
		swap_hero = true
		start_choice = RESUME
		transition(View.PLAY)
	elif index==4:
		view = View.MAPS
		focus = 0
		arena.sound.ui("open")
	else:
		view = View.OPTIONS
		arena.sound.ui("open")
		focus = 0

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED: suspended = true
	if what==NOTIFICATION_APPLICATION_RESUMED: suspended = false
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressed = -1
		atlas.cancel()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and not fading_out:
		if view==View.ATLAS: leave_atlas()
		elif view in [View.OPTIONS,View.MAPS,View.UPDATES]: activate(buttons().size()-1)
		elif view==View.LOADING: skip = true
		elif view in [View.HOME,View.FAILED]: get_tree().quit()

func cycle_focus(step):
	if view!=View.HOME: return posmod(focus+step,buttons().size())
	var order = [0,3,1,2,4]
	if has_other_hero(): order.append(5)
	return order[posmod(order.find(focus)+step,order.size())]

func _input(e):
	if fading_out or fade>0. or view in [View.PLAY,View.VAULT]: return
	if view==View.ATLAS:
		if atlas.handle(self,e): leave_atlas()
		return
	var key = e is InputEventKey and e.pressed and not e.echo
	var click = e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)
	if view==View.LOADING:
		if key and e.keycode in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]: skip = true
		if click and e.pressed and not e.is_canceled(): skip = true
		return
	if view==View.FAILED:
		if key or (click and e.pressed): get_tree().reload_current_scene()
		return
	var was = focus
	if key:
		match e.keycode:
			KEY_LEFT,KEY_UP: focus = cycle_focus(-1)
			KEY_RIGHT,KEY_DOWN: focus = cycle_focus(1)
			KEY_TAB: focus = cycle_focus(-1 if e.shift_pressed else 1)
			KEY_ENTER,KEY_SPACE: activate(focus)
			KEY_ESCAPE:
				if view in [View.OPTIONS,View.MAPS,View.UPDATES]: activate(buttons().size()-1)
			KEY_M:
				if view==View.HOME: activate(3)
			KEY_I:
				if view==View.HOME: activate(1)
	elif e is InputEventMouseMotion:
		var hover = hit(e.position)
		if hover>=0: focus = hover
	elif click:
		var id = e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			if pressed>=0: return
			pressed_state = updates.state
			finger = id
			pressed = hit(e.position)
			if pressed>=0: focus = pressed
		elif finger==id:
			var index = pressed
			pressed = -1
			if e.is_canceled(): return
			if view==View.UPDATES and updates.state!=pressed_state and index==0: return
			if index>=0 and hit(e.position)==index: activate(index)
	if focus!=was and not click and not fading_out: arena.sound.ui("select",1.,-11.)

func glow(at,r,c):
	draw_texture_rect(halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2.),false,c)

func diamond(at,r,c):
	var points = PackedVector2Array()
	for d in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
		points.append(at+d*r)
	draw_colored_polygon(points,c)

func label(at,text,px,c,alpha=1.,font=display_face):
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
		var phase = clock*(5.4 if gear.reduced_motion else 8.6)-pole.x*.084+pole.y*.12
		var length = pole.z*(.89+.19*gust+.08*cos(phase))
		for i in 11:
			var u = i*.1
			var wave = phase-u*7.
			var dy = u*((2.-4.*gust)+(2.+3.4*gust)*sin(wave)+sin(wave*1.8))*(.46 if gear.reduced_motion else 1.)
			var at = Vector2(pole.x+u*length,pole.y+dy)
			var width = pole.z*.30*(1.-.78*u*u)
			top.append(at)
			hem.append(at+Vector2(0,width))
			colors.append(Color("550e29").lerp(Color("e93329"),.52+.44*cos(wave)))
		hem.reverse()
		var underside = colors.duplicate()
		underside.reverse()
		pennants.draw_polygon(top+hem,colors+underside)
		pennants.draw_polyline(top,Color(GOLD,.024*pole.z),.65,true)
		if pole.z>=19:
			pennants.draw_polyline(hem,Color(GOLD,.68),.7,true)
			var center = top[3].lerp(hem[7],.5)
			pennants.draw_colored_polygon([center-Vector2(0,2.5),center+Vector2(2,0),center+Vector2(0,2.5),center-Vector2(2,0)],PALE)
		pennants.draw_circle(Vector2(pole.x,pole.y-1),1.,PALE)

func windblown_leaves():
	if gear.reduced_motion: return
	# Detached leaves tumble across the vista in front of the treetops.
	for i in 32:
		var seed_phase = i*2.417
		var age_s = fposmod(clock*(.125+.023*(i%4))+i*.38197,1.)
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

func draw_flock():
	if gear.reduced_motion: return
	# Two arms of a loose migrating flock. Far wings bank on a different
	# beat and foreshorten as each bird banks into the sun.
	var lead = 440.+fposmod(clock*39.+161.,604.)
	for i in 9:
		var t = clock+i*.71
		var distance_back = 13.*i+8.*sin(t)
		var x = lead-distance_back
		var y = 124.+sin(t*.72)*5.5+17.*sin(lead*.016)+i*(4.4 if i%2 else -3.4)
		var fade_in = smoothstep(410.,472.,x)
		var fade_out = 1.-smoothstep(869.,924.,x)
		Birds.distant(flock,Vector2(x,y),Vector2.RIGHT,clock,i,.95+.16*cos(i*2.),.84*fade_in*fade_out)

# The ferryman crosses behind the projecting banks. Keep his lamp, wake
# and oar on the lake plane so the camera pulls away from them together.
func draw_skiff():
	if gear.reduced_motion: return
	var phase = clock*2.35
	var stroke = cos(phase)
	var lift = maxf(0.,-sin(phase))
	var x = 340.+fposmod(175.+clock*16.+1.2*sin(phase-.9),620.)
	if x>870. or x<385.: return
	var y = 436.+4.*sin(x*.018)
	var bob = .75*sin(clock*3.1)+.35*sin(phase)
	skiff.draw_set_transform(Vector2(x,y+bob),0.,Vector2.ONE*1.14)
	# Broken reflections and a trail of foam left in the eddies.
	var hull = Color("101127")
	var fire = Color("ffac4f")
	for i in 16:
		var flicker = sin(i*2.4-clock*4.)
		var d = float(i)/16.
		var p = Vector2(-14.-40.*d,1.+d*(5.+flicker))
		skiff.draw_line(p,p+Vector2(7.,0),Color(GOLD,(1.-d)*(.36+.22*flicker)))
		var center = Vector2(3.*flicker,1.+i-1.6*bob)
		var width = Vector2((21.+4.*flicker)*(1.-d),0)
		skiff.draw_line(center-width,center+width,Color(hull,(1.-d)*.83),1.6)
		var light = center+Vector2(16.+4.*sin(i*1.1+phase),i*.75)
		skiff.draw_line(light,light+Vector2(2.+5.*d,0),Color(fire,(1.-d)*(.59+.39*flicker)),1.5)
	# Bronze gunwale with raised stem and a suspended lantern.
	var rail = PackedVector2Array([Vector2(-28,-9),Vector2(-16,-5),Vector2(12,-5),Vector2(22,-8),Vector2(27,-14)])
	skiff.draw_colored_polygon(rail+PackedVector2Array([Vector2(24,-6),Vector2(15,0),Vector2(-18,0)]),hull)
	skiff.draw_polyline(rail,Color("d88a46"),1.)
	skiff.draw_line(Vector2(-17,-3),Vector2(13,-3),Color("6b3940"))
	skiff.draw_polyline([Vector2(14,-6),Vector2(14,-21),Vector2(19,-23),Vector2(19,-18)],hull,1.5)
	var lamp = Vector2(19.+.75*sin(phase),-16.)
	skiff.draw_rect(Rect2(lamp-Vector2(2.5,3.5),Vector2(5,7)),hull)
	skiff.draw_texture_rect(halo,Rect2(lamp-Vector2.ONE*21,Vector2.ONE*42),false,Color(fire,.9+.1*sin(clock*6.)))
	skiff.draw_rect(Rect2(lamp-Vector2(1.5,2),Vector2(3,4)),Color("fffcd5"))
	# Lean into the drive, then feather the blade clear on recovery.
	var hip = Vector2(-11,-10)
	var shoulder = hip+Vector2(2.5*stroke,-6.+absf(stroke))
	skiff.draw_polyline([Vector2(-14,-5),hip,Vector2(-8,-5)],hull,2.)
	skiff.draw_line(hip,shoulder,hull,5.)
	skiff.draw_line(hip-Vector2(2,0),shoulder-Vector2(2,0),Color("ad4631"))
	skiff.draw_circle(shoulder+Vector2(.6,-3.3),2.5,hull)
	skiff.draw_line(shoulder+Vector2(1.,-5.),shoulder+Vector2(3.,-4.),GOLD)
	var hand = shoulder+Vector2(4.,2.-lift*2.)
	var blade = Vector2(-15.+10.*stroke,3.-lift*5.)
	skiff.draw_line(shoulder,hand,hull,2.)
	skiff.draw_line(hand,blade,hull,2.5)
	skiff.draw_line(hand,blade,Color("d89458"))
	skiff.draw_line(blade,blade.lerp(hand,.25),hull,3.)
	if lift<.5:
		skiff.draw_line(blade-Vector2(4.,0),blade+Vector2(4.,0),Color(PALE,.67-1.3*lift))

func atmosphere():
	var origin = sky.position+Vector2(300,90)*sky.scale
	for point in [Vector2(641,215),Vector2(638,311)]:
		var shine = .37+.11*sin(clock*1.6+point.y)
		glow(origin+point*sky.scale,28.*sky.scale.x,Color(1.,.51,.08,shine))
	var portal = origin+Vector2(638,314)*sky.scale
	draw_texture_rect(halo,Rect2(portal-Vector2(54,13)*sky.scale,Vector2(108,26)*sky.scale),false,Color(1.,.51,.13,.26+.085*sin(clock*1.29)))
	if gear.reduced_motion: return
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

# Stained glass in a bevelled bronze setting. Use the same geometry for
# focus, progress stops and the two ends of the journey button.
func cabochon(p,r,c,alpha=1.):
	diamond(p,r,Color(INK,alpha))
	diamond(p,r*.88,Color(GOLD,alpha))
	diamond(p,r*.7,Color("3b2022",alpha))
	diamond(p,r*.55,Color(c.darkened(.38),alpha))
	draw_colored_polygon([p-Vector2(r*.55,0),p-Vector2(0,r*.55),p+Vector2(r*.55,0),p],Color(c,alpha))
	diamond(p-Vector2(.065,.13)*r,r*.19,Color(PALE,alpha))

func tracery(center,half):
	# A dark enamel frame with narrow gilded corners, leaving the center
	# quiet enough that the smaller text remains readable on a phone.
	plate(center+Vector2(0,4),half+Vector2(2,2),21,Color("070811",.78))
	plate(center,half,20,Color("55352a"))
	plate(center,half-Vector2(1,1),20,GOLD)
	plate(center,half-Vector2(2.5,2.5),19,Color("0c1222"))
	plate(center,half-Vector2(6,6),17,Color("806349"))
	plate(center,half-Vector2(7,7),16,Color("0d1426"))
	draw_texture_rect(halo,Rect2(center-Vector2(174,half.y-8),Vector2(348,116)),false,Color("63547b",.45))
	for sx in [-1,1]:
		for sy in [-1,1]:
			var corner = center+half*Vector2(sx,sy)
			var dx = Vector2(-sx,0)
			var dy = Vector2(0,-sy)
			draw_polyline([corner+dx*50+dy*6,corner+dx*27+dy*6,corner+dx*6+dy*27,corner+dx*6+dy*50],GOLD,1.,true)
			diamond(corner+(dx+dy)*16,3,PALE)
			draw_line(corner+dx*64+dy*12,corner+dx*23+dy*12,Color(GOLD,.3))
			cabochon(corner+dx*50+dy*6,4,GOLD)

func primary(at,text,alpha):
	var active = focus==(3 if view==View.OPTIONS else 0)
	var down = pressed==focus and active
	var half = Vector2(148,26) if view!=View.OPTIONS else Vector2(139,23)
	var light = .5+.5*sin(clock*2.)
	if active:
		draw_texture_rect(halo,Rect2(at-Vector2(210,69),Vector2(420,138)),false,Color(1.,.51,.13,alpha*(.54+light*.23)))
	plate(at+Vector2(0,3),half+Vector2(3,3),15,Color(INK,alpha))
	if down: at.y+=2.
	plate(at,half+Vector2(2,2),15,Color(GOLD,alpha))
	plate(at,half+Vector2(1,1),15,Color("3c2016",alpha))
	plate(at,half-Vector2(2,2),13,Color("b87933",alpha))
	plate(at-Vector2(0,1),half-Vector2(4,4),12,Color("ffdc91" if active else "e5b975",alpha))
	var w = half.x-16.
	var tint = Color("bc5c14",alpha*.49)
	draw_polygon([at+Vector2(-w,0),at+Vector2(w,0),at+Vector2(w,half.y-4),at+Vector2(-w,half.y-4)],
		[Color(tint,0),Color(tint,0),tint,tint])
	draw_line(at+Vector2(-w,4.-half.y),at+Vector2(w,4.-half.y),Color(PALE,alpha),1.5)
	if down: plate(at,half,15,Color(.18,.06,.02,.22*alpha))
	for side in [-1,1]:
		var gem = at+Vector2(side*(half.x-4.),0.)
		# Engraved wings echo the two halves of the sun on the title.
		for rise in [-1,1]:
			var root = gem-Vector2(side*8.,0)
			for j in 3:
				var tip = root+Vector2(-side*(20.+6.*j),rise*(16.-5.6*j))
				var notch = root+Vector2(-side*(7.+4.*j),rise*(9.-2.8*j))
				draw_colored_polygon([root,tip,notch],Color("8b411d",alpha*.6))
				draw_line(notch,tip,Color(PALE,alpha*.8))
		diamond(gem-Vector2(side*38.,0),3.,Color("8b411d",alpha*.73))
		cabochon(gem,13,Color("ee6430"),alpha)
		if active: flare(gem,8.,alpha*(.37+light*.58))
	# Short specular gleam along the upper edge of the bevel.
	if active and not gear.reduced_motion:
		var age_s = fposmod(clock*.17,1.)
		var x = (1.-2.*age_s)*w
		flare(at+Vector2(x,4.-half.y),10.,alpha*pow(sin(age_s*PI),8))
	label(at,text,21,Color("281510"),alpha)

func postcard(at,region):
	# Detail coordinates are half the source image's pixel dimensions.
	# Everything stays inside the card even when the wind peaks.
	match region:
		0:
			for i in 12:
				var p = at+Vector2(219+56*(i%2)+14.*sin(i*4.3+clock*.61),49.+fposmod(i*2.7,15.))
				var a = .5+.5*sin(i*3.1+clock*2.8)
				draw_line(p,p+Vector2(2.+a*6.,0),Color(PALE,a*.85))
			for j in 5:
				var t = fposmod(j*.201+clock*.13,1.)
				var p = at+Vector2(179.+29.*t+6.*sin(clock+j*2.),9.+48.*t)
				draw_line(p,p+Vector2(2.*cos(j+t*21.),2.),Color("fabe52",sin(t*PI)),1.4)
		1:
			for x in [194.5,232.5,272.5,312.5]:
				var p = at+Vector2(x,41)
				var h = sin(clock*6.+x)+.55*sin(clock*13.+x)
				glow(p,18.+1.8*h,Color(1.,.36,.06,.74+.14*h))
				draw_colored_polygon([p+Vector2(-2,1),p+Vector2(h,-9.-h*2.),p+Vector2(2,1)],Color("ffd974",.83))
				var t = fposmod(clock*.61+x*.67,1.)
				draw_circle(p+Vector2(1.7*sin(t*4.),-7.-17.*t),.8,Color(PALE,1.-t))
			for x in [213,253,293]:
				var p = at+Vector2(x,22)
				glow(p,16.,Color("81beff",.46+.22*cos(clock*1.3+x)))
				if x==253: flare(p,8.,.54+.35*sin(clock*1.85))
		2:
			var sun = at+Vector2(235,24)
			glow(sun,31.,Color(1.,.58,.16,.38+.1*sin(clock*2.)))
			for i in 3:
				var t = fposmod(clock*.065+i*.135,1.)
				var p = at+Vector2(250.-65.*t,10.+4.5*sin(5.*t+i))
				Birds.distant(self,p,Vector2.LEFT,clock,i+5,.47+.06*i,.86*sin(t*PI))
			# The highlights follow the same bends as the painted river.
			for i in 16:
				var t = fposmod(i*.246+clock*.12,1.)
				var light = .5+.5*cos(clock*2.9+i*3.1)
				var x = (481.-21.*t+sin(7.*t)*22.)*.5+sin(i*4.3)*8.*pow(t,1.5)
				var p = at+Vector2(x,37.5+29.*t)
				draw_line(p,p+Vector2(.6+3.7*t,0),Color(PALE,light*sin(t*PI)*.91))
			for spec in [Vector3(211.5,28.34,.58),Vector3(283.5,28.,1.)]:
				var hub = at+Vector2(spec.x,spec.y)
				for i in 4:
					var v = Vector2.from_angle(clock*(.44+.09*spec.z)+.08*sin(clock*1.7)+spec.z+i*PI*.5)*spec.z
					var crossbar = v.orthogonal()
					draw_line(hub,hub+v*26.,Color("5b2b26"),1.8*spec.z)
					var sail = Color("ffe7b0").lerp(Color("d68849"),.26+.2*v.x)
					draw_colored_polygon([hub+v*8.,hub+v*26.,hub+v*26.+crossbar*5.,hub+v*9.+crossbar*3.],sail)
					draw_line(hub+v*9.+crossbar*3.,hub+v*26.+crossbar*5.,Color("fff3c9"),spec.z)
					draw_line(hub+v*23.,hub+v*23.+crossbar*4.6,Color("ac3823"),spec.z)
				draw_circle(hub,2.6*spec.z,Color("45253a"))
				draw_circle(hub,spec.z,GOLD)

		3:
			# Direct light passes across the gilded tracery, broken into
			# smaller ribbons in the canal below the cathedral.
			var rose = at+Vector2(268,30.5)
			glow(rose,20.,Color("ffd57e",.22+.16*cos(clock*2.)))
			for i in 12:
				var phase = i*PI/6.
				var a = pow(.5+.5*cos(clock*1.7-phase),7.)
				draw_circle(rose+Vector2.from_angle(phase)*5.5,1.3,Color(PALE,a*.85))
			flare(rose,6.,.38+.34*sin(clock*1.62))
			for i in 14:
				var t = i*.64+clock*1.9
				var x = (225. if i%2 else 259.)+6.*sin(i*4.+t)
				var p = at+Vector2(x,53.+i%13)
				var glint = .5+.5*sin(t*1.72)
				draw_line(p,p+Vector2(2.+5.*glint,0),Color(GOLD if i%2 else Color("94eaca"),glint*.77))
			for i in 7:
				var t = fposmod(clock*.16+i*.143,1.)
				var drift = 11.*t+4.*sin(7.*t+i)
				var p = at+Vector2((192. if i%2 else 302.)+drift,16.+48.*t)
				draw_line(p,p+Vector2(2.2*sin(17.*t),1.6),Color("ff993f",sin(t*PI)),1.6)

		4:
			# The beacon turns over a flock of gulls above the surf.
			var lamp = at+Vector2(270,14.5)
			var pulse = pow(.5+.5*cos(clock*2.35),5)
			glow(lamp,13.+10.*pulse,Color("ffb940",.36+.56*pulse))
			flare(lamp,6.+7.*pulse,.48+.5*pulse)
			for i in 4:
				var t = fposmod(clock*.086+i*.087,1.)
				var p = at+Vector2(182.+78.*t,14.+6.*sin(i+5.*t))
				Birds.distant(self,p,Vector2.RIGHT,clock,i,.56+.07*cos(i),sin(t*PI))
			for i in 29:
				var t = i*1.72+clock*2.4
				var p = at+Vector2(232.+sin(i*4.1)*(6.+i*.51)+2.*cos(t),40.+i*.87)
				var shimmer = .5+.5*sin(t)
				draw_line(p,p+Vector2(1.+6.*shimmer,0),Color("fff9b7",shimmer*.91))
			for i in 10:
				var t = fposmod(i*.17+clock*.52,1.)
				var p = at+Vector2(253.+i*5.2,51.+t*4.+sin(i*.67)*2.)
				draw_line(p,p+Vector2(5.,-.8),Color("e7fffb",sin(t*PI)),1.2)

		5:
			# Swallows wheel over the orchard while the river catches the sun.
			glow(at+Vector2(228,19),21.,Color("ffd573",.32+.14*cos(clock*2.)))
			for i in 4:
				var t = fposmod(clock*.083+i*.123,1.)
				var p = at+Vector2(247.-65.*t,11.+6.*sin(i+5.*t))
				Birds.distant(self,p,Vector2.LEFT,clock,i+2,.5+.06*i,sin(t*PI))
			for i in 19:
				var t = clock*2.4+i*1.65
				var glint = .5+.5*sin(t)
				var p = at+Vector2(226.+8.*sin(i*4.1)+cos(t),43.+i*1.2)
				draw_line(p,p+Vector2(1.+6.*glint,0),Color(PALE,glint*.93))
			for i in 7:
				var t = fposmod(clock*.21+i*.143,1.)
				var p = at+Vector2(287.+i*6.-t*22.+3.*sin(7.*t+i),24.+39.*t)
				draw_line(p,p+Vector2(2.2*sin(17.*t),1.5),Color("ffc6a4",sin(t*PI)),1.6)

func map_menu(anchor,zoom):
	var at = Vector2.ZERO
	var choices = map_choices()
	var rows = map_rows()
	var has_resume = choices.front()==RESUME
	var half = Vector2(191,248 if has_resume else 245)
	tracery(at,half)
	var profile = gear.campaign if gear.campaign else gear
	var hint = "Practice leaves your journey unchanged."
	label(at+Vector2(0,half.y-25),hint,14,Color("eadbc4"),1.,ThemeDB.fallback_font)
	var header = at-Vector2(0,half.y-31)
	label(header,"Practice",25,PALE)
	for s in [-1,1]:
		var ornament = header+Vector2(139*s,0)
		draw_line(ornament-Vector2(27,0),ornament+Vector2(27,0),GOLD)
		cabochon(ornament,8,GOLD)
	for i in choices.size():
		var action = choices[i]
		var rect = Rect2(at+rows[i].position,rows[i].size)
		var center = rect.get_center()
		var active = i==focus
		var trim = GOLD if active else Color("83633f")
		if action>=0:
			draw_rect(rect.grow(1.),trim)
			# Anchor each painting at the right edge. Scale its animation and
			# background together, leaving the lettering at full resolution.
			draw_rect(rect,Color("10182b"))
			var scale_art = rect.size.y/68.
			var origin = rect.end-Vector2(340.,68.)*scale_art
			draw_set_transform(anchor+origin*zoom,0.,Vector2.ONE*scale_art*zoom)
			draw_texture_rect_region(REGIONS,Rect2(0,0,340,68),Rect2(0,136*action,680,136))
			postcard(Vector2.ZERO,action)
			draw_set_transform(anchor,0.,Vector2.ONE*zoom)
			var shade = Color("42252d",.93) if active else Color("070e1f",.66)
			var left = rect.position+Vector2(142,0)
			draw_rect(Rect2(rect.position,Vector2(142,rect.size.y)),shade)
			draw_polygon([left,rect.position+Vector2(220,0),rect.end-Vector2(120,0),left+Vector2(0,rect.size.y)],
				[shade,Color(shade,0),Color(shade,0),shade])
			if active:
				draw_rect(rect.grow(-2),Color(GOLD,.8),false,1.)
				draw_line(rect.position,rect.position+Vector2(0,rect.size.y),GOLD,3.)
				var p = rect.position+Vector2(0,rect.size.y*.5)
				cabochon(p,12,Color("ee6430"))
				flare(p,8,.64+.32*sin(clock*2.5))
			var line_at = rect.position+Vector2(15,rect.size.y*.5-5.)
			draw_string(display_face,line_at+Vector2(0,1),MAP_NAMES[action],HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
			draw_string(display_face,line_at,MAP_NAMES[action],HORIZONTAL_ALIGNMENT_LEFT,-1,18,PALE)
			var detail = ["Practice  ·  Ancient shrines","Practice  ·  The Hollow King","Practice  ·  Open countryside","Practice  ·  The Sun Regent","Practice  ·  Tutorial","Practice  ·  Starter gear"][action]
			var spacing = 19 if has_resume else 21
			var tint = Color("9cdad8")
			draw_string(ThemeDB.fallback_font,line_at+Vector2(0,spacing),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,14,tint)
		else:
			plate(center,rect.size*.5,10,trim)
			var ink = GOLD
			if active:
				ink = Color("291624")
				plate(center,rect.size*.5-Vector2(1,1),9,Color("713a23"))
				plate(center,rect.size*.5-Vector2(3,3),8,Color("ffd889"))
				draw_line(rect.position+Vector2(12,4),rect.position+Vector2(rect.size.x-12,4),PALE)
			else:
				plate(center,rect.size*.5-Vector2(1.5,1.5),9,Color("141d2e"))
			var text = "Back"
			var place = ""
			if action==RESUME:
				text = "Practice" if gear.campaign else "Resume"
				place = MAP_NAMES[arena.area if returning else gear.journey.area]
			elif action==RETURN_TO_SAVE:
				text = "Load Save"
				place = MAP_NAMES[profile.journey.area]
			if place and RETURN_TO_SAVE in choices:
				label(center-Vector2(0,8),text,15,ink)
				label(center+Vector2(0,9),place,13,ink if active else PALE,1.,ThemeDB.fallback_font)
			else:
				if place: text += "  ·  "+place
				label(center,text,16,ink)
		if i==pressed: draw_rect(rect,Color(INK,.34))

func settings_frame(at,heading):
	tracery(at,Vector2(192,190))
	label(at-Vector2(0,142),heading,28,PALE)
	for s in [-1,1]:
		var p = at+Vector2(s*115,-142)
		draw_line(p-Vector2(24,0),p+Vector2(24,0),GOLD)
		cabochon(p,8,GOLD)

func settings_row(at,i):
	var row = at+buttons()[i].get_center()
	plate(row,Vector2(141,23),9,GOLD if i==focus else Color("775439"))
	plate(row,Vector2(140,22),8,Color("402931" if i==focus else "161e30"))
	if pressed==i: plate(row,Vector2(140,22),8,Color(INK,.34))
	return row

func options(at):
	settings_frame(at,"Options")
	var detail = ["Music, effects and ambience","Full, reduced or still backdrop","Installed version  "+updates.installed,"Changes are saved automatically"][focus]
	label(at-Vector2(0,103),detail,15,Color("eadbc4"),1.,ThemeDB.fallback_font)
	for j in 2:
		var row = settings_row(at,j)
		var enabled = not (gear.muted if j==0 else gear.reduced_motion)
		cabochon(row-Vector2(116,0),9,Color("8df0e3") if enabled else Color("6c4a39"))
		label(row-Vector2(53,0),"Sound" if j==0 else "Motion",17,PALE)
		label(row+Vector2(76,0),("On" if enabled else "Off") if j==0 else ("Full" if enabled else ("Still" if gear.still_title else "Reduced")),16,GOLD)
	var row = settings_row(at,2)
	var mark = row-Vector2(115,0)
	draw_line(mark-Vector2(0,10),mark+Vector2(0,4),GOLD,2.)
	draw_polyline([mark+Vector2(-6,-2),mark+Vector2(0,4),mark+Vector2(6,-2)],GOLD,2.)
	draw_line(mark+Vector2(-8,9),mark+Vector2(8,9),GOLD,2.)
	label(row+Vector2(10,0),"Update ready" if updates.state==Updates.State.READY else "Check for updates",17,PALE)
	primary(at+buttons()[3].get_center(),"Back",1.)

func update_menu(at):
	settings_frame(at,"Updates")
	var small = ThemeDB.fallback_font
	var cyan = Color("95e6d9")
	var status = "Checking GitHub…"
	var detail = ""
	var action = "Check again"
	var extra = ""
	var state = updates.state
	var total = float(updates.expected)/Updates.MIB
	match state:
		Updates.State.CURRENT:
			status = "Up to date"
			detail = "You have the latest version."
		Updates.State.AVAILABLE:
			status = "Version "+updates.latest
			detail = "Android APK   ·   %.1f MB"%total
			extra = "Download from GitHub"
			action = "Download"
		Updates.State.DOWNLOADING,Updates.State.VERIFYING:
			status = "Downloading" if state==Updates.State.DOWNLOADING else "Verifying file"
			var fraction = clampf(float(updates.received)/updates.expected,0.,1.)
			detail = "%.1f of %.1f MB"%[float(updates.received)/Updates.MIB,total]
			var edge = at+Vector2(-134,17)
			plate(at+Vector2(0,17),Vector2(140,9),7,GOLD)
			plate(at+Vector2(0,17),Vector2(138,7),6,INK)
			draw_rect(Rect2(edge-Vector2(0,3),Vector2(268*fraction,6)),cyan)
			cabochon(edge+Vector2(268*fraction,0),9,cyan)
			label(at+Vector2(0,60),"%d%%"%int(fraction*100),19,PALE)
		Updates.State.READY:
			status = "Version "+updates.latest
			detail = updates.message if updates.message else "Download verified"
			extra = "Android may ask to allow this source."
			action = "Install"
		Updates.State.FAILED:
			status = "Update unavailable"
			detail = updates.message
			action = "Retry"
	label(at-Vector2(0,104),"Installed   ·   "+updates.installed,15,GOLD,1.,small)
	label(at-Vector2(0,55),status,21,Color("ffb48c") if state==Updates.State.FAILED else PALE)
	label(at-Vector2(0,20),detail,15,PALE,1.,small)
	if not extra.is_empty(): label(at+Vector2(0,6),extra,14,cyan,1.,small)
	if not updates.busy(): primary(at+buttons()[0].get_center(),action,1.)
	elif state==Updates.State.CHECKING:
		for i in 5:
			var charge = .55+.45*sin(clock*4.-i)
			cabochon(at+Vector2((i-2)*24,28),6.+3.*charge,cyan)
	var i = buttons().size()-1
	label(settings_row(at,i),"Cancel" if updates.busy() else "Back",17,PALE)

func menu_origin(alpha):
	return title if gear.reduced_motion else title+Vector2(0,(1.-alpha)*22.)

func menu(alpha):
	var at = menu_origin(alpha)
	if view==View.MAPS:
		var zoom = map_scale()
		draw_set_transform(at,0.,Vector2.ONE*zoom)
		map_menu(at,zoom)
		draw_set_transform(Vector2.ZERO)
		return
	if view==View.UPDATES:
		update_menu(at)
		return
	if view==View.OPTIONS:
		options(at)
		return
	draw_set_transform(at,0.,Vector2.ONE*title_scale())
	home_menu(alpha)
	draw_set_transform(Vector2.ZERO)

func home_menu(alpha):
	var profile = gear.campaign if gear.campaign else gear
	var rects = title_rows()
	var action = "Continue" if profile.journey else "Begin Journey"
	var route = MAP_NAMES[profile.journey.area] if profile.journey else "Starfall Strand"
	var subtitle = route+"   ·   Lv. "+str(1+int(profile.kills/12.)) if profile.journey else "I    ·    "+route
	flare(Vector2(0,-191.66),12.,alpha*(.68+.21*sin(clock*2.)))
	var chapter = Vector2(0,-6)
	inscription(chapter,subtitle,16,Color("ffe5b6"),alpha)
	var pad = display_face.get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5+14.
	for sign_x in [-1,1]:
		var axis = Vector2.RIGHT*sign_x
		draw_line(chapter+axis*pad,chapter+axis*151.,Color(GOLD,.62*alpha))
		diamond(chapter+axis*pad,2.4,Color(GOLD,alpha))
	front_button(rects[0].get_center(),0,action,alpha)
	front_button(rects[3].get_center(),3,"World Map",alpha)
	for j in ([1,2,4,5] if rects.size()>5 else [1,2,4]):
		var pos = rects[j].get_center()
		if j==pressed: pos.y+=2.
		var hot = focus==j
		var text = "Practice Maps" if j==4 else ("Relic Vault" if j==1 else "Options")
		if j==5: text = "Original Hero" if profile.traveler else ("New Journey" if not profile.alternate else "Journey Hero")
		var px = 15 if j>=4 else 17
		var c = GOLD if hot else (Color("eacda1") if j>=4 else PALE)
		if hot:
			draw_texture_rect(halo,Rect2(pos-Vector2(87,23),Vector2(174,46)),false,Color("b67636",alpha*.35))
			draw_line(pos+Vector2(-54,15),pos+Vector2(54,15),Color(GOLD,alpha))
		if j==1 or j==2:
			var width = display_face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			pos.x+=12.
			menu_symbol(pos-Vector2(width*.5+16,0),j,alpha)
		inscription(pos,text,px,c,alpha)
	cabochon(Vector2(0,167),4.,GOLD,alpha)
	if rects.size()>5:
		diamond(Vector2(0,215),2.5,Color(GOLD,alpha))
		return
	for side in [-1,1]:
		var v = Vector2(side,0)
		var p = Vector2(0,215)+v*80.
		draw_line(p,p+v*54.,Color(GOLD,.51*alpha))
		diamond(p,2,Color(GOLD,alpha))

func inscription(at,text,px,tint,alpha):
	label(at+Vector2(0,1.5),text,px,Color("040813"),alpha)
	label(at,text,px,tint,alpha)

func menu_symbol(p,index,alpha):
	var brass = Color("f1c783",alpha)
	if index==1:
		var tip=p+Vector2(0,10)
		var base=p-Vector2(0,9)
		for side in [-1,1]:
			var edge=p+Vector2(8*side,-3)
			draw_polyline([base,edge,tip,p+Vector2(3*side,-3),base],brass,1.2,true)
		draw_line(p+Vector2(-8,-3),p+Vector2(8,-3),brass,1.1,true)
	else:
		draw_arc(p,6.6,0,TAU,24,brass,1.4,true)
		draw_arc(p,2.7,0,TAU,16,brass,1.2,true)
		for i in 8:
			var d = Vector2.from_angle(i*TAU/8.)
			draw_line(p+6.*d,p+9.2*d,brass,2.5,true)

# The upper enamel plate catches a moving glint along its bevel. Keep
# hit boxes stable when either plate is pressed or gets keyboard focus.
func front_button(p,index,text,alpha):
	var first = index==0
	var dims = Vector2(336,66) if first else Vector2(304,54)
	var down = pressed==index
	var hot = focus==index
	if down: p.y+=2.
	if hot:
		draw_texture_rect(halo,Rect2(p-dims*.65,dims*1.3),false,Color(1.,.55,.16,alpha*.45))
	var value = .79 if down else (1.13 if hot else 1.)
	draw_texture_rect_region(INLAYS,Rect2(p-dims*.5,dims),Rect2(0,0 if first else 132,672,132),Color(value,value,value,alpha))
	if first:
		label(p+Vector2.DOWN,text,20,Color("fff3bc"),alpha*.85)
		label(p,text,20,Color("381a12"),alpha)
	else:
		inscription(p,text,19,PALE,alpha)
	if hot:
		for side in [-1,1]:
			flare(p+Vector2(side*dims.x*.395,0),7.,alpha*(.61+.28*sin(clock*2.5)))
	if first and not gear.reduced_motion:
		var u = fposmod(clock*.24,1.)
		if u<.42:
			flare(p+Vector2(246.*(u/.42-.5),-26.),7.,alpha*sin(u*PI/.42))

func loading(rect):
	var u = smoothstep(0.,.55,reveal)
	var alpha = 1.-u
	if alpha<=0.: return
	var at = Vector2(480,rect.end.y-clampf(size.y*.124,64.,91.)+(0. if gear.reduced_motion else u*24.))
	draw_texture_rect(halo,Rect2(at-Vector2(370,113),Vector2(740,211)),false,Color(INK,alpha))
	if view==View.FAILED:
		inscription(at,"Unable to load the world. Tap to retry.",19,PALE,alpha)
		return
	var span = Vector2(172,0)
	var front = at+span*(progress*2.-1.)
	var bronze = Color(GOLD,.82*alpha)
	draw_line(at-span,at+span,Color(INK,alpha),6.)
	for side in [-1,1]:
		var edge = Vector2(0,side*3.)
		draw_line(at-span+edge,at+span+edge,bronze)
		var end = at+side*span
		draw_line(end,end+Vector2(side*35,0),bronze)
		diamond(end+Vector2(side*35,0),2.,Color(PALE,alpha))
		cabochon(end,9,GOLD,alpha)
	if progress>0.:
		draw_line(at-span,front,Color(GOLD,alpha),3.)
		draw_line(at-span,front,Color(PALE,alpha))
	for i in [-1,0,1]:
		var lit = progress*4.>=i+2.
		cabochon(at+span*i*.5,4.,PALE if lit else INK,alpha)
	flare(front,12.,alpha)
	# Reuse the engraved winged sun from the title above the progress rail.
	var crest = at-Vector2(0,35)
	draw_texture_rect_region(LOGO,Rect2(crest-Vector2(138,23.7),Vector2(276,46.8)),Rect2(0,0,920,156),Color(1,1,1,alpha))
	flare(crest,8.,alpha)
	var hint = "Loading   %d%%" % floori(progress*100.)
	if not skip and not gear.reduced_motion and progress<1.: hint+="     ·     Tap to shorten"
	inscription(at+Vector2(0,25),hint,15,PALE,alpha)

func _draw():
	var rect = Rect2(CENTER-size*.5,size)
	if view==View.ATLAS:
		atlas.paint(self)
	elif view not in [View.PLAY,View.VAULT]:
		atmosphere()
		# A brief sun bloom bridges the skyline and the gilded title.
		if reveal>0. and reveal<1. and not gear.reduced_motion:
			var sun = sky.position+Vector2(905,247)*sky.scale
			var bloom = smoothstep(.10,.43,reveal)*(1.-smoothstep(.43,.79,reveal))
			glow(sun,420.,Color(1.,.72,.28,.35*bloom))
			draw_texture_rect(halo,Rect2(sun-Vector2(546,14),Vector2(1092,28)),false,Color(1.,.92,.59,.56*bloom))
		# Feather the lower edge over the lake and the embers.
		var top = rect.end.y-size.y*(.37-.05*reveal)
		var shade = Color(INK,.90-.45*reveal)
		draw_polygon([Vector2(rect.position.x,top),Vector2(rect.end.x,top),rect.end,Vector2(rect.position.x,rect.end.y)],
			[Color(INK,0),Color(INK,0),shade,shade])
		if view in [View.LOADING,View.FAILED]: loading(rect)
		var menu_start = .39 if gear.reduced_motion else .51
		if reveal>menu_start: menu(smoothstep(menu_start,1.,reveal))
		if view==View.LOADING and age<.5 and not gear.reduced_motion:
			draw_rect(rect,Color(INK,1.-smoothstep(0.,.5,age)))
	if fade>0.: draw_rect(rect,Color(INK,smoothstep(0.,1.,fade)))
