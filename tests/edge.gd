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
	a.swords.clear()
	a.length_sec=a.CUT.BEATS[a.painter.weapon][speed]
	var tick=1./hz
	# Each pose interval is sampled at four positions relative to
	# the display clock, not just at an ideal straight-from-idle start.
	a.swing=a.swords.progress(.17,late*tick)
	var d=a.painter
	while a.swing<.55 and a.cut_hits.is_empty():
		var old=a.swing
		a.swing=a.swords.progress(old,tick)
		var ix=d._hit(a.swing,speed)
		# At 120 Hz the sleeve and grip must traverse every new half
		# step. At 60 Hz the same bound applies to each original beat.
		var steps=ix-d._hit(old,speed)
		assert(steps>=0 and steps<=ceili(d.SUB*60./hz),str([a.painter.weapon,old,a.swing,ix,d._hit(old,speed)]))
		assert(d.strike_frame(a.swing)-d.strike_frame(old)<=d.SUB*60./hz+.001)
		a.slash(old,a.swing)
	assert(a.cut_hits.size()==1,str([a.painter.weapon,dir,speed,hz,late,distance]))
	assert(a.stop>0. and rival.hit>0.)
	var mark=rival.last_impact-a.hero
	d.battle(a,a.hero_key(),.0)
	var key=d.book.sight
	var pins=d.cut_key(a.face,a.parry.shown(a.swing),speed)
	assert(key.slice(0,10)==pins.slice(0,10))
	var miss=Geometry2D.get_closest_point_to_segment(mark,Vector2(key[2],key[3]),Vector2(key[0],key[1])).distance_to(mark)
	highest=maxf(miss,highest)
	if miss<.01:blade_contacts+=1
	elif samples-blade_contacts<19:print("Miss ",a.painter.weapon," ",miss," ",speed," ",dir," ",hz," ",a.swing)
	samples+=1

func reflection():
	a.hero=Vector2(12.37,-61.86)
	# The travelling flare uses the same rounded root as the artwork.
	for key in a.painter.frames:
		var hand=a.hero.round()+Vector2(key[2],key[3])
		var point=a.hero.round()+Vector2(key[0],key[1])
		assert(a.swords.on_steel(key,.0)==hand)
		assert(a.swords.on_steel(key,1.)==point)
		for u in [.167,.621,.968]:
			var p=a.swords.on_steel(key,u)
			var nearest=Geometry2D.get_closest_point_to_segment(p,hand,point)
			assert(nearest.distance_to(p)<.0001)
	print(a.painter.frames.size()," poses with counter light along the steel.")

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.active[0]=true
	for slot in 3:
		if slot:a.painter.wear(a.armory.INDEX.decode(slot))
		reflection()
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
