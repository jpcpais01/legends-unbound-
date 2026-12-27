extends SceneTree

var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func sword_gap():
	var display=a.figures
	var saved=a.blade_path
	var phase=a.swing
	a.shots.clear()
	for i in 16:
		var angle=TAU*i/16.
		var h=Vector2(127.,157.)
		var tip=h+Vector2(62,-94).rotated(angle)
		var tail=h+Vector2(100,-53).rotated(angle)
		a.blade_path=[[h+Vector2(100,0).rotated(angle),h,.25],[tail,h,.31],[tip,h,.385]]
		a.swing=.385
		display.clear_sky(h)
		assert(display.space(tip)<.01)
		assert(display.space(h.lerp(tip,.57))<.01)
		assert(display.space(tail+Vector2(32.,6.),Vector2(33.,7.))<.01)
		assert(display.space(h-(tip-h))>.999)
		for f in [.17,.74]:
			a.swing=f
			display.clear_sky(h)
			assert(display.space(tip)>.999 and display.space(tail)>.999)
	a.swing=phase
	a.blade_path=saved

func labels():
	# Volley + finish, point-blank with the king. Each direction has
	# different regalia and a different transformed face rectangle.
	var figures=a.figures
	var count=0
	a.enemies.clear()
	var foe=a.arena.create(4,2,Vector2.ZERO,true)
	a.active[4]=true
	a.overlay.chief=foe
	a.position=Vector2(640,392)
	a.hero=Vector2.ZERO
	for i in 16:
		foe.dir=Vector2.from_angle(PI*i/8.)
		foe.p=-foe.dir*92.
		foe.phase=.13
		a.bestiary.pose(foe,.7)
		a.effects.clear()
		for value in ["419","303","CRIT 591","GUARD BREAK"]:
			a.pop(a.score_position(foe,true),a.GOLD,value)
		for frame in 17:
			foe.phase+=.034
			a.bestiary.pose(foe,.7+frame*.017)
			figures.prepare()
			for f in a.effects:
				var pos=figures.position_of(f,27 if f.val.begins_with("CRIT") else 23)
				var box=figures.footprint(pos,f.width)
				for mask in figures.masks:assert(not box.intersects(mask.grow(-5.)))
				for lane in figures.lanes:assert(not box.intersects(lane.grow(-4.)))
				figures.lanes.append(box)
				count+=1
			a.fx_tick(.017)
	print(count," staged numbers avoided the helm, crown and adjacent labels.")

func prediction():
	var display=a.figures
	var ui=a.overlay
	var n=0
	var max_speed=.0
	a.started=true
	a.active[0]=true
	a.cleared[0]=false
	a.region=0
	a.enemies.clear()
	a.hero=Vector2.ZERO
	a.camera=Vector2(22,-37)
	var foe=a.spawn(0,a.TACTICS.CHIEF,Vector2(128,-19),true)
	foe.pattern=a.TACTICS.SLAM
	foe.target=Vector2(21.,-26.)
	a.touch=true
	ui.chief=foe
	for screen in [Vector2(1280,720),Vector2(1616,720),Vector2(1280,960)]:
		a.bounds=screen
		a.center=screen*.5
		a.position=(a.center-a.camera).round()
		for rate in [24,30,60,90,120,144]:
			a.renown.reset()
			a.effects.clear()
			var crit=a.pop(Vector2(162,-64),a.GOLD,"CRIT 314")
			var old=Vector2.INF
			var previous=.0
			for i in floori(rate*.714):
				var t=float(i)/rate
				a.time=t+7.
				crit.t=t
				foe.phase=t
				foe.p=Vector2(279.-268.*smoothstep(.096,.304,t),-22.)
				a.bestiary.pose(foe,a.time)
				a.position=(a.center-a.camera+Vector2(154.*t,34.*sin(4.*t))).round()
				display.clear_sky(a.hero+a.painter.hood(a.hero_key()))
				display.reserve(foe)
				if t>.31 and t<.49:assert(display.warning_gap(foe.target,5.)<.04)
				if t>.62:assert(display.alerts.is_empty())
				display.prepare()
				var now=display.position_of(crit,27)
				var amount=display.legibility(crit,now)
				if i:
					var v=old.distance_to(now)*rate
					assert(v<389.2,str([screen,rate,i,v]))
					assert(absf(amount-previous)*rate<21.02)
					max_speed=maxf(v,max_speed)
				assert(now==display.position_of(crit,27))
				assert(absf(display.legibility(crit,now)-amount)<.001)
				old=now
				previous=amount
				n+=1
	a.resized()
	print(n," live placements across three aspect ratios, six rates and moving masks. Peak ",max_speed," px/s.")

