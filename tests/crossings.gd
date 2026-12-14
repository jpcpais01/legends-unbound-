extends SceneTree
# Staged 30 Hz walk through Amber Ford, the gate and the Deep Nave.
# Leave encounters out of this capture to keep the scenery unobstructed.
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

func place(region,p,gear,bearing):
	a.area = region
	a.gear.equipped = gear
	a.reset()
	p = a.world.PLANE*p
	a.hero = p
	a.face = bearing
	a.travel_face = bearing
	a.feet.reset(p,bearing)
	a.started = true
	a.world.guide(p)
	a.follow(0.)

func _process(_dt):
	if frame==0: a.set_process(false)
	if not is_instance_valid(a):
		frame+=1
		return frame>492
	match frame:
		0: place(0,Vector2(1128,1680),[6,4,0,1,3],.65)
		10: a.stick = a.world.EAST.normalized()*.8
		183: a.stick = Vector2.ZERO
		195:
			place(0,Vector2(2890,1138),[0,0,0,1,0],-PI*.5)
			a.world.lit = a.world.data.shrines.duplicate()
			a.world.unlocked = true
			a.stick = -a.world.SOUTH.normalized()*.64
		265: a.stick = Vector2.ZERO
		300: place(1,Vector2(1418,987),[1,1,1,1,1],.6)
		310: a.stick = a.world.EAST.normalized()*.86
		462: a.stick = Vector2.ZERO
		480:
			a.sound.suspend(true)
			a.sound.music.stop()
			a.sound.outgoing.stop()
			a.queue_free()
			frame+=1
			return false
	a._process(1./30.)
	a.world.guide(a.hero)
	if frame in [182,267,461]: print("End of walk ",a.hero)
	frame+=1
	return false
