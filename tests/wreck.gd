extends SceneTree

var a
var raid
var center:Vector2
var m
var runs=0
var cells=0
var flights=0

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func setup(tier:int):
	a.cleared.fill(false)
	a.cleared[0]=true
	a.cleared[1]=true
	a.survivors.clear()
	a.remains.clear()
	a.roost=-1
	a.checkpoint=1
	a.ascension=tier
	a.restart()
	assert(raid.m==null)
	a.started=true
	a.hero=center+Vector2(-19.,126.)
	raid.watch(.01)
	a.check_rooms()
	assert(a.active[a.WRECK] and a.region==a.WRECK)
	m=raid.m
	assert(m and m.hp==m.max and m.loose==0)
	assert(m.room==a.WRECK and a.enemies.has(m) and a.arena.space(m)>85.)
	for point in raid.pins:
		assert(point.distance_to(center)<490. and point.distance_to(center)>138.)
	m.p=center-Vector2(0,51.)
	a.hero=center+Vector2(0,83.)
	a.shots.clear()

func rig():
	var ink=raid.ink
	assert(ink.vertices.size()==2*ink.COUNT+2*ink.LINKS*ink.TUBE)
	assert(ink.texture_uv.size()==ink.vertices.size())
	assert(ink.indices.size()==12*(ink.SEAMS*ink.RIBS+ink.TUBE*(ink.LINKS-1)))
	for uv in ink.texture_uv:assert(Rect2(0,0,1,1).has_point(uv))
	var pennants=0
	for i in 32:
		m.dir=Vector2.from_angle((i+.317)*TAU/32.)*raid.FLAT
		m.stroke_power=1.28
		m.altitude=33.
		m.bank=.295*sin(i*1.14)
		for j in 17:
			m.stroke=j*TAU/17.
			m.loose=j%4
			m.pitch=.386*sin(TAU*j/17.)
			m.clock=j*.233+i*.113
			ink.pose(m)
			assert(ink.look.is_equal_approx(m.dir/raid.FLAT) and ink.socket==raid.lock_point())
			var origin=preload("res://poses.gd").position(ink.frames,0)
			var solid=origin+ink.bank*ink.SOCKET
			assert((ink.floor_at+ink.xy(solid)).distance_to(ink.socket)<.00075)
			if m.loose<3:
				var p=preload("res://poses.gd").position(ink.frames,18)
				assert(p.distance_to(ink.heart)<.0002)
			for k in 3:
				var piece=[4,5,3][k]
				var det=preload("res://poses.gd").rotation(ink.frames,3*piece).determinant()
				assert((det>.98)==(m.loose<=k))
			assert(m.head_box.has_point(m.muzzle))
			for k in range(0,ink.point.size(),5):
				var gap=ink.below[k]-ink.point[k]
				assert(gap.x>2.76 and gap.y>7.72)
				assert(absf(gap.x*1.31-gap.y*.48)<.0012,"shadow must land along the same ray")
				assert(gap.length()<446.)
				cells+=1
			for k in range(2*ink.COUNT,ink.vertices.size(),ink.TUBE):
				var side=(k-2*ink.COUNT)/(ink.LINKS*ink.TUBE)
				var section=((k-2*ink.COUNT)/ink.TUBE)%ink.LINKS
				var a:Vector3=ink.vertices[k]
				var b:Vector3=ink.vertices[k+ink.TUBE/2]
				var span=a.distance_to(b)
				assert(span>17.9 and span<28.)
				var mid=a.lerp(b,.5)
				for n in ink.TUBE:
					var v:Vector3=ink.vertices[k+n]
					var gap=ink.below[k+n]-ink.point[k+n]
					assert(gap.x>2.86 and gap.y>7.84)
					assert(absf(gap.x*1.31-gap.y*.48)<.0012)
					assert((gap-Vector2(.48,1.31)*v.z*ink.scale).length()<.0012)
					assert(ink.shape.has_point(ink.xy(v)/ink.scale))
				if section==0:
					# The broad root follows the real pivot of the banking tail.
					var p=ink.heart+ink.bank*(Vector3(-80.,(side*2-1)*4.,-6.)-ink.SOCKET)
					assert(Vector2(mid.x-p.x,mid.y-p.y).length()<.0001)
					assert(absf(mid.z-p.z)<15.)
				else:
					var prior=k-ink.TUBE
					var near=ink.vertices[prior].lerp(ink.vertices[prior+ink.TUBE/2],.5)
					assert(mid.distance_to(near)<14. and mid.distance_to(near)>3.)
				pennants+=1
	print(pennants," pennant pairs, cast shadows and anchored roots.")

