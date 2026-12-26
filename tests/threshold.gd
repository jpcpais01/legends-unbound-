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
	a.bounds=Vector2(1560.,720.)
	a.center=a.bounds*.5
	assert(a.threshold.LIGHTS.SILK.get_size()==Vector2(204,88))
	var letters=0
	for soft in [true,false]:
		for hz in [9.,24.,60.,120.]:
			a.posted=letters
			letters+=1
			a.cleared.fill(true)
			a.checkpoint=4
			a.rescued.fill(true)
			a.restart()
			a.soft_light=soft
			a.calm=soft
			a.started=true
			var gate=a.exit_point()
			a.hero=gate+Vector2(11.,89.)
			a.camera=a.hero+a.camera_bias()
			for j in ceili(1.71*hz):a._process(1./hz)
			assert(a.panel=="")
			assert(a.headroom>64.)
			a.hero=gate+Vector2(5.,40.)
			a.trigger(0)
			var wins=a.records.wins
			a._process(1./hz)
			assert(a.panel=="victory" and a.threshold.crossing())
			assert(a.records.wins==wins+1 and not a.down.has(true))
			var dt=1./hz
			var n=0
			while a.threshold.crossing():
				assert(a.click_lock>.0)
				var e=InputEventKey.new()
				e.keycode=KEY_ENTER
				e.pressed=true
				a.overlay._input(e)
				a.overlay.press(a.center+Vector2(229,183),7,true)
				a.overlay.release(7)
				assert(a.panel=="victory")
				a._process(dt)
				assert(a.camera.is_finite())
				n+=1
				assert(n<300)
			assert(a.cleared[4] and a.records.wins==wins+1)
			assert(a.posted==letters-1)
			a.choose(0)
			assert(not a.cleared[0] and a.threshold.age<.0 and a.posted==0)
	print("Eight dawn arrivals, light settings, camera room and guarded controls passed.")
	a.queue_free()
	await create_timer(.31).timeout
	quit()
