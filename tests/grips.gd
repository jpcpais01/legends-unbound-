extends SceneTree

# Two slow-motion passes over the same six families, first arsenal, then
# relics. Capture at 30 fps in an empty save directory with --write-movie.
class Gallery extends "res://arena.gd":
	var frame = 0
	var walkers = []
	var previous_pan = 0.

	func _draw():
		draw_rect(Rect2(-position/scale,get_viewport_rect().size),Color("22303f"))
		var tick = frame%210
		var group = int(frame/210)%2
		for k in 6:
			var item = k+group*6
			gear.equipped = [item,1,0,1,0]
			var x = 111+209*(k%3)
			# Leave room for full extension in each comparison column.
			var pan = (34. if group==0 else -34.)*smoothstep(74.,114.,tick)*(1.-smoothstep(152.,196.,tick))
			if k==2: x += pan
			var y = 143+168*int(k/3)
			hero = Vector2(x,y)-position/scale
			var mirror = 1. if group==0 else -1.
			face = PI*.5+mirror*1.52*smoothstep(19.,61.,tick)
			if walkers.size()<=k: walkers.append(load("res://footwork.gd").new())
			feet = walkers[k]
			if tick==0: feet.reset(hero,face)
			attack_dir = face
			arc_side = -mirror
			attack_item = item
			attack_weapon = k
			swing = 0.
			chain_left = 0.
			clock = tick/60.
			var rate = 164.*smoothstep(23.,60.,tick)*(1.-smoothstep(88.,107.,tick))
			# Move the floor under planted feet so each pose stays centred.
			var step = Vector2.from_angle(face)*rate/60.
			var scroll = step
			if k==2:
				scroll.x -= pan-previous_pan
				previous_pan = pan
			feet.origin -= scroll
			feet.goal -= scroll
			for i in 2: feet.sole[i] -= scroll
			feet.advance(hero,step,face,1./60.,false)
			combo = 1
			clip = BASIC_CLIPS[k][combo]
			duration = DELAY[k]
			var t = clampf((tick-110.)/64.,0.,1.)
			weapon_start = guard_angle(item)
			pending = t>0. and t<CONTACT
			swing = duration*(1.-t) if t>0. else 0.
			shadow(hero,26.)
			draw_hero(false)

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
	gallery.position = Vector2.ZERO
	gallery.scale = Vector2(2,2)
	gallery.set_process(false)
	gallery.ground.hide()

func _process(_dt):
	if not gallery: return true
	if frame==1: gallery.sound.music.stop()
	gallery.frame = frame
	gallery.queue_redraw()
	frame+=1
	return frame>420
