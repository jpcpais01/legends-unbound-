extends SceneTree
# Capture the open road at 30 Hz with normal collision and checkpoint logic.
var a
var frame = 0
var finish = -1
var road = [Vector2(644,516),Vector2(799,560),Vector2(970,656),Vector2(1270,656),
	Vector2(1520,725),Vector2(1570,986),Vector2(1510,1220),Vector2(1680,1425),
	Vector2(1920,1510),Vector2(2070,1460),Vector2(2370,1460),Vector2(2540,1290),
	Vector2(2640,1032),Vector2(2830,940),Vector2(3000,665),Vector2(3000,320)]

func _initialize():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(78)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)

func _process(_dt):
	if not is_instance_valid(a):
		frame+=1
		return frame>finish+141
	if frame==0:
		a.set_process(false)
		road = a.world.PLANE*PackedVector2Array(road)
		road = Array(road)
		a.area = a.world.MEADOW
		a.gear.equipped = [0,0,0,1,0]
		a.reset()
		a.started = true
		a.arrival = 3.8
	if frame>36 and finish<0:
		var w = a.world
		if a.hero.distance_to(road[0])<24 and road.size()>1: road.pop_front()
		var p = road[0]
		if not w.clear_line(a.hero,p): p = w.waypoint(a.hero,w.path(a.hero,p),7)
		var dist = a.hero.distance_to(w.destination)
		a.stick = a.hero.direction_to(p)*lerpf(.54,.91,smoothstep(20.,134.,dist))
	a._process(1./30.)
	if frame%120==0: print(frame," ",a.world.location," at ",a.hero)
	if a.area==a.world.CITY and finish<0:
		finish = frame
		print("Reached Aurelis at frame ",finish)
	if frame==finish+129 and finish>=0:
		a.sound.suspend(true)
		a.sound.music.stop()
		a.sound.outgoing.stop()
		a.queue_free()
	frame+=1
	if frame>1600: quit(1)
	return false
