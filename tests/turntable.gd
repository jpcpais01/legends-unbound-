extends "res://tests/pad.gd"

# Exercise the gallery through the real phone gesture path. Store the
# weapon vector in model space and project that same vector for a full
# turn. An inverted drawing or a minimum screen length would fail here.
func orbit(ui):
	var book=ui.book
	var pos=book.turn_area().get_center()
	var plate=book.likeness
	var held=a.painter.book.stamp
	var original=a.painter.book.stage.matrices
	book.angle=14
	contact(4,pos)
	var before=plate.track.joints
	var seen={}
	for i in 145:
		var step=i/9.
		drag(4,pos+Vector2(22.*step,.0))
		for j in 3:ui.book.refresh(1./60.)
		var expected=fposmod(14.+step,16.)
		if i>=9:assert(absf(wrapf(expected-book.spin,-8.,8.))<.025)
		var heading=plate.bearing(book.heading())
		assert(heading.is_equal_approx(Vector2.from_angle(PI*book.spin/8.)))
		var joints=plate.stage.matrices
		var steel=plate.rotation(joints,0)
		var wrist=plate.rotation(joints,42)
		assert(steel.is_equal_approx(wrist))
		assert(is_equal_approx(steel.determinant(),1.))
		var v=steel.x*plate.track.length
		var x=Vector2(heading.x,-heading.y)
		var y=Vector2(heading.y,heading.x)*plate.ELEVATION
		var raw=plate.screen(v,x,y)
		var pins=plate.sight
		assert((raw-Vector2(pins[0]-pins[2],pins[1]-pins[3])).length()<1.52)
		seen[roundi(book.spin*1000.)]=true
		assert(plate.stage.scarf and plate.stage.scarf.colorway==a.costume)
		assert(plate.shade.matrices==joints)
		assert(a.painter.book.stage.matrices==original and a.painter.book.stamp==held)
	assert(seen.size()>=141)
	contact(4,pos,false)
	for i in 26:book.refresh(.016)
	assert(absf(book.spin-14.)<.002 and book.turn_id==-99)
	assert(before==plate.track.joints)

var angles=0
var margins=0

func pitch(ui,study:bool):
	var book=ui.book
	var pos=book.turn_area().get_center()
	var hall=a.armory
	var rig=hall.plate if study else book.likeness
	var held=rig.stage.matrices.duplicate()
	var y=rig.sight
	var span=book.spin
	contact(4,pos)
	var low=1.
	var high=-1.
	for phase in range(97):
		var t=float(phase)/96.
		drag(4,pos+Vector2(352.*t,169.*sin(TAU*t)))
		for j in 3:book_update(ui)
		var stage=rig.stage
		low=minf(low,book.tilt)
		high=maxf(high,book.tilt)
		assert(stage.lens.is_equal_approx(stage.DEFAULT_LENS.rotated(-book.tilt)))
		assert(stage.scarf.eye==stage.lens)
		assert((stage.offset+stage.extent.position*stage.scale).x>2.)
		assert((stage.offset+stage.extent.end*stage.scale).x<float(stage.size.x)-2.)
		var area=stage.extent.merge(stage.scarf.fasten(stage.pin))
		assert(stage.offset.y+area.position.y*stage.scale>2.)
		assert(stage.offset.y+area.end.y*stage.scale<float(stage.size.y)-2.)
		var az=rig.bearing(book.heading())
		var hand=rig.position(stage.matrices,0)
		var tip=hand+rig.rotation(stage.matrices,0).x*rig.track.length
		var m=Vector2(az.x,-az.y)
		var n=Vector2(az.y,az.x)*stage.lens.x
		var target=rig.screen(tip,m,n,stage.lens.y)
		var guard=rig.screen(hand,m,n,stage.lens.y)
		assert((target-Vector2(rig.sight[0],rig.sight[1])).length()<.717)
		assert((guard-Vector2(rig.sight[2],rig.sight[3])).length()<.717)
		if study:
			assert(stage.matrices==held and hall.silk.eye==stage.lens)
			var course=hall.course[-1]
			assert(hall.silk.project(course[4]).distance_to(target)<.001)
			assert(hall.silk.project(course[5]).distance_to(guard)<.001)
			if not stage.scale==hall.SCALE:assert(book.tilt>.0)
		var floor_y=hall.floor_y(book.tilt) if study else book.portrait_floor()
		var upper=area.position.y*stage.scale+floor_y
		var lower=area.end.y*stage.scale+floor_y
		assert(lower<207. and upper>(-189. if study else -276.),str([study,book.tilt,upper,lower]))
		angles+=1
		margins=minf(margins,207.-lower) if margins>0. else 207.-lower
	contact(4,pos,false)
	assert(low==book.LOW_VIEW and high==book.HIGH_VIEW)
	for key in [KEY_Q,KEY_R,KEY_E,KEY_R]:
		ui.navigate(key)
		for j in 21:book_update(ui)
		assert(key!=KEY_R or book.tilt==.0)
		assert(key!=KEY_Q or book.tilt<-.115)
		assert(key!=KEY_E or book.tilt>.115)
	assert(absf(book.spin-span)<.001)
	assert(rig.stage.lens==rig.STUDIO.DEFAULT_LENS)
	if study:assert(y==rig.sight and held==rig.stage.matrices)

