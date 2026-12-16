extends SceneTree
# Compare the actual 3D tiles at an identical wind phase. Gear on the
# ground or in a menu must never inherit the runner's wet hem or recoil.
class Stage extends "res://arena.gd":
	var mantle
	var worn
	var preview
	var swapped = false

	func _draw():
		var held = Arms.pose(self,gear.equipped[0],"idle",0.,PI*1.5,true)
		var pose = Transform2D(0.,hero)
		if swapped: mantle = stage3d.exhibit(self,2,2)
		worn = stage3d.knight(self,held,pose,PI*1.5)
		if not swapped: mantle = stage3d.exhibit(self,2,2)
		preview = stage3d.knight(self,held,pose,PI*1.5,true)

var failures = 0

func check(passed,msg):
	if passed: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	run.call_deferred()

func sample(a,wet):
	a.feet.drape = Vector3(.35,.8,.42) if wet else Vector3.ZERO
	a.stage3d.paint.set_shader_parameter("soak",34. if wet else 0.)
	a.swing = a.duration*.63 if wet else 0.
	for i in 2:
		a.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
	var image = a.stage3d.get_texture().get_image()
	var out = []
	for tile in [a.worn,a.mantle,a.preview]:
		var part = image.get_region(Rect2i(tile))
		check(part.get_used_rect().size.y>38,"cloth or armor is present")
		out.append(part.get_data())
	return out

# Compare a moving pose at a fixed instant while the waterline recedes.
# Only the moisture bits in red may change. The silhouette, fabric folds
# and encoded depth must follow the same motion through every drying stage.
func cloth(a,depth):
	a.stage3d.paint.set_shader_parameter("soak",depth)
	a.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var tile = a.stage3d.get_texture().get_image().get_region(Rect2i(a.worn))
	var rgb = tile.get_data()
	var moisture = 0
	for i in range(0,rgb.size(),4):
		moisture += rgb[i]
		rgb[i] = 0
	return [rgb,moisture]

func hems(a):
	a.feet.drape = Vector3(.35,.99,.1)
	a.swing = 0.
	for cape in a.gear.SUPERS.size():
		a.gear.equipped[2] = cape
		var dry = await cloth(a,0.)
		var soaked = await cloth(a,34.)
		var drying = await cloth(a,18.)
		check(soaked[0]==dry[0] and drying[0]==dry[0],"cape %d keeps the running hem and depth as it dries"%cape)
		check(soaked[1]>drying[1] and drying[1]>dry[1],"cape %d retains a receding wet mark"%cape)

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = Stage.new()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	a.gear.equipped = [0,0,2,0,0]
	a.clock = 1.7
	a.feet.reset(a.hero,PI*1.5)
	var dry = await sample(a,false)
	var wet = await sample(a,true)
	check(wet[0]!=dry[0],"worn cloth responds to water and running")
	check(wet[1]==dry[1] and wet[2]==dry[2],"display cloth stays independent")
	a.swapped = true
	var again = await sample(a,true)
	check(again==wet,"object pooling restores the correct fabric material")
	await hems(a)
	a.cover.used = 0
	var at = a.hero-Vector2(0,42)
	a.combat_view = 0.
	a.cover.begin(a)
	check(a.cover.detail_alpha(at,true)<.25 and a.cover.detail_alpha(at+Vector2.RIGHT*72.,true)==1.,"walking fade is confined to the character")
	a.combat_view = 1.
	a.cover.begin(a)
	check(a.cover.detail_alpha(at,false)==1. and a.cover.detail_alpha(at,true)<.25,"only overlapping foreground details fade")
	check(a.cover.detail_alpha(at+Vector2.RIGHT*125,true)==1.,"distant point on the same building stays opaque")
	a.queue_free()
	await create_timer(.4).timeout
	quit(1 if failures else 0)
