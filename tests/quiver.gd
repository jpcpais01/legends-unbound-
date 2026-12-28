extends "res://tests/crown.gd"
# Carry a blade through the exact frame between two renderers.
# When the hilt becomes a projectile there must be no second blade,
# jump in the tip or switch of cutting edge.
var turn=0.
var shift=0.
var bad=[]
var far=[]
var count=0
var shells=0
var sheets=0

func trial_flight(k:int,rate:float):
	var theta=(k+.42)*PI/8.
	var origin=a.centers[4]
	var s=start_at(origin,origin+Vector2.from_angle(theta)*AI.FLAT*261.,false)
	var m=s.m
	var dt=1./rate
	var quiver=a.quiver
	var before={}
	var moment=0
	m.wing_yaw=theta
	var box=Rect2(origin-Vector2(1450,1250),Vector2(2900,2500))
	while s.age<1.78:
		a.time+=dt
		m.mantle+=dt
		a.vows.tick(dt)
		a.vows.crown.swivel(m,dt)
		a.arena.missiles(dt)
		moment+=1
		if s.age<.73:continue
		a.bestiary.pose(m,a.time)
		a.vows.crown.enamel(m)
		quiver.mobilize(a,box)
		var packet={}
		for f in quiver.stack:
			var id=f.path.leaf*f.path.hand
			packet[id]=f.model
		for bit in a.shots:
			if not bit.has("model"):continue
			var id=bit.side*bit.leaf
			assert(not packet.has(id))
			assert(bit.model.location.distance_to(a.shot_tip(bit))<.0001)
			packet[id]=bit.model
		for pic in quiver.plates:
			assert(pic.form.size.x>4. and pic.form.size.y>4.)
			assert(Rect2(Vector2.ZERO,Vector2(quiver.SIZE)).encloses(pic.form))
			for another in quiver.plates:
				if another==pic:break
				if pic.page==another.page:assert(not pic.form.intersects(another.form))
			shells+=1
		for key in packet:
			var shot_s=packet[key]
			var here=shot_s.points.orthonormalized().get_rotation_quaternion()
			var p=shot_s.location
			var rest=p+quiver.project(shot_s.points.x*-132.)
			if key in before:
				var prev=before[key]
				var degrees=rad_to_deg(prev[0].angle_to(here))
				var slide=p.distance_to(prev[1])
				var back=rest.distance_to(prev[2])
				if degrees>turn:
					turn=degrees
					bad=[k,rate,s.age,key,slide,back,here,prev[0]]
				if maxf(back,slide)>shift:
					shift=maxf(back,slide)
					far=[k,rate,s.age,key,slide,back]
			before[key]=[here,p,rest]
			count+=1
		sheets=maxi(sheets,quiver.visible)
func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	a.restart()
	for k in 16:
		trial_flight(k,120.)
		if k%4==0:await process_frame
	assert(count>6700 and sheets==1)
	assert(turn<6.,str(bad))
	assert(shift<13.,str(far))
	print(count," moving vanes, ",shells," fitted projections. Max turn %.2f degrees, max step %.2f pixels."%[turn,shift])
	a.queue_free()
	await create_timer(.43).timeout
	quit()
