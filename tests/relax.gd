extends SceneTree

var a
var poses=0
var exits=0
var walking=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func alignment(d,dir:Vector2):
	var base=d._row(dir)
	var normal=d.frames[d.kindle(dir,.25)]
	var pin=normal.slice(16,22)
	assert(normal[18]==0 and normal[21]==0)
	for n in d.BREATH:
		var j=d.resting(dir,float(n)/d.BREATH)
		assert(j==base+d.REST+n)
		assert(d.frames[j].slice(16,22)==pin)
		if n==0:assert(d.frames[j].slice(0,10)==normal.slice(0,10))
		poses+=1
	assert(d.resting(dir,1.)==base+d.REST)
	# The fixed attacks share their impact, range and spell origins
	# with the regular standing clips on every heading and weapon.
	for action in [0,4,5,6]:
		var steps=d.LEADS[action+1]-d.LEADS[action]
		var start=-2*d.SUB if action==0 else 0
		var first=d.entry(action,start,d.ROOTED,-1)
		assert(first>=d.LOWERED and first+steps<=d.STRIDE)
		assert(d.frames[base+first].slice(0,10)==normal.slice(0,10))
		var used={}
		for s in range(start,steps):used[d.entry(action,s,d.ROOTED,-1)]=true
		for s in steps:assert(used.has(first+s))
		assert(d.entry(action,steps,d.ROOTED,-1)==-1)
	for action in [1,2,3]:
		assert(d.entry(action,0,d.ROOTED,-1)==-1)
	for k in [2,3]:
		var u=a.CAST_RELEASE[k]
		assert(d.pose(dir,.0,.0,0,-1.,0,.0,k,u,false,d.ROOTED)==d.cast_pose(dir,k,u))
	assert(d.pose(dir,.0,.0,0,d.CONTACT,0,.0,0,.0,false,d.ROOTED)==base+d._hit(d.CONTACT,0))

func ready(dir:Vector2,dt:float):
	a.restart()
	a.enemies.clear()
	a.started=true
	a.posted=7
	a.face=dir
	var p=a.hero
	for k in ceili(1.7/dt):
		a.post.tick(dt)
		if dt*k<.85:assert(a.post.courtesy==.0)
	assert(a.post.courtesy==a.post.LOWER and a.post.breath>.0)
	assert(a.hero_key()==a.painter.resting(dir,a.post.breath))
	assert(p==a.hero)

func depart(dir:Vector2,hz:float,action:int):
	var step=1./hz
	ready(dir,step)
	var p=a.hero
	var d=a.painter
	if action==4:
		a.stick_id=7
		a.stick=dir
	else:
		a.trigger(action)
	var remain=step
	while remain>.00001:
		var dt=minf(remain,1./60.)
		a.update_hero(dt)
		a.post.tick(dt)
		remain-=dt
	if action==4:
		assert(p!=a.hero and a.velocity.dot(dir)>.0)
		for n in ceili(.095/step):
			a.update_hero(step)
			a.post.tick(step)
		assert(a.post.courtesy==.0 and a.locomotion!=0)
		assert(a.hero_key()%d.STRIDE<d.GREETING)
		walking+=1
		return
	assert(a.drive_foot==d.ROOTED and a.post.courtesy==.0)
	assert(a.hero_key()%d.STRIDE>=d.LOWERED,str([d.weapon,action,hz,a.swing,a.dash,a.cast_progress,a.hero_key()%d.STRIDE]))
	if action==0:
		assert(a.swing>.0 and a.combo==0)
		assert(is_equal_approx(a.cooldown[0],a.length_sec-step+minf(1./60.,step)))
	elif action==1:assert(a.dash>.0)
	else:assert(a.cast==action)
	# Sample at the end of the windup while all four moves are
	# still in progress. A completed step can land beside a keeper.
	for n in range(1,ceili(.12/step)):
		a.update_hero(step)
		a.post.tick(step)
	assert(a.hero_key()%d.STRIDE<d.GREETING,str([d.weapon,action,hz,a.hero_key()]))
	if action==1:assert(a.dash>.0)
	exits+=1

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	a.ready_to_save=false
	a.cleared.fill(true)
	var d=a.painter
	for blade in 3:
		if blade:d.wear(a.armory.INDEX.decode(blade))
		assert(d.STRIDE==d.INDEX.CELL_COUNT and d.frames.size()==16*d.STRIDE)
		for j in 16:
			var dir=Vector2.from_angle(PI*j/8.)
			alignment(d,dir)
			for hz in [24.,60.,144.]:
				for action in 5:depart(dir,hz,action)
			if j%4==0:await process_frame
	for state in ["counter","chain","threat","dispatch"]:
		ready(Vector2.RIGHT,1./60.)
		if state=="counter":a.counter=1.
		if state=="chain":a.chain=.4
		if state=="threat":a.cleared[0]=false
		if state=="dispatch":a.dispatch.kneel=.71
		a.post.tick(.05)
		assert(a.post.courtesy==.0 and a.post.breath==.0)
		a.cleared.fill(true)
	print(poses," low guard poses with planted feet, ",exits," action starts and ",walking," movement exits.")
	a.queue_free()
	await create_timer(.4).timeout
	quit()
