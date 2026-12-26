extends SceneTree

var a
var b
var burns=0
var flights=0
var returns=0
var screens=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func reset():
	b.clear()
	a.hero=Vector2.ZERO
	a.enemies.clear()
	a.effects.clear()
	a.bursts.clear()
	a.shots.clear()
	a.cut_hits.clear()
	a.stop=.0
	a.combo=0
	a.empowered=false
	a.cast=0
	a.swing=-1.
	a.hero_hp=268.
	a.energy=12.
	a.skills=[1,1,1]
	a.active[0]=true

func dummy(p:Vector2):
	var m=a.spawn(0,0,p)
	m.hp=8000.
	m.max=m.hp
	return m

func fire(axis:Vector2,hz:int,rank:int):
	reset()
	a.skills[0]=rank
	var across=axis.orthogonal()
	a.face=(axis*b.PLANE).normalized()
	var marks=[Vector2(106,0),Vector2(208,-78),Vector2(270,78),Vector2(134,117),Vector2(-78,0)]
	var first=dummy((marks[0].x*axis)*b.PLANE)
	for v in marks.slice(1):dummy((axis*v.x+across*v.y)*b.PLANE)
	a.combo=2
	a.swing=.43
	a.slash(.23,.43)
	assert(b.waves.size()==1)
	a.slash(.43,.534)
	assert(b.waves.size()==1)
	var hp=[]
	for m in a.enemies:hp.append(m.hp)
	var arc=b.waves[0]
	var last=.0
	var dt=1./hz
	for j in hz:
		b.tick(dt)
		assert(arc.r>=last)
		last=arc.r
		if j==0:assert(first.hp==hp[0])
		assert((arc.origin+arc.axis*arc.r*b.PLANE).distance_to(arc.p)<.001)
	assert(b.waves.is_empty() and arc.touched.size()==3)
	for j in a.enemies.size():
		var expected=hp[j]-(rank*b.CARVING if j<3 else 0)
		assert(a.enemies[j].hp==expected)
		burns+=1

func birds(axis:Vector2,hz:int,rank:int):
	reset()
	a.skills[1]=rank
	a.face=(axis*b.PLANE).normalized()
	a.cast=2
	var f=dummy(a.face*127.)
	a.release_spell()
	assert(a.shots.size()==5)
	var fan=a.shots[0].spell
	for s in a.shots:assert(is_same(fan,s.spell))
	for j in hz:a.arena.missiles(1./hz)
	assert(b.birds.size()==1)
	assert(a.hero_hp==268.)
	# Spell two on the same clump cannot reset the original volley.
	a.cast=3
	var second=dummy(f.p+a.face.orthogonal()*81.)
	a.release_spell()
	a.update_bursts(.27)
	b.sip(f,fan)
	assert(b.birds.size()==3)
	var before=b.birds.duplicate()
	for j in hz*2:
		a.hero+=a.face.rotated(j*.07)*171./hz
		b.tick(1./hz)
		for p in b.birds:
			assert(p.p.is_finite() and p.trail.size()<=8)
			flights+=1
		for i in range(before.size()-1,-1,-1):
			if b.birds.has(before[i]):continue
			assert(before[i].p.distance_to(a.hero-Vector2(0,54))<.001)
			before.remove_at(i)
			returns+=1
	assert(b.birds.is_empty() and before.is_empty())
	assert(a.hero_hp==minf(a.maximum(),268.+3*rank*b.HEAL))
	b.sip(second,[])
	a.hero_hp=.0
	b.tick(2.)
	assert(a.hero_hp==.0)

