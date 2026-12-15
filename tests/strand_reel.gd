extends SceneTree
# A continuous 30 fps journey. Only the stick and action buttons drive
# the player. The equipment screen and chart pause the normal simulation.
var a
var ticks = 0
var map_time = 0
var bag_time = 0
var ending = 0

func _initialize():
	begin.call_deferred()

func begin():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(74)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.area = a.world.PROLOGUE
	a.reset()
	a.arrival = 3.8
	a.remember_journey()

func _process(_delta):
	if ending>=88:
		ending += 1
		return ending>103
	if not a: return false
	ticks += 1
	if ticks>4500 or a.screen=="lost":
		quit(1)
		return true
	if ticks<146: return false
	var w = a.world
	if a.area!=w.PROLOGUE:
		a.stick = Vector2.ZERO
		ending += 1
		if ending==88:
			a.sound.suspend(true)
			a.sound.music.stop()
			a.sound.outgoing.stop()
			a.queue_free()
		return false
	if w.lesson==3 and map_time<111:
		map_time += 1
		if map_time==28: a.change_screen("map")
		if map_time==111: a.change_screen("")
		a.stick = Vector2.ZERO
		return false
	if w.lesson==5 and bag_time<120:
		bag_time += 1
		if bag_time==39: a.change_screen("bag")
		if bag_time==75: a.menu_click(Vector2(535,222))
		if bag_time==120: a.change_screen("")
		a.stick = Vector2.ZERO
		return false
	var nearest = INF
	var enemy
	for m in a.mobs:
		var d = a.hero.distance_to(m.p)
		if d<nearest and d<254. and w.clear_line(a.hero,m.p):
			nearest = d
			enemy = m
	if nearest<254.:
		a.stick = a.hero.direction_to(enemy.p) if nearest>56. else Vector2.ZERO
		if w.lesson in [3,7] and nearest<117.: a.cast(1)
		if w.lesson in [5,7] and nearest<126.: a.cast(2)
		if nearest<94.: a.cast(0)
	else:
		a.stick = a.hero.direction_to(w.waypoint(a.hero,w.route,8))*.87
	return false
