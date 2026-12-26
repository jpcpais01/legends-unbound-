extends SceneTree

var a
var rng=RandomNumberGenerator.new()

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func route_probe():
	# Tangential impulse is bounded by the player's actual input. An angled
	# approach cannot convert a short tap toward a wall into a full strafe.
	a.cleared[4]=false
	for signum in [-1,0,1]:
		var slug=Vector2(-signum*.11,-1.).normalized()
		var p=a.exit_point()+Vector2(71*signum,124.)
		for i in 3:
			var start=p
			for step in 11:
				p=a.move(p,slug*16.667)
				assert(p.y>=a.exit_point().y+30.)
			assert(absf(p.x-start.x)<22.)
		assert(absf(p.x-a.exit_point().x)<12.)
	a.cleared[4]=true
	a.portal_time=1.6
	assert(a.clear_bases(a.exit_point())==a.exit_point())

func run():
	rng.seed=502183
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.cleared.fill(true)
	route_probe()
	var z=0
	var worst=.0
	var every=a.centers+a.aeries
	for i in every.size():
		for j in 35:
			var p=every[i]
			for v in 6:
				var dir=Vector2.from_angle(rng.randf()*TAU)
				for k in 21:
					var speed=rng.randf_range(3.,17.7)
					var next=a.move(p,dir*speed)
					assert(p.distance_to(next)<speed+.003)
					var dist=maxf(next.distance_to(a.snap_floor(next)),next.distance_to(a.clear_bases(next)))
					if dist>worst:worst=dist
					if dist>.006:
						z+=1
						if z<=4:print("Outside court ",i," from ",p," to ",next," floor ",a.snap_floor(next)," solid ",a.clear_bases(next))
					p=next
	print("Across 48,510 steps floor errors ",z," worst ",worst)
	var ok=z==0
	a.queue_free()
	await create_timer(.3).timeout
	quit(0 if ok else 1)
