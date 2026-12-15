extends SceneTree
# Measure rendered pixels, independent of the scenery behind the moving hero.
# Run with a fresh XDG_DATA_HOME, --resolution 960x540 and a graphical display.
class Probe extends "res://arena.gd":
	var mode = "hero"
	var blank = ImageTexture.new()

	# Compare the same cut stone with and without a knight behind it.
	# Suppress every other draw so the difference is the actual shader mask.
	func wall():
		var at = hero+Vector2(0,128)
		draw_set_transform_matrix(Transform2D(world.EAST,Vector2.DOWN,at))
		var opacity = .035 if mode=="covered" else 1.
		draw_mesh(scenery["gate1"],RELIEF,Transform2D.IDENTITY,Color(1.,1.,1.,opacity))
		draw_set_transform(Vector2.ZERO)

	func _ready():
		super()
		var field = Image.create(1,1,false,Image.FORMAT_RGB8)
		field.fill(Color.BLACK)
		blank.set_image(field)

	func _draw():
		super()
		if mode=="fixtures_off": material.set_shader_parameter("fixture_count",0)
		var ground_pass = mode=="shadow"
		var backdrop = Color.WHITE if ground_pass else Color.BLACK
		draw_rect(Rect2(camera-extra,get_viewport_rect().size),backdrop)
		material.set_shader_parameter("light_field",blank if mode=="clear" else LIGHT_FIELDS[area])
		if mode in ["covered","wall"]:
			wall()
		elif mode=="inventory":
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

func stone_frame(mode):
	await sample(Vector2(447,293),mode)
	var at = Vector2i(a.hero-a.camera)
	return root.get_texture().get_image().get_region(Rect2i(at-Vector2i(154,200),Vector2i(308,308)))

func contour():
	var wall = await stone_frame("wall")
	var front = await stone_frame("covered")
	a.face += PI*.5
	var side = await stone_frame("covered")
	var outlined = 0
	var outside = 0
	var changed = 0
	for y in 308:
		for x in 308:
			var c = front.get_pixel(x,y)
			if c!=side.get_pixel(x,y): changed += 1
			if c==wall.get_pixel(x,y): continue
			if c.r>.94 and c.g>.76 and c.b<.57: outlined+=1
			if abs(x-154)>119 or y<40 or y>233: outside+=1
	print("Contour, outside, pose difference: ",[outlined,outside,changed])
	check(outlined>35 and changed>160,"the contour behind stone follows the live pose")
	check(outside==0,"stone beyond the knight stays intact")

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
	# The entrance falls under the enlarged northern oak. Sample the
	# open moonlit crossing separately from its canopy and the deep vault.
	var moon = await sample(a.world.PLANE*Vector2(1160,936))
	var branch = await sample(Vector2(447,293))
	var exposed = await sample(Vector2(447,293),"clear")
	check(branch.z<exposed.z*.9,"oak branches screen moonlight at the Nightfall entrance")
	var vault_shade = await sample(Vector2(788,293))
	print("Moon, vault shade: ",[moon,vault_shade])
	check(moon.z>moon.x and moon.z>vault_shade.z*1.2,"silver moonlight reaches the knight in Nightfall")
	await contour()
	a.area = a.world.CITY
	a.reset()
	a.face = PI*.5
	var source = a.world.data.shrines[0]
	var pilgrim = source+Vector2(42.,29.)
	var iris = await sample(pilgrim)
	var plain = await sample(pilgrim,"fixtures_off")
	var cast = a.shadow_plane(pilgrim).y
	var active = a.lamplight.count
	a.lamplight.count = 0
	var passive = a.shadow_plane(pilgrim).y
	a.lamplight.count = active
	a.world.lit.append(source)
	var awakened = await sample(pilgrim)
	print("Mirror sleeping, masked, awake: ",[iris,plain,awakened])
	check(iris.z>plain.z*1.03,"blue glass reaches armor before activation")
	check(awakened.x>iris.x*1.03,"awakening the mirror turns reflected light to gold")
	check(cast.distance_to(passive)>.03,"a nearby mirror redirects the projected shadow")
	a.sound.music.stop()
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
