extends SceneTree

var a
const AI=preload("res://encounters.gd")

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func guard_bearers():
	var room=4
	a.region=room
	a.active[room]=true
	a.cleared[room]=false
	a.face=Vector2.RIGHT
	a.swing=.38
	var checks=0
	var angles=0
	var wobble=.0
	var highest=.0
	var low=1000.
	for i in 16:
		var dir=Vector2.from_angle(PI*i/8.)
		for angle in [0,2,4,8,-2,-4]:
			var at=dir.rotated(angle*PI/8.)*AI.FLAT
			for opening in [-1.,.04,.41,.62,.75,.99]:
				for action in 3:
					a.time=5.+i*.0933
					a.effects.clear()
					a.enemies.clear()
					a.hero=a.centers[room]+at*91.
					a.face=-at.normalized()
					var m=a.spawn(room,AI.LANCER,Vector2.ZERO)
					m.phase=opening
					m.pattern=AI.LANCE
					m.dir=(dir*AI.FLAT).normalized()
					m.entered=true
					a.bestiary.pose(m,a.time)
					assert(m.buckler and m.has("rim"))
					var frame=m.harness.frames
					var anchor=a.painter.BOOK.position(frame,3)
					var normal=a.painter.BOOK.rotation(frame,3)
					assert(absf(normal.determinant()-1.)<.0001)
					assert(m.harness.xy(anchor).distance_to(m.rim)<.001)
					# The leather grip sits 13 units behind the boss.
					assert((anchor-13.*normal.x).distance_to(a.painter.BOOK.position(frame,39))<.001)
					var q=m.p+m.rim
					var hand=m.hilt
					var point=m.edge
					var before=a.feats.breaks
					a.strike(m,100.,a.face,a.GOLD,1.,action==1,action!=2)
					assert(a.feats.breaks==before+1)
					assert(not m.buckler and m.connected and m.phase<.0 and m.broken>.0)
					var guarded=abs(angle)<=2 and opening not in [.41,.62,.75]
					var expected=100 if action==2 else 206 if action==1 else 61 if guarded else 125
					assert(m.max-m.hp==expected,str(i," ",angle," ",action," ",opening," ",m.max-m.hp))
					if guarded and action==0:assert(m.last_impact.is_equal_approx(q))
					var pieces=a.effects[0]
					assert(pieces.type=="cut" and pieces.bits.size()==9 and pieces.p.is_equal_approx(q))
					a.bestiary.pose(m,a.time)
					assert(not m.cutting)
					assert(a.painter.BOOK.rotation(m.harness.frames,3).determinant()==.0)
					wobble=maxf(wobble,maxf(hand.distance_to(m.hilt),point.distance_to(m.edge)))
					assert(wobble<.001)
					if action==1 and angle==0:
						for k in range(1,36):
							var dt=k/60.
							m.broken=maxf(.0,.59-dt)
							m.hit=maxf(.0,.15-dt)
							a.bestiary.pose(m,a.time+dt)
							assert(not m.cutting)
							highest=maxf(highest,point.distance_to(m.edge))
							point=m.edge
							angles+=1
					m.broken=.0
					a.strike(m,100.,a.face,a.GOLD,1.,false,true)
					assert(a.feats.breaks==before+1 and m.max-m.hp==expected+100)
					checks+=1
		await process_frame
	for i in [false,true]:
		for u in 101:
			for pattern in 5:
				for k in 21:
					var v=k*.05
					var data=a.bestiary.armament(i,pattern,u*.01,.0,1.,v,v)
					assert(absf(data[1].distance_to(data[0])-(136. if i else 126.))<.002)
					low=minf(low,data[1].z)
	print(checks," shield breaks and ",angles," recovery frames. Displacement at break ",wobble,", largest tip step ",highest,", lowest point ",low)
	assert(highest<30. and low>=-.01)

