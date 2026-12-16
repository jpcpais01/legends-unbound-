extends SceneTree
# Run with an empty XDG_DATA_HOME to protect player saves.
var a
var failures = 0

func check(ok,msg):
	if not ok:
		printerr("FAIL: ",msg)
		failures += 1
	else: print("PASS: ",msg)

func touch(id,pos,pressed=true):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = pos+a.extra
	e.pressed = pressed
	a._input(e)

# Verify contact in world coordinates, including forward and diagonal travel,
# and the hand-off from one supporting leg to the other.
func check_feet(fps):
	var dt = 1./fps
	var planted = true
	var flight = true
	var transition = true
	var cadence = true
	var stops = true
	var flat = true
	var smooth = true
	var gait = preload("res://footwork.gd").new()
	for row in 16:
		var theta = row*TAU/16.
		var step_counts = []
		var heights = []
		for speed in [65.,165.]:
			var point = Vector2.ZERO
			gait.reset(point,theta)
			var steps = 0
			var airborne = 0
			var height = 0.
			var last = -1
			for i in fps*2:
				var prior = gait.sole.duplicate()
				var weight = gait.weight
				var delta = Vector2.from_angle(theta)*speed*dt
				point += delta
				gait.advance(point,delta,theta,dt,false)
				var foot = gait.active if gait.active>=0 else gait.landed
				if foot<0:
					planted=false
				elif gait.lift[1-foot]==0.:
					if prior[1-foot]!=gait.sole[1-foot]: planted=false
					if gait.pitch[1-foot]!=0.: flat=false
				elif speed==65.:
					planted=false
				# A pivoting ankle is above ground while the toe is planted.
				if minf(gait.clearance(0),gait.clearance(1))>.01: airborne+=1
				if absf(gait.weight.y-weight.y)>80.*dt: smooth=false
				if gait.landed>=0:
					if gait.pitch[gait.landed]!=0.: flat=false
					if last==gait.landed: cadence=false
					last=gait.landed
					steps+=1
				height=maxf(height,maxf(gait.lift[0],gait.lift[1]))
			if speed==165.:
				if airborne<fps*.2 or airborne>fps or height<16.: flight=false
				if steps<5 or steps>9: cadence=false
			step_counts.append(steps)
			heights.append(height)
			for i in fps: gait.advance(point,Vector2.ZERO,theta,dt,false)
			if gait.active>=0 or gait.speed!=0. or gait.lift!=[0.,0.]: stops=false
		if step_counts[1]<=step_counts[0] or heights[1]<heights[0]+3.: cadence=false
		# A sudden corner followed by a reversal must not yank the torso
		# down or leave the feet facing backward after the hero settles.
		var p = Vector2.ZERO
		gait.reset(p,theta)
		# Ease up to a run and back down without restarting the current step.
		for i in 3*fps:
			var speed = 65.+100.*clampf(1.5-absf(i*dt-1.5),0.,1.)
			var motion = Vector2.from_angle(theta)*speed*dt
			p += motion
			var mix = gait.run_mix
			var phase = gait.phase
			gait.advance(p,motion,theta,dt,false)
			if absf(mix-gait.run_mix)>4.51*dt: transition=false
			if i and fposmod(gait.phase-phase,1.)>4.*dt: transition=false
			if i==fps*1.5 and gait.run_mix<.99: transition=false
		if gait.run_mix>.01: transition=false
		gait.reset(p,theta)
		for turn in [0.,PI*.5,-PI*.5]:
			var angle = theta+turn
			var motion = Vector2.from_angle(angle)*165.*dt
			for i in int(fps*.5):
				p += motion
				gait.advance(p,motion,angle,dt,false)
				if gait.dip>4.5: smooth=false
		for i in fps: gait.advance(p,Vector2.ZERO,theta-PI*.5,dt,false)
		for i in 2:
			if absf(angle_difference(gait.heading[i],theta-PI*.5))>.29: stops=false
			if gait.sole[i].distance_to(p+gait.stance(i))>2.1: stops=false
	check(flat,"boot soles are level at contact and through support at %d FPS"%fps)
	check(smooth,"pelvis stays stable through strides and sharp turns at %d FPS"%fps)
	check(transition,"continuous walk-run-walk phase and effort at %d FPS"%fps)
	check(flight,"running includes flight and heel recovery at %d FPS"%fps)
	check(planted,"grounded support boot remains planted in all 16 directions at %d FPS"%fps)
	check(cadence,"faster travel alternates longer, higher strides at %d FPS"%fps)
	check(stops,"both boots settle after release at %d FPS"%fps)

func check_camera():
	a.velocity = Vector2.RIGHT*208.
	a.follow(0.)
	var before = a.camera
	a.velocity = -a.velocity
	a.follow(1./60.)
	check(before.distance_to(a.camera)<=1.,"a stick reversal does not snap the camera")
	for i in 60: a.follow(1./60.)
	check(before.distance_to(a.camera)<=36. and a.camera.x<before.x,"directional lead stays within 18 pixels")
	a.reset()
	check(a.look_ahead==Vector2.ZERO,"camera lead resets on region entry")

