extends SceneTree
# Drive the same movement, collision, combat and pickups used by a touch player.
var a
var frame=0
var testing=true
var route=[0,5,0,1,3,2,3,4,6]
var stage=0
var boons=0
var quiet=false
var dt=1./60.
func _initialize():
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/dev/shm/") and not OS.get_environment("STARFALL_TEST")=="1":
		printerr("Use a disposable XDG_DATA_HOME and set STARFALL_TEST=1.")
		quit(1)
		return
	start.call_deferred()
func start():
	seed(452)
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.fresh(false)
	a.touch=true
	a.set_panel("map")
	a.choose(0)
	assert(a.panel=="")
	a.trigger(3)
	a._process(dt)
	assert(a.cast==3 and a.kills==0)
	for n in 27:a._process(dt)
	assert(a.kills==2)
	a.invul=0
	a.damage(600)
	assert(a.panel=="death")
	a.choose(0)
	assert(a.kills==0 and a.hero_hp==a.maximum())
	a.fresh(false)
	seed(801)
	for k in 13000:
		if tick(): break
	print("Journey at ",a.hero," stage ",stage," HP ",a.hero_hp," L",a.level," kills ",a.kills," time ",a.run_time," panel ",a.panel," blessings ",a.skills," zone ",a.region)
	var ok=a.panel=="victory" and a.cleared.count(true)==6 and a.skills==[1,1,1]
	if ok:
		a.choose(0)
		ok=a.ascension==1 and not a.cleared[0] and a.skills==[1,1,1]
	a.queue_free()
	await create_timer(.35).timeout
	quit(0 if ok else 1)
func tick():
	frame+=1
	if a.panel=="victory": return true
	if a.panel=="death":
		printerr("Fell in ",a.region)
		return true
	if a.panel=="boon":
		boons+=1
		a.choose((boons-1)%3)
	var room=route[stage]
	var target=a.exit_point() if room==6 else a.centers[room]
	var m=null
	if room!=6 and a.active[room] and not a.cleared[room]:
		var best=INF
		for e in a.enemies:
			if e.room!=room or e.hp<=0: continue
			var d=e.p.distance_to(a.hero)
			if d<best:
				best=d
				m=e
		if m: target=m.p
	var dist=a.hero.distance_to(target)
	a.stick_id=7
	a.finger=Vector2(163,518)
	a.stick=a.hero.direction_to(target) if dist>(84 if m else 9) else Vector2.ZERO
	a.down[0]=m!=null and dist<144
	if a.hero_hp<a.maximum()*.55 and a.potions>0 and a.cooldown[4]==0: a.trigger(4)
	elif m and a.region!=0:
		if a.cooldown[3]==0 and a.energy>=45 and dist<170: a.trigger(3)
		elif a.cooldown[2]==0 and a.energy>=23 and dist<240: a.trigger(2)
	if room!=6 and dist<19 and a.cleared[room]:
		if not quiet: print("At ",a.TITLES[room]," frame ",frame," · ",a.kills," kills · ",a.loot_count," shards")
		if stage==1 and testing:
			var before=a.loot_count
			a.loot_count+=1
			a.damage(9999)
			if a.panel=="death": a.choose(0)
			assert(a.loot_count==before and a.checkpoint==5)
		stage+=1
	a._process(dt)
	return false
