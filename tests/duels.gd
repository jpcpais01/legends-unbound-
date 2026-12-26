extends SceneTree

const CUT=preload("res://swordplay.gd")
const WAKE=preload("res://steel.gd")
var a
var silk=WAKE.new()
var checks=0
var walls=0
var planted=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func prepare(dir,band):
	a.reset_input()
	a.enemies.clear()
	a.effects.clear()
	a.cut_hits.clear()
	a.blade_path.clear()
	a.swords.clear()
	a.walk=Vector2.ZERO
	a.velocity=Vector2.ZERO
	a.hero=Vector2.ZERO
	a.face=dir
	a.counter=.0
	a.stop=.0
	a.swing=-1.
	a.chain=.0
	a.settle=.0
	a.carry=.0
	a.drive_foot=-1
	a.linking=false
	a.combo=mini(2,band)
	a.empowered=band==3
	a.cooldown.fill(.0)

func dummy(point,room=0):
	var m=a.spawn(room,a.TACTICS.JAW,Vector2.ZERO)
	m.p=point
	m.max=100000.
	m.hp=m.max
	return m

func tempo(slot,band):
	var beat=CUT.BEATS[slot][band]
	var t=.0
	for k in range(1,181):
		var phase=k/180.
		var at=CUT.seconds(slot,beat,phase)
		assert(at>t and absf(phase-CUT.position(slot,beat,at))<.000001)
		t=at
	assert(absf(t-beat)<.000001)
	assert(absf(CUT.seconds(slot,beat,.38)-beat*.38)<.000001)

func visibility():
	var area=.0
	for side in [silk.path_behind,silk.path_front]:
		for i in range(0,side.size(),3):
			var p=silk.path_points[side[i]]
			var v=silk.path_points[side[i+1]]-p
			var w=silk.path_points[side[i+2]]-p
			area+=absf(v.cross(w))*.5
	return area*silk.trail_alpha

func exchange(slot,band,dir,hz):
	prepare(dir,band)
	var head=dummy(dir*128.)
	a.combo=(band+2)%3
	a.chain=.38
	if band==3:a.counter=.43
	a.trigger(0)
	var dt=1./hz
	var peak=.0
	for j in ceili(hz*1.1):
		a.update_hero(dt)
		a.swords.tick(dt)
		if a.swing<.215 or a.swing>.666:continue
		silk.layout(a,a.blade_path,slot,band,a.swing,a.hero.y,a.painter.hood(a.hero_key())+a.hero,true)
		peak=maxf(peak,visibility())
	var water=slot==CUT.GLASS and (band==0 or band==3)
	var bolt=slot==CUT.KEEL and band>=2
	var power=roundi(CUT.POWER[slot][band]*(1.65 if band>=2 else 1.))
	if water:power+=181 if band==3 else 69
	if bolt:power+=97 if band==3 else 61
	assert(a.swords.spent==(water or bolt) and not a.swords.lances and not a.swords.bolts)
	assert(a.cut_hits.size()==1 and int(head.max-head.hp)==power,str([slot,band,dir,hz,power,head.max-head.hp]))
	assert(peak>(1280. if water else 3000.),str([slot,band,dir,hz,peak]))
	checks+=1

func far_edge(slot,band,dir,hz):
	# A stationary target just inside the physical reach of a
	# foreshortened blade. Start a linked hit between drawing frames.
	prepare(dir.rotated(.23),band)
	var head=dummy(Vector2.ZERO)
	var gap=a.swords.limit(head,dir,band)
	assert(gap>=181. and gap<=CUT.RANGE[slot][band])
	a.hero=-.5*dir*(gap-.04)
	head.p=-a.hero
	assert(is_same(a.sword_focus(),head))
	head.p+=dir*.13
	assert(not a.sword_focus())
	head.p=-a.hero
	a.chain=.38
	a.combo=(band+2)%3
	if band==3:a.counter=.43
	else:a.linking=band>0
	a.trigger(0)
	a.update_hero(.61/hz)
	assert(head.focused and a.face.dot(dir)>.999)
	for j in ceili(hz*.5):
		if a.swing>.56 or a.cut_hits:break
		a.update_hero(1./hz)
	assert(head.hp<head.max and a.cut_hits.size()==1,str([slot,band,hz,dir,gap]))
	planted+=1