func coverage():
	a.fresh(false)
	a.active[4]=true
	a.region=4
	a.enemies.clear()
	var king=a.spawn(4,2,Vector2.ZERO,true)
	king.mantle=1.5
	a.bestiary.pose(king,3.)
	var guard=a.spawn(4,4,Vector2(131,-41))
	var shade=a.spawn(4,4,Vector2(-203,-73))
	for m in [guard,shade]:
		m.dir=Vector2.LEFT
		a.bestiary.pose(m,3.)
	a.tells.sightlines(king)
	assert(a.tells.sheltered)
	var targets=a.tells.watchers
	assert(targets[0].x>king.p.x and targets[1].x<king.p.x)
	var weight=targets[0].w
	shade.phase=.23
	a.tells.sightlines(king)
	assert(targets[0].x<king.p.x and targets[0].w>weight)
	shade.p.y=king.p.y+4.
	guard.p=king.p+king.head_box.get_center()-guard.head_box.get_center().lerp(Vector2.ZERO,.215)
	a.tells.sightlines(king)
	assert(not a.tells.sheltered)
	for i in 16:
		king.dir=Vector2.from_angle(PI*i/8.)
		a.bestiary.pose(king,4.)
		shade.p=king.p+Vector2(-203.,-49.)
		guard.hp=.0
		a.tells.sightlines(king)
		assert(a.tells.sheltered and targets[0].x<king.p.x and targets[1]==Vector4.ZERO)
		a.tells.sightlines(null)
		assert(not a.tells.sheltered)
	var bear={"z":.0,"m":king}
	var pawn={"z":.0,"m":guard}
	assert(a.depth_before(bear,pawn) and not a.depth_before(pawn,bear))
	assert(not a.depth_before(bear,bear) and not a.depth_before(pawn,pawn))
	print("Both royal guards, interrupted telegraphs and all sixteen masks left the crown visible.")

