extends SceneTree

var a

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func open():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)

func close():
	a.queue_free()
	await create_timer(.27).timeout

func run():
	# Round trip an old-format save with no visitor list, feats or records.
	var cfg=ConfigFile.new()
	for pair in [["cleared",[true,true,false,false,false,false]],["checkpoint",1],
		["skills",[0,1,0]],["ascension",1],["shards",5],["kills",7],["seconds",54.],
		["potions",3],["xp",32],["level",3],["remains",[[Vector2(70,80),1]]]]:
		cfg.set_value("run",pair[0],pair[1])
	cfg.set_value("play","muted",true)
	assert(cfg.save("user://spire.dat")==OK)
	open()
	assert(a.checkpoint==1 and a.hero==a.centers[1] and a.run_time==54.)
	assert(a.loot_count==5 and a.level==3 and a.skills==[0,1,0] and a.muted)
	assert(a.feats.binds==0)
	var saved=a.feats.duplicate()
	saved.erase("binds")
	saved.returns=3
	a.journal.cfg.set_value("run","feats",saved)
	assert(a.journal.restore())
	assert(a.feats.returns==3 and a.feats.binds==0)
	a.feats.binds=2
	assert(a.roost==-1 and a.rescued.count(true)==0 and a.seen[1])
	assert(a.cleared.size()==8 and a.seen.size()==8)
	assert(not a.cleared[a.BELLWATER] and not a.cleared[a.WRECK])
	assert(a.items.size()==2)
	check_wings()
	a.started=true
	# A visitor cannot be collected while the host seal is under attack.
	a.hero=a.aeries[1]
	a.companions.tick(.016)
	assert(not a.rescued[1] and not a.cleared[2])
	a.active[2]=true
	var old=[]
	for m in a.enemies:
		if m.room==2:old.append(m)
	old[0].hp-=597
	old[0].vowed=1
	assert(old[3].kind==a.arena.LANCER and old[3].buckler)
	old[3].buckler=false
	old[1].hp=0.
	a.kill(old[1])
	a.hero=a.aeries[0]
	a.companions.tick(.016)
	assert(a.rescued[0] and a.roost==0)
	assert(a.kills==8)
	var hp=old[0].hp
	a.skills[0]+=1
	a.kills+=1
	a.pad_scale=1.1
	a.save_settings()
	await close()
	open()
	assert(a.kills==8 and a.rescued[0] and a.roost==0)
	assert(a.feats.binds==2 and a.feats.returns==3)
	assert(a.skills==[0,1,0] and is_equal_approx(a.pad_scale,1.1))
	assert(a.hero.distance_to(a.aeries[0])<50.)
	assert(a.clear_bases(a.hero).distance_to(a.hero)<.1)
	var count=0
	for m in a.enemies:
		if m.room==2:
			if m.boss:assert(absf(hp-m.hp)<.01 and m.vowed==1)
			if m.kind==a.arena.LANCER:assert(not m.buckler)
			count+=1
	assert(count==old.size()-1)
	a.save()
	a.retry()
	assert(a.survivors.has(2) and a.survivors[2].size()==old.size()-1)
	# Previous roster entries ended at "enraged". Reopen that layout
	# and leave the guardian's special attack available.
	for e in a.survivors[2]:e.resize(4)
	a.restart()
	for m in a.enemies:
		if m.room==2 and m.boss:assert(m.vowed==0 and absf(hp-m.hp)<.01)
	a.started=true
	for i in [2,1]:
		var parent=a.WORLD.PARENTS[i]
		a.cleared[parent]=true
		a.hero=a.aeries[i]
		a.companions.tick(.016)
		assert(a.rescued[i])
	for i in 90:a.companions.tick(1./60.)
	a.cleared[3]=false
	a.active[3]=true
	a.hero=a.centers[3]+Vector2(0,51)
	a.companions.start()
	a.items.clear()
	a.hero_hp-=38.
	var old_hp=a.hero_hp
	a.drop(a.hero+Vector2(216,-12),0,false)
	for i in 94:
		a.companions.tick(1./60.)
		a.pickup(1./60.)
	assert(a.items.is_empty() and a.loot_count==6 and a.hero_hp==old_hp+9.)
	for i in [0,1]:
		var foe=a.nearest(274.)
		var life=foe.hp
		a.companions.call_to(i,foe)
		for j in 35:a.companions.tick(1./60.)
		assert(foe.hp<life and a.feats.darts==i+1)
	a.cleared.fill(true)
	a.checkpoint=4
	a.roost=-1
	a.win()
	assert(a.records.wins==1 and a.records.full==1)
	await close()
	open()
	assert(a.panel=="victory" and a.records.full==1 and a.feats.darts==2)
	a.choose(0)
	assert(a.ascension==2 and a.rescued.count(true)==0 and a.skills==[0,1,0])
	assert(a.records.full==1 and not a.cleared[0])
	a.retry()
	assert(a.ascension==2 and a.skills==[0,1,0])
	a.fresh(false)
	await close()
	open()
	assert(a.records.wins==1 and a.kills==0 and a.ascension==0)
	print("Old saves, settings isolation, retreats, three companions and resumable victory passed.")
	await close()
	quit()

func check_wings():
	var poses=preload("res://poses.gd")
	var total=0
	var max_error=.0
	var count=0
	for rig in a.companions.airborne:
		var min_span=INF
		var max_span=.0
		for i in 23:
			var heading=(i+.23)*TAU/23.
			var tilt=.62*cos(heading)
			var dive=.71*sin(heading)
			rig.animate(heading,.0,tilt,dive)
			var first=rig.frames
			for j in 87:
				var active=poses.rotation(rig.frames,18)
				rig.animate(heading,(1.+j)/87.,tilt,dive)
				var axis=(rig.look*rig.FLAT).normalized()
				assert(axis.dot(Vector2.from_angle(heading))>.99999)
				assert(absf(poses.rotation(rig.frames,18).determinant()-1.)<.0001)
				assert(active.get_rotation_quaternion().angle_to(poses.rotation(rig.frames,18).get_rotation_quaternion())<.18)
				assert(rig.shape.has_point(rig.xy(rig.AXLE)/rig.scale))
				var lower=poses.rotation(rig.frames,24)
				if lower.y.dot(poses.rotation(rig.frames,18).y)<.973:count+=1
				for bone in 4:
					var root=poses.position(rig.frames,15+bone*3)
					max_error=maxf(max_error,root.distance_to(rig.hinges[bone]))
					assert(rig.shape.has_point(rig.xy(root)/rig.scale))
				min_span=minf(min_span,rig.shape.size.x)
				max_span=maxf(max_span,rig.shape.size.x)
				total+=1
			for n in 33:assert(first[n].distance_to(rig.frames[n])<.0001)
		assert(max_span>min_span*1.35)
	assert(count>total/2 and max_error<.0001)
	print(total," wing poses • ",max_error," px joint error, ",count," independent downstrokes and returns.")