func check_views():
	var anchored = true
	var faces = true
	var edges = true
	var motion = true
	var strings = true
	var cast3d = a.stage3d
	a.feet.reset(a.hero,0.)
	a.clock = 0.
	for item in a.Gear.SKILLS.size():
		var mesh = cast3d.models["weapon%d"%item]
		var box = mesh.get_aabb()
		var views = {}
		for row in 360:
			var face = row*TAU/360.
			var held = a.Arms.pose(a,item,"idle",0.,face)
			var model = cast3d.heading(face)*held.model
			views[model.x] = true
			var hand = cast3d.unproject(held.grip)
			var tip = cast3d.PROJECTION*(hand+model.y*a.Arms.SPAN[item])
			if Vector2(tip.x,-tip.y).distance_to(a.Arms.xy(held.tip))>.001: anchored=false
		if views.size()!=360: faces=false
		if item%6 in [0,1,3] and box.size.z>=box.size.x: edges=false
		if item%6==5:
			for side in [-1,1]:
				if not box.grow(.01).has_point(Vector3(-18,side*45,0)): strings=false
		var during = {}
		for i in 25:
			var t = i/24.
			var pose = a.Arms.pose(a,item,a.BASIC_CLIPS[item%6][1],t,0.)
			during[pose.model.y]=true
		if during.size()<16: motion=false
	check(anchored,"rendered weapon axes and simulation tips coincide across 5040 poses")
	check(faces,"all 14 solid models rotate continuously at one-degree intervals")
	check(edges,"blade profiles narrow edge-on")
	check(strings,"bowstring anchors sit on the solid limbs")
	check(motion,"every attack family turns in 3D while facing one direction")
	a.reset()

func check_grips():
	var locked = true
	var smooth = true
	var rigid = true
	var distinct = {}
	for item in a.Gear.SKILLS.size():
		var k = item%6
		a.gear.equipped[0] = item
		a.attack_weapon = k
		for row in 16:
			a.face = PI*.5-row*PI/8.
			a.attack_dir = a.face
			a.feet.reset(a.hero,a.face)
			var states = ["idle","walk","jog","run","drive","cut","sweep","return","hew","draw","cast"]
			for state in states:
				a.clip = state
				a.feet.speed = 160. if state=="run" else 0.
				a.feet.run_mix = 1. if state=="run" else 0.
				var last
				for i in 32:
					var t = i/32.
					a.feet.phase = t
					a.swing = a.duration*(1.-t) if state not in ["idle","walk","jog","run"] else 0.
					var held = a.Arms.pose(a,item,state,t,a.face)
					var angle = held.rotation
					var rig = held.rig
					var hand = a.Arms.xy(rig[0][2])
					if row==0 and state=="idle": distinct[hand]=true
					if state=="run" and i>0 and hand.distance_to(last)>4.: smooth=false
					last = hand
					# Undo the floor projection to measure the rigid object in 3D.
					var physical = held.shaft
					physical.y -= .5*physical.z
					if k<4: physical *= a.upper_pose(state,t).get_scale().x
					if absf(physical.length()-a.Arms.SIZE[k])>.001: rigid=false
					var projected = Vector2.UP.rotated(angle)*held.view.z
					if projected.distance_to(a.Arms.xy(held.shaft))>.001: rigid=false
					if k in [1,2,3]:
						# Looking straight down a handle can overlap the palms in
						# the image. Verify depth and the screen contact independently.
						var span = rig[0][2]-rig[1][2]
						if span.distance_to(held.shaft*held.spacing)>.001: locked=false
						var offset = a.Arms.xy(span)
						if absf(offset.cross(projected.normalized()))>.02: locked=false
						if a.swing==0. and offset.length()<3.: locked=false
						span.y -= .5*span.z
						if span.length()<8. or span.length()>28.: locked=false
	check(distinct.size()==6,"six distinct resting grips shared by the arsenal and relics")
	check(locked,"supporting palm locks to the same 3D shaft through all eleven clips in 16 directions")
	check(rigid,"all 14 weapons retain physical length as the projected tip travels in depth")
	check(smooth,"all 14 grips move continuously through a running stride")
	a.gear.equipped[0] = 0
	a.reset()

func check_combo(fps):
	a.gear.equipped[0] = 0
	a.reset()
	a.face = 0.
	a.feet.reset(a.hero,0.)
	var victim = a.dict_mob(a.hero+Vector2(50,0),0,10000)
	victim.wait = 10.
	a.mobs = [victim]
	a.stick = Vector2.LEFT*.34
	touch(1,a.BUTTONS[0]+a.bottom_right)
	var clips = []
	var facing = true
	var arc = true
	var last = a.current_pose(0).rotation
	for i in fps:
		a._process(1./fps)
		if a.clip not in clips: clips.append(a.clip)
		if absf(angle_difference(0.,a.face))>.04: facing=false
		var angle = a.current_pose(0).rotation
		if absf(angle_difference(last,angle))>32./fps: arc=false
		last=angle
	touch(1,a.BUTTONS[0]+a.bottom_right,false)
	check(facing and clips==["cut","return","drive"],"retreating combo stays on target at %d FPS"%fps)
	check(arc,"blade follows through between strikes at %d FPS"%fps)

