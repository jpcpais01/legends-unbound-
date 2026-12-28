extends SceneTree

var poses=0
var seams=0
var wraps=0
var gap=.0
var trace={}

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func inspect(actor,key):
	var cloth=actor.fabric
	var front=false
	var back=false
	var bounds=cloth.box.grow(.001)
	var look=cloth.facing
	for i in cloth.RIBS+1:
		var j=i*2
		var left=cloth.hem[j]
		var right=cloth.hem[j+1]
		var a=Vector3(left.x,left.y,left.z)
		var b=Vector3(right.x,right.y,right.z)
		var axis=cloth.center[mini(i+1,cloth.RIBS)]-cloth.center[maxi(i-1,0)]
		assert(absf((a-b).normalized().dot(axis))<.0001)
		assert(absf((a-b).length()*.5-cloth.spans[i])<.0001)
		assert((a+b).distance_to(2.*cloth.center[i])<.0001)
		assert(bounds.has_point(cloth.project(a)) and bounds.has_point(cloth.project(b)))
		if i<3 and i>0:
			# The collar directs the cloth away from the head on a turn.
			var p=cloth.center[i]
			assert(look.dot(Vector2(p.x,p.y))<.0,str([key,p,look]))
		if a.y>.0 or b.y>.0:front=true
		if a.y<.0 or b.y<.0:back=true
		seams+=1
	if front and back:wraps+=1
	assert(cloth.center[0]==Vector3.ZERO)
	var length=cloth.LENGTH[cloth.style]*111./cloth.RIBS
	for i in cloth.RIBS:
		var step=cloth.center[i].distance_to(cloth.center[i+1])
		assert(absf(step-length)<.0001)
	poses+=1

func visit(actor,i,frequency):
	var dt=1./frequency
	var foot=Vector2.ZERO
	var last=Vector2.ZERO
	var cloth=actor.fabric
	cloth.set_up=false
	cloth.beat=.0
	cloth.gust=.0
	actor.costume=i%actor.SILK.size()
	for frame in int(2.5*frequency):
		var remain=dt
		var key=0
		while remain>.00001:
			var step=minf(remain,1./60.)
			remain-=step
			var t=snappedf((frame+1)*dt-remain,.000001)
			var heading=i+(8 if t>.5 else 0)+(3 if t>1.82 else 0)
			var d=Vector2.from_angle(PI*heading/8.)
			var vel=d*292. if t<.917 else Vector2.ZERO
			var swing=(t-1.10)*2.12 if t>=1.10 and t<1.57 else -.1
			var dash=1.-(t-1.91)/.25 if t>=1.91 and t<2.16 else .0
			foot+=vel*step
			if dash>.0:foot+=d*813.*step
			key=actor.pose(d,t,t*2.35,int(vel!=Vector2.ZERO)*2,swing,i%4,dash)
			actor.stream(step,foot,d,vel,swing,dash,i%4,key,remain<=.00001)
		inspect(actor,key)
		var point=cloth.project(cloth.center[-1])
		if frame>0:assert(point.distance_to(last)<dt*2220.)
		last=point
		var stamp=(frame+1)*dt*6.
		if absf(roundf(stamp)-stamp)<.00001:
			var sample=Vector2i(i,roundi(stamp))
			if frequency==60.:trace[sample]=point
			else:gap=maxf(gap,point.distance_to(trace[sample]))

func run():
	var actor=preload("res://hero.gd").new()
	for hz in [60.,24.,90.,144.]:
		for i in 16:
			visit(actor,i,hz)
			if i%4==0:await process_frame
		print("At ",hz," maximum deviation ",gap)
	for k in actor.frames.size():
		var pair=(k+8*actor.STRIDE)%actor.frames.size()
		var look:=Vector2.from_angle(PI*floori(float(k)/actor.STRIDE)/8.)
		var p=actor.clasp(k,look)
		var q=actor.clasp(pair,-look)
		assert(p.is_finite() and q.is_finite())
		var height=(p.x+q.x)/.96
		assert(height>=48. and height<92.)
		assert(absf(p.y+q.y-height*.62)<.001)
	assert(wraps>500 and seams>50000 and gap<8.)
	print(poses," moving scarves, ",seams," physical battens and ",wraps," rolls across the shoulder.")
	quit()
