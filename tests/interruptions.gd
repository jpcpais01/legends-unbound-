extends SceneTree

# Catch a snap at the exact instant a move takes over from a stride,
# a cast or a half-finished cut. Follow both hands through the turn.
var a
var d
var moves:=0
var samples:=0
var start_error:=.0
var start_angle:=.0
var tip_error:=.0
var palm_angle:=.0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func clear():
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
	a.cast=0
	a.cast_progress=.0
	a.swing=-1.
	a.chain=.0
	a.settle=.0
	a.carry=.0
	a.pace=.0
	a.gait=.0
	a.locomotion=0
	a.drive_foot=-1
	a.linking=false
	a.combo=0
	a.empowered=false
	a.cooldown.fill(.0)
	a.invul=.0
	a.hurt=.0
	a.dash=.0
	a.dodged=false
	a.takeoff=Vector2.INF
	a.hero_hp=a.maximum()
	a.energy=100.
	a.face=Vector2.RIGHT
	a.turn_from=.0
	a.hero=a.centers[0]
	a.parry.locked=-1.
	a.stick_id=7
	a.stick=Vector2.ZERO
	a.orders.clear()
	a.down.fill(false)
	a.shots.clear()

func sample():
	d.battle(a,a.hero_key(),.0)
	var rig=d.book
	var m=rig.stage.matrices
	var yaw=Basis(Vector3.BACK,rig.stage.last_heading.angle())
	var grip=yaw*rig.position(m,0)
	var steel=yaw*rig.rotation(m,0)
	var palm=yaw*rig.rotation(m,54)
	return [grip,steel.get_rotation_quaternion(),yaw*rig.position(m,54),palm.get_rotation_quaternion()]

func inspect_arc(frame):
	if a.swing<.0 or a.cast or a.dash>.0:return
	var u=a.parry.shown(a.swing)
	var heading=a.presented()
	var path=d.impression(Vector2.ZERO,heading,u,a.stroke(),a.drive_foot,a.linking,d.transition)
	var h=frame[0]
	var tip=h+Basis(frame[1]).x*d.book.track.length
	if tip.z<.0:tip=h.lerp(tip,h.z/(h.z-tip.z))
	tip_error=maxf(tip_error,maxf(h.distance_to(path[5]),tip.distance_to(path[4])))
	if u>=.245 and u<.56:
		var segment=d.segment(heading,u,a.stroke(),a.drive_foot)
		tip_error=maxf(tip_error,maxf(h.distance_to(segment[0]),tip.distance_to(segment[1])))
	samples+=1

# Destinations 0–3 are chain strikes and a counter, then step, fan and burst.
func from_action(origin,dest,phase,turn):
	clear()
	a.time=phase*1.637
	if origin>=0 and origin<=3:
		a.swing=phase
		a.combo=origin%3
		a.empowered=origin==3
		a.length_sec=a.CUT.BEATS[d.weapon][origin]
	elif origin>=5 and origin<=6:
		a.cast=origin-3
		a.cast_progress=phase
	elif origin>=7:
		a.stick=Vector2.RIGHT
		a.gait=phase
		a.locomotion=2 if origin==8 else (1 if origin==7 else 5)
		a.carry=1. if origin==8 else (.0 if origin==7 else .424)
		a.pace=1.
		a.velocity=a.stick*lerpf(134.,262.,a.carry)
	var move=Vector2.from_angle(turn)
	a.stick=move
	a.walk=move
	d.transition=null
	var prev=sample()
	if dest==3:a.counter=1.2
	if dest in [1,2]:a.chain=.5;a.combo=dest-1
	if not a.action(0 if dest<4 else dest-3):return
	moves+=1
	var now=sample()
	for i in [0,2]:
		start_error=maxf(start_error,prev[i].distance_to(now[i]))
		start_angle=maxf(start_angle,prev[i+1].angle_to(now[i+1]))
	inspect_arc(now)
	for i in 23:
		a.time+=1./120.
		a.update_hero(1./120.)
		var frame=sample()
		inspect_arc(frame)
		palm_angle=maxf(palm_angle,now[3].angle_to(frame[3]))
		now=frame

func run():
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.started=true
	a.muted=true
	a.touch=true
	a.cleared.fill(true)
	d=a.painter
	var n=6
	for blade in 3:
		d.wear(d.INDEX.decode(blade))
		a.sword=blade
		for origin in [-1,0,1,2,3,5,6,7,8,9]:
			var options=([4,5,6] if origin<5 else [0,4]) if origin>=0 and origin<=6 else [0,1,2,3,4,5,6]
			for dest in options:
				for i in n:
					var yaw=[.0,1.357,-2.433,3.126][(i+blade+dest)%4]
					from_action(origin,dest,(i+.27)/n,yaw)
			await process_frame
	print(moves," transitions · ",samples," edge samples · seam ",start_error," / ",rad_to_deg(start_angle),"° · free hand ",rad_to_deg(palm_angle),"° · blade error ",tip_error)
	assert(moves>600 and samples>6000)
	assert(start_error<.001 and start_angle<.003)
	assert(palm_angle<1.4 and tip_error<.002)
	a.queue_free()
	await create_timer(.48).timeout
	quit()
