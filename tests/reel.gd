extends SceneTree
# Deterministic gameplay capture. Use an isolated save directory like tests/play.sh.
var a
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)

func _process(_delta):
	if not a: return true
	if frame>=620:
		frame += 1
		if frame==621:
			a.sound.music.stop()
			for v in a.sound.voices: v.stop()
		return frame>628
	frame += 1
	if frame==32:
		a.started = true
		a.touches[1] = 0
	if frame==314:
		a.change_screen("bag")
	if frame==345:
		for i in range(1,6):
			if a.gear.ranks[0][i]>0:
				a.menu_click(Vector2(640,170+i*49))
				break
	if frame==380:
		a.area = 1
		a.reset()
		a.wave = 3
		a.mobs.clear()
		a.spawn()
	if frame==402:
		a.started = true
		a.touches[1] = 0
	if a.started and a.screen=="":
		var nearest = INF
		a.stick = Vector2.ZERO
		for m in a.mobs:
			var d = a.hero.distance_to(m.p)
			if d<nearest:
				nearest = d
				a.stick = a.hero.direction_to(m.p) if d>50 else Vector2.ZERO
		for m in a.mobs:
			if m.wind>0 and m.k!=2 and a.hero.distance_to(m.aim)<(104 if m.k==3 else 54):
				a.stick = m.p.direction_to(a.hero)
		if nearest<170: a.cast(1)
		if frame in [112,458]: a.cast(2,true)
	a._process(1./30.)
	return false
