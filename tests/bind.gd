extends SceneTree

const AI=preload("res://encounters.gd")
const GLANCE=1
const RETURN=2
const MISSED=3
var outside=.0
var a

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

# Start both motions so our strongest pose falls at a precise point
# in the enemy's attack. The hit still has to resolve on real joints.
func trial(king,band,i,d,when,hz,overhead=false):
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
	a.combo=(band+2)%3
	a.chain=.44
	a.empowered=false
	a.cooldown.fill(.0)
	a.invul=.0
	a.hurt=.0
	a.hero_hp=a.maximum()
	a.time=5.
	a.face=(Vector2.from_angle(PI*i/8.)*AI.FLAT).normalized()
	var at=Vector2.from_angle(PI*i/8.)*AI.FLAT*d
	a.hero=a.centers[4]-at*.5
	var m=a.spawn(4,AI.CHIEF if king else AI.LANCER,at*.5,king)
	m.buckler=false
	m.seed=.73
	m.entered=true
	m.cycle=3 if overhead else 1
	a.arena.commit(m)
	var t=when-a.CUT.BEATS[a.painter.weapon][band]*.38/m.duration
	a.parry.slice=.0
	a.arena.attack(m,t*m.duration)
	if m.connected:return MISSED
	var who=a.feats.binds
	a.energy=12.
	a.trigger(0)
	var dt=1./hz
	var prev=-1.
	for j in ceili(.61/dt):
		a.time+=dt
		a.update_hero(dt)
		if m.phase>=.0:a.arena.attack(m,dt)
		if a.feats.binds>who:
			assert(a.hero_hp==a.maximum() and m.connected and m.phase<.0 and m.broken>0.)
			assert(a.feats.binds==who+1)
			var mark=a.effects.filter(func(e):return e.has("steel"))
			assert(mark.size()==1)
			assert((a.counter>.0)==mark[0].full)
			assert(a.energy>16.)
			assert(a.blade_path[-1][3]==a.hero_key()-a.painter._row(a.face))
			var p=mark[0].p
			# Foes approach along projected world axes. These are frequently
			# between the sixteen compass samples on the screen.
			a.painter.battle(a,a.hero_key(),.0)
			var cel=a.painter.book.sight
			var u=a.hero.round()+Vector2(cel[2],cel[3])
			var v=a.hero.round()+Vector2(cel[0],cel[1])
			var e=p.distance_to(Geometry2D.get_closest_point_to_segment(p,u,v))
			outside=maxf(outside,e)
			var band_at=a.parry.shown(a.swing)
			assert(band_at>=prev-.00001 and band_at<=a.swing+.00001)
			var clean=a.counter>.0
			# Check the impact pose, the locked wrist, recovery and the
			# first frame at which the counter can actually start.
			if i==0:
				while a.cooldown[0]>.001:
					a.time+=dt
					a.update_hero(dt)
					if a.swing>=.0:
						assert(a.parry.shown(a.swing)>=band_at)
						band_at=a.parry.shown(a.swing)
				assert(a.action(0))
				assert(a.empowered==clean and a.counter==.0 and a.parry.locked<.0)
			return RETURN if clean else GLANCE
		prev=a.swing
		if m.connected or m.phase<.0:break
	return MISSED

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.region=4
	a.cleared.fill(true)
	a.cleared[4]=false
	a.active[4]=true
	var counts=[0,0,0,0]
	for style in 3:
		if style:a.painter.wear(a.armory.INDEX.decode(style))
		a.sword=style
		for king in [false,true]:
			for band in 3:
				for i in 16:
					var contact=false
					for beat in ([.56,.58,.60,.62] if king else [.48,.52]):
						var expected=0
						for hz in [60.,90.,144.]:
							var result=trial(king,band,i,213. if king else 186.,beat,hz)
							if expected:assert(result==expected,str([style,king,band,i,beat,hz,result,expected]))
							expected=result
							counts[result]+=1
							if result!=MISSED:contact=true
					assert(contact,str([style,king,band,i]))
					if king:assert(trial(true,band,i,175.,.60,60.,true)==MISSED)
					if i%4==0:await process_frame
				assert(trial(king,band,0,410.,.61,60.)==MISSED,str([style,band,king,"reach"]))
				assert(trial(king,band,0,170.,.74,60.)==MISSED,str([style,band,king,"late"]))
	assert(counts[RETURN]>1500 and counts[MISSED]>200 and counts[GLANCE]>200)
	assert(outside<3.81)
	print(counts[RETURN]," counters, ",counts[GLANCE]," glancing blows, ",counts[MISSED],
		" misses at three rates. All blades and headings. Maximum contact offset ",outside)
	a.queue_free()
	await create_timer(.39).timeout
	quit()
