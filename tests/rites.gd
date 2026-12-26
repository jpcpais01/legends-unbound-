extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	assert(a.filigree.frames.size()==a.WORLD.SITE_COUNT)
	for i in a.WORLD.SITE_COUNT:
		assert(a.filigree.dest[i].get_center()==(a.centers+a.aeries)[i])
		var whole=Rect2(Vector2.ZERO,a.filigree.INLAYS.get_size())
		assert(whole.encloses(a.filigree.frames[i]))
		for j in i:assert(not a.filigree.frames[i].intersects(a.filigree.frames[j]))
	for i in 6:
		assert(a.rites.anchors[i].key==a.rites.TOTEMS[i])
		assert(a.rites.CHIMES[i] in a.mix.sounds)
	for court in [1,2,5]:
		for delay in [.0,.71,1.29]:
			a.fresh(false)
			a.cleared[0]=true
			a.checkpoint=court
			a.restart()
			a.active[court]=true
			a.started=true
			var knot=a.rites.anchors[court].lamps[0][0]
			for m in a.enemies:
				if m.room==court:
					m.hp=.0
					if m.boss:a.kill(m)
			a._process(1./60.)
			assert(a.cleared[court] and a.unspent_blessings==1 and a.panel=="")
			assert(a.rites.waves.size()==1)
			var wave=a.rites.waves[0]
			assert(a.rites.point(wave,.73).is_equal_approx(knot))
			var freeze=a.time
			a.toggle()
			for k in 6:a._process(.05)
			assert(a.time==freeze and a.unspent_blessings==1)
			a.toggle()
			for k in roundi(delay*60):a._process(1./60.)
			if delay<.8:assert(a.panel=="")
			else:assert(a.panel=="boon")
			# Terminate during the last hit, while the path is lighting,
			# or while the player is still reading the choices.
			a.skills.fill(4)
			a.unspent_blessings=0
			a.cleared[court]=false
			assert(not a.journal.load_file())
			a.restart()
			assert(a.skills==[0,0,0] and a.unspent_blessings==1)
			assert(a.cleared[court] and a.panel=="boon")
			assert(a.rites.waves.is_empty() and a.rites.cues.is_empty())
			a.choose(0)
			assert(a.unspent_blessings==0)
			a.retry()
			assert(a.panel=="" and a.skills==[1,0,0])
			assert(a.rites.since(court)>2.)
			assert(a.rites.dates[court]<.0)
			if court==5:assert(a.potions==6 and a.items.all(func(it):return it.k!=2))
	print("Eleven engraved inlays and nine blessing interruptions before, during and after the return of light passed.")
	a.queue_free()
	await create_timer(.32).timeout
	quit()
