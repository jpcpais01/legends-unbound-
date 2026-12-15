extends SceneTree
# Six slices of the road, captured in movie mode with the normal combat
# loop. The last shot brings the end reward back to the choir for a demo.
var a
var frame = -1

func _initialize():
	seed(888)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)

func place(stage,offset,weapon=0):
	var w = a.world
	a.area = w.RILL
	a.stick = Vector2.ZERO
	a.stick_id = -10
	a.touches.clear()
	a.gear.equipped[0] = weapon
	if weapon: a.gear.ranks[0][weapon] = 2
	a.reset()
	a.started = true
	w.seek_lesson(stage,w.START)
	var target = w.destination
	a.hero = w.move(target,offset)
	if stage==0: a.hero = w.START
	if offset==Vector2.ZERO and stage==3: a.hero = w.data.nodes[4]-w.EAST*173.
	a.face = a.hero.angle_to_point(target)
	a.travel_face = a.face
	a.feet.reset(a.hero,a.face)
	w.guide(a.hero)
	a.follow(0.)
	a.travel()
	print("Chapter ",stage," on ",w.location," walkable ",w.walkable(a.hero))

func _process(_delta):
	frame += 1
	match frame:
		0:
			place(0,Vector2.ZERO)
			a.arrival = 3.3
		34: a.stick = Vector2(.16,.55)
		90:
			place(3,Vector2.ZERO)
			a.stick = a.world.EAST.normalized()*.76
		180:
			place(5,Vector2(-94,162))
			a.stick = Vector2(.31,-.58)
		201:
			a.stick = Vector2.ZERO
			a.touches[1] = 0
		247:
			a.touches.clear()
			a.cast(1,true)
		270:
			place(8,Vector2(-185,54),12)
			a.stick = Vector2(.87,-.25)
		286: a.stick = Vector2.ZERO
		294: a.cast(1,true)
		329: a.touches[1] = 0
		360: place(12,Vector2(-65,162),12)
		405: a.stick = Vector2(.74,-.45)
		424:
			a.stick = Vector2.ZERO
			a.cast(2,true)
		450:
			place(11,Vector2(-128,80),13)
			a.stick = Vector2(.72,-.44)
		472: a.stick = Vector2.ZERO
		488: a.cast(1,true)
		534: a.sound.suspend(true)
		539: return true
	a._process(1./30.)
	return false
