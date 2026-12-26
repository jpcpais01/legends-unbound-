extends SceneTree
# Contact and telegraph checks at the corners of the combat courts.
const AI=preload("res://encounters.gd")
var a
var tracks=0
var turns=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func inspect(from:Vector2,to:Vector2):
	for i in 29:
		var p=from.lerp(to,float(i)/28.)
		var error=a.arena.footing(a.region,p).distance_to(p)
		assert(error<.027, str("Court ",a.region," at ",p," from ",from," to ",to))
	tracks+=1

func charges(rng,room:int,kind:int,cycle:int):
	a.enemies.clear()
	a.region=room
	var m=a.spawn(room,kind,Vector2.ZERO,kind==AI.CHIEF)
	for trial in 320:
		m.p=a.arena.footing(room,a.centers[room]+Vector2(rng.randf_range(-450.,450.),rng.randf_range(-276.,276.)))
		m.cycle=cycle
		m.enraged=room==4
		m.wait=.0
		m.glance=.0
		m.routing=.0
		var action=AI.kind_of(m)
		var heading=Vector2.from_angle(rng.randf()*TAU)
		var pos=m.p+heading*AI.FLAT*rng.randf_range(89.,AI.reach(m,action))
		a.hero=a.arena.footing(room,pos)
		var distance=a.ground_distance(m.p,a.hero)
		if distance<58.:continue
		var flank=a.arena.route(m,1./60.,distance,action)
		if flank:
			turns+=1
			inspect(m.p,m.waypoint)
		var waiting=flank or m.wait>.0
		# Also inspect the fallback line in case the player moves to
		# cover during the brief interval between two sight checks.
		a.arena.commit(m)
		inspect(m.p,m.landing)
		if m.pattern==AI.DIVE:
			assert(waiting or m.p.distance_to(m.landing)>2.)
			assert(m.target==m.landing)
			if not m.retrace and distance>AI.space(m)*.65:
				assert(a.ground_distance(a.hero,m.target)>=AI.space(m))

func projectiles():
	# One long step from the launch animation to the first simulated
	# projectile position. The far side must not take damage.
	a.enemies.clear()
	var total=0
	for base in a.obstacles:
		for dir in [Vector2.RIGHT,Vector2.DOWN]:
			var span=base[1].dot(dir)+64.
			var start=base[0]-dir*span
			if start.distance_to(a.clear_bases(start))>.04:continue
			a.hero=base[0]+dir*span
			a.hero_hp=400.
			a.invul=.0
			a.shots.clear()
			a.effects.clear()
			var shot={"v":dir*320.,"p":a.hero,"from":start,"len":1.,"age":.0,"damage":57.,"foe":true}
			a.shots.append(shot)
			a.arena.missiles(1./60.)
			assert(a.hero_hp==400. and a.shots.is_empty())
			assert((shot.p-base[0]).dot(dir)<.0)
			total+=1
	assert(total>64)
	print(total," long projectile steps stopped at the first blocker.")

