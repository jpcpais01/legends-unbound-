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
	var hood=actor.hood(key)-cloth.pin
	var visor=Rect2(hood.x-7.,hood.y-7.,14.,11.)
	var clip=cloth.near_side
	assert(clip.size()+cloth.far_side.size()==6*cloth.RIBS)
	for i in range(0,clip.size(),6):
		var k=clip[i]
		var top=cloth.edge[k].min(cloth.edge[k+1]).min(cloth.edge[k+2]).min(cloth.edge[k+3])
		var end=cloth.edge[k].max(cloth.edge[k+1]).max(cloth.edge[k+2]).max(cloth.edge[k+3])
		assert(not Rect2(top,end-top).intersects(visor),str([key,k,top,end,visor]))
		seams+=1
	if clip and not cloth.far_side.is_empty():wraps+=1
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
		var p=actor.clasp(k)
		var q=actor.clasp(pair)
		assert(p.is_finite() and q.is_finite())
		var height=(p.x+q.x)/.96
		assert(height>=48. and height<92.)
		assert(absf(p.y+q.y-height*.62)<.001)
	assert(wraps>500 and seams>50000 and gap<8.)
	print(poses," moving scarves, ",seams," front panels outside the visor and ",wraps," rolls across the shoulder.")
	quit()
