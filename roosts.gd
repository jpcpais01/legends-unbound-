extends RefCounted

# A pair of feeding places and a lookout belong to the map, never to the
# camera. Only nearby flocks run their schedules. All time is simulation time.
const World = preload("res://exploration.gd")
const SUN = Vector2(.38,.38)
enum { FEED, WATCH, RISE, REST, DESCEND }
var groups = []
var rng = RandomNumberGenerator.new()
var song_at = 0.
var flutter_at = 0.
var region = -1
var down = []

func reset():
	groups.clear()
	down.clear()
	region = -1
	song_at = 2.4
	flutter_at = 0.

func dry(w,p):
	return w.walkable(p) and not w.wet(p)

func clearing(a,p):
	# A 50-pixel patch for walking, away from railings, planted clumps,
	# treasure and the approach to a mirror.
	var w = a.world
	if not dry(w,p): return false
	for i in 8:
		if not dry(w,p+Vector2.from_angle(PI*.25*i)*26.): return false
	for q in w.data.caches:
		if p.distance_squared_to(q)<4900.: return false
	for q in w.data.shrines:
		if p.distance_squared_to(q)<9200.: return false
	for b in w.data.bridges:
		var plan = w.inverse*p
		if plan.x>b[0]-26 and plan.x<b[1]+26 and absf(plan.y-b[2])>42. and absf(plan.y-b[2])<110.: return false
	for q in [p,p+Vector2(0,22)]:
		for m in a.grove.fuel.get(Vector2i((q/a.grove.PATCH).floor()),[]):
			if m.p.distance_squared_to(q)<420.: return false
	return true

func site(a,center,index):
	for i in 24:
		var angle = 2.39*i+.91*index
		var candidate = center+Vector2.from_angle(angle)*Vector2(158.,108.)*(1.+.33*sin(i*1.7))
		if index==0 and i==0: candidate = center+Vector2(149,-64)
		if a.area==World.CITY and index==2 and i==0: candidate = center+Vector2(-218,-26)
		if not clearing(a,candidate): continue
		var clear = true
		for other in groups:
			if candidate.distance_squared_to(other.center)<430.*430.:
				clear = false
				break
		if clear: return candidate
	return Vector2.INF

func plant(a):
	reset()
	region = a.area
	rng.seed = 1817+a.area
	var claimed = {}
	var indexes = range(a.world.data.nodes.size())
	# The broad west apron of First Light is a favourite feeding place.
	if region==World.CITY:
		indexes.erase(2)
		indexes.push_front(2)
	for index in indexes:
		if index>2 and (index+region)%4==0: continue
		var center = site(a,a.world.data.nodes[index],index)
		if not center.is_finite(): continue
		var flock = {"center":center,"members":[]}
		var n = 3 if region in [World.CITY,World.MEADOW] or index==0 else 2
		for i in n:
			var pad = center
			if i:
				for j in 9:
					var trial = center+Vector2.from_angle(j*2.39+index+2.*i)*Vector2(54.+i*12.,33.+i*6.)
					if region==World.CITY and index==2 and j==0:
						trial = center+(Vector2(57,-19) if i==1 else Vector2(26,45))
					if trial.distance_to(a.world.START)<115. or not clearing(a,trial): continue
					if i==2 and trial.distance_to(flock.members[1].pad)<46.: continue
					pad = trial
					break
				if pad==center: break
			var nest = null
			var nearest = 565.*565.
			for tree in a.grove.trees:
				if tree.name!="oak" or claimed.has(tree.p): continue
				var distance = tree.p.distance_squared_to(pad)
				# Prefer a near-side fork visible from the feeding patch.
				if tree.p.y<pad.y-93.: distance *= 2.7
				if distance<nearest:
					nest = tree
					nearest = distance
			var home = pad
			var lift = 0.
			var root = Vector2.ZERO
			if nest:
				claimed[nest.p] = true
				var side = 1. if pad.x>nest.p.x else -1.
				# Use a lower fork, below the leaf line. The toe and the
				# supporting twig share the same sway and depth pivot.
				var span = rng.randf_range(38.,50.)*side*nest.crown.x
				var profile = posmod(roundi(nest.p.x*16.)*3+roundi(nest.p.y*16.)*7,5)
				var rise = [104.,120.,96.,87.,114.][profile]*nest.crown.y
				if profile in [1,4]: span *= .77
				root = nest.p+Vector2(-9.*nest.crown.x if profile==4 else 0.,-rise*.62)
				home = nest.p+Vector2(span,6.)
				lift = rise+6.
			else:
				home = pad+Vector2(rng.randf_range(225.,356.)*(-1 if i%2 else 1),-212.)
				lift = 283.
			var perched = i==0 and nest!=null and n>1
			var b = {"k":-12,"pad":pad,"home":home,"lift":lift,"tree":nest,"root":root,
				"p":home if perched else pad,"h":lift if perched else 0.,
				"heading":Vector2(-1 if i%2 else 1,.22),"state":REST if perched else FEED,
				"phase":rng.randf_range(0.,18.),"timer":0.,"alpha":1.,"alarm":0.,
				"next":rng.randf_range(.8,2.4),"move":0.,"step":0.,"peck":0.,"preen":0.,"flap":0.,
				"visit":rng.randf_range(3.,7.) if perched else rng.randf_range(7.,19.),"index":i}
			flock.members.append(b)
		groups.append(flock)