func darts():
	setup(0)
	var count=0
	m.p=center
	for side in 16:
		var axis=Vector2.from_angle(PI*side/8.)*raid.FLAT
		m.dir=axis.normalized()
		for h in [48.,58.,72.,117.]:
			m.hit=.091
			m.recoil=axis*8.
			m.altitude=h
			raid.ink.pose(m)
			var pin=raid.lock_point()
			assert(pin.distance_to(raid.ink.socket)<.0001)
			a.shots.clear()
			a.arena.bolt(m,center,pin,axis,547.,1.)
			var s=a.shots.back()
			assert(pin.distance_to(a.shot_tip(s))<.0005)
			var last=pin
			for i in range(1,99):
				s.age=i/180.
				s.p=center+s.v*s.age
				var head=a.shot_tip(s)
				assert((head-last).dot(s.v)>0.,"harpoon must not reverse when projected")
				var spine=raid.spine(s)
				assert(spine.dot(s.v)>0.)
				var high=(h+48.)*m.scale
				var z=lerpf(high,42.,smoothstep(.0,s.glide,s.age))
				var from=Vector3(pin.x,(pin.y+high)/raid.FLAT.y,high)
				var to=Vector3(head.x,(head.y+z)/raid.FLAT.y,z)
				var physical=raid.QUIVER.axle(s)
				assert(raid.QUIVER.project(physical).distance_to(spine)<.001)
				assert(absf(physical.length()-minf(from.distance_to(to),raid.DART_LENGTH))<.001)
				if from.distance_to(to)<raid.DART_LENGTH:
					assert((head-spine).distance_to(pin)<.001)
					assert((to-physical).distance_to(from)<.001)
				elif s.age>=s.glide+raid.DART_LENGTH/547.:
					# Once level, the apparent length depends only on
					# heading. The socket-to-tip length is invariant.
					assert(spine.distance_to(axis*raid.DART_LENGTH)<.002)
				last=head
			s.age=.0
			s.p=center
			if not s.has("overhead"):continue
			var contact=center+s.v*s.overhead
			var sight=a.shot_tip(s,s.overhead)
			assert(absf(contact.y-sight.y-a.firebird.REACH)<.001)
			for hz in [24,30,60,90,120,144]:
				var span=1./hz
				var age=ceilf(s.overhead*hz+.002)/hz
				s.p=center+s.v*age
				s.age=age
				var before=s.p-s.v*span
				# The flight clips only the second hood. A single tick
				# can include the high and low section of the same bolt.
				a.hero=contact-axis*29.12
				assert(not a.arena.body_hit(s,before,span,span))
				a.hero=contact-axis*28.88
				assert(a.arena.body_hit(s,before,span,span))
				assert(not a.arena.body_hit(s,before,span,span*.0001))
				count+=1
			s.age=.0
	print(count," overhead projectiles, hood crossings and clipped paths.")


func grid():
	var r=RandomNumberGenerator.new()
	r.seed=714
	var count=0
	for i in 1513:
		m.loose=i%3
		var point=center+Vector2(r.randf_range(-486.,486.),r.randf_range(-230.,230.))
		m.p=raid.leash(point)
		a.hero=a.arena.footing(a.WRECK,center+Vector2(r.randf_range(-418.,418.),r.randf_range(-288.,288.)))
		a.shots.clear()
		raid.prepare_attack(i%3)
		match m.verb:
			raid.SWOOP:
				assert(a.ground_distance(a.hero,m.landing)>=111.89)
				for k in 21:
					var v=m.start.lerp(m.landing,k/20.)
					assert(a.arena.footing(a.WRECK,v).distance_to(v)<.022)
				count+=1
			raid.SALVO:
				for ray in m.rays:
					var end=m.p+ray[0]*ray[1]
					assert(a.arena.footing(a.WRECK,end).distance_to(end)<.022)
			raid.SQUALL:
				assert(m.marks.size()>=2)
				for q in m.marks:assert(a.arena.footing(a.WRECK,q.p).distance_to(q.p)<.022)
		runs+=1
	assert(count>71)