func volley():
	a.fresh(false)
	a.started=true
	a.enemies.clear()
	a.effects.clear()
	var foe=a.arena.create(4,2,Vector2.ZERO,true)
	foe.p=Vector2(80,0)
	var total=0.
	for bolt in 5:
		var before=foe.hp
		a.strike(foe,30.,Vector2.RIGHT,a.AQUA,.5,true)
		total+=before-foe.hp
		if bolt==1:
			a.strike(foe,31.,Vector2.RIGHT,a.GOLD,.6,true,true,.37)
		a.fx_tick(.012)
	var labels=a.effects.filter(func(e):return e.type=="text")
	assert(labels.size()==2)
	assert(labels[0].val=="CRIT "+str(roundi(total)) and labels[1].damage<total)
	assert(a.effects.filter(func(e):return e.type=="cut").size()==2)
	a.fx_tick(.16)
	a.strike(foe,30.,Vector2.RIGHT,a.AQUA,.5,true)
	assert(foe.last_number.damage<total and not is_same(foe.last_number,labels[0]))
	a.strike(foe,30.,Vector2.RIGHT,a.AQUA,.5,false)
	assert(a.effects.filter(func(e):return e.type=="text").size()==4)
	print("Five returned shots shared one impact and one exact total. Blades and later volleys stayed separate.")

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.started=true
	a.position=Vector2(640,385)
	a.enemies.clear()
	var hits=0
	for j in 9:
		var boss=j>=2 and j<=6
		var m=a.arena.create(j-2 if boss else 0,[0,1,2,2,2,2,2,3,4][j],Vector2.ZERO,boss)
		m.p=Vector2(116,2)
		for n in 3:
			a.effects.clear()
			a.face=Vector2.RIGHT
			a.swing=.38
			a.combo=n
			a.strike(m,36.,a.face,a.GOLD if n==2 else a.AQUA,1.,n==2,true)
			var f=a.effects[0]
			var material=9 if j==8 and n==0 else j
			assert(f.type=="cut" and f.bits.size()==(9 if material==9 else 6 if n==2 else 4))
			assert(a.etchings.has(f.key))
			for bit in f.bits:
				assert(bit[0].begins_with("fleck%d_"%material))
				assert(a.etchings.has(bit[0]))
				f.t=.0
				var start:Vector2=a.impacts.foot(f,bit)-Vector2(0,a.impacts.elevation(f,bit))
				assert(start.distance_to(f.p)<.001)
				f.t=bit[3]
				assert(a.impacts.elevation(f,bit)<.001)
				f.t+=.015
				assert(a.impacts.elevation(f,bit)>.0)
			assert(m.last_number.p.y<m.p.y-90. or absf(m.last_number.p.x-m.p.x)>70.)
			hits+=1
	a.enemies.clear()
	for i in 16:
		a.restart()
		a.started=true
		a.enemies.clear()
		a.face=Vector2.from_angle(PI*i/8.)
		a.damage(24.,-a.face)
		assert(a.hero_hp==a.maximum()-24.)
		var p=a.hero
		for j in 5:
			a.update_hero(1./60.)
			var ix=a.hero_key()-a.painter._row(a.face)
			assert(ix>=a.painter.RECOIL and ix<a.painter.DRIVE)
		assert((a.hero-p).dot(a.face)<-.5)
		a.trigger(0)
		a.update_hero(.01)
		assert(a.swing>0. and a.hero_key()<a.painter._row(a.face)+a.painter.EVADE)
		a.trigger(1)
		a.update_hero(.01)
		assert(a.dash>0. and a.recoil==Vector2.ZERO)
	# Count the exact impact delay inside arbitrary time steps.
	for hz in [30.,60.,90.,120.,144.]:
		a.restart()
		a.enemies.clear()
		a.started=true
		a.active.fill(false)
		a.stop=.024
		var stamp=a.run_time
		for i in 14:a.play_tick(1./hz)
		assert(absf((a.run_time-stamp)+.024-14./hz)<.00001)
	# Walk a label along each HUD edge. The minimap, orbs, pause button
	# and all five pads retain their live touch areas when a crit lands.
	a.fresh(false)
	a.touch=true
	a.overlay.refresh(.01)
	assert(a.overlay.chief!=null)
	var mapped=0
	for span in [Vector2(1280,720),Vector2(1280,960),Vector2(1640,720)]:
		a.bounds=span
		a.center=span*.5
		a.overlay.queue_redraw()
		await process_frame
		await process_frame
		var ui=a.overlay
		assert(ui.map_box.has_area())
		for pad in [.82,1.,1.22]:
			a.pad_scale=pad
			for i in range(-60,int(span.x+60),29):
				for j in [-100.,.0,98.,206.,560.,812.,1100.]:
					for w in [27.,84.]:
						var p=a.figures.safe(Vector2(i,j),w)
						var r=Rect2(p-Vector2(w,29),Vector2(w*2,36.))
						assert(Rect2(Vector2.ZERO,span).encloses(r))
						assert(not r.intersects(ui.map_box) and not r.intersects(ui.pause_box))
						assert(not r.intersects(Rect2(a.center.x-204,19.,408.,58.)),str(r," ",span," boss ",ui.chief!=null," ",p))
						for k in 5:
							var b=ui.button_center(k)
							assert(b.distance_to(b.clamp(r.position,r.end))>ui.radius(k))
						mapped+=1
	a.resized()
	volley()
	sword_gap()
	labels()
	prediction()
	coverage()
	print(hits," impact signatures, 16 cancellable reactions, precise hit pause at five display rates and ",mapped," HUD clearance probes.")
	a.queue_free()
	await create_timer(.39).timeout
	quit()