func summoning():
	var checks=0
	var samples=0
	for room in [1,2,3]:
		a.region=room
		a.active[room]=true
		a.cleared[room]=false
		var place:Vector2=a.centers[room]
		var kind=[0,AI.SPINDLE,AI.LANCER,AI.JAW][room]
		assert(a.GATE.LEAF[room-1] in a.etchings)
		assert(a.GATE.SEAL[room-1] in a.etchings)
		assert(a.GATE.SOUND[room-1] in a.mix.sounds)
		var tallest=.0
		var crest=.0
		for i in 16:
			var dir=Vector2.from_angle(PI*i/8.)
			a.hero=place+dir*AI.FLAT*143.
			a.face=a.hero.direction_to(place)
			for hz in [24.,60.,90.,144.]:
				a.time=i*.37+room*.44
				a.enemies.clear()
				a.effects.clear()
				a.arena.summon(room,kind,Vector2.ZERO)
				var m=a.enemies[0]
				m.hp=1.e6
				m.max=m.hp
				m.dir= -a.face
				# Aim, mouse selection, damage and the visible creature
				# become available together. No stored blow behind a gate.
				var pos=m.p+a.position-Vector2(0,51.)
				assert(not a.can_hit(m) and a.orders.under(pos)==null)
				a.bursts=[{"p":a.hero,"t":.0,"struck":[]}]
				a.update_bursts(.217)
				var formed=false
				var last=.0
				while m.arrival>.0:
					var was=a.can_hit(m)
					var dt=1./hz
					a.time+=dt
					a.arena.tick(dt)
					a.bestiary.pose(m,a.time)
					assert(m.phase<.0)
					var now=a.can_hit(m)
					assert(a.GATE.solid(m)>=last)
					last=a.GATE.solid(m)
					assert((a.nearest(248.)!=null)==now)
					assert((a.sword_focus(251.)!=null)==now)
					assert((a.orders.under(pos)!=null)==now)
					if not now:
						assert(not formed)
						a.strike(m,35.,a.face,a.GOLD)
						assert(m.hp==m.max)
					else:
						assert(a.GATE.solid(m)>.999)
						tallest=maxf(tallest,m.top)
						crest=maxf(crest,-m.head_box.position.y)
						if not was:formed=true
					samples+=1
				assert(formed and a.GATE.reveal(m)>.999)
				a.bursts=[{"p":a.hero,"t":.0,"struck":[]}]
				a.update_bursts(.216)
				assert(m.hp<m.max)
				checks+=1
			if i%4==0:await process_frame
		print("Court ",room," head ",crest,"  high ",tallest, "  gauge ",a.BAR_HEIGHT[kind])
		assert(crest<a.BAR_HEIGHT[kind]-5. and tallest<a.BAR_HEIGHT[kind]-7.)
	print("Checked ",checks," arrivals over ",samples," frames. Aim, health, contact and shadow aligned.")


func opening_moment():
	var checks=0
	for room in [1,2,3]:
		var place:Vector2=a.centers[room]
		var kind=[0,AI.SPINDLE,AI.LANCER,AI.JAW][room]
		for i in 16:
			var dir=Vector2.from_angle(PI*i/8.)
			a.region=room
			a.hero=place-dir*93.
			a.face=dir
			a.swing=.4
			a.combo=0
			a.empowered=false
			a.started=true
			for weapon in 3:
				for forming in [true,false]:
					a.enemies.clear()
					a.effects.clear()
					a.cut_hits.clear()
					a.shots.clear()
					var m=a.spawn(room,kind,Vector2.ZERO)
					m.arrival=a.GATE.FORMED+(.0001 if forming else -.0001)
					match weapon:
						0:
							a.slash(.28,.4)
							assert(a.cut_hits.is_empty()==forming,str([room,i,weapon,forming]))
						1:
							a.bursts=[{"p":a.hero,"t":.0,"struck":[]}]
							a.update_bursts(.217)
						2:
							a.shots.append({"p":a.hero,"v":a.face*730.,"foe":false,"len":2.})
							a.arena.missiles(.179)
							assert(a.shots.is_empty()!=forming)
					assert((m.hp==m.max)==forming)
					checks+=1
	print(checks," live blade, burst and missile contacts within 0.1 ms of the solid frame.")


func arrival_contact():
	var checks=0
	var deaths=0
	for room in [1,2,3]:
		a.region=room
		var place:Vector2=a.centers[room]
		var kind=[0,AI.SPINDLE,AI.LANCER,AI.JAW][room]
		for i in 16:
			var dir=Vector2.from_angle(PI*i/8.)
			a.hero=place-dir*151.
			a.face=dir
			for hz in [24.,60.,90.,144.]:
				var dt=1./hz
				a.time=i*.37+room*.44
				a.enemies.clear()
				a.effects.clear()
				a.arena.summon(room,kind,Vector2.ZERO)
				var m=a.enemies[0]
				m.hp=1.e6
				m.max=m.hp
				m.dir=-a.face
				m.arrival=a.GATE.FORMED-.0001
				var where=m.home
				a.strike(m,35.,dir,a.GOLD)
				var stun=m.broken
				a.time+=dt
				a.arena.tick(dt)
				assert(m.arrival>.0 and m.home==where)
				assert((m.p-where).dot(dir)>.005)
				if kind==AI.LANCER:assert(stun>.4 and is_equal_approx(m.broken,stun-dt))
				checks+=1
				# A fatal opening hit keeps the last pose and its shadow
				# exactly, and the empty petals finish their animation.
				a.bestiary.pose(m,a.time)
				var before=m.harness.frames.duplicate()
				var prior=m.cast_box
				m.hp=.0
				var arrival=m.arrival
				var f=a.aftermath.begin(m)
				a.aftermath.advance(f)
				a.aftermath.pose(f)
				assert(before.size()==m.harness.frames.size())
				for j in before.size():assert(before[j].is_equal_approx(m.harness.frames[j]))
				assert(prior.is_equal_approx(m.cast_box))
				f.t=dt
				a.aftermath.advance(f)
				assert(is_equal_approx(m.arrival,arrival-dt))
				f.t=.41
				a.aftermath.advance(f)
				assert(m.arrival==.0)
				deaths+=1
			if i%4==0:await process_frame
	print(checks," opening impacts react immediately. ",deaths," fatal contacts preserve the pose and seal.")

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.level=1
	a.loot_count=0
	await guard_bearers()
	await summoning()
	opening_moment()
	await arrival_contact()
	a.queue_free()
	await create_timer(.39).timeout
	quit()
