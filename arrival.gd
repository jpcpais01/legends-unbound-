extends Node

# The cover and the game have separate canvases and clocks. Nothing in
# this bootstrap preloads the game scene, a creature atlas or a hero sheet.
const INDEX=preload("res://frame_index.gd")
const SOUND="res://audio.gd"
const GAME="res://Starfall.tscn"
const OPEN=.83
const RETRY=.35
var cover
var page
var glass
var picture
var world
var worker:=Thread.new()
var reader:=Thread.new()
var courier={}
var delivered:=false
var requested:=false
var accepted:=false
var pad:=-1
var touch:=false
# Large atlases provide actual loading landmarks. Reading their cache
# state never initiates a load or hands the renderer an incomplete key.
const LANDMARKS=["relief","deck","sea","deep2","surface","spells",
	"omens","starfins","pilgrims",
	"panels","chart","filigree","lit","incidence","fletching"]
var marks:=0
var found:=0
var cancelled:=false
var turn:=.0
var retry_delay:=.0
var warmed:=false

func _ready():
	cover=CanvasLayer.new()
	cover.layer=30
	add_child(cover)
	page=SubViewport.new()
	page.disable_3d=true
	page.handle_input_locally=false
	page.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	page.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	cover.add_child(page)
	picture=load("res://frontispiece.gd").new()
	page.add_child(picture)
	glass=TextureRect.new()
	glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	glass.texture=page.get_texture()
	glass.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glass.material=ShaderMaterial.new()
	glass.material.shader=load("res://turning.gdshader")
	cover.add_child(glass)
	get_viewport().size_changed.connect(resized)
	resized()

func resized():
	var size=get_viewport().get_visible_rect().size.max(Vector2.ONE)
	page.size=Vector2i(size.round())
	glass.size=size
	picture.arrange(Vector2(page.size))
	glass.material.set_shader_parameter("shape",size/size.y)

static func unpack():
	# One resource graph on one worker. Even the list of cues now
	# imports artwork for the swords, gardens and the storm, so load
	# its script here only after the cover has had its first frame.
	var audio=load(SOUND)
	var bank=audio.library() if audio else {}
	return [bank,load(GAME)]

func open_book():
	requested=true
	courier={}
	delivered=false
	reader.start(INDEX.opening.bind(picture.sword))
	worker.start(unpack)

func collect():
	for task in [reader,worker]:
		if task.is_started():task.wait_to_finish()

func fail():
	collect()
	courier={}
	picture.failed=true
	retry_delay=RETRY
	accepted=false
	requested=false

func get_page():
	if not requested:
		if picture.failed:
			if not accepted or retry_delay>.0:return
			picture.failed=false
		open_book()
		return
	# The folio reader uses FileAccess and plain images only. It can
	# overlap the scene and sound graph without sharing its caches.
	var loaded=ResourceLoader.has_cached("res://sound/theme.ogg")
	# Worker scheduling and the saved checkpoint both affect load order.
	# Count each cached page once, in whichever order it becomes ready.
	for i in LANDMARKS.size():
		if found&(1<<i):continue
		if ResourceLoader.has_cached("res://art/"+LANDMARKS[i]+".png"):
			found|=1<<i
			marks+=1
	if not delivered and not reader.is_alive():
		courier=reader.wait_to_finish() if reader.is_started() else INDEX.opening(picture.sword)
		delivered=true
	var progress=0.
	if delivered and not courier.is_empty():
		progress=float(INDEX.upload(courier,1950))/INDEX.OPEN_COUNT
	var target=.033+.24*progress+.59*float(marks)/LANDMARKS.size()
	if loaded:target+=.083
	picture.target=maxf(target,picture.target)
	if worker.is_alive() or not delivered:return
	if cancelled:
		collect()
		get_tree().quit()
		return
	if progress<1. and not courier.is_empty():return
	var data=worker.wait_to_finish() if worker.is_started() else unpack()
	var scene=data[1]
	if not scene or courier.is_empty() or data[0].is_empty():
		fail()
		return
	INDEX.prepared=courier
	courier={}
	world=scene.instantiate()
	world.mix.sounds=data[0]
	world.under_title=true
	add_child(world)
	INDEX.prepared.clear()
	world.set_process(false)
	world.overlay.set_process_input(false)
	picture.mobile=world.touch or touch
	picture.returning=world.cleared[0] or world.ascension>0
	picture.calm=world.calm
	picture.dim=world.soft_light
	picture.target=1.
	world._process(.0)

func _process(dt):
	var step=minf(dt,.085)
	retry_delay=maxf(.0,retry_delay-step)
	if world==null:
		if picture.age>.0:get_page()
	elif not warmed:
		# First draw primes the actual game materials behind the painting.
		# Stop drawing covered pixels if the player stays on this page.
		warmed=true
		world.visible=false
		world.overlay.visible=false
	elif accepted:
		if turn<=.0:
			world.visible=true
			world.overlay.visible=true
			if touch:world.touch=true
			if pad>=0:world.controller.take(pad)
			world.dispatch.begin()
			world.sound("unfold",-7.,.87)
			world.sound("pin",-10.,1.16)
		turn=minf(1.,turn+step/OPEN)
		# The opening tap belongs to the cover. Once the controls are
		# visible the next gesture belongs to the game, including releases.
		if turn>=.702 and world.under_title:
			world.under_title=false
			world.overlay.set_process_input(true)
		world._process(step)
		if turn>=1.:
			finish()
			return
	else:world.mix.update(step)
	picture.advance(step,turn,accepted)
	if turn>.0:
		glass.material.set_shader_parameter("origin",picture.door())
		glass.material.set_shader_parameter("reveal",turn)
		glass.material.set_shader_parameter("soft",picture.calm or picture.dim)

func finish():
	set_process(false)
	set_process_input(false)
	get_viewport().size_changed.disconnect(resized)
	world.under_title=false
	world.overlay.set_process_input(true)
	world.set_process(true)
	cover.queue_free()
	cover=null
	picture=null
	page=null
	glass=null

func _input(e):
	if accepted:return
	if e is InputEventScreenTouch:
		if not e.pressed or e.canceled:return
		touch=true
	elif e is InputEventMouseButton:
		if not e.pressed or e.device==-1 or e.button_index!=MOUSE_BUTTON_LEFT:return
	elif e is InputEventJoypadButton:
		if not e.pressed or e.button_index not in [JOY_BUTTON_A,JOY_BUTTON_X,JOY_BUTTON_START]:return
		pad=e.device
	elif e is InputEventKey:
		if not e.pressed or e.echo or e.keycode in [KEY_ESCAPE,KEY_BACK,KEY_SHIFT,KEY_ALT,KEY_CTRL,KEY_META,KEY_VOLUMEUP,KEY_VOLUMEDOWN]:return
	else:return
	accepted=true
	get_viewport().set_input_as_handled()

func _notification(id):
	if id==NOTIFICATION_WM_GO_BACK_REQUEST and cover:
		# Allow the render thread to finish an upload before shutdown.
		if worker.is_alive() or reader.is_alive():cancelled=true
		else:get_tree().quit()

func _exit_tree():
	collect()