func launch(b,up):
	b.state = RISE if up else DESCEND
	b.timer = 0.
	b.start = b.p
	b.start_h = b.h
	b.end = b.home if up else b.pad
	b.end_h = b.lift if up else 0.
	b.heading = (b.end-b.start).normalized()
	b.duration = clampf(.49+b.start.distance_to(b.end)/314.,.76,2.5)
	b.bow = b.heading.orthogonal()*(1. if b.index%2 else -1.)*minf(67.,b.start.distance_to(b.end)*.23)
	b.move = 0.
	b.peck = 0.
	b.preen = 0.
	b.step = 0.

func fly(b):
	var u = minf(1.,b.timer/b.duration)
	var along = u*u*(2.5-1.5*u)
	var arc = sin(PI*u)
	b.p = b.start.lerp(b.end,along)+b.bow*(arc*arc)
	b.h = lerpf(b.start_h,b.end_h,smoothstep(0.,1.,u))+arc*minf(91.,b.duration*51.)
	# A final flare arrests the descent before the toes touch down.
	if b.state==DESCEND: b.h -= arc*smoothstep(.72,1.,u)*minf(64.,b.duration*39.)
	b.flap = smoothstep(0.,.09,u)*(1.-smoothstep(.88,1.,u))
	b.heading = (b.end-b.start+b.bow*PI*sin(u*PI*2.)).normalized()
	if b.tree==null: b.alpha = 1.-smoothstep(122.,271.,b.h)
	if u<1.: return
	b.h = b.end_h
	b.p = b.end
	b.state = REST if b.state==RISE else FEED
	b.timer = 0.
	b.visit = rng.randf_range(5.5,13.) if b.state==REST else rng.randf_range(12.,26.)
	b.next = rng.randf_range(.65,1.67)

func forage(a,b,dt):
	if b.move>0.:
		b.move = maxf(0.,b.move-dt)
		var u = 1.-b.move/.57
		var stride = absf(sin(u*TAU))
		b.p = b.start.lerp(b.end,smoothstep(0.,1.,u))
		b.h = stride*2.7
		b.step = sin(u*TAU)
		return
	if b.timer>b.next:
		b.next = b.timer+rng.randf_range(1.7,3.8)
		var target = b.pad+Vector2.from_angle(rng.randf()*TAU)*Vector2(23.,17.)
		if b.p.distance_to(target)>10. and dry(a.world,target) and a.world.clear_line(b.p,target) and not a.world.wet((b.p+target)*.5):
			b.start = b.p
			b.end = target
			b.move = .57
			b.heading = (target-b.p).normalized()
			b.peck = 0.
			return
	var beat = fposmod(b.phase+b.timer,2.32)
	b.peck = smoothstep(.01,.17,beat)*(1.-smoothstep(.25,.43,beat))+.86*smoothstep(.48,.61,beat)*(1.-smoothstep(.71,.91,beat))

func danger(a,g):
	if a.swing>0. and g.center.distance_squared_to(a.hero)<295.*295.: return true
	if a.pulse>.22 and g.center.distance_squared_to(a.flash_at)<255.*255.: return true
	for m in a.mobs:
		if m.awake and m.p.distance_squared_to(g.center)<218.*218.: return true
	for patch in a.grove.burning:
		if patch.p.distance_squared_to(g.center)<145.*145.: return true
	return false