# A large target on the far side of a narrow lamp can overlap an
# attack volume on this side. The body, not the overlap, owns the hit.
func sight():
	var count=0
	var picks=0
	var contacts=0
	var clinks=0
	a.started=true
	a.touch=true
	a.active_mouse=false
	a.reset_input()
	a.walk=Vector2.ZERO
	a.skills=[0,0,0]
	for block in a.obstacles:
		for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var r=absf(d.dot(block[1]))
			if r>65.:continue
			a.hero=block[0]-d*(r+49.)
			var back=block[0]+d*(r+6.)
			if not a.supported(a.hero) or not a.supported(back):continue
			a.enemies.clear()
			a.shots.clear()
			a.effects.clear()
			a.cut_hits.clear()
			var rival=a.spawn(0,AI.CHIEF,Vector2.ZERO,true)
			rival.p=back
			a.face=d
			a.combo=0
			a.empowered=false
			a.grazed_stone=false
			a.swing=.38
			assert(not a.visible_line(a.hero,back))
			assert(a.nearest(881.)==null and a.sword_focus(266.)==null)
			a.slash(.248,.54)
			assert(rival.hp==rival.max and a.cut_hits.is_empty())
			if a.grazed_stone:contacts+=1
			a.swing=-1.
			a.cast=2
			a.spell_mark=Vector2.INF
			a.release_spell()
			var wall_hits=a.shots.filter(func(s):return s.has("halt"))
			if wall_hits:
				var when=a.effects.filter(func(e):return e.type=="flash" and e.c==a.GOLD)
				assert(when.size()==1)
				assert(wall_hits.size()==5)
				var mark=wall_hits[0].halt
				assert(a.visible_line(a.hero,a.hero.lerp(mark,.99)))
				assert((back-mark).dot(d)>r)
				clinks+=1
			for i in 12:a.arena.missiles(1./60.)
			assert(rival.hp==rival.max)
			a.cast=0
			count+=1
			for turn in [1.32,-1.32,2.1,-2.1,PI]:
				var open=a.hero+d.rotated(turn)*218.
				if not a.supported(open) or not a.visible_line(a.hero,open):continue
				var next=a.spawn(0,AI.JAW,Vector2.ZERO)
				next.p=open
				assert(is_same(a.nearest(476.),next))
				assert(is_same(a.sword_focus(245.),next))
				assert(a.aim(620.).dot(a.hero.direction_to(open))>.999)
				assert(a.spell_mark==open)
				picks+=1
				break
	print(count," screened rivals, ",picks," alternative targets, ",contacts," stone contacts.")
	print(clinks," volleys interrupted exactly once by the first stone.")
	assert(count>45 and picks>33 and contacts>25 and clinks>25)

func coverage():
	var rng=RandomNumberGenerator.new()
	rng.seed=1802923
	var inspected=0
	var total=0
	var contacts=0
	for k in 15360:
		var base=a.obstacles[k%a.obstacles.size()]
		var radius=base[1]
		var height=[.0,.99997,1.00001,.83,.353][k%5]
		var axes=Vector2.from_angle(rng.randf_range(-PI,PI))
		var tangent=axes.orthogonal()
		var dir=(axes*radius).normalized()
		var p=base[0]+tangent*radius*height
		var extent=[23.99,24.,24.01,80.,177.,255.99,256.,256.01,380.,436.,708.,768.,768.01,851.,1168.][k%15]
		var length=extent/maxf(absf(dir.x),absf(dir.y))
		var start=p-dir*length*rng.randf_range(.04,.97)
		var reach=[1.,length,.03125][k%3]
		var d=dir*(length/reach)
		var expected=a.first_contact(start,d,reach,a.obstacles)
		var actual=a.prop_distance(start,d,reach)
		assert(absf(actual-expected)<.00001,str([k,actual,expected]))
		if actual<reach:contacts+=1
		if extent<=768.:
			total+=a.obstacles.size()
			inspected+=a.screened(start,start+d*reach).size()
	assert(contacts>8900 and 5*inspected<total)
	print("15360 rays matched the full scenery list. ",contacts," hits. ",inspected," candidates of ",total," on local rays.")


func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	a.cleared.fill(true)
	a.cleared[4]=false
	a.active.fill(true)
	coverage()
	var rng=RandomNumberGenerator.new()
	rng.seed=712678
	for choice in [[1,AI.CHIEF,2],[3,AI.CHIEF,0],[4,AI.CHIEF,1],[3,AI.SPINDLE,0],
			[4,AI.LANCER,0],[0,AI.CHIEF,0],[0,AI.JAW,0],[3,AI.JAW,0],[1,AI.JAW,0]]:
		charges(rng,choice[0],choice[1],choice[2])
		await process_frame
	projectiles()
	sight()
	assert(tracks>2050 and turns>81)
	print(tracks," swept attacks and approaches stayed clear, including ",turns," flanks.")
	a.queue_free()
	await create_timer(.32).timeout
	quit()
