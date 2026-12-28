extends SceneTree

# The pool must observe the underface of the same steel and cloth.
# The two eyes agree at z=0. At z=h the two views are 2h apart.
const BOOK=preload("res://poses.gd")
const INDEX=preload("res://frame_index.gd")
var a
var pool
var seen:=0
var lowest:=INF
var miss:=.0
var planted:=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func check(index:int):
	pool.reflect_steel()
	var rig=a.painter.book
	var upper=rig.stage
	var lower=pool.looking_glass
	assert(lower!=upper and upper.steel.mesh==lower.steel.mesh)
	assert(upper.crest.mesh==lower.crest.mesh and lower.outfit==a.painter.costume)
	assert(upper.matrices==lower.matrices and lower.last_heading==upper.last_heading)
	assert(upper.pin==lower.pin and lower.scarf.eye==lower.lens)
	assert(lower.lens==Vector2(-.695,1.) and upper.lens==Vector2(.695,1.))
	var span:Rect2=lower.extent.merge(lower.scarf.fasten(lower.pin))
	var start:Vector2=lower.offset+span.position
	var end:Vector2=Vector2(lower.size)-lower.offset-span.end
	lowest=minf(lowest,minf(minf(start.x,start.y),minf(end.x,end.y)))
	var look=upper.last_heading
	var x=Vector2(look.x,-look.y)
	var lane=Vector2(look.y,look.x)
	var pins:PackedVector3Array=rig.track.pins
	var k=index*BOOK.MARKS
	var reflection=BOOK.project(pins,k,look,lower.lens)
	for l in [6,8,16,19]:
		assert(rig.sight[l]==reflection[l] and rig.sight[l+1]==-reflection[l+1])
	for n in [0,1,2,3,4,5,6]:
		var pin=pins[k+n]
		var up=BOOK.screen(pin,x,lane*upper.lens.x,upper.lens.y)
		var below=BOOK.screen(pin,x,lane*lower.lens.x,lower.lens.y)*Vector2(1,-1)
		miss=maxf(miss,(below-up).distance_to(Vector2(0,2.*pin.z)))
		if n==0 and pin.z<=.0:
			# Sunburst buries the point. Both surfaces meet at the
			# same point on the edge, never at the buried tip.
			var grip=pins[k+1]
			var meet=grip.lerp(pin,grip.z/(grip.z-pin.z))
			var q=BOOK.screen(meet,x,lane*upper.lens.x)
			var r=BOOK.screen(meet,x,lane*lower.lens.x)*Vector2(1,-1)
			miss=maxf(miss,q.distance_to(r))
			planted+=1
	seen+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	pool=a.pond
	assert(not pool.reflected(a.centers[0]))
	assert(not pool.reflected(pool.position+Vector2(0,606)))
	assert(not pool.looking_glass)
	var bed:Image=pool.bed
	for y in range(0,bed.get_height(),3):
		for x in range(0,bed.get_width(),3):
			if bed.get_pixel(x,y).r<.01:continue
			var p=pool.position+pool.EDGE+Vector2(x,y)
			assert(pool.reflected(p))
			for corner in [Vector2(-150,-125),Vector2(-150,193),Vector2(150,-125),Vector2(150,193)]:
				assert(pool.reflected(p-corner))
	var dancer=a.painter
	for blade in 3:
		dancer.wear(INDEX.decode(blade))
		for facing in 16:
			dancer.costume=(facing+blade)%6
			var d=Vector2.from_angle((facing+.207)*PI/8.)
			for f in INDEX.CELL_COUNT:
				dancer.book.expose(d,f)
				dancer.stream(1./60.,a.hero,d,Vector2.ZERO,-1.,.0,0,f)
				check(f)
			await process_frame
	print("Bellwater reflections • ",seen," angles and poses, ",planted," planted strikes, ",lowest," px border, ",miss," px separation error.")
	assert(lowest>=2. and miss<.0001 and planted>96)
	a.queue_free()
	await create_timer(.38).timeout
	quit()
