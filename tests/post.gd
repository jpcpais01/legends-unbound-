extends SceneTree

var a
var desk
var gaits=0
var letters=0
var views={}
var interrupted=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func visit(i:int,dir:int):
	a.posted=0
	a.started=true
	a.region=i
	a.face=Vector2.RIGHT
	a.hero=desk.spots[i]+Vector2.from_angle(PI*dir/8.)*Vector2(103.,71.)
	desk.reset()

func geometry():
	var whole=Rect2(Vector2.ZERO,desk.SHEET.get_size())
	var shade=Rect2(Vector2.ZERO,desk.SHADOW.get_size())
	assert(desk.layout.size()==1470)
	var data=desk.data
	for id in desk.layout:
		var j=id+6
		assert(shade.encloses(Rect2(data[j],data[j+1],data[j+2],data[j+3])))
		var shapes=[]
		var palm=Vector2(data[id],data[id+1])
		var covered=false
		assert(data[id+14]==0 and data[id+17]==0)
		for k in data[id+desk.OFFSET-1]:
			var n=id+desk.OFFSET+6*k
			var src=Rect2(data[n],data[n+1],data[n+2],data[n+3])
			var dst=Rect2(Vector2(data[n+4],data[n+5]),src.size)
			for other in shapes:assert(not other.intersects(dst))
			shapes.append(dst)
			assert(whole.encloses(src))
			if dst.has_point(palm):covered=true
		assert(covered)
	for i in 3:
		var q=desk.spots[i]
		assert(a.supported(q))
		assert(a.ground_distance(q,a.centers[i])>183.)
		var area=0
		for heading in 16:
			visit(i,heading)
			if not a.supported(a.hero) or not desk.near_hand(i):continue
			area+=1
			for n in 17:
				var inward=a.hero.direction_to(q)*17.
				var p=a.move(a.hero,a.arena.approach(a.hero,inward))
				assert(a.ground_distance(q,p)>desk.STEP-.001)
				assert(a.supported(p))
				a.hero=p
			gaits+=1
		assert(area>=11,str([i,area]))
		# A dash can cross the court during the release of a seal.
		desk.light[i]=.0
		a.hero=q
		for k in 64:desk.tick(1./60.)
		assert(desk.light[i]==.0)
		a.hero=q+Vector2(122,0)
		for k in 64:desk.tick(1./60.)
		assert(desk.light[i]==1.)

func travel(i:int,dir:int,hz:float):
	visit(i,dir)
	if not a.supported(a.hero) or not desk.near_hand(i):return
	var n=0
	var dt=1./hz
	var sent=false
	var landed=false
	var previous=.0
	var old=Vector2.ZERO
	while n<ceil(8.29*hz):
		desk.tick(dt)
		n+=1
		if desk.showing<0:continue
		assert(desk.showing==i)
		var t=desk.age
		if t<desk.OUT:
			assert(a.posted==0)
			assert(desk.paper.distance_to(desk.glove()-Vector2(0,6))<.001 or t==0.)
		else:
			if not sent:
				assert(desk.launch.distance_to(desk.glove()-Vector2(0,6))<.001)
				sent=true
			assert(desk.delivered(i) and desk.saved()&desk.BITS[i])
			if t<desk.IN:
				assert(desk.leaf>=96 and desk.leaf<288)
				views[desk.route]=true
			elif previous<desk.IN:
				assert(desk.paper.distance_to(desk.point(i,0)-Vector2(0,6))<.001)
				landed=true
			if previous>=desk.OUT and previous<desk.IN:
				assert(desk.paper.distance_to(old)<dt*795.+9.,str([old,desk.paper,hz,t]))
		old=desk.paper
		previous=t
	assert(sent and landed and desk.showing<0 and desk.offer==.0)
	assert(desk.delivered(i) and desk.target==-1)
	letters+=1

func action(i:int,k:int,moment:float):
	a.restart()
	visit(i,2)
	var dt=1./60.
	for x in 132:
		a.play_tick(dt)
		if desk.showing>=0 and desk.age>moment:break
	assert(desk.showing==i)
	if k==4:
		a.stick_id=7
		a.stick=Vector2.RIGHT
	else:a.trigger(k)
	a.play_tick(dt)
	assert(desk.offer==.0)
	if k==0:assert(a.swing>=.0)
	elif k==1:assert(a.dash>.0)
	elif k==4:assert(a.velocity.x>.0)
	else:assert(a.cast==k)
	if moment<desk.OUT:
		assert(desk.showing<0 and a.posted==0)
	else:
		assert(desk.delivered(i))
		var t=desk.age
		a.set_panel("pause")
		for n in 10:a.play_tick(dt)
		assert(desk.age==t)
		a.set_panel("")
		for n in 59:a.play_tick(dt)
		assert(desk.delivered(i))
	interrupted+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	a.cleared.fill(true)
	a.ready_to_save=false
	a.restart()
	desk=a.post
	geometry()
	for i in 3:
		for hz in [24.,60.,144.]:
			for dir in 16:travel(i,dir,hz)
			await process_frame
	assert(views.size()==4)
	for i in 3:
		for moment in [.075,.328,.557,.678,.93,2.4]:
			for k in 5:action(i,k,moment)
			await process_frame
	a.restart()
	a.ready_to_save=true
	a.posted=7
	a.checkpoint=2
	a.save()
	a.posted=0
	a.retry()
	assert(a.posted==7 and a.region==2 and desk.saved()==7)
	a.fresh(false)
	assert(a.posted==0 and desk.saved()==7)
	for i in 3:assert(not desk.active(i) and desk.light[i]==.0)
	print("Keepers · ",desk.layout.size()," poses, ",gaits," walkups, ",letters," letters, ",interrupted," interruptions, ",views.size()," flights, saved and restored.")
	a.queue_free()
	await create_timer(.38).timeout
	quit()
