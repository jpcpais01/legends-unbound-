extends "res://tests/atlas.gd"

func fatal(page,foe,name):
	a.hero_hp=1.
	a.invul=.0
	a.arena.impact(foe)
	assert(a.panel=="death" and a.elegy.page==page)
	assert(a.elegy.move==name)
	a.set_panel("field")
	assert(a.overlay.field.page==page)
	a.toggle()
	assert(a.panel=="death")
	a.choose(0)
	assert(a.panel=="" and a.hero_hp==a.maximum())
	assert(a.elegy.page==-1 and a.elegy.rising)

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	var ui=a.overlay
	var e=a.elegy
	var stock=ui.field.SPECIMEN.STOCK
	for page in stock.size():
		var entry=stock[page]
		var foe=a.spawn(entry[0],entry[1],Vector2.ZERO,entry[1]==a.TACTICS.CHIEF)
		foe.pattern=entry[2]
		if page==8:foe.verb=a.storm.SWOOP
		fatal(page,foe,ui.field.NOTES[page][1])
	# A last volley from a foe already out of the playfield. A nearer
	# Nightjaw remains alive between the victim and the remote caster.
	for kind in ["caster","glass","sender","harpoon"]:
		a.restart()
		var page={"caster":1,"glass":9,"sender":4,"harpoon":8}[kind]
		var entry=stock[page]
		var caster=a.spawn(entry[0],entry[1],Vector2.ZERO,entry[1]==a.TACTICS.CHIEF)
		caster.pattern=a.TACTICS.SLAM
		caster.hp=.0
		a.enemies.erase(caster)
		a.hero_hp=5.
		var sent={"p":a.hero-Vector2(34.,.0),"v":Vector2(681.,.0),"len":.5,"age":.278,
			"foe":true,"id":entry[0],"ink":0,"damage":47.,"source":caster.p,"offset":Vector2.ZERO}
		if kind=="harpoon":
			sent.harpoon=true
			sent.caster=caster
		else:sent[kind]=caster
		if kind=="sender":sent.needle=true
		a.shots.append(sent)
		a.arena.missiles(1./60.)
		assert(a.panel=="death" and e.page==page)
		assert(e.move=={"caster":"Volley","glass":"Glassfall","sender":"Silken Volley","harpoon":"Glass Harpoons"}[kind])
		var text=e.source+"    ·    "+e.move
		assert(ui.size_of(text,19)<419. and ui.size_of(e.hint,19)<419.)
		for k in 70:
			a._process(1./60.)
			if k<38:
				ui.press(a.center+Vector2(232,165),7,true)
				ui.release(7)
			assert(a.panel=="death")
		assert(e.age<.0)
		await process_frame
		await process_frame
		tap(15)
		assert(a.panel=="field" and ui.field.page==page)
		a.toggle()
		await wait_for_panel()
		tap(0)
		assert(a.panel=="" and e.rising and e.age==.0)
		a._process(.01)
		assert(e.kneel()>.6)
		tap_point(ui.button_center(0))
		a._process(.01)
		assert(e.age<.0 and e.kneel()==.0 and a.swing>.0)
	var total=0
	for k in e.RESPONSES:
		assert(ui.size_of(e.RESPONSES[k],19)<416.)
	for hz in [24.,30.,60.,90.,144.]:
		for instant in [.0,.11,.21,.31,.41,.62]:
			a.restart()
			a.damage(990.)
			assert(a.panel=="death" and e.page==-1 and e.source=="")
			a.choose(0)
			for i in roundi(hz*instant):a._process(1./hz)
			var finger=Vector2(272,460)
			contact(4,finger)
			drag(4,finger+Vector2(92.,.0))
			a._process(1./hz)
			assert(e.age<.0 and a.velocity.x>0.)
			contact(4,finger,false)
			total+=1
	a.queue_free()
	await create_timer(.34).timeout
	print("Ten guide matches, four posthumous volleys, protected retries and ",total," immediate exits from the return pose.")
	quit()
