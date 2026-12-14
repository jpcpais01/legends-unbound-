extends SceneTree
# Staged gameplay reel at 30 Hz. The controller follows waypoints and
# issues real ability presses. Enemies use their normal combat simulation.
var a
var frame = 0
var goal = []
var speed = .81
var guarded = false

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(78)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.exploring = false

func place(region,route,gear,pace):
	a.area = region
	a.gear.equipped = gear
	a.reset()
	goal = Array(a.world.PLANE*PackedVector2Array(route))
	a.hero = goal.pop_front()
	a.face = a.hero.direction_to(goal[0]).angle()
	a.travel_face = a.face
	a.feet.reset(a.hero,a.face)
	a.started = true
	a.world.guide(a.hero)
	a.follow(0.)
	a.arrival = 0.
	speed = pace

func _process(_dt):
	if not is_instance_valid(a):
		frame+=1
		return frame>776
	if frame==0: a.set_process(false)
	match frame:
		0: place(2,[Vector2(787,566),Vector2(970,656),Vector2(1270,656),Vector2(1520,725),Vector2(1570,986)],[0,0,0,1,0],.73)
		210: place(2,[Vector2(1150,1380),Vector2(1495,1370)],[5,1,1,1,0],.68)
		346: place(0,[Vector2(1240,1680),Vector2(1430,1680)],[0,2,0,2,1],.68)
		384:
			var p = a.world.PLANE*Vector2(1480,1680)
			a.mobs = [a.dict_mob(p,0,62),a.dict_mob(p+a.world.EAST*78,1,76)]
			for m in a.mobs: m.wait = 0.
		449,468,483,496: a.cast(0,true)
		514: a.cast(2,true)
		558:
			place(1,[Vector2(2850,1510),Vector2(2920,1510)],[8,4,4,3,3],.53)
			var king = a.dict_mob(a.hero+a.world.EAST*183,3,2000)
			a.mobs = [king]
			a.guardian = king
			king.phase = a.clock+.56
		626: a.cast(2,true)
		670: a.cast(1,true)
		702,721,738: a.cast(0,true)
		761:
			a.sound.suspend(true)
			a.sound.music.stop()
			a.sound.outgoing.stop()
			a.queue_free()
			frame+=1
			return false
	if goal.size()>0 and a.hero.distance_to(goal[0])<17: goal.pop_front()
	a.stick = Vector2.ZERO
	if goal.size()>0 and frame>12:
		var p = goal[0]
		if not a.world.clear_line(a.hero,p): p = a.world.waypoint(a.hero,a.world.path(a.hero,p),7)
		a.stick = a.hero.direction_to(p)*speed
	if not guarded and frame<446:
		for m in a.mobs:
			if m.wind>0. and m.wind<.13:
				guarded = true
				a.cast(1,true)
				break
	a._process(1./30.)
	a.world.guide(a.hero)
	if frame%60==0: print(frame,' ',a.world.inverse*a.hero,' · ',a.hp,' HP')
	if a.guard_flash>.53: print("Perfect guard at ",frame)
	frame+=1
	return false