func cover(slot,band):
	for block in a.obstacles:
		for i in 16:
			var d=Vector2.from_angle(PI*i/8.)
			var r=1./(d/block[1]).length()
			if r>53.:continue
			var from=block[0]-d*(r+77.)
			var behind=block[0]+d*(r+16.)
			if not a.supported(from) or not a.supported(behind):continue
			prepare(d,band)
			a.hero=from
			var near=from+d*49.
			if not a.visible_line(from,near) or a.visible_line(from,behind):continue
			var head=dummy(near)
			var safe=dummy(behind)
			a.cut_hits.append(head)
			a.swing=.397
			a.swords.contact(a.swing)
			for j in 17:a.swords.tick(.0412)
			assert(head.hp<head.max and safe.hp==safe.max and a.swords.spent,str([slot,block,d,head.hp,safe.hp]))
			walls+=1

func undertow(band,hz):
	prepare(Vector2.RIGHT,band)
	var first=dummy(Vector2(68,0))
	var next=dummy(Vector2(208,-5))
	var off=dummy(Vector2(133,63))
	var behind=dummy(Vector2(-35,0))
	var late=dummy(Vector2(400.,0))
	a.swing=.4
	a.swords.contact(a.swing)
	assert(not a.swords.spent and a.swords.lances.is_empty())
	a.cut_hits.append(first)
	a.swords.contact(.35)
	assert(not a.swords.spent)
	a.swords.contact(a.swing)
	a.swords.contact(.42)
	assert(a.swords.spent and a.swords.lances.size()==1)
	for j in ceili(hz*.75):a.swords.tick(1./hz)
	var power=181 if band==3 else 69
	for m in [first,next]:assert(m.max-m.hp==power)
	for m in [off,behind,late]:assert(m.max==m.hp)
	assert(not a.swords.lances)

func lightning(band,hz):
	prepare(Vector2.RIGHT,band)
	var first=dummy(Vector2(60,0))
	var second=dummy(Vector2(184,-11))
	var third=dummy(Vector2(244,49))
	var fourth=dummy(Vector2(379,-30))
	var excluded=dummy(Vector2(100,23),1)
	a.swing=.397
	a.swords.contact(a.swing)
	assert(not a.swords.spent and a.swords.bolts.is_empty())
	a.cut_hits.append(first)
	a.swords.contact(.39)
	assert(not a.swords.spent)
	a.swords.contact(a.swing)
	a.swords.contact(.416)
	assert(a.swords.spent and a.swords.bolts.size()==1)
	var link=a.swords.bolts[0]
	for j in ceili(hz*.7):a.swords.tick(1./hz)
	var power=97 if band==3 else 61
	assert(link.used==[first.id,second.id,third.id])
	assert(first.max-first.hp==power)
	assert(second.max-second.hp==roundi(power*2.14))
	assert(third.max-third.hp==roundi(power*1.57))
	assert(fourth.hp==fourth.max and excluded.hp==excluded.max and not a.swords.bolts)

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.touch=true
	a.muted=true
	a.active[0]=true
	a.active[1]=true
	for slot in 3:
		if slot:a.painter.wear(a.armory.INDEX.decode(slot))
		for band in 4:
			tempo(slot,band)
			for hz in [24.,30.,60.,90.,144.]:
				for i in 16:
					exchange(slot,band,Vector2.from_angle(PI*i/8.),hz)
					if hz in [24.,60.]:
						for turn in [-.481,.0,.49]:far_edge(slot,band,Vector2.from_angle(PI*(i+turn)/8.),hz)
				if slot==1 and (band==0 or band==3):undertow(band,hz)
				if slot==2 and band>=2:lightning(band,hz)
				await process_frame
		if slot:
			cover(slot,0 if slot==1 else 2)
			cover(slot,3)
	assert(walls>100,str(walls))
	print("Blades · ",checks," real strikes and projected trails · ",planted," reaching cuts · ",walls," obstructions · tempo, discharge, facing and target priority")
	a.queue_free()
	await create_timer(.36).timeout
	quit()