func advance(a,dt):
	if not a.exploring or not a.gear.detail or a.gear.reduced_motion: return
	if region!=a.area: plant(a)
	while down and a.clock-down[0].born>7.: down.pop_front()
	for g in groups:
		if g.center.distance_squared_to(a.hero)>1350.*1350.: continue
		var alarm = danger(a,g)
		var radius = 81.+minf(68.,a.velocity.length()*.34)
		for b in g.members:
			if b.state==FEED and a.hero.distance_squared_to(b.p)<radius*radius: alarm = true
		for b in g.members:
			b.timer += dt
			var distance = a.hero.distance_to(b.pad)
			match b.state:
				FEED:
					if alarm:
						b.state = WATCH
						b.alarm = .055+.092*b.index
						b.heading = (a.hero-b.p).normalized()
						b.peck = 0.
					elif b.timer>b.visit and b.tree:
						launch(b,true)
					else: forage(a,b,dt)
				WATCH:
					b.alarm -= dt
					if b.alarm<=0.:
						launch(b,true)
						if a.clock>=flutter_at and distance<396.:
							a.sound.bird_call(b.p,true)
							if down.size()<4: down.append({"born":a.clock,"p":b.p,"side":signf(b.heading.x)})
							flutter_at = a.clock+1.6
				RISE,DESCEND:
					if b.state==DESCEND and (alarm or distance<radius+24.) and b.timer>b.duration*.48:
						launch(b,true)
					else: fly(b)
				REST:
					var beat = fposmod(b.phase+b.timer,4.52)
					b.preen = smoothstep(.34,.63,beat)*(1.-smoothstep(1.22,1.45,beat))
					if b.tree and beat<dt: b.heading.x = -signf(b.heading.x)
					if not alarm and distance>radius+39. and b.timer>b.visit: launch(b,false)
			if not alarm and a.clock>song_at and b.state in [FEED,REST] and b.alpha>.9 and b.p.distance_squared_to(a.hero)<411.*411.:
				a.sound.bird_call(b.p,false)
				song_at = a.clock+rng.randf_range(7.5,15.)

func sway(a,b):
	return Vector2(sin(a.clock*1.52-b.home.x*.018+b.home.y*.005),sin(b.phase+2.2*a.clock)*.6)*b.tree.scale

func gather(a,actors,view):
	if region!=a.area or a.gear.reduced_motion or not a.gear.detail or not a.exploring: return
	var bounds = view.grow(40.)
	for plume in down:
		var t = a.clock-plume.born
		if t<0. or t>7.: continue
		# A feather dislodged by the first downstroke flutters to the paving.
		var u = minf(1.,t/2.7)
		var r = sin(u*PI)
		var pos = plume.p+Vector2(32.*u*plume.side+13.*sin(4.*TAU*u)*r,24.*u)
		var lift = r*(64.-33.*u)+sin(6.*TAU*u)*r*3.
		var axis = Vector2.from_angle(.36+1.6*r*cos(u*TAU*3.))
		var alpha = smoothstep(.0,.24,t)*(1.-smoothstep(4.,7.,t))
		var tint = Color("9897b4") if a.area==1 else Color("fff5d8")
		if a.area==World.RILL: tint = Color("65becf")
		var base = pos-Vector2(0,lift)
		a.draw_line(pos+SUN*lift-axis*5.,pos+SUN*lift+axis*4.,Color("160e22",.34*alpha),2.)
		a.draw_line(base-axis*4.,base+axis*4.,Color(tint.darkened(.32),alpha),3.)
		a.draw_line(base-axis*6.,base+axis*3.,Color(tint,alpha),1.)
		a.draw_line(base+axis*2.,base+axis*4.-axis.orthogonal(),Color(tint,alpha),1.4)
	for g in groups:
		for b in g.members:
			if b.tree and bounds.intersects(Rect2(b.root,b.home-Vector2(0,b.lift)-b.root).abs().grow(26.)):
				actors.append({"k":-14,"p":b.tree.p+Vector2(0,.1),"b":b})
			if b.alpha<=.01: continue
			var shadow = b.p+SUN*b.h
			if b.state!=REST and b.h<106. and bounds.has_point(shadow):
				var fade = 1.-smoothstep(50.,106.,b.h)
				var r = 11.+9.*b.flap
				a.draw_set_transform(shadow,0.,Vector2(1.,.44))
				a.halo(Vector2.ZERO,Color("140e23"),r*1.46,fade*(.71-.24*b.flap))
				if b.flap>.1:
					var wing = b.heading.orthogonal()*(9.+7.*sin((b.phase+a.clock)*26.))
					a.draw_line(-wing,wing,Color("171928",.25*fade*b.flap),4.)
				a.draw_set_transform(Vector2.ZERO)
			if not bounds.has_point(b.p-Vector2(0,b.h)): continue
			# Sort near the parent at touchdown, then by the moving floor point.
			var depth = b.p
			var attach = 0.
			if b.tree:
				attach = 1.-smoothstep(0.,71.,b.p.distance_to(b.home)) if b.state in [RISE,REST,DESCEND] else 0.
				depth = depth.lerp(b.tree.p+Vector2(0,.2),attach)
			actors.append({"k":-12,"p":depth,"b":b,"attach":attach})

