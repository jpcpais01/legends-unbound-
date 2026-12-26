extends SceneTree

var a
var fox
var held:=0
var meetings:=0
var breaks:=0
var farthest:=.0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func start(at:Vector2):
	a.checkpoint=5
	a.cleared[0]=true
	a.cleared[5]=true
	a.roost=-1
	a.restart()
	a.hero+=at
	a.region=5
	a.started=true
	a.camera=a.hero+a.camera_bias()

func geometry():
	assert(fox.evening.size()==44)
	assert(fox.cels.size()==16*fox.span)
	assert(fox.palm.size()==a.painter.KNEEL*16)
	var fur=Rect2(Vector2.ZERO,fox.FUR.get_size())
	var veil=Rect2(Vector2.ZERO,fox.CAST.get_size())
	for f in fox.cels:
		assert(f.size()==32)
		assert(fur.encloses(Rect2(f[0],f[1],f[2],f[3]).grow(1)))
		assert(veil.encloses(Rect2(f[26],f[27],f[28],f[29]).grow(1)))
		var box=Rect2(f[4],f[5],f[2],f[3]).grow(7.)
		for i in [6,10,12]:assert(box.has_point(Vector2(f[i],f[i+1])))
		for i in [14,17,20,23]:assert(f[i+2]>=0 and f[i+2]<=14)
	for f in fox.evening:
		assert(f.size()==8)
		assert(fur.encloses(Rect2(f[0],f[1],f[2],f[3]).grow(1)))

func visit(at:Vector2,hz:float,action:int):
	start(at)
	var pos=a.hero
	var dt=1./hz
	var before=fox.p
	var completed=false
	for i in ceili(17.*hz):
		# Use the same time slices as the real player controller.
		var left=dt
		while left>.00001:
			var part=minf(left,1./60.)
			a.play_tick(part)
			left-=part
		assert(a.hero==pos and a.panel=="")
		assert(fox.p.distance_to(before)<dt*281.+1.)
		assert(a.supported(fox.p))
		assert(a.clear_bases(fox.p).distance_to(fox.p)<.1)
		before=fox.p
		if fox.mode==fox.WELCOME and fox.timer>=.67 and fox.timer<2.26:
			var facing=posmod(roundi(a.face.angle()/fox.STEP),16)
			assert(facing==0 or facing==8)
			var key=a.hero_key()
			var index=key-a.painter._row(a.face)-a.painter.GREETING
			assert(index>=0 and index<a.painter.KNEEL)
			var g=fox.palm[facing*a.painter.KNEEL+index]
			var f=fox.cels[fox.cel]
			var dist=(fox.p+Vector2(f[10],f[11])).distance_to(a.hero.round()+Vector2(g.x,g.y))
			farthest=maxf(farthest,dist)
			assert(dist<6.4)
			var blade=a.painter.frames[key]
			var nearest=Geometry2D.get_closest_point_to_segment(fox.p-Vector2(0,32),a.hero+Vector2(blade[0],blade[1]),a.hero+Vector2(blade[2],blade[3]))
			assert(nearest.distance_to(fox.p-Vector2(0,32))>47.)
			held+=1
			if action>=0:
				if action==4:
					a.stick_id=9
					a.stick=Vector2.RIGHT
				else:a.trigger(action)
				a.play_tick(1./60.)
				assert(fox.offer==.0)
				assert(a.hero_key()%a.painter.STRIDE<a.painter.GREETING)
				if action==0:assert(a.swing>=.0)
				elif action==1:assert(a.dash>.0)
				elif action==4:assert(a.hero!=pos)
				else:assert(a.cast==action)
				breaks+=1
				return
		if fox.visited and not completed:
			assert(fox.stroked and a.records.get("lumen",false))
			meetings+=1
			completed=true
		if completed and fox.mode==fox.ASLEEP:
			assert(fox.p==fox.den and fox.offer==.0)
			return
	print("no return ",at," ",hz," ",fox.mode," ",fox.p-a.hero)
	assert(false)

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	fox=a.lumen
	geometry()
	var spots=[Vector2(0,0),Vector2(-94,17),Vector2(69,-23),Vector2(14,32),Vector2(-23,-35)]
	for hz in [24.,30.,48.,60.,90.,120.,144.]:
		for i in spots.size():
			visit(spots[i],hz,-1)
			visit(spots[i],hz,i)
			await process_frame
	var file=ConfigFile.new()
	assert(file.load(a.TRACK)==OK)
	assert(file.get_value("play","records",{}).get("lumen",false))
	assert(not file.has_section("run"))
	# First encounter waits for the lotus and the choice of blessing.
	a.cleared[5]=false
	a.restart()
	a.started=true
	for i in 152:a.play_tick(1./60.)
	assert(a.panel=="boon" and fox.offer==.0)
	var wait=fox.timer
	for i in 12:a.play_tick(1./60.)
	assert(fox.timer==wait)
	a.choose(0)
	for i in 454:a.play_tick(1./60.)
	assert(fox.stroked and fox.visited)
	print(fox.cels.size()," fox poses, ",meetings," meetings, ",held," frames at the ears, ",breaks," control interruptions. Max glove distance ",farthest)
	a.queue_free()
	await create_timer(.38).timeout
	quit()
