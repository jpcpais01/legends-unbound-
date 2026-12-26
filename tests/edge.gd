extends SceneTree

var a
var highest=.0
var samples=0
var blade_contacts=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func check(dir,speed,hz,late,distance):
	a.face=dir
	a.hero=Vector2.ZERO
	a.enemies.clear()
	a.effects.clear()
	a.cut_hits.clear()
	a.blade_path.clear()
	a.combo=mini(2,speed)
	a.empowered=speed==3
	a.stop=.0
	var rival=a.spawn(0,a.TACTICS.CHIEF,dir*distance,true)
	var tick=1./(hz*(.461 if speed==3 else a.TEMPO[speed]))
	# Each pose interval is sampled at four positions relative to
	# the display clock, not just at an ideal straight-from-idle start.
	a.swing=.17+late*tick
	var d=a.painter
	while a.swing<.55 and a.cut_hits.is_empty():
		var old=a.swing
		a.swing+=tick
		var ix=d._hit(a.swing,speed)
		assert(ix-d._hit(old,speed)<=1)
		a.slash(old,a.swing)
	assert(a.cut_hits.size()==1)
	assert(a.stop>0. and rival.hit>0.)
	var mark=rival.last_impact-a.hero
	var key=d.frames[a.hero_key()]
	var miss=Geometry2D.get_closest_point_to_segment(mark,Vector2(key[2],key[3]),Vector2(key[0],key[1])).distance_to(mark)
	highest=maxf(miss,highest)
	if miss<.01:blade_contacts+=1
	elif samples<96:print("Miss ",miss," ",speed," ",dir," ",hz," ",a.swing)
	samples+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.active[0]=true
	for i in 16:
		var dir=Vector2.from_angle(PI*i/8.)
		for attack in 4:
			for hz in [60.,90.,120.,144.]:
				for stagger in [.0,.25,.5,.75]:
					for distance in [76.,118.]:
						check(dir,attack,hz,stagger,distance)
		await process_frame
	print(blade_contacts," of ",samples," direct contacts sparked on the visible weapon. Greatest deviation ",highest)
	assert(blade_contacts==samples)
	a.queue_free()
	await create_timer(.33).timeout
	quit()