func check_spacing():
	a.reset()
	a.started = true
	a.face = 0.
	a.feet.reset(a.hero,0.)
	var foe = a.dict_mob(a.hero+Vector2(75,0),0,1000)
	foe.wait=10.
	a.mobs=[foe]
	a.stick=Vector2.RIGHT
	touch(1,a.BUTTONS[0]+a.bottom_right)
	var closest = INF
	for i in 60:
		a._process(1./60.)
		closest = minf(closest,a.hero.distance_to(foe.p))
	check(closest>34. and foe.hp<1000,"moving melee connects without passing through the target")
	a.reset()
	a.started = true
	var start = a.hero
	a.mobs.clear()
	for i in [-1,0,1]:
		var m = a.dict_mob(start+Vector2(67,i*49),0,1000)
		m.wait = 10.
		a.mobs.append(m)
	a.stick=Vector2.RIGHT
	for i in 80: a._process(1./60.)
	check(a.hero.x>start.x+118.,"running can slip through a pack")

func check_relics():
	var old = ConfigFile.new()
	var old_slots = [5,2,2,2,1]
	var old_ranks = [[7,0,2,0,0,4],[1,0,6],[1,0,3],[2,0,9],[5,11]]
	old.set_value("hero","slots",old_slots)
	old.set_value("hero","ranks",old_ranks)
	old.set_value("hero","kills",145)
	old.set_value("hero","cycle",3)
	old.set_value("hero","muted",true)
	old.save(a.Gear.PATH)
	var migrated = a.Gear.new()
	migrated.restore()
	var valid = migrated.equipped==old_slots and migrated.kills==145 and migrated.muted and migrated.cycle==3
	var total = 0
	for slot in 5:
		var ranks = migrated.ranks[slot]
		total += ranks.size()
		if ranks.slice(0,old_ranks[slot].size())!=old_ranks[slot]: valid=false
		var pending = []
		var pool = a.Gear.RANDOM_POOL[slot]
		if ranks.slice(pool).any(func(rank): return rank!=0): valid=false
		for i in ranks.slice(0,pool).count(0):
			var item = migrated.roll_drop(slot,pending,i%2==1)
			if item>=pool or ranks[item] or pending.has({"slot":slot,"item":item}): valid=false
			pending.append({"slot":slot,"item":item})
	check(valid and total==34,"old saves retain their ranks, settings, progress and loot pools with Rillhaven gear locked")
	for item in range(6,a.Gear.SKILLS.size()):
		a.gear.equipped[0] = item
		a.reset()
		a.started = true
		a.face = 0.
		a.hp -= 35
		var before = a.hp
		var near = a.dict_mob(a.hero+Vector2(103,0),0,1000)
		var far = a.dict_mob(a.hero+Vector2(200,0),0,1000)
		a.mobs = [near,far]
		for m in a.mobs: m.wait = 10.
		if item==a.Gear.Weapon.POMMEL: a.cooldown[2] = 10.
		if item==a.Gear.Weapon.BELL:
			a.projectile(a.hero+Vector2.RIGHT*115,Vector2.RIGHT,30.,1,a.RED,true)
		a.cast(1)
		var first = 1000
		var pierced = false
		for i in 54:
			a._process(1./60.)
			if i==14: first=near.hp
			# The lance may reach the river after both impacts.
			if item==11 and a.shots.any(func(s): return s.struck.size()==2): pierced = true
		valid = near.hp<1000 and a.fields.is_empty()
		match item:
			6: valid = valid and a.hp>before and a.hp<=a.gear.max_hp()
			7: valid = valid and near.hp<first and first<1000
			8: valid = valid and far.hp<1000 and first<1000
			9: valid = valid and far.hp<1000 and first==1000
			10: valid = valid and near.slow>0 and far.slow>0
			11: valid = valid and far.hp<1000 and pierced
			12: valid = valid and far.hp<1000 and is_equal_approx(a.cooldown[2],6.1)
			13: valid = valid and far.hp==1000 and a.shots.is_empty()
		check(valid,a.Gear.SKILLS[item]+" applies its special effect")
	for cape in [3,4]:
		a.gear.equipped[2] = cape
		a.reset()
		a.started = true
		var near = a.dict_mob(a.hero+Vector2(103,0),0,1000)
		a.mobs = [near]
		a.projectile(a.hero+Vector2(110,0),Vector2.RIGHT,30.,1,a.RED,true)
		a.cast(2)
		for i in 15: a._process(1./60.)
		check(near.slow>4. if cape==3 else (a.invul>2. and a.shots.is_empty()),a.Gear.SUPERS[cape]+" applies its special effect")

