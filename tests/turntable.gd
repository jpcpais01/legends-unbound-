extends SceneTree
# Record at 1280x720, 30 fps. First inspect the solids around their local
# axis, then see the very same views attached to each animated character.
class Gallery extends "res://arena.gd":
	var frame = 0

	func _draw():
		var origin = -position/scale
		var tick = frame%360
		var group = int(frame/360)%2
		var free = tick<144
		var striking = tick>=280
		var turn = smoothstep(4.,141.,tick) if free else smoothstep(151.,276.,tick)
		var stage = "Full rotation" if free else "Equipped"
		draw_rect(Rect2(origin,Vector2(640,360)),Color("192534"))
		if not striking:
			draw_rect(Rect2(origin,Vector2(640,25)),Color("101722"))
			label(origin+Vector2(320,12),stage,13,GOLD,true)
			draw_line(origin+Vector2(0,25),origin+Vector2(640,25),Color("836645"),.7)
		for k in 6:
			var item = k+group*6
			var center = origin+Vector2(108+212*(k%3),100+165*int(k/3))
			var spin = TAU*turn
			clock = tick/30.
			gear.equipped = [item,1,0,1,0]
			swing = 0.
			pending = false
			chain_left = 0.
			if free:
				# Neutral light lets the silhouette and opposite facets read.
				drawing_ui = true
				var view = item_view(spin,.26*sin(2.*spin))
				var height = [29,30,24,31,22,0][k]
				carried(center+Vector2(0,height),item,view,0.,1.,Color.WHITE)
				drawing_ui = false
			else:
				var aim = smoothstep(265.,291.,tick)
				face = PI*.5-spin-aim*1.41
				var room = smoothstep(280.,294.,tick)*(10.+8.*int(k/3))
				hero = center+Vector2(-aim*(28. if k==2 else 11.),51.+room)
				feet.reset(hero,face)
				attack_dir = face
				arc_side = 1.
				attack_item = item
				attack_weapon = k
				clip = BASIC_CLIPS[k][1]
				duration = DELAY[k]
				weapon_start = guard_angle(item)
				var t = clampf((tick-293.)/58.,0.,1.)
				pending = t>0. and t<CONTACT
				swing = duration*(1.-t) if t>0. else 0.
				shadow(hero,24.)
				draw_hero(false)
			if not striking: label(center+Vector2(0,73),Gear.NAMES[0][item],11,CREAM,true)

var gallery
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	gallery = Gallery.new()
	gallery.exploring = false
	root.add_child(gallery)
	gallery.started = true
	gallery.scale = Vector2(2,2)
	gallery.set_process(false)
	gallery.ground.hide()

func _process(_dt):
	if not gallery: return true
	if frame==1: gallery.sound.music.stop()
	gallery.frame = frame
	gallery.queue_redraw()
	frame+=1
	return frame>720
