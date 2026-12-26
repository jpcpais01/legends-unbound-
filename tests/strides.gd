extends SceneTree
# Exercise the real controls and resolve the *visible* pose at every tick,
# including entries that happen while the trailing foot is airborne.
var a
var maximum_hand=0.
var maximum_tip=0.
var paths={}

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func stand(dir):
	a.hero=Vector2.ZERO
	a.enemies.clear()
	a.face=dir
	a.stick_id=7
	a.stick=dir
	a.swing=-1.
	a.chain=.0
	a.cast=0
	a.cast_progress=.0
	a.dash=.0
	a.down.fill(false)
	a.cooldown.fill(.0)
	a.hurt=.0
	a.counter=.0
	a.energy=100.
	a.recoil=Vector2.ZERO
	a.carry=.0
	a.pace=.0
	a.settle=.0
	a.drive_foot=-1
	a.gait=.0
	a.locomotion=0
	a.velocity=Vector2.ZERO
	a.linking=false
	a.effects.clear()
	a.shots.clear()

func travel(dir,hz,stop_at):
	stand(dir)
	var dt=1./hz
	var before=a.hero_key()
	var rolling=false
	var taking=false
	var slowing=false
	var left=false
	for i in ceili((stop_at+.36)*hz):
		if i*dt>=stop_at:a.stick=Vector2.ZERO
		a.update_hero(dt)
		rolling=rolling or a.locomotion==2
		if a.locomotion<0:
			if not rolling:taking=true
			else:slowing=true
		var now=a.hero_key()
		if hz>=60 and now!=before:paths[Vector2i(before,now)]=true
		before=now
		var sole=a.painter.frames[now]
		if a.locomotion==2 and sole[18]>0 and sole[21]>0:left=true
	assert(rolling and taking and slowing and left,str([dir,hz,taking,slowing,left]))
	assert(a.locomotion==0 and a.gait==.0 and a.carry==.0 and a.pace==.0)

func entry(dir,turn,move):
	stand(dir)
	for tick in (21+turn):a.update_hero(1./60.)
	assert(a.carry>.90)
	var ability=0 if move<4 else move-3
	if move==3:a.counter=1.2
	elif move>0 and move<3:
		a.chain=.23
		a.combo=move-1
	var d=a.painter
	assert(a.action(ability))
	assert(a.drive_foot in [0,1])
	var ix=a.hero_key()-d._row(dir)
	assert(ix==d.DRIVE+d.LEADS[7]*a.drive_foot+d.LEADS[move])
	var arrived=false
	for i in 64:
		a.update_hero(1./120.)
		var key=a.hero_key()-d._row(dir)
		if key>=d.DRIVE:continue
		if move<4:
			assert(key==d._hit(a.swing,move) and a.swing<.245)
		elif move==4:
			assert(a.dash>0. and key<d.EVADE+d.DASH)
		else:
			assert(a.cast==ability and a.cast_progress<a.CAST_RELEASE[ability])
			assert(key+d._row(dir)==d.cast_pose(dir,ability,a.cast_progress))
		arrived=true
		break
	assert(arrived)
	return a.drive_foot

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.touch=true
	a.muted=true
	a.cleared.fill(true)
	var trials=0
	for i in 16:
		var dir=Vector2.from_angle(PI*i/8.)
		for hz in [30.,60.,90.,120.,144.]:
			for stop in [.521,.629,.734,.865]:
				travel(dir,hz,stop)
				trials+=1
		for k in 7:
			var feet=[]
			for step in [0,5,11,16]:
				feet.append(entry(dir,step,k))
				trials+=1
			assert(feet.has(0) and feet.has(1))
		await process_frame
	# All three swords share the same gait clock. Check every transition
	# made by the real controls against each set of wrist and tip keys.
	for blade in 3:
		if blade:a.painter.wear(a.armory.INDEX.decode(blade))
		for pair in paths:
			var before=a.painter.frames[pair.x]
			var now=a.painter.frames[pair.y]
			var hand=Vector2(now[2]-before[2],now[3]-before[3]).length()
			var point=Vector2(now[0]-before[0],now[1]-before[1]).length()
			maximum_hand=maxf(maximum_hand,hand)
			maximum_tip=maxf(maximum_tip,point)
			assert(hand<10. and point<52.,str([blade,pair,hand,point]))
	print(paths.size()*3," pairs of successive poses across all three blades.")
	print(trials," starts, braking steps and action entries. Largest running displacement in local coordinates ",maximum_hand," at grip and ",maximum_tip," at point.")
	a.queue_free()
	await create_timer(.38).timeout
	quit()