func check_battlefield():
	a.exploring = false
	a.area = 0
	a.stick = Vector2.ZERO
	a.reset()
	a.started = true
	var cast3d = a.stage3d
	var distinct = true
	for part in ["skull","claw","ribs","bat","wing","robe","staff","hood","king","crown"]:
		if not cast3d.models.has(part) or not cast3d.models[part].get_aabb().has_volume(): distinct=false
	check(distinct,"all four creature families use volumetric parts")
	for fps in [20,30,60,120]:
		var strikes = true
		var clean = true
		for weapon in a.Gear.SKILLS.size():
			if weapon%a.Gear.FAMILIES>=4: continue
			a.gear.equipped[0] = weapon
			for row in 16:
				for phase in 3:
					a.cooldown.fill(0.)
					a.swing = 0.
					a.velocity = Vector2.ZERO
					a.hero = Vector2(480,293)
					a.face = row*TAU/16.
					a.feet.reset(a.hero,a.face)
					a.combo = phase
					a.chain_left = .4
					a.effects.clear()
					var dir = Vector2.from_angle(a.face)
					var foe = a.dict_mob(a.hero+dir*68,(phase+row)%4,5000)
					var rear = a.dict_mob(a.hero-dir*82,0,5000)
					foe.wait = 10.
					rear.wait = 10.
					a.mobs = [foe,rear]
					a.cast(0)
					var hits = 0
					while a.swing>0.:
						var before = foe.hp
						a._process(1./fps)
						if foe.hp<before: hits += 1
						if a.pending and hits: strikes = false
						if a.shots or a.effects.any(func(f): return f.kind=="pierce"): clean = false
					if hits!=1 or rear.hp!=5000: strikes = false
		check(strikes,"all melee steps connect once in front in 16 directions at %d FPS"%fps)
		check(clean,"melee combos produce no projectile or pierce sprite at %d FPS"%fps)
	a.gear.equipped[0] = 0
	a.reset()
	a.started = true
	a.face = 0.
	var ahead = a.dict_mob(a.hero+Vector2(145,0),0,1000)
	var outside = a.dict_mob(a.hero+Vector2(138,-92),0,1000)
	a.mobs = [ahead,outside]
	a.cast(1)
	for i in 8: a._process(1./60.)
	check(ahead.hp==1000,"a distant enemy takes no advance damage from Flame Rush")
	for i in 14: a._process(1./60.)
	check(ahead.hp<1000 and outside.hp==1000,"the leading edge of Flame Rush deals damage only along its path")
	a.reset()
	a.started = true
	a.face = 0.
	a.cast(1)
	for i in 16: a._process(1./60.)
	var initial = a.grove.burning.duplicate()
	for i in 60: a._process(1./60.)
	var dry = true
	for m in a.grove.burning:
		if a.world.wet(m.p): dry = false
	check(initial and a.grove.burning.size()>initial.size() and dry and a.grove.burning.size()<=a.grove.FIRE_LIMIT,"Flame Rush spreads through dry grass within the fire budget")
	if initial:
		var root_at = initial[0].p
		var ground = a.dict_mob(root_at,0,500)
		var flying = a.dict_mob(root_at,1,500)
		a.mobs = [ground,flying]
		a.grove.next_heat = a.clock
		a.grove.tick(a)
		check(ground.hp<500 and flying.hp==500,"ground fire hurts grounded enemies and spares fliers")
		a.fx("tide",root_at,a.ICE,.94,320.)
		a.grove.affect(a,root_at,8.,"fire")
		check(initial[0].lit_at==-INF and initial[0].damp>a.clock and a.effects.any(func(f): return f.kind=="steam"),"water makes steam and prevents immediate reignition")
		a.fx("frost",root_at,a.ICE,.96)
		check(initial[0].ice>a.clock,"frost coats grass at the impact point")
	a.reset()
	check(a.grove.burning.is_empty() and a.cut_path.is_empty(),"reset clears burning grass and blade trails")

func check_attack_motion():
	a.reset()
	a.started = true
	var planted = true
	var loaded = true
	var range_ok = true
	for item in 6:
		a.gear.equipped[0] = item
		a.hero = Vector2(480,293)
		a.face = 0.
		a.feet.reset(a.hero,0.)
		a.stick = Vector2.ZERO
		a.velocity = Vector2.ZERO
		a.cooldown.fill(0.)
		a.swing = 0.
		a.mobs.clear()
		a.shots.clear()
		a.cast(0)
		var rear = 0.
		var lead = 0.
		var turn = 0.
		var bend = 0.
		while a.swing>0.:
			var soles = a.feet.sole.duplicate()
			a._process(1./120.)
			var f = a.feet
			if f.sole[0]!=soles[0] and f.sole[1]!=soles[1]: planted = false
			rear = minf(rear,f.weight.x)
			lead = maxf(lead,f.weight.x)
			turn = maxf(turn,absf(f.hip_turn))
			bend = maxf(bend,f.dip)
		if turn<.11 or bend<1. or (item<4 and (rear>-.9 or lead<3.)): loaded = false
	check(planted,"each attack keeps a support boot grounded from rest")
	check(loaded,"all families turn and flex the hips and melee transfers weight through contact")
	a.gear.equipped[0] = 2
	for row in 16:
		a.swing = 0.
		a.cooldown.fill(0.)
		a.hero = Vector2(480,293)
		a.face = TAU*row/16.
		a.feet.reset(a.hero,a.face)
		a.combo = 1
		a.chain_left = .4
		var m = a.dict_mob(a.hero+Vector2.from_angle(a.face)*a.REACH[2]*.9,0,500)
		m.wait = 10.
		a.mobs = [m]
		a.cast(0)
		for tick in 22: a._process(1./60.)
		if m.hp>=500: range_ok=false
	check(range_ok,"pike return reaches a distant target in all 16 directions")

