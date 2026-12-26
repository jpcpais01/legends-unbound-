extends SceneTree
var a
const AI=preload("res://encounters.gd")
var counts=[0,0,0]
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func clash(slot,band,i,hz,dist):
	a.reset_input()
	a.enemies.clear()
	a.effects.clear()
	a.cut_hits.clear()
	a.shots.clear()
	a.blade_path.clear()
	a.swords.clear()
	a.time=.37*i+.13
	a.hero=Vector2.ZERO
	var d=AI.ray(Vector2.from_angle(PI*i/8.))
	a.face=d.normalized()
	a.energy=12.
	a.dash=.0
	a.stop=.0
	a.recoil=Vector2.ZERO
	a.velocity=Vector2.ZERO
	a.walk=Vector2.ZERO
	a.empowered=false
	a.invul=.0
	a.hero_hp=999.
	a.combo=(band+2)%3
	a.chain=.38
	a.linking=false
	a.settle=.0
	a.carry=.0
	a.counter=.34 if band==3 else .0
	a.swing=-1.
	a.cooldown.fill(.0)
	assert(a.action(0))
	var dt=1./hz
	var before=a.feats.returns
	var s=a.CUT.BEATS[slot][band]
	var length=dist+.38*s*391.+a.CUT.EMPTY[slot][band]*.8
	var dart={"p":d*length,"age":.4,"foe":true,"ink":0,"damage":23.,"len":2.,"v":-d*391.,"source":d*length-Vector2(0,42)}
	a.shots.append(dart)
	for k in ceili(hz*.65):
		a.time+=dt
		a.update_hero(dt)
		if a.feats.returns!=before:
			assert(dart.returned and not dart.foe and a.feats.returns==before+1)
			assert(a.energy>=22. and dart.v.dot(d)>.0)
			var mark=a.shot_tip(dart)
			var match_count=0
			for f in a.effects:
				if f.type=="ricochet":
					assert(f.full and mark.distance_to(f.p)<.001)
					match_count+=1
			assert(match_count==1)
			return 2
		if dart.get("spent",false):return 1
		if a.swing>.55 or a.swing<.0:break
		a.arena.missiles(dt)
	return 0

func stances(i):
	a.hero=Vector2.ZERO
	a.face=Vector2.from_angle(PI*i/8.)
	a.empowered=false
	a.combo=0
	a.energy=12.
	var d=AI.ray(a.face)
	var before=a.feats.returns
	for j in 6:
		a.shots.clear()
		var p=d*95.
		var shot={"p":p,"foe":true,"v":-d*400.,"damage":52.,"len":1.,"source":d*213.}
		a.shots.append(shot)
		var phase=.38
		var h=42.
		match j:
			0:h=88.
			1:shot.v*=-1.
			2:shot.foe=false
			3:phase=.29
			4:phase=.51
			5:shot.offset=Vector2(0,-80.)
		var hand=a.PARRY.pin(d*55.,h)
		var tip=a.PARRY.pin(d*133.,h)
		a.parry.meet(hand,tip,tip,phase)
		assert(shot.get("spent",false)==(j==3 or j==4))
		assert(not shot.has("returned") and before==a.feats.returns)
		a.parry.meet(hand,tip,tip,phase)
	assert(a.energy==16.)
	a.shots.clear()

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.region=0
	a.cleared.fill(false)
	a.active.fill(true)
	a.shots.clear()
	for i in 16:stances(i)
	for slot in 3:
		if slot:a.painter.wear(a.armory.INDEX.decode(slot))
		for band in 4:
			for dist in [64.,92.,123.,146.,254.]:
				for i in 16:
					for hz in [24.,60.,90.,144.]:
						var v=clash(slot,band,i,hz,dist)
						counts[v]+=1
						assert(v==(0 if dist>200. else 2),str([slot,band,i,hz,dist,v]))
				await process_frame
	print(counts[2]," returns · ",counts[0]," out of reach · 96 high, glancing, outgoing or friendly shots.")
	a.queue_free()
	await create_timer(.39).timeout
	quit()
