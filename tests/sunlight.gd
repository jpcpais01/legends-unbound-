extends SceneTree
# Fixed-step walk from cover into a shaft, in each region.
var a
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(748)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.exploring = false
	a.set_process(false)

func stage(region,point):
	a.area = region
	a.gear.equipped = [1,1,0,1,0]
	a.reset()
	a.hero = point
	a.clock = 3.75
	a.sound.music.volume_db = -16
	a.started = true
	a.face = PI*.5
	a.travel_face = a.face
	a.feet.reset(point,a.face)
	a.stick = Vector2.ZERO
	a.world.guide(point)
	a.follow(0.)

func _process(_delta):
	if not a: return true
	match frame:
		0: stage(0,Vector2(622,1372))
		150: stage(1,Vector2(760,269))
	match frame%150:
		18: a.stick = Vector2(-.49,.07)
		62: a.stick = Vector2(0,.39)
		73: a.stick = Vector2.ZERO
		111: a.cast(0,true)
	if frame<300:
		a._process(1./30.)
		a.world.guide(a.hero)
	elif frame==300:
		a.sound.music.stop()
		for voice in a.sound.voices: voice.stop()
	frame+=1
	return frame>307
