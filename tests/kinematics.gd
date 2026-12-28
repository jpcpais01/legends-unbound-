extends SceneTree

# Check the actual matrices uploaded to the GPU between keys. Test
# turns from both supporting legs, a linked start and a low guard.
var a
var maxarm=.0
var maxangle=.0
var maxshoulder=.0
var worsthand=.0
var maxknee=.0
var seams=0
var tests=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func play(weapon,hz,facing,skill,band,foot):
	a.face=Vector2.from_angle(facing)
	a.turn_from=.0
	a.parry.locked=-1.
	a.hero=a.centers[0]
	a.dash=.0
	a.swing=-1.
	a.settle=.0
	a.cast=0
	a.cast_progress=.0
	a.drive_foot=foot
	a.linking=false
	a.combo=band if band<3 else 0
	a.empowered=band==3
	a.locomotion=0
	var dt=1./hz
	var dancer=a.painter
	var book=dancer.book
	var start=.0
	if skill==0:start=.076 if band==0 and foot in [0,1] else .0
	var approach=Vector2.from_angle(facing-2.67)
	if skill==1:a.dodge_turn(approach)
	elif skill==0:a.pivot(approach,start,.245)
	else:a.cast_turn(approach)
	var seconds=a.CUT.BEATS[weapon][band] if skill==0 else a.DASH_TIME if skill==1 else a.CAST_TIME[skill]
	var before
	for i in ceili(seconds*hz):
		var t=i*dt
		var f=t/seconds
		if not skill:
			a.swing=lerpf(start,1.,a.CUT.position(weapon,seconds,t))
			f=a.swing
		elif skill==1:
			a.dash=seconds-t
		else:
			a.cast=skill
			a.cast_progress=f
		var key=a.hero_key()
		dancer.battle(a,key,.3)
		var x=book.stage.matrices
		var blade=book.rotation(x,0)
		var hand=book.position(x,0)
		var hilt=book.rotation(x,42)
		var grip=book.position(x,42)
		var s=[weapon,hz,facing,skill,band,foot,i,f,key%dancer.STRIDE]
		if skill==3 and f>=a.CAST_RELEASE[3] and f<=.622:
			# Test the line through the mesh, independent of the
			# rounded hit marker and the two sampled keyframes.
			var reach=-hand.z/blade.x.z
			var floor_point=hand+blade.x*reach
			assert(reach>0. and reach<=book.track.length)
			assert(floor_point.distance_to(Vector3(80,4,0))<.0002,str([s,floor_point]))
		assert(hand.distance_to(grip)<.0001 and hilt.is_equal_approx(blade),str(s))
		assert(absf(blade.determinant()-1.)<.0001,str(s))
		assert(book.orientation.is_equal_approx(a.face) or f<a.turn_finish)
		for k in [11,15]:
			var shoulder=book.position(x,(k+2)*3)
			var upper=book.rotation(x,k*3)
			var elbow=book.position(x,k*3)
			var forearm=book.rotation(x,(k+1)*3)
			var palm=book.position(x,(k+3)*3)
			var diff=maxf((elbow+upper.z*18.6).distance_to(shoulder),(palm+forearm.z*18.6).distance_to(elbow))
			var shoulder_d=shoulder.distance_to(book.position(x,6)+book.rotation(x,6).z*26.)
			maxarm=maxf(maxarm,diff)
			maxshoulder=maxf(maxshoulder,shoulder_d)
			if diff>.01:seams+=1
		for k in [5,8]:
			var knee=book.position(x,k*3)
			var lower=book.rotation(x,(k+1)*3)
			var ankle=book.position(x,(k+1)*3)
			maxknee=maxf(maxknee,knee.distance_to(ankle+lower.z*22.45))
		var T=Basis(Vector3.BACK,dancer.BOOK.bearing(book.orientation).angle())
		var current=[T*hand,T*blade]
		if before and hz==60.:
			var delta=current[0].distance_to(before[0])
			var deg=rad_to_deg(current[1].get_rotation_quaternion().angle_to(before[1].get_rotation_quaternion()))
			worsthand=maxf(worsthand,delta)
			maxangle=maxf(maxangle,deg)
		before=current
		tests+=1

# The moving copies must have separate surfaces until each expires,
# including the fast counter on a 144 Hz phone.
func wake(hz,leap):
	a.hero=a.centers[0]
	a.face=Vector2.RIGHT
	a.cast=0
	a.swing=-1.
	a.velocity=Vector2.ZERO
	a.stick_id=-1
	a.chain=.0
	a.through=false
	a.walk=Vector2.ZERO
	a.cooldown.fill(.0)
	a.counter=1.
	a.energy=100.
	a.dash=.0
	a.effects.clear()
	assert(a.action(1 if leap else 0))
	if not leap:a.advance=218.
	var dt=1./hz
	var from=a.hero
	var steps=[]
	for i in ceili(.5*hz):
		a.fx_tick(dt)
		a.update_hero(dt)
		a.impressions()
		var used=[]
		for f in a.effects:
			if f.type!="echo":continue
			assert(f.image not in used)
			used.append(f.image)
			if f.has("copy"):
				assert(f.image.stage.matrices==f.copy)
				continue
			f.copy=f.image.stage.matrices
			var distance=from.distance_to(f.p)
			assert(absf(distance-12.-42.*steps.size())<.2,str([leap,hz,distance,steps]))
			assert(f.image.orientation.is_equal_approx(f.dir))
			assert(f.image.track.slot==a.painter.weapon)
			steps.append(distance)
	assert(steps.size()==(4 if leap else 5),str([hz,leap,steps]))
	assert(a.echo_pool.size()<=6)

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.enemies.clear()
	a.started=true
	for slot in 3:
		a.painter.wear(a.armory.INDEX.decode(slot))
		for hz in [60.,144.]:
			for face in [-.09,2.52]:
				for foot in [-1,0,1,2]:
					for skill in 4:
						for band in (4 if not skill else 1):play(slot,hz,face,skill,band,foot)
		for hz in [24.,60.,90.,144.]:
			wake(hz,true)
			wake(hz,false)
		await process_frame
	assert(seams==0 and maxarm<.0001 and maxknee<.0001 and maxshoulder<14.)
	assert(maxangle<68. and worsthand<32.,str([maxangle,worsthand]))
	print(tests," live poses. Both hands and knees joined, 24 dash and return trails from 24 to 144 Hz.")
	a.queue_free()
	await create_timer(.2).timeout
	quit()
