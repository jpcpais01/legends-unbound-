extends SceneTree
var a
const AI=preload("res://encounters.gd")
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

enum {PARRY, IDLE, DODGE, LATE, LEAVE, HIDE, INTERRUPT}
var counters=0
var evades=0
var blows=0
var blocked=0
var worst=.0

func battle(i,band,action,reply,early,hz):
	a.reset_input()
	a.enemies.clear()
	a.effects.clear()
	a.cut_hits.clear()
	a.blade_path.clear()
	a.swords.clear()
	a.walk=Vector2.ZERO
	a.velocity=Vector2.ZERO
	a.recoil=Vector2.ZERO
	a.counter=.0
	a.stop=.0
	a.swing=-1.
	a.settle=.0
	a.carry=.0
	a.drive_foot=-1
	a.linking=false
	a.combo=(reply+2)%3
	a.chain=.44
	a.empowered=false
	a.cooldown.fill(.0)
	a.invul=.0
	a.hurt=.0
	a.dash=.0
	a.dodged=false
	a.takeoff=Vector2.INF
	a.hero_hp=a.maximum()
	a.time=5.
	a.face=Vector2.UP
	var ghost=a.vows.unsent
	var dir=Vector2.from_angle(PI*i/8.)
	var mark=a.centers[4]
	a.hero=mark
	var m=a.spawn(4,AI.CHIEF,dir*173.,true)
	m.entered=true
	ghost.begin(m,a.hero,band,ghost.place(a.hero,dir,band))
	var s=a.vows.active
	var marked=false
	for shape in s.inlays:
		if Geometry2D.is_point_in_polygon(mark,shape.mask):marked=true
	assert(marked)
	assert(is_same(a.painter.book.track,s.rig.book.track))
	assert(not is_same(a.painter.book.stage,s.rig.book.stage))
	assert(not is_same(a.painter.book.shade,s.rig.book.shade))
	assert(not is_same(a.painter.fabric,s.rig.fabric))
	var old_binds=a.feats.binds
	a.parry.slice=.0
	var dt=1./hz
	s.age=s.delay-early
	ghost.project(s,dt)
	var start=s.age
	var old_health=m.hp
	var outside=.0
	match action:
		PARRY,LATE:a.trigger(0)
		DODGE:
			a.face=dir.orthogonal()
			a.trigger(1)
		LEAVE:a.hero+=dir.orthogonal()*282.
		HIDE:
			# Put a solid base over the line after commitment. Even a
			# strike centered exactly over the mark cannot pass through it.
			a.obstacles.append([s.slot.plant.lerp(mark,.4),Vector2(45.,41.)])
			a.build_index()
			assert(not a.visible_line(s.slot.start,mark))
		INTERRUPT:
			a.arena.interrupt(m)
			m.broken=1.
	while a.vows.active and s.age<start+.935:
		a.time+=dt
		a.update_hero(dt)
		var prev=s.dismissed
		a.vows.tick(dt)
		if prev<.0 and s.dismissed>=.0:
			assert(a.hero_hp==a.maximum())
			var hit=s.catch_at
			a.painter.battle(a,a.hero_key(),.0)
			var cel=a.painter.book.sight
			var u=a.hero.round()+Vector2(cel[2],cel[3])
			var v=a.hero.round()+Vector2(cel[0],cel[1])
			var first=Geometry2D.get_closest_point_to_segment(hit,u,v)
			var second=Geometry2D.get_closest_point_to_segment(hit,s.grip,s.tip)
			outside=maxf(hit.distance_to(first),hit.distance_to(second))
			worst=maxf(worst,outside)
		if not s.dealt and s.age<s.delay+.134:continue
		if action==PARRY and not s.returned:continue
		break
	if action==HIDE:
		a.obstacles.pop_back()
		a.build_index()
	# The original attack cannot apply damage a second time on recovery.
	if s.dealt:
		var life=a.hero_hp
		var hp=m.hp
		for j in 3:a.vows.tick(dt)
		assert(a.hero_hp==life and m.hp==hp)
	match action:
		PARRY:
			var id=str([a.sword,band,i,hz,early,a.hero_hp,s.dismissed,s.returned,a.swing,outside])
			assert(a.hero_hp==a.maximum() and s.returned and s.reply>=.0,id)
			assert(a.feats.binds==old_binds+1 and a.counter>.0 and m.hp<old_health,id)
			assert(outside<12.,id)
			counters+=1
		IDLE,LATE:
			assert(a.hero_hp==a.maximum()-s.power and not s.returned and a.feats.binds==old_binds)
			blows+=1
		DODGE:
			assert(a.hero_hp==a.maximum() and a.dodged and a.counter>.0 and not s.returned)
			evades+=1
		LEAVE,HIDE,INTERRUPT:
			assert(a.hero_hp==a.maximum() and not s.dealt and not s.returned)
			blocked+=1

func gate():
	a.fresh(false)
	a.started=true
	assert(a.ascension==0)
	assert(not a.vows.unsent.offer(a.enemies[0]))
	a.fresh(true)
	a.started=true
	for room in 5:
		a.region=room
		a.hero=a.centers[room]
		a.active[room]=true
		var m
		for foe in a.enemies:
			if foe.room==room and foe.boss:m=foe
		assert(a.vows.unsent.offer(m)==(room in [0,3,4]))
		if room in [0,3,4]:
			var s=a.vows.active
			assert(s.inlays and m.inscribed and not m.vowed)
			assert(a.visible_line(s.slot.start,m.p) and a.visible_line(s.slot.start,a.hero))
			a.vows.cancel()
			assert(not a.vows.unsent.offer(m))
	a.save()
	a.vows.reset()
	a.retry()
	for m in a.enemies:
		assert(m.get("inscribed",false)==(m.boss and m.room in [0,3,4]))
	assert(a.ascension==1)
	a.fresh(true)
	assert(a.ascension==2)
	a.started=true
	for j in 91:a.play_tick(1./60.)
	assert(a.vows.active.has("mirror"))
	a.vows.cancel()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.touch=true
	a.muted=true
	gate()
	a.active.fill(true)
	a.started=true
	a.region=4
	for style in 3:
		if style:a.painter.wear(a.armory.INDEX.decode(style))
		a.sword=style
		for band in 3:
			for i in 16:
				for j in 3:
					var timing=[.173,.213,.269][j]
					var hz=[60.,90.,144.][(j+i)%3]
					battle(i,band,PARRY,(j+i)%3,timing,hz)
				battle(i,band,IDLE,0,.165,60.)
				battle(i,band,DODGE,0,.103,60.)
				if i%2==0:
					battle(i,band,LATE,0,.07,60.)
					battle(i,band,LEAVE,0,.167,60.)
					battle(i,band,HIDE,0,.094,60.)
					battle(i,band,INTERRUPT,0,.168,60.)
				if i%4==0:await process_frame
	print(counters," answered letters, ",evades," evasions, ",blows," unanswered cuts and ",blocked," cancellations. Largest discrepancy on projected blade ",worst)
	a.queue_free()
	await create_timer(.41).timeout
	quit()