func freeze(ui,id:int):
	var hall=a.armory
	var play=hall.playhead
	var bar=play.area(a.center)
	var t=bar.position+Vector2(17,bar.size.y*.5)
	var move=ui.book.turn_area().get_center()
	var origin=[a.hero,a.time,a.painter.book.stamp,a.painter.book.stage.matrices.duplicate()]
	tap(play.HOLD)
	assert(play.held)
	var value=hall.elapsed
	a._process(.05)
	assert(hall.elapsed==value)
	for band in [3,0,2,1]:
		var strike=play.moment(band,hall.demo.CONTACT)
		var pin=t+Vector2(play.WIDTH*strike/play.period,.0)
		contact(7,bar.get_center())
		assert(play.seeking and ui.book.turn_id==7)
		drag(7,bar.end+Vector2(71,44))
		book_update(ui)
		assert(not hall.moving)
		drag(7,pin)
		book_update(ui)
		assert(hall.selector==id and hall.stroke==band and absf(hall.swing-.38)<.00001)
		assert(play.held and not hall.course.is_empty())
		var was=hall.elapsed
		contact(3,control(hall.INSPECT))
		contact(3,control(hall.INSPECT),false)
		assert(not hall.inspect)
		contact(7,pin,false)
		assert(not play.seeking and play.held and ui.book.turn_id==-99)
		var sample=hall.plate.stage.matrices.duplicate()
		var scarf=hall.demo.fabric.hem.duplicate()
		var shot=hall.plate.sight
		var starting=ui.book.spin
		contact(4,move)
		for j in 35:
			drag(4,move+Vector2(352.*j/34.,.0))
			book_update(ui)
			assert(hall.elapsed==was)
			assert(sample==hall.plate.stage.matrices)
			var key=hall.demo.cut_key(hall.facing,hall.swing,band,-1,false)
			assert(key.slice(0,10)==hall.plate.sight.slice(0,10))
			var track=hall.course[-1]
			assert(track[0]==Vector2(key[0],key[1]) and track[1]==Vector2(key[2],key[3]))
		contact(4,move,false)
		for j in 36:book_update(ui)
		assert(absf(ui.book.spin-starting)<.002)
		assert(hall.plate.sight==shot)
		for k in scarf.size():
			assert(scarf[k].distance_to(hall.demo.fabric.hem[k])<.001)
		pitch(ui,true)
		ui.navigate(KEY_W)
		book_update(ui)
		assert(hall.elapsed>was)
		ui.navigate(KEY_S)
		book_update(ui)
		assert(absf(hall.elapsed-was)<.00001)
		assert(hall.plate.sight==shot)
		assert(hall.plate.stage.matrices==sample)
	assert(origin==[a.hero,a.time,a.painter.book.stamp,a.painter.book.stage.matrices])
	tap_button(JOY_BUTTON_Y)
	assert(not play.held)
	await wait_for_panel()

