extends SceneTree
# Staged gameplay capture, 30 Hz. Cut from the ancient trees to the
# river crossing, the open gate and the Nightfall guardian.
var a
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)

func place(p):
	a.hero = p
	a.feet.reset(p,0.)
	a.follow(0.)
	a.travel()
	a.started = true

func _process(_delta):
	if not a: return true
	if frame==0: a.set_process(false)
	frame += 1
	if frame>=579:
		if frame==579:
			a.sound.music.stop()
			for v in a.sound.voices: v.stop()
		return frame>586
	if frame==20: a.stick = Vector2(-.65,.035)
	if frame==110:
		a.reset()
		place(a.world.PLANE*Vector2(830,324))
		a.stick = a.world.EAST.normalized()
		a.cast(2,true)
	if frame==141: a.stick = a.world.EAST.normalized()*.67
	if frame==185: a.stick = a.world.EAST.normalized()
	if frame==199: a.cast(1,true)
	if frame==226: a.touches[1] = 0
	if frame==278:
		a.exploring = false
		a.reset()
		a.world.lit = a.world.data.shrines.duplicate()
		a.world.unlocked = true
		a.world.last_cell = Vector2i(-1,-1)
		a.hero = a.world.data.exit+a.world.SOUTH*250
		a.face = -PI/2
		a.travel_face = a.face
		a.feet.reset(a.hero,a.face)
		a.follow(0.)
		a.stick = -a.world.SOUTH.normalized()*.72
		a.started = true
	if frame>=278 and frame<390 and a.hero.distance_to(a.world.data.exit)<73.:
		a.stick = Vector2.ZERO
	if frame==390:
		a.exploring = true
		a.area = 1
		a.reset()
		a.world.lit = a.world.data.shrines.duplicate()
		a.world.last_cell = Vector2i(-1,-1)
		place(a.world.data.boss+Vector2(-216,52))
		a.gear.equipped[2] = 2
		a.gear.ranks[0][0] = 5
		a.gear.ranks[2][2] = 4
		a.stick = Vector2.RIGHT
	if frame==415: a.cast(1,true)
	if frame==424: a.stick = Vector2.ZERO
	if frame==431: a.touches[1] = 0
	if frame==452: a.cast(2,true)
	if frame==493: a.stick = Vector2(.1,.77)
	if frame==517: a.stick = Vector2(0.,-.75)
	if frame==551: a.stick = Vector2.ZERO
	a._process(1./30.)
	return false
