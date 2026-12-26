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
					var part=m.paint.filter(func(p):return p[2] in a.bestiary.table.aegis)
					assert(part.size()==1)
					assert(part[0][3].origin.distance_to(m.rim)<.001)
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
					assert(not m.paint.any(func(p):return p[2] in a.bestiary.table.aegis))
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

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.level=1
	a.loot_count=0
	await guard_bearers()
	a.queue_free()
	await create_timer(.39).timeout
	quit()