func check_launches():
	a.exploring = false
	a.area = 0
	a.reset()
	a.started = true
	for item in [4,5,10,11]:
		a.gear.equipped[0] = item
		var valid = true
		var reaction = true
		for row in 16:
			for action in 2:
				for fps in [20,60,120]:
					a.hero = Vector2(480,293)
					a.face = PI*.5-row*TAU/16.
					a.feet.reset(a.hero,a.face)
					a.velocity = Vector2.ZERO
					a.stick = Vector2.from_angle(a.face+.85)*.65
					a.cooldown.fill(0.)
					a.swing = 0.
					a.shots.clear()
					a.effects.clear()
					a.cast(action)
					for tick in fps:
						a._process(1./fps)
						if not a.pending: break
					var expected = [5,7,1,3][[4,5,10,11].find(item)] if action else 1
					if a.shots.size()!=expected: valid = false
					var t = a.progress()
					var pose = a.upper_pose(a.clip,t)
					# Independent projection of the two authored release targets.
					var w = Vector3(7,39,63) if item%6==4 else Vector3(3,41,70)
					var view = row*PI/8.
					var origin = pose*Vector2(w.x*cos(view)+w.y*sin(view),.5*(w.y*cos(view)-w.x*sin(view))-w.z)
					if item%6==4:
						var radius = 65. if item==4 else 62.
						var held = a.current_pose(item)
						origin += Vector2.UP.rotated(held.rotation+pose.get_rotation())*radius*held.view.z*a.feet.stature
					for shot in a.shots:
						if (shot.p-Vector2.DOWN*shot.lift).distance_to(origin)>1.: valid = false
					var released = a.Arms.pose(a,item,a.clip,a.CONTACT,a.face).rotation
					if absf(angle_difference(released,a.Arms.pose(a,item,a.clip,.4,a.face).rotation))<.02: reaction = false
		check(valid,a.Gear.NAMES[0][item]+" launches every lane from the moving weapon across 16 directions at 20, 60 and 120 FPS")
		check(reaction,a.Gear.NAMES[0][item]+" follows through after release")
	a.reset()
	a.started = true
	a.gear.equipped[0] = 4
	var enemy = a.dict_mob(a.hero+Vector2.RIGHT*42.,0,500)
	a.mobs = [enemy]
	a.cast(0)
	for i in 12: a._process(1./60.)
	check(enemy.hp<500 and a.shots.is_empty(),"a target between the caster and staff tip cannot be skipped")
	a.reset()
	a.started = true
	var caster = a.dict_mob(a.hero+Vector2.RIGHT*170.,2,500)
	caster.wait = 0.
	a.mobs = [caster]
	for i in 45:
		a._process(1./60.)
		if a.shots: break
	check(a.shots.size()==1 and (a.shots[0].p-Vector2.DOWN*a.shots[0].lift).distance_to(a.oracle_socket(caster))<.1,"oracle shot leaves its staff crystal")

func check_drops():
	a.reset()
	var view = Rect2(0,0,960,540)
	var occupied = []
	var spaced = true
	for p in [Vector2(561,329),Vector2(614,344),Vector2(590,323),Vector2(24,18),Vector2(23,21)]:
		var box = a.banner_box(p,50.,view,occupied)
		if not box.has_area() or not view.encloses(box): spaced=false
		for other in occupied:
			if other.intersects(box): spaced=false
		occupied.append(box)
	check(spaced,"clustered loot banners stay separated at uneven heights and near the screen edge")
	var last_peak = 0.
	var last_pickup = 0.
	var valid = true
	var delivered = true
	for item in [0,1,6,8]:
		var rank = a.gear.ranks[0][item]
		a.spawn_drop(a.hero+Vector2.RIGHT*80,0,item)
		var d = a.drops[0]
		var peak = 0.
		var low = INF
		var float_min = INF
		var float_max = 0.
		for tick in 360:
			a.advance_drop(d,1./120.)
			var height = a.drop_height(d)
			peak = maxf(peak,height)
			low = minf(low,height)
			if d.t>=d.fall+.18 and d.t<d.pickup:
				float_min = minf(float_min,height)
				float_max = maxf(float_max,height)
			if not a.drops: break
		if peak<=last_peak or d.pickup<=last_pickup or low>17. or float_max-float_min<1.: valid=false
		last_peak = peak
		last_pickup = d.pickup
		if a.drops or a.gear.ranks[0][item]!=rank+1: delivered=false
	check(valid,"rarity increases arc height and hover time after landing")
	check(delivered,"all four tiers return the displayed item to the hero exactly once")