# Keep the landing twig and any resting bird attached while the camera
# passes under their parent. Away from the branch, flight stays visible.
func perch_alpha(a,b):
	var fade = a.grove.tree_opacity(a,b.tree)
	var ahead = smoothstep(-36.,0.,b.tree.p.y-a.hero.y)
	var gap = b.root.distance_to(a.hero-Vector2(0,42))
	return fade*lerpf(1.,smoothstep(90.,182.,gap),ahead)

func branch(a,b):
	var alpha = perch_alpha(a,b)
	if alpha<.02: return
	var tip = b.home-Vector2(0,b.lift)+sway(a,b)
	var sign_x = signf(tip.x-b.root.x)
	var bend = b.root.lerp(tip,.54)+Vector2(0,8)
	var elbow = tip-Vector2(sign_x*16,-2)
	var end = tip+Vector2(sign_x*15,-4)
	var bark = Color("251c23") if a.area!=1 else Color("100f23")
	var rim = Color("966444") if a.area!=1 else Color("484869")
	bark.a = alpha
	rim.a = alpha
	for limb in [[b.root,bend,5.],[bend,elbow,3.5],[elbow,tip,2.6],[tip,end,2.],[bend,bend+Vector2(sign_x*6,-15),1.6]]:
		a.draw_line(limb[0],limb[1],bark,limb[2])
		a.draw_line(limb[0]-Vector2(0,limb[2]*.38),limb[1]-Vector2(0,limb[2]*.38),rim,1.)
	for i in 5:
		var v = Vector2.from_angle(i*2.4)*5.
		var leaf = Color("454e36") if a.area!=1 else Color("274050")
		leaf.a = alpha
		a.draw_line(end+v*.45,end+v*1.38,leaf,3.)
		a.draw_line(end+v*.93,end+v*1.38,leaf.lightened(.35),1.)

	# A shallow cup woven into the fork. The brood stays tucked under
	# the parent, visible only when the bird leaves the branch.
	if a.area==World.RILL and b.index==0:
		var rim_left = tip+Vector2(-12,-1)
		var rim_right = tip+Vector2(12,0)
		a.draw_line(rim_left,rim_right,bark,6.)
		for i in 3:
			var egg = tip+Vector2(i*5-5,-3)
			a.draw_line(egg,egg+Vector2.UP*2.,Color("b8e3df",alpha),3.6)
		for i in 5:
			var reed = Color("c48c4d") if i%2 else Color("794733")
			a.draw_line(rim_left+Vector2(i*1.6,i),rim_right+Vector2(-i*1.6,i),Color(reed,alpha),1.8)
		for i in 4:
			var q = rim_left+Vector2(3+i*5,0)
			a.draw_line(q,q+Vector2(4,4),Color("deb76f",alpha),1.)

func paint(a,m,plumage):
	var b = m.b
	var pos = b.p-Vector2(0,b.h)
	if b.tree: pos += sway(a,b)*m.attach
	var alpha = b.alpha*lerpf(.18,1.,smoothstep(15.,56.,pos.distance_to(a.hero-Vector2(0,47))))
	if b.tree and m.attach>0.: alpha *= lerpf(1.,perch_alpha(a,b),m.attach)
	plumage.paint(a,pos,a.area,b.heading,a.clock+b.phase,b.flap,b.peck,b.preen,b.step,alpha)