func tension():
	setup(0)
	var rng=RandomNumberGenerator.new()
	rng.seed=1234
	var furthest=.0
	var crossings=0
	for i in 188:
		var hz=[24,30,60,90,120,144][i%6]
		m.loose=i%2+1
		m.p=a.arena.footing(a.WRECK,center+Vector2(rng.randf_range(-508.,508.),rng.randf_range(-246.,246.)))
		a.hero=a.arena.footing(a.WRECK,center+Vector2(rng.randf_range(-478.,478.),rng.randf_range(-238.,238.)))
		m.altitude=52.
		var launch:Vector2=m.p
		raid.pull_clear()
		furthest=maxf(furthest,a.ground_distance(launch,m.rise_to))
		var top=.0
		while m.reel>.0:
			raid.rise(1./hz)
			var q:Vector2=m.p
			top=maxf(top,m.altitude)
			assert(a.arena.footing(a.WRECK,q).distance_to(q)<.08)
			assert(q.distance_to(Geometry2D.get_closest_point_to_segment(q,launch,m.rise_to))<.055)
			crossings+=1
		assert(top>108. and absf(m.altitude-56.)<.003 and m.p.distance_to(m.rise_to)<.005)
		a.effects.clear()
	assert(furthest>247.)
	print(crossings," mooring pulls at six display rates stayed over the deck.")

func signs(hz:int,verb:int):
	setup(hz%2)
	var dt=1./hz
	m.loose=2
	raid.prepare_attack(verb)
	assert(m.verb==verb and m.phase==.0)
	var max_health=a.hero_hp
	var before=m.p
	var change=-1.
	for j in ceili(3.1*hz):
		raid.watch(dt)
		a.arena.tick(dt)
		a.arena.missiles(dt)
		if a.hero_hp<max_health and change<.0:change=m.action_time
		if m.action_time<m.delay:
			assert(a.hero_hp==max_health and a.shots.is_empty() and not raid.shocks)
			assert(m.p.distance_to(before)<.03)
		if m.phase<.0:break
		if verb==raid.SWOOP:
			assert(m.start.distance_to(m.p)+m.p.distance_to(m.landing)-m.start.distance_to(m.landing)<.3)
	assert(change>=m.delay)
	assert(a.hero_hp<max_health and m.phase<.0)
	assert(m.verb==-1)
	if verb==raid.SQUALL:
		var strikes=a.effects.filter(func(e):return e.type=="scorch")
		assert(raid.SQUALL_INK.get_size()==Vector2(1536,1576))
		assert(strikes.size()==m.marks.size())
		for j in m.marks.size():
			var mark=m.marks[j]
			assert(mark.spent and mark.cell>=0 and mark.cell<4)
			var burn=strikes[j]
			assert(burn.p==mark.p and burn.cell==mark.cell)
			assert(a.supported(burn.p))
		a.fx_tick(2.6)
		for f in a.effects:assert(f.type!="scorch")
	if verb==raid.SWOOP:assert(a.ground_distance(m.p,a.hero)>111.)
	if verb==raid.SALVO:
		assert(m.rays.size()>=3)
	flights+=1

func saving():
	setup(0)
	var kills=a.kills
	a.strike(m,roundf(m.max*.352),Vector2.RIGHT,a.GOLD)
	assert(m.loose==1 and m.verb==-1 and raid.dropped.size()==1)
	a.save()
	assert(a.survivors.has(a.WRECK))
	var original=m.hp
	a.retry()
	assert(raid.m==null)
	a.started=true
	a.hero=center
	raid.watch(.016)
	a.check_rooms()
	m=raid.m
	assert(m.hp==original and m.loose==1 and m.enraged)
	a.strike(m,m.max*.34,Vector2.RIGHT,a.GOLD)
	assert(m.loose==2)
	# Exercise a real reflected projectile as the last blow. The other
	# harpoons must dissolve without changing the array under the iterator.
	m.hp=7.
	a.hero=center+Vector2(0,97.)
	var q=m.p-Vector2(0,62.)
	for j in 7:
		a.arena.bolt(m,q,raid.lock_point(),Vector2.DOWN,243.,.93)
		a.shots[-1].harpoon=true
	a.shots[3].returned=true
	a.shots[3].foe=false
	a.shots[3].p=m.p
	a.shots[3].damage=326.
	a.arena.missiles(.016)
	assert(raid.ending>=.0 and m.loose==3 and m.hp==.0)
	a.arena.missiles(.016)
	assert(a.shots.is_empty() and a.cleared[a.WRECK] and a.records.wreck)
	assert(a.kills==kills and a.hero_hp==a.maximum())
	assert(not a.survivors.has(a.WRECK))
	var count=a.items.size()
	raid.free_ray()
	assert(count==a.items.size())
	for i in 264:raid.watch(1./60.)
	assert(raid.m==null)
	a.retry()
	assert(a.cleared[a.WRECK] and a.region==a.WRECK and a.hero==center)
	assert(a.items.size()==count and raid.ending<.0)
	raid.watch(.01)
	assert(raid.m==null)

