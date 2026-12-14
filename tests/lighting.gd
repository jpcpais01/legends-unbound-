extends SceneTree
# Measure rendered pixels, independent of the scenery behind the moving hero.
# Run with a fresh XDG_DATA_HOME, --resolution 960x540 and a graphical display.
class Probe extends "res://arena.gd":
	var mode = "hero"
	var blank = ImageTexture.new()

	func _ready():
		super()
		var field = Image.create(1,1,false,Image.FORMAT_RGB8)
		field.fill(Color.BLACK)
		blank.set_image(field)

	func _draw():
		super()
		var ground_pass = mode=="shadow"
		var backdrop = Color.WHITE if ground_pass else Color.BLACK
		draw_rect(Rect2(camera-extra,get_viewport_rect().size),backdrop)
		material.set_shader_parameter("light_field",blank if mode=="clear" else LIGHT_FIELDS[area])
		if mode=="inventory":
			drawing_ui = true
			ui_offset = camera
			weapon_icon(CENTER,0,66.)
			ui_offset = Vector2.ZERO
			drawing_ui = false
		elif mode=="enemy":
			var target = dict_mob(hero,0,100)
			target.seed = 0.
			monster(target,false)
		else:
			draw_hero(ground_pass)

var a
var failures = 0

func check(ok, description):
	if ok: print("PASS: ",description)
	else:
		printerr("FAIL: ",description)
		failures += 1

func sample(point,mode="hero",pan=Vector2.ZERO):
	a.hero = point
	a.mode = mode
	a.clock = 6.
	a.feet.reset(point,a.face)
	a.follow(0.)
	a.camera += pan
	a.position -= pan
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var at = Vector2i(point-a.camera)
	var crop = root.get_texture().get_image().get_region(Rect2i(at-Vector2i(80,124),Vector2i(180,184)))
	var total = Vector3.ZERO
	for y in crop.get_height():
		for x in crop.get_width():
			var c = crop.get_pixel(x,y)
			total += Vector3(c.r,c.g,c.b)
	if mode=="shadow": total = Vector3.ONE*crop.get_width()*crop.get_height()-total
	return total

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		quit(2)
		return
	seed(78)
	a = Probe.new()
	a.exploring = false
	root.add_child(a)
	a.set_process(false)
	a.gear.equipped = [1,1,0,1,0]
	a.face = PI*.5
	var beam = a.world.PLANE*Vector2(396,680)
	var shade = a.world.PLANE*Vector2(2212,556)
	var bright = await sample(beam)
	var cool = await sample(shade)
	var moved = await sample(beam,"hero",Vector2(103,-52))
	var shadow = await sample(beam,"shadow")
	var soft = await sample(shade,"shadow")
	print("Sun, shade, pan, shadow, contact: ",[bright,cool,moved,shadow,soft])
	check(bright.x>cool.x*1.35 and bright.x/bright.z>cool.x/cool.z,"warm sun travels across the Dawnwild hero")
	check(bright.distance_to(moved)<bright.length()*.005,"light stays on the same facets during camera travel")
	check(shadow.x>soft.x*1.2 and soft.x>40.,"projected shadows deepen in direct light and contact remains in shade")
	var covered = await sample(a.world.PLANE*Vector2(636,192))
	var open = await sample(a.world.PLANE*Vector2(636,192),"clear")
	print("Tree, open: ",[covered,open])
	check(covered.x<open.x*.9,"tall scenery intercepts the light above the armor")
	var hot = await sample(a.world.PLANE*Vector2(367,243))
	var unlit = await sample(a.world.PLANE*Vector2(367,243),"clear")
	check(hot.x>unlit.x*1.1,"brazier spill reaches nearby armor")
	var icon = await sample(beam,"inventory")
	var dim_icon = await sample(shade,"inventory")
	check(icon.x>25. and icon.is_equal_approx(dim_icon),"inventory keeps a fixed light")
	var enemy = await sample(beam,"enemy")
	var dark_enemy = await sample(shade,"enemy")
	check(enemy.x>dark_enemy.x*1.22,"enemy enters the same shaft")
	a.area = 1
	a.reset()
	a.face = PI*.5
	var moon = await sample(Vector2(447,293))
	var vault_shade = await sample(Vector2(788,293))
	print("Moon, vault shade: ",[moon,vault_shade])
	check(moon.z>moon.x and moon.z>vault_shade.z*1.2,"silver moonlight reaches the knight in Nightfall")
	a.sound.music.stop()
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
