extends SceneTree

var a
var poses=0
var contacts=0
var trials=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func examine(form,angle,phase):
	var chief=form in [2,3,4,5,6]
	var m=a.spawn(form-2 if chief else 0,form if form<=1 else 2 if chief else form-4,Vector2.ZERO,chief)
	var bearing=Vector2.from_angle(PI*angle/8.)*Vector2(1.,a.FLOOR_Y)
	m.dir=bearing.normalized()
	m.target=m.p+bearing*128.
	m.pattern=2 if form==4 else angle%4
	m.hit=.15
	m.phase=phase
	m.motion=.73
	m.hp=-7.
	m.recoil=bearing*-14.
	a.bestiary.pose(m,a.time)
	var start=m.head_box
	var before=m.harness.frames.duplicate()
	var cast=m.cast_box
	var look=m.harness.look
	var f=a.aftermath.begin(m)
	assert(a.aftermath.CUES[form] in a.mix.sounds)
	assert(f.id==form and f.m==m)
	assert(f.parts.size()==a.aftermath.PIECES[form])
	for bit in f.parts:assert(a.etchings.has(bit[0]))
	var last=1.
	for u in [.0,.055,.094,.132,.179,.236,.324,.397,.416,.442,.492,.53,.57,.621,.717,.83,.97]:
		f.t=f.len*u
		a.aftermath.advance(f)
		a.aftermath.pose(f)
		assert(m.p==f.p and m.hp<.0 and not m.cutting)
		if u==.0:
			assert(m.harness.frames.size()==before.size())
			for row in before.size():
				assert(m.harness.frames[row].is_equal_approx(before[row]),str([form,row,u]))
			assert(cast.is_equal_approx(m.cast_box) and look.is_equal_approx(m.harness.look))
		assert(a.aftermath.opacity(f)<=last)
		last=a.aftermath.opacity(f)
		if u>.8:assert(last==.0)
		if u>.235:assert(m.hit==.0 or f.t<.15)
		for row in m.harness.frames:assert(row.is_finite())
		var shade=m.harness.shadow
		var offset=Vector2(.48,.31)*m.get("aloft",.0)
		assert(m.cast_box.grow(.003).encloses(Rect2(offset+shade.position*m.harness.scale,shade.size*m.harness.scale)))
		if form==4 and u>.421 and u<.73:
			assert(absf(m.mallet_height-31.)<.003)
			contacts+=1
		if form in [6,8]:
			var king=form==6
			var axes=a.bestiary.armament(king,m.pattern,m.phase,.0,.5)
			a.bestiary.yield_weapon(axes,king,a.bestiary.collapse,a.bestiary.settle,a.bestiary.flinch_back)
			assert(axes[1].z>=-.001)
			assert(absf(axes[1].distance_to(axes[0])-(136. if king else 126.))<.002)
			if u>.59:
				assert(absf(axes[1].z-1.)<.002)
				contacts+=1
		poses+=1
	assert(m.head_box.get_center().distance_to(start.get_center())>1.)
	a.fx_tick(32.)
	assert(a.effects.is_empty())
	a.enemies.clear()
	trials+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.apply_audio()
	a.enemies.clear()
	a.effects.clear()
	assert(a.aftermath.BUD.get_size()==Vector2(8*158,5*126))
	assert(a.aftermath.BUD.get_image().get_format()==Image.FORMAT_L8)
	var mask=load("res://art/fracture.png").get_image()
	assert(mask.get_format()==Image.FORMAT_L8 and mask.get_size()==Vector2i(256,256))
	for form in 9:
		for angle in 16:
			for u in [-1.,.391,.62]:examine(form,angle,u)
		await process_frame
	var m=a.spawn(0,0,Vector2.ZERO)
	a.strike(m,900.,Vector2.LEFT,a.AQUA)
	assert(m.hp<.0)
	var kills=a.kills
	var loot=a.items.size()
	a.kill(m)
	assert(kills==a.kills and loot==a.items.size())
	a.toggle()
	var lock=m.fallen
	for i in 12:a._process(.05)
	assert(m.fallen==lock)
	a.toggle()
	a._process(.061)
	assert(m.fallen>lock)
	print(trials," defeats, ",poses," checks on animated skeletons, ",contacts," planted tips. No second reward or motion while paused.")
	a.queue_free()
	await create_timer(.41).timeout
	quit()