func ironwork():
	setup(0)
	var links=raid.rig
	var count=0
	var samples=0
	for k in 64:
		m.clock=k/60.
		m.stroke=k*.074
		m.altitude=70.+32.*sin(k*.59)
		m.p=raid.leash(center+Vector2.from_angle(k*TAU/64.)*raid.FLAT*raid.LIMIT[0])
		raid.ink.pose(m)
		links.layout(raid)
		assert(links.loops>16 and links.loops<links.MAX_LINKS)
		for id in 3:
			var first:int=links.bounds[id]
			var last:int=links.bounds[id+1]-1
			assert(last>=first)
			var pin:Vector2=raid.pins[id]
			var stop=links.point(pin,links.heights[id])
			var root_pos=links.point(raid.ink.socket,raid.ink.floor_at.y-raid.ink.socket.y)
			var last_pos=root_pos
			for j in range(first,last+1):
				var h:float=links.high[j]
				var p=links.point(links.pivots[j],h)
				assert(h>1.)
				assert(p.distance_to(last_pos)<=links.PITCH+.01)
				var axis=links.axes[j]
				assert(absf(axis.determinant()-1.)<.001)
				assert(axis.orthonormalized().is_equal_approx(axis))
				if j>first:
					assert(p.distance_to(last_pos)>links.PITCH*.91)
					assert(absf(axis.y.dot(links.axes[j-1].y))<.13)
				var vs:Vector2=links.pivots[j]+links.SHADE*h
				var sun=Vector2(p.x,p.y*.695)+Vector2(.48,.31)*p.z
				assert(vs.distance_to(sun)<.001)
				if j==last:assert(p.distance_to(stop)<=links.PITCH+.01)
				last_pos=p
				count+=1
		a.quiver.open()
		links.prepare(a.quiver)
		a.quiver.close(a)
		var total=0
		for tile in a.quiver.plates:
			assert(tile.shape==a.quiver.LINK)
			assert(tile.count>0 and tile.count<=links.BATCH)
			assert(Rect2(Vector2.ZERO,Vector2(a.quiver.SIZE)).encloses(tile.form))
			if not tile.mask:total+=tile.count
			for j in range(tile.start,tile.start+tile.count):
				var point=links.pivots[j]
				if tile.mask:point+=links.SHADE*links.high[j]
				assert(tile.area.grow(-11.98).has_point(point))
		assert(total==links.loops and a.quiver.visible<=2)
	a.strike(m,99999.,Vector2.LEFT,a.GOLD)
	assert(raid.dropped.size()==3 and m.loose==3)
	for j in 71:
		raid.watch(1./80.)
		raid.ink.pose(m)
		links.layout(raid)
		for i in links.loops:
			assert(links.high[i]>=1.99 and links.high[i]<168.)
			assert(links.pivots[i].distance_to(center)<821.)
			samples+=1
	assert(links.loops==0 and raid.dropped.is_empty())
	print(count," captive links and ",samples," trajectories stayed on their hinges and above the deck.")


func mistime():
	setup(0)
	m.loose=2
	raid.prepare_attack(raid.SWOOP)
	var eta=m.delay
	a.dash=.166
	a.takeoff=a.hero
	a.hero+=Vector2(173.,0)
	var h=a.hero_hp
	for j in ceili(120*(eta+m.span+.15)):raid.attack_tick(1./120.)
	assert(a.dodged and a.counter>1. and a.hero_hp==h)
	setup(0)
	raid.prepare_attack(raid.SALVO)
	# A broken lock is vulnerable. It must not finish firing the volley.
	m.crack=.99
	a.arena.stagger(m,214.,true,true,true)
	assert(m.broken>0. and m.phase<.0)
	for j in 54:a.arena.tick(1./60.)
	assert(m.verb==-1 and a.shots.is_empty())
	a.strike(m,99999.,Vector2.LEFT,a.GOLD)
	assert(raid.dropped.size()==3 and a.cleared[a.WRECK])

func run():
	seed(84910)
	a=load("res://Starfall.tscn").instantiate()
	root.add_child(a)
	a.set_process(false)
	a.muted=true
	raid=a.storm
	center=a.centers[a.WRECK]
	setup(0)
	rig()
	grid()
	darts()
	tension()
	await process_frame
	for hz in [24,30,45,60,75,90,120,144]:
		for verb in 3:signs(hz,verb)
		await process_frame
	mistime()
	ironwork()
	saving()
	a.queue_free()
	await create_timer(.4).timeout
	print("Wreck ",runs," attack placements, ",flights," timed responses, ",cells," wing and shadow projections, interruption, reflection and rescue passed.")
	quit()
