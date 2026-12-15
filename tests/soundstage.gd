extends SceneTree
# A staged run of the real home, vault, movement, combat and drop code at 30 Hz.
var home
var a
var frame = -1
var menu = 0

func _initialize():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(75)
	home = load("res://Home.tscn").instantiate()
	root.add_child(home)

func stage(area,item,cape,foes):
	a.exploring = false
	a.area = area
	a.gear.equipped = [item,1+area,cape,1,1]
	a.reset()
	a.started = true
	a.face = 0.
	a.travel_face = 0.
	a.feet.reset(a.hero,0.)
	for foe in foes:
		var mob = a.dict_mob(a.hero+foe[0],foe[1],foe[2])
		mob.wait = foe[3]
		a.mobs.append(mob)

func _process(_delta):
	if frame>=1225:
		frame += 1
		return frame>=1236
	if not home or home.view==home.View.LOADING: return false
	if home.view==home.View.HOME:
		menu += 1
		if menu==95:
			home.activate(0)
			if home.view==home.View.MAPS: home.activate(home.map_choices().find(0))
		return false
	if home.view!=home.View.PLAY or home.fade>0.: return false
	if frame<0:
		a = home.arena
		a.set_process(false)
		a.started = true
	frame += 1
	match frame:
		8: a.stick = Vector2(-.65,.035)
		88:
			stage(0,0,1,[[Vector2(103,5),0,58,.65],[Vector2(-173,-46),1,68,1.1]])
			a.stick = Vector2.RIGHT
		98: a.touches[1] = 0
		107: a.stick = Vector2.ZERO
		139: a.touches.clear()
		144: a.cast(1)
		179: a.cast(2)
		230:
			for i in 12: a.gear.ranks[0][i] = 1
			a.change_screen("bag")
		251: a.menu_click(Vector2(704,132))
		277: a.menu_click(Vector2(602,274))
		309: a.change_screen("")
		323:
			stage(0,8,0,[[Vector2(180,-12),0,75,.7],[Vector2(214,49),2,85,.99],[Vector2(73,66),1,70,.8]])
			a.stick = Vector2(.51,-.1)
		339: a.stick = Vector2.ZERO
		342: a.cast(1)
		377: a.cast(2)
		441:
			stage(0,11,0,[])
			a.exploring = true
			a.hero = Vector2(830,324)
			a.feet.reset(a.hero,0.)
			a.follow(0.)
			a.travel()
			a.stick = Vector2.RIGHT
		478: a.cast(0)
		505: a.cast(1)
		524: a.touches[1] = 0
		565:
			stage(0,7,0,[[Vector2(179,5),3,420,.15]])
			a.stick = Vector2.RIGHT
		589: a.stick = Vector2.ZERO
		590: a.cast(1)
		605: a.touches[1] = 0
		650: a.cast(2)
		703:
			stage(1,10,1,[[Vector2(211,-25),2,90,.32],[Vector2(131,45),1,42,.35]])
			a.stick = Vector2(.24,-.35)
		719,734: a.cast(0)
		747: a.stick = Vector2.ZERO
		754: a.cast(1)
		789:
			for i in 4: a.spawn_drop(a.hero+Vector2(-176.+i*111.,57.),0,[0,3,6,8][i])
		888:
			stage(1,9,2,[[Vector2(150,-18),0,86,.33],[Vector2(164,33),1,105,.27],[Vector2(210,-32),2,94,.7]])
		900: a.cast(1)
		931: a.cast(2)
		1000:
			stage(1,6,2,[])
			a.exploring = true
			a.world.lit = a.world.data.shrines.duplicate()
			a.world.last_cell = Vector2i(-1,-1)
			a.hero = a.world.data.boss+Vector2(-216,52)
			a.feet.reset(a.hero,0.)
			a.follow(0.)
			a.travel()
			a.stick = Vector2.RIGHT
			a.gear.ranks[0][6] = 4
		1025: a.cast(1)
		1035: a.stick = Vector2.ZERO
		1043: a.touches[1] = 0
		1079: a.cast(2)
		1111: a.stick = Vector2(0.,-.61)
		1127: a.stick = Vector2(.68,.11)
		1140:
			a.stick = Vector2.ZERO
			a.cast(1,true)
		1164: a.touches.clear()
	a._process(1./30.)
	if frame%60==0: print("Stage ",frame," score ",a.sound.track," hp ",a.hp," mobs ",a.mobs.size()," ",a.screen)
	if frame==1225: home.queue_free()
	return false
