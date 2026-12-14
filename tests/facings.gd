extends SceneTree

# At 1920 x 1080 each image shows 6 items across 8 facings. Cycle the other
# slots independently so every style appears on both sides of the turn.
class Gallery extends "res://arena.gd":
	var half = 0
	var group = 0
	var sample = 0
	const PHASES = [0.,.16,1./3.,.54,.87]

	func _draw():
		draw_rect(Rect2(-position,get_viewport_rect().size),Color("354555"))
		for k in 6:
			for i in 8:
				var row = i+8*half
				face = PI*.5-row*TAU/16.
				var item = k+group*6
				gear.equipped = [item,item%5,(item+2)%5,item%4,item%4]
				hero = Vector2(i*240+120,k*180+145)-position
				feet.reset(hero,face)
				attack_dir = face
				attack_item = item
				attack_weapon = k
				weapon_start = guard_angle(item)
				arc_side = -1. if cos(face)<-.28 else 1.
				combo = (1+int(maxi(0,sample-1)/4))%3
				clip = BASIC_CLIPS[k][combo]
				var phase = PHASES[(sample-1)%4+1] if sample else 0.
				pending = sample>0 and phase<CONTACT
				swing = duration*(1.-phase) if sample else 0.
				draw_hero(false)

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(1920,1080):
		printerr("Use an empty XDG_DATA_HOME and --resolution 1920x1080")
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var a = Gallery.new()
	a.exploring = false
	root.add_child(a)
	a.started = true
	a.set_process(false)
	a.ground.hide()
	for group in 2:
		a.group = group
		for half in 2:
			a.half = half
			for sample in 13:
				a.sample = sample
				a.queue_redraw()
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_environment("XDG_DATA_HOME")+"/views-%d-%d-%d.png"%[group,half,sample])
	a.queue_free()
	await create_timer(.2).timeout
	quit()
