extends SceneTree
# Fixed 60 Hz recording for frame comparisons. Use an isolated save folder.
const ITEMS = [0,7,8,3,10,11]
const BEATS = 150
var a
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(78)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.exploring = false

func _process(_delta):
	if not is_instance_valid(a):
		frame += 1
		return frame>ITEMS.size()*BEATS+15
	if frame==0: a.set_process(false)
	var index = int(frame/BEATS)
	var tick = frame%BEATS
	if index==ITEMS.size():
		if tick==0:
			a.sound.suspend(true)
			a.sound.music.stop()
			a.sound.outgoing.stop()
			a.queue_free()
		frame+=1
		return tick>5
	if tick==0:
		a.area = index%2
		a.gear.equipped = [ITEMS[index],index%4,index%5,1,1]
		a.reset()
		a.started = true
		a.sound.music.volume_db = -26
		var distance = [108,99,126,113,192,185][index]
		a.face = [.06,2.81,-.55,.29,3.25,.04][index]
		a.travel_face = a.face
		a.feet.reset(a.hero,a.face)
		var m = a.dict_mob(a.hero+Vector2.from_angle(a.face)*distance,0,500)
		m.wait = 10.
		m.slow = 5.
		a.mobs = [m]
		a.stick = Vector2.from_angle(a.face)*.72
	if tick==12: a.touches[1] = 0
	if tick==17: a.stick = Vector2.ZERO
	if tick==[63,86,67,99,70,56][index]: a.touches.clear()
	if tick==111 and index>=4: a.cast(1)
	if tick==116 and index<4: a.stick = Vector2.from_angle(a.face+1.23)*.82
	a._process(1./60.)
	frame+=1
	return false
