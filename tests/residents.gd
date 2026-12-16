extends SceneTree

var failures := 0

func check(ok,msg):
	if not ok:
		push_error(msg)
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.sound.suspend(true)
	var d = a.doors
	var npc = d.people
	var seen = {}
	var shops = 0
	for region in [4,5,0,1,2,3]:
		a.area = region
		a.reset()
		a.mobs.clear()
		for place in d.doors:
			check(place.id not in seen and not place.id.is_empty(),"duplicate resident")
			seen[place.id] = true
			check(not a.world.wet(place.p) and a.world.path(a.world.checkpoint,place.p).size()>0,place.name+" unreachable")
			a.hero = place.p
			d.update(a)
			a.stick = Vector2.RIGHT
			var outdoor = a.clock
			var equipment = a.gear.equipped.duplicate()
			d.begin(a)
			for i in 12: a._process(.05)
			check(a.screen=="inside" and a.stick.is_zero_approx() and npc.resident.id==place.id,"entry or touch reset")
			check(d.room_time>0. and npc.actor.slot==npc.actor.COSTUMES.find(place.id)
					and npc.actor.action==npc.Actor.SPEAK and npc.actor.gesture.x>.1,"greeting "+place.id)
			var before = a.gear.coins
			npc.activate(a,0)
			npc.activate(a,1)
			if place.shop:
				shops += 1
				check(npc.actor.action==npc.Actor.SHOW,"present stock "+place.id)
				var age = d.room_time
				for i in 8: a._process(.05)
				check(d.room_time>age and npc.actor.attention>.5,"animated shop "+place.id)
				npc.activate(a,0)
				check(npc.actor.action==npc.Actor.BROWSE,"browse "+place.id)
				var item = npc.GOODS[place.id][1]
				var count = a.gear.potions[item[0]]
				a.gear.coins = 0
				npc.activate(a,3)
				check(npc.actor.action==npc.Actor.DECLINE and a.gear.potions[item[0]]==count and a.gear.coins==0,"unfunded sale")
				a.gear.coins = before
				npc.activate(a,3)
				check(npc.actor.action==npc.Actor.ACCEPT and a.gear.potions[item[0]]==count+1 and a.gear.coins==before-item[1],"one sale")
				d.back()
				check(not npc.shopping and not d.closing,"back from shop")
			else:
				npc.activate(a,1)
				check(a.gear.coins==before+npc.favor_pay(place.id),"favor paid once")
			check(a.clock==outdoor and equipment==a.gear.equipped,"frozen encounter and loadout "+place.id)
			d.back()
			for i in 12: a._process(.05)
			check(a.screen=="" and a.hero==place.p,"same doorstep on departure")
	check(seen.size()==26 and shops==10,"resident and merchant count")
	var old = a.Gear.new()
	old.traveler = false
	old.coins = 98
	old.record({"area":3,"lesson":0})
	var fresh = old.other_hero()
	fresh.record({"area":4,"lesson":1})
	fresh.save()
	var restore = a.Gear.new()
	restore.restore()
	check(restore.traveler and restore.coins==4 and restore.journey.area==4,"new character saved separately")
	old = restore.other_hero()
	check(not old.traveler and old.coins==98 and old.journey.area==3 and old.atlas_progress().journey.area==4,"original journey preserved")
	a.sound.suspend(true)
	a.sound.music.stop()
	a.sound.outgoing.stop()
	await create_timer(.35).timeout
	a.queue_free()
	await create_timer(.3).timeout
	if not failures: print("PASS: visits, animation, trading and save checks for 26 residents and 10 shops")
	quit(failures)