func pass_through(axis:Vector2,hz:int,rank:int):
	reset()
	a.skills[2]=rank
	a.dodge=(axis*b.PLANE).normalized()
	var first=dummy(axis*75.*b.PLANE)
	var close=dummy(axis*103.*b.PLANE)
	var third=dummy(axis*198.*b.PLANE)
	var behind=dummy(-axis*47.*b.PLANE)
	var wide=dummy((axis*75.+axis.orthogonal()*67.)*b.PLANE)
	var n=ceili(hz*a.DASH_TIME)
	for j in n:
		var old=a.hero
		a.hero=axis*b.PLANE*183.*(j+1)/n
		b.dash(old)
	assert(b.stones.size()==2)
	for m in [first,close,third]:assert(m.hp==8000.-rank*b.EMBER)
	for m in [behind,wide]:assert(m.hp==8000.)
	b.tick(b.DESCENT-.0001)
	assert(first.hp==8000.-rank*b.EMBER)
	b.tick(.0002)
	assert(first.hp==8000.-rank*(b.EMBER+b.METEOR))
	assert(wide.hp==8000.-rank*b.METEOR)
	# The second crater crosses the same foe. It only receives one
	# shock per dash, even when both craters cover its body.
	b.tick(.195)
	assert(behind.hp==8000. and close.hp==first.hp and third.hp==first.hp)
	b.step()
	b.mark(close.p,rank)
	b.tick(.396)
	assert(close.hp==first.hp and close.hp==8000.-rank*(b.EMBER+2*b.METEOR))
	b.tick(.99)
	assert(b.stones.is_empty())

func cover():
	a.cleared.fill(true)
	a.portal_time=3.
	for base in a.obstacles:
		for d in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			var r=absf(d.dot(base[1]))
			if r>50.:continue
			reset()
			var f=dummy(base[0]+d*(r+1.))
			var at=base[0]-d*(r+1.)
			a.hero=at-d*49.
			a.face=d
			a.dodge=d
			if not a.supported(a.hero) or not a.supported(f.p):continue
			b.finish()
			b.tick(.63)
			assert(f.hp==8000.)
			var prior=a.hero
			a.hero=at
			b.dash(prior)
			assert(f.hp==8000. and b.stones.is_empty())
			b.mark(at,3)
			b.tick(.38)
			assert(f.hp==8000.)
			screens+=1
	assert(screens>=23)

func triptych():
	var book=a.overlay.book
	var ui=a.overlay
	assert(book.TRIPTYCH.get_size()==book.WINDOW*Vector2(3,1))
	for screen in [Vector2(1280,720),Vector2(1559,720),Vector2(1280,960)]:
		a.bounds=screen
		a.center=screen*.5
		for i in 3:
			var card=book.card(i)
			assert(Rect2(Vector2.ZERO,screen).encloses(card))
			assert(not card.grow(6.).intersects(book.card((i+1)%3)))
			for rank in [1,2,9,10,20,99,110]:
				var copy=book.promise(i,rank)
				for k in copy.size():
					assert(ui.size_of(copy[k],21 if not k else 20)<card.size.x-32.,copy[k])
	a.resized()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	b=a.blessings
	assert(b.INK.get_size()==Vector2(1280,2584))
	assert(b.ROSE.get_size()==Vector2(516,516))
	triptych()
	cover()
	var saved=a.obstacles
	a.obstacles=[]
	a.build_index()
	for i in 16:
		var unit=Vector2.from_angle(PI*i/8.)
		for hz in [24,30,60,90,120,165]:
			var r=1+(hz+i)%3
			fire(unit,hz,r)
			birds(unit,hz,r)
			pass_through(unit,hz,r)
		await process_frame
	a.obstacles=saved
	a.build_index()
	reset()
	a.skills.fill(0)
	var f=dummy(Vector2(50,0))
	b.finish()
	b.sip(f,[])
	a.hero=Vector2(60,0)
	b.dash(Vector2.ZERO)
	assert(f.hp==8000.)
	assert(b.birds.is_empty() and b.waves.is_empty() and b.stones.is_empty())
	a.skills.fill(2)
	b.finish()
	b.sip(f,[])
	b.mark(a.hero,2)
	assert(b.birds and b.waves and b.stones)
	a.restart()
	assert(b.birds.is_empty() and b.waves.is_empty() and b.stones.is_empty())
	print(burns," fire contacts and misses, ",flights," flight samples, ",returns," moving returns and ",screens," screened foes with real terrain.")
	a.queue_free()
	await create_timer(.41).timeout
	quit()