# Follow the route drawn on the map without selecting a detour.
func cross_meadow():
	var w = a.world
	var before = a.gear.kills
	var gear = a.gear.ranks.duplicate(true)
	var saved = false
	var peaceful = true
	var rivers = [false,false]
	var walked = 0.
	for tick in 2400:
		var prev = a.hero
		a.stick = a.hero.direction_to(w.waypoint(a.hero,w.route,8))
		a._process(1./30.)
		if a.area!=w.MEADOW or a.screen!="": break
		walked += prev.distance_to(a.hero)
		if w.wet(a.hero):
			var plan = w.inverse*a.hero
			rivers[0 if plan.x<1680. else 1] = true
		if not w.walkable(a.hero) or w.route.is_empty():
			check(false,"the route remains walkable through the fields")
			break
		if a.guardian!=null or not a.mobs.is_empty() or not w.opened.is_empty() or not w.lit.is_empty():
			peaceful = false
		if not saved and w.checkpoint==w.trailhead:
			var profile = a.Gear.new()
			profile.restore()
			saved = profile.journey.get("summit",false) and profile.journey.area==w.MEADOW
			check(saved,"the approach to Aurelis saves the trailhead before leaving the fields")
			if not saved: break
	check(rivers[0] and rivers[1],"the guided walk wades across both rivers")
	check(peaceful and before==a.gear.kills and gear==a.gear.ranks,"crossing the fields adds no combat, treasure or objectives")
	check(saved and walked>2900. and a.area==w.CITY and a.screen=="","walk directly from the Vault through the Sunmeads to Aurelis")

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		printerr("Use a fresh temporary XDG_DATA_HOME.")
		quit(2)
		return
	seed(75)
	a = load("res://Arena.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	var cast3d = a.stage3d
	check(a.frames.skeleton.size()==259 and cast3d.models.size()==108,"all rig poses and meshes are present")
	check_camera()
	check_grips()
	check_views()
	var valid = true
	for kind in 5:
		for i in a.Gear.NAMES[kind].size():
			for key in [["weapon"],["chest","skirt","shoulder"],["cape"],["shin","knee","boot"],["helm"]][kind]:
				if not cast3d.models.has(key+str(i)): valid=false
	for key in ["worn","tunic","hem","sleeve","rolled","forearm","hand","wool",
			"trousers","breeches","leather","shoe","traveler","band"]:
		if not cast3d.models.has(key): valid=false
	check(valid,"all 34 items and the traveler's starter outfit have their own 3D parts")
	valid = true
	for state in ["cut","return","drive","sweep","hew","draw","cast"]:
		for tick in 25:
			for row in 64:
				var yaw = row*TAU/64.
				var pose = a.Arms.pose(a,0,state,tick/24.,yaw)
				for arm in pose.rig.slice(0,2):
					for j in 2:
						var bone = cast3d.unproject(arm[j+1])-cast3d.unproject(arm[j])
						if absf(bone.length()-15.6)>.01: valid=false
	check(valid,"upper arms and forearms retain length at all keys of seven attacks in 64 directions")
	valid = true
	for mesh in cast3d.models.values():
		var box = mesh.get_aabb()
		if not box.is_finite() or not box.has_volume(): valid = false
	check(valid,"every mesh has nonzero depth and finite bounds")
	check(not a.frames.has("boxes") and not a.frames.has("held"),"runtime pose data omits the pre-rendered atlases")
	valid = true
	for i in 360:
		var theta = i*TAU/360.
		var v = Vector3(6,23,14)
		var rendered = cast3d.PROJECTION*cast3d.heading(theta)*v
		if Vector2(rendered.x,-rendered.y).distance_to(a.Arms.xy(a.Arms.project(v,theta)))>.001: valid=false
	check(valid,"orthographic projection matches the simulation at every degree")
	var pos = a.hero
	touch(0,a.STICK+a.bottom_left)
	var move_touch = InputEventScreenDrag.new()
	move_touch.index = 0
	move_touch.position = a.STICK+a.bottom_left+a.extra+Vector2(45,12)
	a._input(move_touch)
	touch(1,a.BUTTONS[0]+a.bottom_right)
	a._process(.03)
	check(a.hero.x>pos.x and a.hero.y>pos.y and a.swing>0,"analog movement while attacking")
	touch(1,a.BUTTONS[0]+a.bottom_right,false)
	touch(0,a.STICK+a.bottom_left,false)
	check(a.stick.is_zero_approx() and a.touches.is_empty(),"touch release")
	touch(0,Vector2(921,45)+a.top_right)
	pos = a.hero
	a._process(.05)
	check(a.screen=="pause" and a.hero==pos,"pause")
	touch(0,a.pause_menu.RESUME.get_center())
	# Preserve coverage of the original circuit beyond Highwatch.
	a.gear.traveler = false
	a.reset()
	for region in 4:
		var w = a.world
		var reachable = true
		for point in w.data.caches+w.data.packs+w.data.shrines+([w.data.exit] if region==w.MEADOW else [w.data.boss,w.data.exit]):
			reachable = reachable and w.path(a.hero,point).size()>0
		check(reachable,"all objectives reachable in region %d"%region)
		var bridges = true
		for span in w.data.bridges:
			var start = w.PLANE*Vector2(span[0]-24,span[2])
			var end = w.PLANE*Vector2(span[1]+24,span[2])
			var mid = start.lerp(end,.5)
			if not w.clear_line(start,end) or w.wet(mid) or w.walkable(mid+w.SOUTH*112):
				bridges = false
		if region==w.MEADOW:
			check(w.data.bridges.is_empty(),"both meadow rivers have open banks without bridge decks")
		else:
			check(bridges and not w.data.bridges.is_empty(),"all bridge approaches connect and the channels block travel in region %d"%region)
		var shore = w.PLANE*[Vector2(1060,320),Vector2(1060,320),Vector2(1120,656),Vector2(1140,630)][region]
		check(not w.clear_line(shore,shore-w.SOUTH*200) and w.walkable(w.move(shore,-w.SOUTH*200)),"deep water blocks attacks and dashes")
		if region==w.CITY:
			check(a.arrival>3. and w.lit.is_empty() and not w.unlocked and w.task()=="MIRRORS  0 / 3","the open road leads into a fresh city")
			touch(0,Vector2(798,45)+a.top_right)
			check(a.arrival==0. and not a.overlooking and a.screen=="" and (a.hero-a.camera).distance_to(a.CENTER)<1.,"skip the minster shot without opening a hidden control")
			touch(0,Vector2(798,45)+a.top_right,false)
		touch(0,Vector2(798,45)+a.top_right)
		check(a.screen=="map" and w.route.size()>12,"overview with navigable route")
		touch(0,Vector2(480,335))
		if region==w.MEADOW:
			check(a.guardian==null and a.mobs.is_empty() and w.unlocked,"quiet fields past the Vault")
			check(w.destination==w.data.exit and w.task()=="TO AURELIS","the road to Aurelis is open from the start")
			for i in 80: a._process(.05)
			check(a.arrival==0. and not a.started,"arrival clears without moving the stick")
			for ford in [Vector2(1120,656),Vector2(1245,1380),Vector2(2220,1460),Vector2(2300,630)]:
				var middle = w.PLANE*ford
				var west = middle-w.EAST*160.
				var east = middle+w.EAST*160.
				var crossing = w.path(west,east)
				var wet = false
				for point in crossing:
					if w.wet(point): wet = true
				check(wet and w.wet(middle) and not w.wet(west) and not w.wet(east) and w.clear_line(west,east),"navigable shallow ford between dry banks at "+str(ford))
			cross_meadow()
			continue
		var check_retry = false
		var treasure = false
		var walked = 0.
		# Follow the navigation field using the same continuous stick and combat
		# simulation as the player. Visit a side chest, then clear each objective.
		for tick in 10800:
			if a.area!=region or a.screen!="": break
			if treasure and not w.lit.is_empty() and not check_retry:
				a.invul = 0.
				a.hurt(999)
				touch(0,Vector2(480,335))
				check_retry = a.hero==w.checkpoint and w.lit.size()==1 and w.opened.size()==1
				check(check_retry,"shrine checkpoint and chest persist through death")
				if not check_retry: break
			a.started = true
			var prev = a.hero
			var goal = w.data.caches[0] if not treasure else w.destination
			var nearest = INF
			var foe
			for m in a.mobs:
				var d = m.p.distance_to(a.hero)
				if d<nearest and d<227 and w.clear_line(a.hero,m.p):
					nearest = d
					foe = m
			if nearest<227:
				a.stick = a.hero.direction_to(foe.p) if nearest>56 else Vector2.ZERO
				if nearest<169: a.cast(1)
				if nearest<130: a.cast(2)
				if nearest<92: a.cast(0)
				if foe.k==3 and foe.wind>0 and foe.wind<.6: a.stick = foe.p.direction_to(a.hero)
			else:
				var steps = w.path(a.hero,goal) if not treasure else w.route
				a.stick = a.hero.direction_to(w.waypoint(a.hero,steps,8))
			a._process(1./30.)
			if a.area!=region: break
			walked += prev.distance_to(a.hero)
			treasure = not w.opened.is_empty()
			if not w.walkable(a.hero):
				check(false,"hero remained on traversable cells")
				break
		print("Region ",region," travel ",walked," HP ",a.hp," kills ",a.gear.kills," result ",a.screen," at ",a.hero," goal ",w.destination)
		check(treasure and check_retry and walked>3000 and (a.area==region+1 if region<w.CITY else a.screen=="won"),"explore, loot and clear region %d with starting gear"%region)
	check(a.area==a.world.CITY and a.world.lit.size()==3 and a.guardian!=null and a.guardian.hp<=0 and a.world.unlocked,"three mirrors, Sun Regent and First Light")
	touch(0,Vector2(480,398))
	a._process(.03)
	check(a.screen=="" and a.area==a.world.CITY and a.gear.cycle==0,"keep exploring does not restart the cycle")
	a.gear.restore()
	a.resume_journey()
	check(a.area==a.world.CITY and a.world.unlocked and a.world.lit.size()==3 and a.world.opened.size()>=1 and a.hero==a.world.forecourt() and a.world.walkable(a.hero),"restored mirrors, opened chests, gate and last checkpoint")
	a.hero = a.world.data.exit
	a.travel()
	touch(0,Vector2(480,335))
	a.exploring = false
	check(a.gear.cycle==1 and a.area==0,"cycle advance")
	touch(0,Vector2(860,45)+a.top_right)
	var idx = 1
	while idx<12 and a.gear.ranks[0][idx]==0: idx+=1
	# Opening the bag focuses the most recent drop, which may be
	# armor or a later weapon page. Select the intended tab explicitly.
	touch(0,a.BAG_OFFSET+Vector2(321,203))
	var tab = int(idx/a.Gear.PAGE_SIZE)
	touch(0,a.BAG_OFFSET+Vector2(442+(tab+.5)*a.Gear.TAB_WIDTH,131))
	touch(0,a.BAG_OFFSET+Vector2(600,172+(idx%a.Gear.PAGE_SIZE)*49))
	check(idx<12 and a.gear.equipped[0]==idx,"equip dropped weapon")
	var reader = a.Gear.new()
	reader.restore()
	check(reader.equipped==a.gear.equipped and reader.kills==a.gear.kills and reader.ranks==a.gear.ranks,"saved progress")
	a.reset()
	a.hurt(999)
	check(a.screen=="lost","defeat")
	touch(0,Vector2(480,335))
	check(a.screen=="" and a.hp==a.gear.max_hp() and a.gear.equipped[0]==idx,"retry retains equipment")
	for k in a.Gear.SKILLS.size():
		a.gear.equipped[0] = k
		a.gear.equipped[2] = k%5
		a.reset()
		a.started = true
		a.cast(1)
		for j in 35: a._process(.016)
		a.cast(2)
		for j in 11: a._process(.016)
		check(a.cooldown[1]>0 and a.cooldown[2]>0 and a.effects.size()>0,"skills "+str(k))
	a.gear.equipped[0] = 0
	for fps in [20,30,60,120]:
		a.reset()
		var victim = a.dict_mob(a.hero+Vector2(74,0),0,1000)
		a.mobs = [victim]
		var button = a.BUTTONS[0]+a.bottom_right
		var initial = a.hero
		touch(1,button)
		touch(1,button,false)
		var timed = a.hero==initial and a.pending
		while a.pending:
			if victim.hp!=1000 or a.progress()>=a.CONTACT: timed=false
			a._process(1./fps)
		var after_hit = victim.hp
		check(timed and after_hit<1000 and is_equal_approx(a.progress(),a.CONTACT) and a.hero.x>initial.x,"contact timing at %d FPS" % fps)
		while a.cooldown[0]>.12: a._process(1./fps)
		touch(1,button)
		touch(1,button,false)
		check(a.buffered==0 and victim.hp==after_hit,"early tap queued once")
		for tick in ceili(fps*.7): a._process(1./fps)
		check(a.buffered==-1 and a.combo==2 and a.clip=="return" and victim.hp<after_hit and a.swing<=0,"buffered return swing finishes without repeating")
	a.reset()
	a.started = true
	a.cast(0)
	a.change_screen("bag")
	a.gear.ranks[0][1] = 1
	a.menu_click(Vector2(650,222))
	check(not a.pending and a.swing==0 and a.cooldown[0]==0,"swapping weapons clears a pending windup")
	a.change_screen("")
	for k in a.Gear.SKILLS.size():
		a.gear.equipped[0] = k
		a.reset()
		a.started = true
		var victim = a.dict_mob(a.hero+Vector2(60,0),0,1000)
		a.mobs = [victim]
		a.stick = Vector2.UP
		a.cast(0)
		var start = a.hero
		for tick in 17: a._process(1./60.)
		check(a.hero.y<start.y and a.feet.speed>0 and victim.hp<1000,"moving basic attack with "+a.Gear.NAMES[0][k])
	for fps in [20,30,60,120]:
		check_feet(fps)
		check_combo(fps)
	check_spacing()
	var prior = a.gear.ranks[0].duplicate()
	var drop = {"slot":0,"boss":true,"item":a.gear.roll_drop(0,[])}
	a.drops.append(drop)
	a.collect(drop)
	check(a.gear.ranks[0][drop.item]==prior[drop.item]+2,"the displayed boss weapon is awarded at double rank")
	check_relics()
	check_battlefield()
	check_attack_motion()
	check_launches()
	check_drops()
	a.sound.music.stop()
	for voice in a.sound.voices: voice.stop()
	await create_timer(.45).timeout
	a.queue_free()
	await create_timer(.2).timeout
	quit(failures)
