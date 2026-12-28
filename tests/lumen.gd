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

var views:=0
const STUDIO=preload("res://studio.gd")
const BOOK=preload("res://poses.gd")

func geometry():
	var rig=fox.body
	var twist:=.0
	var furthest:=.0
	var narrowest:=INF
	for clip in ["idle","listen","trot","bound","sit","sniff","nuzzle","sleep","curled","nest"]:
		for side in 8:
			var heading=TAU*(side+.21)/8.
			var expected=Vector2.from_angle(heading)
			var last=PackedVector3Array()
			for i in 121:
				var age=i/120.
				rig.animate(clip,age,heading,243. if clip=="bound" else 139.)
				var ink=rig.shape.grow(3.)
				assert(rig.look.distance_to(expected)<.00001)
				for tip in [rig.tip,rig.brow,rig.nose,rig.charm]:
					assert(tip.is_finite() and ink.has_point(rig.xy(tip)))
				assert(rig.paws.size()==4 and rig.brush.size()==19)
				for paw in rig.paws:
					assert(paw.z>=.0 and paw.z<13.001)
					assert(ink.has_point(rig.xy(paw)))
				var data=rig.frames
				for j in 19:
					var root=(26+j)*3
					var plane=BOOK.rotation(data,root)
					var at=BOOK.position(data,root)+plane.x*(j*2.7)
					assert(at.distance_to(rig.brush[j])<.001)
					assert(absf(plane.determinant()-1.)<.0001)
					if j>0:
						var span=at.distance_to(rig.brush[j-1])
						furthest=maxf(furthest,span)
						narrowest=minf(narrowest,span)
						twist=maxf(twist,rad_to_deg(plane.y.angle_to(BOOK.rotation(data,root-3).y)))
					if not last.is_empty():assert(last[j].distance_to(at)<2.57)
				last=rig.brush.duplicate()
				views+=1
	print(views," fox poses • bend ",twist," degrees, brush spacing ",narrowest,"–",furthest)
	assert(furthest<2.781 and narrowest>2.779 and twist<47.)
	for i in 99:
		var az=Vector2.from_angle(TAU*(i+.33)/99.)
		var t=float(i)/99.
		var index=a.painter.kindle(az,t)
		var gesture=t*(a.painter.KNEEL-1)
		var next=a.painter.GREETING+roundi(gesture)+signi(roundi((gesture-roundi(gesture))*10000.))
		a.painter.book.expose(az,index,.0,-1.,next,absf(gesture-roundi(gesture)))
		var hand=BOOK.position(a.painter.book.stage.matrices,54)
		var look=BOOK.bearing(az)
		var at=Vector2(hand.x*look.x-hand.y*look.y,(hand.x*look.y+hand.y*look.x)*.695-hand.z)
		assert(a.painter.palm(az,t).distance_to(at)<.001)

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
			fox.resolve()
			var hand=a.painter.palm(a.face,fox.offer)
			var dist=(fox.p+fox.body.xy(fox.body.brow)).distance_to(a.hero.round()+hand)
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
	print(views," fox poses, ",meetings," meetings, ",held," frames at the ears, ",breaks," control interruptions. Max glove distance ",farthest)
	a.queue_free()
	await create_timer(.38).timeout
	quit()
