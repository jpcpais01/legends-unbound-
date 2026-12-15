extends SceneTree
# Staged showcase at 30 fps. Use an isolated save folder.
const SPAN = 51
var arena
var frame = 0
const WEAPONS = 14
const SKILLS = WEAPONS+5

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	arena = load("res://Arena.tscn").instantiate()
	root.add_child(arena)
	arena.exploring = false

func _process(_delta):
	if not arena: return true
	if frame==0: arena.set_process(false)
	if frame>=SPAN*SKILLS:
		arena.sound.music.stop()
		for voice in arena.sound.voices: voice.stop()
		frame+=1
		return frame>SPAN*SKILLS+5
	var k = int(frame/SPAN)
	var tick = frame%SPAN
	if tick==0:
		arena.area = k%2
		arena.gear.equipped[0] = k%WEAPONS
		arena.gear.equipped[1] = k%5
		arena.gear.equipped[3] = k%4
		arena.gear.equipped[4] = k%4
		arena.gear.equipped[2] = maxi(0,k-WEAPONS)
		arena.reset()
		arena.sound.music.volume_db = -80
		arena.started = true
		arena.hero = Vector2(411 if k<WEAPONS else 480,324)
		arena.mobs = [
			arena.dict_mob(arena.hero+Vector2(165,-24),0,155),
			arena.dict_mob(arena.hero+Vector2(189,46),2,178),
			arena.dict_mob(arena.hero+Vector2(-172,-56),0,160)
		]
		for m in arena.mobs: m.wait = 2.
		if k in [6,WEAPONS+1]: arena.hp=72
		arena.face = -.14
		arena.travel_face = arena.face
		arena.news = arena.Gear.SKILLS[k] if k<WEAPONS else arena.Gear.SUPERS[k-WEAPONS]
		arena.notice = 2.
	if tick==8: arena.cast(1 if k<WEAPONS else 2)
	arena.stick = Vector2.RIGHT if tick<7 else Vector2.ZERO
	arena._process(1./30.)
	frame+=1
	return false
