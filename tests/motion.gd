extends SceneTree
# Fixed 60 Hz input sequence for inspecting strides, turns and the sword chain.
var arena
var tick = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	arena = load("res://Arena.tscn").instantiate()
	root.add_child(arena)
	arena.exploring = false

func _process(_dt):
	if not is_instance_valid(arena):
		tick+=1
		return tick>505
	if tick==0:
		arena.set_process(false)
		arena.hero = Vector2(260,300)
		arena.face = 0.
		arena.travel_face = 0.
		arena.feet.reset(arena.hero,0.)
		var target = arena.dict_mob(Vector2(769,303),0,230)
		target.wait=4.
		arena.mobs = [target]
	if tick>=485:
		arena.sound.music.stop()
		for voice in arena.sound.voices: voice.stop()
		arena.sound.suspend(true)
		arena.queue_free()
		tick+=1
		return tick>493
	arena.stick = Vector2.ZERO
	if tick>=18 and tick<108:
		arena.stick = Vector2(.51,0)
	elif tick>=108 and tick<190:
		arena.stick = Vector2.from_angle(lerpf(-1.,1.,(tick-108)/81.))
	elif tick>=256 and tick<306:
		arena.stick = Vector2.from_angle(lerpf(2.09,1.3,(tick-256)/49.))*.45
	elif tick>=306 and tick<364:
		arena.stick = Vector2.LEFT*.71
	elif tick>=364 and tick<425:
		if not arena.mobs.is_empty():
			var p = arena.mobs[0].p
			if arena.hero.distance_to(p)>72.: arena.stick = arena.hero.direction_to(p)
	if tick in [201,386]: arena.touches[1]=0
	if tick in [325,453]: arena.touches.clear()
	arena._process(1./60.)
	tick+=1
	return false
