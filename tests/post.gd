extends SceneTree

var a
var desk
var gaits=0
var letters=0
var views={}
var figures:=0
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
	var body=preload("res://poses.gd")
	var worst:=.0
	for i in desk.COUNT:
		var rig=desk.residents[i]
		var far:=[.0,.0]
		for h in 31:
			desk.tilt[i]=16.*(h+.28)/31.
			desk.showing=i
			for j in 128:
				desk.age=desk.END*j/128.
				desk.pose(i)
				var ink=rig.shape.grow(3.)
				assert(rig.look.distance_to(Vector2.from_angle(desk.tilt[i]*desk.UNIT))<.00001)
				var glove=body.position(rig.frames,48)
				assert(glove.distance_to(rig.hand)<.00001)
				assert(body.position(rig.frames,57)==body.position(rig.frames,60))
				assert(desk.point(i,0).distance_to(desk.spots[i]+rig.xy(glove))<.001)
				for tip in [rig.hand,rig.handle,rig.crown,rig.lamp,rig.soles[0],rig.soles[1],rig.folio]:
					assert(tip.is_finite() and ink.has_point(rig.xy(tip)),str([i,h,j,tip,ink]))
				if desk.age>=desk.SPAN and desk.age<desk.REST:
					for k in [21,22]:
						assert(body.position(rig.frames,k*3).distance_to(rig.folio)<.001)
						assert(absf(body.rotation(rig.frames,k*3).determinant()-1.)<.0001)
				for k in [14,15,17,18]:
					var radius=body.rotation(rig.frames,k*3).z.length()
					far[k%2]=maxf(far[k%2],radius)
					assert(radius>.85 and radius<1.17,str([i,j,k,radius]))
				assert(rig.soles[0].z==.0 and rig.soles[1].z==.0)
				var palm=body.rotation(rig.frames,60)
				var fitting=[Vector3(0,0,-18.62),Vector3(0,-2.,17.),Vector3(0,0,18.)][i]
				var lit=body.position(rig.frames,60)+palm*fitting
				worst=maxf(worst,lit.distance_to(rig.lamp))
				figures+=1
		for hz in [24.,60.,144.]:
			desk.showing=-1
			desk.tilt[i]=.0
			desk.pose(i)
			var last=[Vector3.ZERO,Vector3.ZERO]
			var planted=[true,true]
			for j in range(ceili(hz*6.)):
				desk.tilt[i]=j/hz*8.
				desk.pose(i,1./hz)
				for k in 2:
					var here=Basis(Vector3.BACK,rig.look.angle())*rig.soles[k]
					if j>0 and planted[k] and here.z<.00001:
						assert(here.distance_to(last[k])<.001)
					last[k]=here
					planted[k]=here.z<.00001
				assert(planted[0] or planted[1])
		print("Keeper ",i," • sleeve length ratios ",far)
	assert(worst<.0001)
	desk.reset()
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
				assert(desk.paper.distance_to(old)<dt*735.+.091,str([old,desk.paper,hz,t]))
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
	print("Keepers · ",figures," poses, ",gaits," walkups, ",letters," letters, ",interrupted," interruptions, ",views.size()," flights, saved and restored.")
	a.queue_free()
	await create_timer(.38).timeout
	quit()
