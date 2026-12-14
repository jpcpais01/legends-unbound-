extends SceneTree
# Close-up capture at 30 FPS. Use an isolated save folder.
var arena
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(78)
	arena = load("res://Arena.tscn").instantiate()
	root.add_child(arena)
	arena.exploring = false

func stage(region,weapon,offset):
	arena.area = region
	arena.gear.equipped = [weapon,1,1,1,1]
	arena.reset()
	arena.sound.music.volume_db = -26
	arena.started = true
	arena.face = offset.angle()
	arena.travel_face = arena.face
	arena.feet.reset(arena.hero,arena.face)
	if offset!=Vector2.ZERO:
		var mob = arena.dict_mob(arena.hero+offset,0,500)
		mob.wait = 10.
		mob.slow = 8.
		arena.mobs = [mob]

func _process(_delta):
	if not arena: return true
	var dt = 1./30.
	match frame:
		0:
			arena.set_process(false)
			stage(0,0,Vector2(218,5))
			arena.stick = Vector2.RIGHT
		26: arena.touches[1] = 0
		33: arena.stick = Vector2(-.37,.27)
		49: arena.stick = Vector2.RIGHT*.62
		63: arena.touches.clear()
		71: stage(0,4,Vector2(201,-26))
		83,181,264: arena.cast(0)
		117,207,306: arena.cast(1)
		166: stage(1,11,Vector2(-201,27))
		247: stage(1,10,Vector2(185,32))
		355: stage(0,5,Vector2.ZERO)
		364,369,374,379:
			var i = int((frame-364)/5)
			var pos = arena.hero+Vector2(-147.+98.*i,57.)
			arena.spawn_drop(pos,0,[0,3,6,8][i])
		481:
			arena.sound.music.stop()
			arena.sound.boots.stop()
			for voice in arena.sound.voices: voice.stop()
	if frame>=71 and frame<355: dt *= .52
	if frame>=355: dt *= .64
	if frame<481: arena._process(dt)
	frame+=1
	return frame>487
