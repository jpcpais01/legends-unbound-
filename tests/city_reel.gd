extends SceneTree
# In-engine tour. Cut between four streets and the court. Crossings,
# reflections, mirror activation and combat all run on the gameplay clock.
var a
var frame = 0
var goal = []
var pace = .73

func _initialize():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(319)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)

func street(places,speed):
	goal = Array(a.world.PLANE*PackedVector2Array(places))
	pace = speed
	a.hero = goal.pop_front()
	a.face = a.hero.direction_to(goal[0]).angle()
	a.feet.reset(a.hero,a.face)
	a.travel_face = a.face
	a.velocity = Vector2.ZERO
	a.stick = Vector2.ZERO
	a.world.guide(a.hero)
	a.follow(0.)

func _process(_dt):
	if not is_instance_valid(a):
		frame+=1
		return frame>813
	match frame:
		0:
			a.set_process(false)
			a.area = a.world.CITY
			a.gear.equipped = [0,0,0,1,0]
			a.reset()
			a.arrival = 3.8
			a.mobs.clear()
			for i in a.world.data.packs.size(): a.world.visited[i]=true
		122:
			street([Vector2(480,293),Vector2(628,487),Vector2(768,611),Vector2(926,630),Vector2(1347,630)],.95)
		318:
			street([Vector2(1420,615),Vector2(1620,549),Vector2(1916,609)],.64)
		407:
			street([Vector2(1510,1470),Vector2(1716,1561),Vector2(2008,1580)],.59)
		499:
			street([Vector2(2740,1580),Vector2(2951,1522),Vector2(2960,1290)],.62)
		592:
			if not a.guardian:
				printerr("Missing a mirror")
				quit(1)
				return true
			street([Vector2(2800,881),Vector2(2905,762)],.54)
			a.guardian.phase = a.clock+.53
		645: a.cast(2,true)
		676: a.cast(1,true)
		711,727,746,766,787: a.cast(0,true)
		801:
			a.sound.suspend(true)
			a.sound.music.stop()
			a.sound.outgoing.stop()
			a.queue_free()
			frame+=1
			return false
	if goal.size()>0 and a.hero.distance_to(goal[0])<15: goal.pop_front()
	a.stick = Vector2.ZERO
	if goal.size()>0:
		var p = goal[0]
		if not a.world.clear_line(a.hero,p): p = a.world.waypoint(a.hero,a.world.path(a.hero,p),7)
		a.stick = a.hero.direction_to(p)*pace
	a._process(1./30.)
	if frame%40==0:
		print(frame," ",a.world.inverse*a.hero," mirrors ",a.world.lit.size()," health ",a.hp)
	frame+=1
	return false
