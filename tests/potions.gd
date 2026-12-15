extends "res://tests/pause.gd"

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var legacy = ConfigFile.new()
	legacy.set_value("hero","kills",73)
	legacy.save("user://relics.cfg")
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var v = a.potions
	var h = v.hud
	var g = a.gear
	check(g.potions==[2,1,1,1,1] and g.kills==73,"existing profiles keep progress and receive a starting belt")
	var count = 0
	for region in 6:
		a.area = region
		a.reset()
		var types = {}
		for b in v.bottles:
			count += 1
			types[b.kind] = true
			check(a.world.walkable(b.p) and not a.world.wet(b.p) and a.world.path(a.world.START,b.p).size()>0,
				"reachable dry site "+str(b.id))
		check(types.size()==5,"five types in area "+str(region))
	check(count==40,"all sites")
	var item = v.bottles[0]
	var point = item.p
	for i in 180: v.advance(a,1./60.)
	check(item.p==point and item.pull==0. and g.potions[0]==2,"placed bottle stands still")
	a.hero = point+Vector2(6,0)
	v.advance(a,.05)
	check(item.pull>0. and g.potions[0]==2,"approach begins pull")
	for i in 15: v.advance(a,1./60.)
	check(g.potions[0]==3 and item not in v.bottles and item.id in g.taken_potions,"one pickup per site")
	a.reset()
	check(v.bottles.size()==9 and not v.bottles.any(func(b):return b.id==item.id),"no respawn on retry")
	var button = h.center(a)
	tap(button)
	check(g.potions[0]==3 and h.feedback>0.,"no waste at full health")
	a.hp = 30
	tap(button)
	check(a.hp==72 and g.potions[0]==2,"tap restores 35 percent")
	tap(button)
	check(a.hp==72 and g.potions[0]==2,"double tap protection")
	var old = g.potions.duplicate()
	finger(a.STICK+a.bottom_left,true,5)
	finger(button,true)
	a._process(.36)
	finger(button,false)
	var time = a.clock
	a._process(.2)
	check(h.opened and a.clock==time and a.stick_id==-10 and a.touches.is_empty(),"hold pauses simulation and releases movement")
	tap(h.popup(a)+Vector2(112,67))
	check(g.selected_potion==1 and not h.opened and g.potions==old,"tap to assign without using")
	v.advance(a,1.3)
	a.hp = 8
	tap(button)
	for i in 20: v.advance(a,.5)
	check(a.hp==58 and v.remaining[1]==0.,"ten renewal pulses")
	finger(button,true)
	a._process(.4)
	var target = h.popup(a)+Vector2(178,67)
	drag(target)
	finger(target,false)
	check(g.selected_potion==2 and not h.opened,"slide from button to select")
	tap(button)
	a.hurt(20)
	check(a.hp==48 and v.remaining[2]>0.,"ward halves damage")
	key(KEY_4)
	v.advance(a,1.5)
	key(KEY_Q)
	for i in 15: a.advance_hero(Vector2.RIGHT,1./60.)
	check(is_equal_approx(a.velocity.length(),g.movement_speed(0.)*1.25),"haste modifies movement")
	v.advance(a,1.5)
	key(KEY_5)
	tap(button)
	var mob = a.dict_mob(a.hero+Vector2(60,0),0,1000)
	a.hit(mob,100)
	check(mob.hp in [870,759,760],"might multiplies damage before critical")
	g.potions[4] = 1
	v.advance(a,1.5)
	tap(button)
	check(g.potions[4]==1,"active buff cannot be consumed twice")
	v.advance(a,12.)
	check(v.remaining==[0.,0.,0.,0.,0.],"buffs expire")
	finger(button,true)
	a._process(.4)
	finger(button,false)
	tap(a.BUTTONS[0]+a.bottom_right)
	check(not h.opened and not a.pending and g.potions[4]==1,"tap outside cancels without attacking")
	finger(button,true)
	a._process(.4)
	a._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	finger(button,false)
	check(not h.opened and a.screen=="" and g.potions[4]==1,"back dismisses picker")
	var saved = a.Gear.new()
	saved.restore()
	check(saved.potions==[2,0,0,0,0] and saved.selected_potion==4 and item.id in saved.taken_potions,"save restores belt, choice and site flags")
	var test = saved.practice_copy()
	test.potions[0] = 0
	test.save()
	check(saved.potions[0]==2 and test.taken_potions.is_empty(),"practice inventory isolated")
	a.reset()
	a.gear.kills = 1
	mob = a.dict_mob(a.hero+Vector2(90,20),0,10)
	a.hit(mob,15)
	var drop = v.bottles.back()
	var before = g.potions[drop.kind]
	v.advance(a,.22)
	check(drop.id==-1 and drop.p!=drop.origin and drop.pull==0.,"enemy vial arcs to landing")
	for i in 40: v.advance(a,.05)
	check(drop not in v.bottles and g.potions[drop.kind]==before+1,"enemy drop homes to hero")
	v.reward(a,mob)
	a.collect_all()
	check(g.potions[drop.kind]==before+2 and v.bottles.size()==9,"bank only enemy loot on transition")
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.5).timeout
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
