extends SceneTree
# Fixed-step combat capture. Run at 30 FPS with a temporary XDG_DATA_HOME.
var arena
var frame = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	arena = load("res://Arena.tscn").instantiate()
	root.add_child(arena)
	arena.exploring = false

func stage(region,weapon,cape,foes):
	arena.area = region
	arena.gear.equipped = [weapon,1,cape,1,1]
	arena.reset()
	arena.sound.music.volume_db = -26
	arena.started = true
	arena.stick = Vector2.ZERO
	arena.face = 0.
	arena.travel_face = 0.
	arena.feet.reset(arena.hero,0.)
	for foe in foes:
		var mob = arena.dict_mob(arena.hero+foe[0],foe[1],foe[2])
		mob.wait = foe[3]
		arena.mobs.append(mob)

func _process(_delta):
	if not arena: return true
	match frame:
		0:
			arena.set_process(false)
			stage(0,0,1,[[Vector2(97,3),0,100,1.6],[Vector2(-168,-58),1,88,1.]])
		12,24,36,72,84,96: arena.cast(0,true)
		49: arena.stick = Vector2(-.76,-.28)
		62: arena.stick = Vector2.ZERO
		118: stage(0,0,1,[[Vector2(190,2),0,150,1.],[Vector2(202,-41),2,180,1.6]])
		132,294,429: arena.cast(1)
		197: arena.cast(2)
		244: stage(1,1,2,[[Vector2(152,-20),0,140,.22],[Vector2(-172,28),1,127,.23],[Vector2(-111,-74),2,128,.5]])
		329: arena.cast(2)
		383: stage(1,2,0,[[Vector2(116,14),3,480,.32]])
		446,459,472: arena.cast(0,true)
		491:
			arena.sound.music.stop()
			arena.sound.boots.stop()
			for voice in arena.sound.voices: voice.stop()
	if frame<491: arena._process(1./30.)
	frame+=1
	return frame>497