static func book_update(ui):
	ui.book.refresh(1./60.)

func detail(ui,id:int):
	var hall=a.armory
	var mount=hall.exhibit
	var pos=ui.book.turn_area().get_center()
	tap(hall.INSPECT)
	await wait_for_panel()
	assert(hall.inspect and mount.chosen==id)
	assert(mount.lens.steel.mesh==mount.lens.FORGE.load_models().mesh[id])
	assert(mount.lens!=hall.plate.stage and not mount.lens.actor)
	var normal=mount.pose.z
	var reverse=false
	var edge=false
	for i in 335:
		hall.refresh(1./60.)
		var alignment=normal.dot(mount.pose.z)
		if alignment<-.95:reverse=true
		if absf(alignment)<.015:edge=true
		assert(is_equal_approx(mount.pose.determinant(),1.))
	assert(edge and reverse)
	# Grab mid-turn and inspect the ricasso from an arbitrary angle.
	var prev=mount.pose
	contact(2,pos)
	hall.refresh(1./60.)
	assert(prev.is_equal_approx(mount.pose))
	var p=pos+Vector2(39.,53.)
	drag(2,p)
	if id==1:
		# A second fingertip cannot equip or change the blade.
		contact(3,control(hall.FIRST+2))
		contact(3,control(hall.FIRST+2),false)
		assert(hall.selector==id and ui.book.turn_id==2)
	contact(2,p,false)
	for i in 90:hall.refresh(1./60.)
	assert(not mount.automatic and mount.pose.is_equal_approx(mount.goal))
	assert(absf(prev.z.dot(mount.pose.z))<.96)
	prev=mount.pose
	tap_point(pos)
	for i in 90:hall.refresh(1./60.)
	assert(prev.x.is_equal_approx(mount.pose.x) and absf(prev.z.dot(mount.pose.z))<.0001)
	tap_button(JOY_BUTTON_Y)
	for i in 90:hall.refresh(1./60.)
	assert(prev.z.dot(mount.pose.z)<-.9999)
	axis(JOY_AXIS_RIGHT_X,.61)
	axis(JOY_AXIS_RIGHT_Y,-.53)
	for i in 18:a._process(1./60.)
	axis(JOY_AXIS_RIGHT_X,.0)
	axis(JOY_AXIS_RIGHT_Y,.0)
	assert(prev.x.dot(mount.pose.x)<.99)
	tap_button(JOY_BUTTON_X)
	assert(not hall.inspect)
	await wait_for_panel()
	assert(a.sword==0 and a.painter.weapon==0 and not hall.want_equip)

func run():
	load_run()
	a.fresh(false)
	a.touch=true
	a.started=true
	a.muted=true
	a.set_panel("pause")
	await wait_for_panel()
	var ui=a.overlay
	orbit(ui)
	pitch(ui,false)
	tap(14)
	await wait_for_panel()
	for id in 3:
		if id:
			tap(a.armory.FIRST+id)
			await wait_for_panel()
		var end=Time.get_ticks_msec()+9000
		while a.armory.loading>=0 and Time.get_ticks_msec()<end:
			a._process(.016)
			await process_frame
		assert(a.armory.plate and a.armory.demo)
		await wait_for_panel()
		await freeze(ui,id)
		await detail(ui,id)
	a.queue_free()
	await create_timer(.29).timeout
	print(angles," tilted views with 3D tip error below .001 and ",margins,"px of label clearance.")
	print("Continuous hand and steel through 360 degrees, 12 frozen contacts, 3 profile rolls, touch, controller, frozen battle and locked equipment passed.")
	quit()
