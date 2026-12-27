extends "res://tests/duels.gd"

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.active[0]=true
	a.started=true
	var beat=a.touch_feedback
	assert(not a.vibration)
	beat.cue(beat.CLASH)
	assert(beat.pending==beat.QUIET)
	a.set_panel("settings")
	a.choose(18)
	assert(a.vibration)
	a.vibration=false
	a.journal.load_file()
	assert(a.vibration)
	a.set_panel("")
	for slot in 3:
		if slot:a.painter.wear(a.armory.INDEX.decode(slot))
		for band in 4:
			for i in 16:
				beat.stop()
				far_edge(slot,band,Vector2.from_angle(PI*i/8.),60.)
				var expected=beat.BREAK if band>=2 else beat.TAP if slot==1 else beat.SLICE
				assert(beat.resolve(.017)==expected)
				for k in 6:
					beat.cue(beat.TAP)
					assert(beat.resolve(.017)==beat.QUIET)
				beat.cue(beat.TAP)
				beat.cue(beat.CLASH)
				beat.cue(beat.SLICE)
				assert(beat.resolve(.017)==beat.CLASH)
		await process_frame
	beat.stop()
	a.dash=.15
	a.invul=.2
	a.damage(12)
	assert(beat.resolve(.02)==beat.STEP)
	a.dash=.0
	a.invul=.0
	a.damage(23)
	assert(beat.resolve(.092)==beat.HURT)
	for k in [2,3]:
		beat.stop()
		a.cast=k
		a.release_spell()
		assert(beat.resolve(.001)==(beat.FAN if k==2 else beat.BURST))
	beat.stop()
	a.touch=false
	beat.cue(beat.CLASH)
	assert(beat.pending==beat.QUIET)
	a.controller.active=true
	beat.cue(beat.STEP)
	assert(beat.pending==beat.STEP)
	a.controller.leave()
	assert(beat.pending==beat.QUIET)
	a.set_panel("settings")
	a.choose(11)
	assert(not a.vibration)
	a.queue_free()
	await create_timer(.41).timeout
	print(planted," tactile blade contacts. Burst, fan, evade, hurt, settings, handoff and contact priority passed.")
	quit()
