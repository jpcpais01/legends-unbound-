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
	var mix=a.mix
	var fx=AudioServer.get_bus_index("Effects")
	var music=AudioServer.get_bus_index("Score")
	assert(fx>0 and music>0 and music!=fx)
	assert(AudioServer.get_bus_effect_count(0)==1)
	assert(AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter)
	assert(mix.stems.get_sync_stream(0)==mix.sounds.theme)
	assert(mix.stems.get_sync_stream(1)==mix.sounds.pulse)
	for key in mix.STREAMS+mix.PLACES+mix.SHORT+mix.ALERTS:
		var s=mix.sounds[key]
		assert(s.get_length()>.15)
		if key in ["pulse","theme"]:assert(is_equal_approx(s.get_length(),64.))
		if key in mix.PLACES:assert(s.loop)
		if key in mix.SHORT:assert(s is AudioStreamWAV and s.format==AudioStreamWAV.FORMAT_16_BITS)
		if key in mix.ALERTS:assert(not s.stereo)
	var forms=[]
	for m in a.enemies:
		var index=mix.species(m)
		if index in forms:continue
		forms.append(index)
		mix.clear()
		m.p=a.hero+Vector2(350,-82)
		mix.warning(m)
		assert(mix.objects[0].p.position==m.p)
		assert(mix.objects[0].p.stream==mix.sounds[mix.ALERTS[index]])
		mix.contact(m,2,true)
		assert(mix.objects[1].p.stream==mix.sounds[mix.IMPACT[index]])
		assert(mix.direct[0].p.stream==mix.sounds.rend)
	assert(forms.size()==9)
	mix.clear()
	for blade in mix.BLADE.SOUNDS:
		for i in 4:
			mix.clear()
			mix.swing(blade[i],i)
			var first=mix.direct[0].p
			var loudness=first.volume_db
			assert(first.stream==mix.sounds[blade[i]] and loudness<=-7.5)
			mix.elapsed+=.383
			mix.swing(blade[i],i)
			var repeat=mix.direct[1].p if mix.direct[1].p.playing else first
			assert(repeat.volume_db<loudness)
			assert(repeat.pitch_scale>=.96 and repeat.pitch_scale<=1.04)
	mix.clear()
	a.music_level=.317
	a.effects_level=.223
	a.apply_audio()
	for bus in [fx,music]:
		var expected=a.effects_level if bus==fx else a.music_level
		assert(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)),expected))
	a.effects_level=.0
	a.apply_audio()
	assert(AudioServer.is_bus_mute(fx) and not AudioServer.is_bus_mute(music))
	mix.play("hammer",-.1,1.,a.hero)
	assert(mix.objects[0].at<0)
	a.effects_level=1.
	a.music_level=.0
	a.apply_audio()
	assert(not AudioServer.is_bus_mute(fx) and AudioServer.is_bus_mute(music))
	a.muted=true
	a.apply_audio()
	assert(AudioServer.is_bus_mute(0))
	a.muted=false
	a.apply_audio()
	for i in 12:mix.play("hit",-19.,1.,a.hero,0)
	mix.play("parry",-8.,1.,a.hero)
	assert(mix.objects[0].p.stream==mix.sounds.parry)
	mix.play("parry",-8.,1.,a.hero)
	assert(mix.objects[1].p.stream==mix.sounds.hit)
	a.started=true
	for i in a.centers.size():
		a.region=i
		a.hero=a.centers[i]
		a.active[i]=true
		a.cleared[i]=(i==5)
		for frame in 110:mix.update(1./60.)
		assert(mix.combat>.72 if i<5 or i==a.WRECK else mix.combat<.06)
		var count=0
		for v in mix.local:
			if v.zone==-1:continue
			count+=1
			assert(v.zone==i and v.gain>.99 and v.p.stream==mix.sounds[mix.PLACES[i]])
		assert(count==1)
	mix.clear()
	a.queue_free()
	await create_timer(.39).timeout
	print("Two synchronized stems, eight islands, stereo locations, collision materials and independent volume controls passed.")
	quit()
