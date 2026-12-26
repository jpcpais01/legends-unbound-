extends SceneTree
# Test multitouch ownership, actions, and a real second load of the save.
var a
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()
func contact(id,pos,on=true):
	var e=InputEventScreenTouch.new()
	e.position=pos
	e.index=id
	e.pressed=on
	a.overlay._input(e)
func drag(id,pos):
	var e=InputEventScreenDrag.new()
	e.position=pos
	e.index=id
	a.overlay._input(e)
func load_run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
func run():
	load_run()
	a.fresh(false)
	a.overlay.dock_pos=Vector2(640,720)
	var move=Vector2(318,411)
	var attack=Vector2(915,354)
	contact(0,move)
	drag(0,move+Vector2(66,0))
	contact(1,attack)
	a._process(.02)
	assert(a.finger==move and a.stick.x>.9 and a.swing>0)
	drag(1,attack+Vector2(0,-95))
	a._process(.02)
	assert(a.dash>0 and a.dodge.y<-.9 and a.stick_id==0)
	a.damage(100)
	assert(a.counter>0 and a.hero_hp==a.maximum())
	contact(1,attack,false)
	assert(not a.down[0] and a.stick_id==0)
	contact(0,move,false)
	assert(a.stick_id==-1 and a.stick==Vector2.ZERO)
	a.set_panel("pause")
	var t=a.time
	a._process(.05)
	assert(t==a.time)
	a.choose(2)
	a.choose(3)
	a.choose(0)
	assert(a.muted and a.calm and a.panel=="")
	for size in [Vector2(1280,720),Vector2(1560,720),Vector2(1280,960),Vector2(1840,720)]:
		a.bounds=size
		for k in 5:
			var point=a.overlay.button_center(k)
			var radius=a.overlay.RADII[k]
			assert(Rect2(Vector2.ZERO,size).grow(-radius).has_point(point))
			for j in range(k):
				assert(point.distance_to(a.overlay.button_center(j))>radius+a.overlay.RADII[j]+15)
			contact(3,point)
			assert(a.pending==k and a.down[k])
			contact(3,point,false)
			assert(not a.down[k])
	a.cleared[0]=true
	a.cleared[2]=true
	a.checkpoint=2
	a.level=4
	a.skills=[0,1,1]
	a.loot_count=7
	a.save()
	a.queue_free()
	await create_timer(.3).timeout
	load_run()
	assert(a.muted and a.calm and a.level==4 and a.checkpoint==2)
	assert(a.hero==a.centers[2] and a.skills==[0,1,1] and a.loot_count==7)
	assert(a.cleared[0] and a.cleared[2] and a.goal()==3)
	assert(a.grid(a.snap_floor(a.centers[4])).y>=-1315)
	a.queue_free()
	await create_timer(.33).timeout
	print("Touch, dodge counter, five HUD actions, pause, persistence and seal checks passed.")
	quit()
