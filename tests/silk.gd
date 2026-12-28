extends SceneTree
var a
const AI=preload("res://encounters.gd")
const CORD=preload("res://silk.gd")
var checks=0
var anchors=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func prime(i,dist,u):
	a.enemies.clear()
	a.effects.clear()
	a.cut_hits.clear()
	a.blade_path.clear()
	a.swords.clear()
	a.time=.37*i+.13
	a.hero=a.centers[1]
	var d=Vector2.from_angle(PI*i/8.)*AI.FLAT
	a.face=d.normalized()
	a.energy=12.
	a.dash=.0
	a.stop=.0
	a.recoil=Vector2.ZERO
	a.velocity=Vector2.ZERO
	a.walk=Vector2.ZERO
	a.combo=0
	a.empowered=false
	a.invul=.0
	a.hero_hp=999.
	var m=a.spawn(1,AI.SPINDLE,d*dist)
	a.arena.commit(m)
	m.phase=u
	return m

func legibility(i):
	var m=prime(i,205.,.0)
	assert(m.skein and m.duration>1.)
	for tick in 78:
		m.phase=tick/120.
		a.time+=.013
		a.bestiary.pose(m,a.time)
		var pin=CORD.project(CORD.source(m,a.time))
		assert(pin.distance_to(m.p+m.muzzle)<.003)
		var pin_in_mouth=preload("res://poses.gd").position(m.harness.frames,10*3)
		assert(pin.distance_to(m.p+m.harness.xy(pin_in_mouth))<.003)
		a.quiver.open()
		a.silk.set_needle(m)
		if m.phase>=CORD.TAUT:
			assert(m.bobbin.shape==a.quiver.LOOM)
			assert(m.bobbin.location.distance_to(CORD.project(a.silk.thread(m)))<.003)
			assert(m.bobbin.height==CORD.EYE)
			assert(m.bobbin.points.determinant()>.12)
		assert(CORD.ready(m)==(m.phase>=CORD.TAUT and m.phase<CORD.LAUNCH))
		anchors+=1
	a.quiver.open()
	for moment in [CORD.TAUT-.001,CORD.LAUNCH,CORD.STRIKE]:
		m.phase=moment
		a.silk.disarm(m)
		assert(m.broken==.0 and m.skein)
	m.phase=.22
	# A blade facing the wrong way cannot sever a distant strand.
	a.hero+=a.face.rotated(PI*.5)*278.
	a.swing=.56
	a.slash(.21,.56)
	assert(m.skein and m.broken==.0)
	var energy=a.energy
	var events=a.feats.breaks
	a.silk.abandon(m)
	assert(not m.skein and m.broken==.0 and a.energy==energy and events==a.feats.breaks)
	var frays=0
	for f in a.effects:
		if f.type=="fray":
			frays+=1
			assert(not f.live)
	assert(frays==2)

func live(band,i,hz,dist):
	a.reset_input()
	var m=prime(i,dist,.162)
	m.hp=1.e6
	m.max=m.hp
	a.combo=(band+2)%3
	a.chain=.38
	a.linking=false
	a.settle=.0
	a.carry=.0
	a.counter=.34 if band==3 else .0
	a.swing=-1.
	a.cooldown.fill(.0)
	a.trigger(0)
	var dt=1./hz
	var before=a.feats.breaks
	for k in ceili(hz*.65):
		a.time+=dt
		a.update_hero(dt)
		if m.broken>.0:
			assert(not m.skein and m.phase<.0 and m.connected and m.released_at==a.time)
			assert(a.feats.breaks==before+1 and a.energy>=20.)
			var fn=0
			for f in a.effects:
				if f.type=="fray" and f.live:fn+=1
			assert(fn==2)
			a.silk.disarm(m)
			assert(a.feats.breaks==before+1)
			return true
		if m.phase>=CORD.LAUNCH:break
		a.arena.attack(m,dt)
	return false

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.region=1
	a.cleared.fill(false)
	a.active.fill(true)
	a.shots.clear()
	for k in CORD.CUES:assert(k in a.mix.sounds)
	assert("needle" in a.etchings)
	for i in 16:
		legibility(i)
		legibility(i+.381)
	for slot in 3:
		if slot:a.painter.wear(a.armory.INDEX.decode(slot))
		for dist in [155.,205.,241.]:
			for band in 4:
				for i in 16:
					for hz in [24.,30.,48.,60.,90.,120.,144.]:
						var clean=live(band,i,hz,dist)
						assert(clean)
						checks+=1
				await process_frame
	print(anchors," beak anchors and ",checks," live interrupts over three blades at 24–144 Hz.")
	a.queue_free()
	await create_timer(.39).timeout
	quit()
