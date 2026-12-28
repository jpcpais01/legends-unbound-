extends RefCounted

# Respect the number of hand drawings on either side of the impact.
# A light thrust borrows time from the return to guard. A heavy blade
# hangs above the shoulder, then comes down faster under its weight.
const BEATS=[
	[.414,.40,.537,.461],
	[.344,.369,.436,.379],
	[.478,.466,.64,.498]
]
const POWER=[
	[166.,188.,255.,368.],
	[112.,143.,201.,232.],
	[195.,214.,281.,396.]
]
const FORCE=[
	[1.,1.34,1.68,1.91],
	[.61,.91,1.37,1.28],
	[1.37,1.66,1.94,2.14]
]
const SWEEP=[
	[1.63,1.76,2.38,1.98],
	[.615,1.81,2.25,1.06],
	[2.32,2.36,.877,2.65]
]
const SHAKE=[
	[2.6,3.3,4.7,4.9],
	[1.83,2.99,3.7,4.44],
	[3.51,3.83,5.63,5.19]
]
const PAUSE=[
	[.024,.019,.038,.047],
	[.015,.018,.026,.032],
	[.029,.025,.048,.045]
]
const STEP=[
	[55.,55.,55.,218.],
	[89.,41.,49.,231.],
	[49.,46.,64.,199.]
]
const EMPTY=[
	[22.,22.,22.,67.],
	[38.,11.,25.,82.],
	[26.,17.,24.,67.]
]
const RANGE=[
	[235.,235.,235.,304.],
	[266.,218.,219.,319.],
	[227.,228.,233.,292.]
]
const STANDOFF=[
	[103.,103.,103.,84.],
	[105.,99.,102.,86.],
	[101.,94.,99.,78.]
]
const GLASS=1
const KEEL=2
const FOAM=Color("78fffa")
const CHARGE=Color("a7a5ff")
const FLAT=Vector2(1.,.695)
const GROUND=Vector2(1.,1./.695)
var a
var spent=false
var lead=.0
var align_step=Vector2.ZERO
var lift=.0
var draw_rate=1.
const BIND=.263
var lances=[]
var bolts=[]

func _init(world):
	a=world

func clear():
	spent=false
	align_step=Vector2.ZERO
	lead=.0
	lift=.0
	draw_rate=1.
	lances.clear()
	bolts.clear()

static func tempo(weapon:int,beat:float)->float:
	if weapon==GLASS:return maxf(beat,.401)
	if weapon==KEEL:return minf(beat,.438)
	return beat

static func seconds(weapon:int,beat:float,phase:float)->float:
	var span=tempo(weapon,beat)
	if is_equal_approx(beat,span):return phase*beat
	var early=.38*beat-.21*span
	if phase<.17:return phase*early/.17
	if phase<.59:return early+(phase-.17)*span
	return beat-(1.-phase)*(beat-early-.42*span)/.41

static func position(weapon:int,beat:float,t:float)->float:
	var span=tempo(weapon,beat)
	if is_equal_approx(beat,span):return t/beat
	var early=.38*beat-.21*span
	if t<early:return t*.17/early
	if t<early+.42*span:return .17+(t-early)/span
	return 1.-(beat-t)*.41/(beat-early-.42*span)

# A guarded draw can spend a little longer setting the forward foot or
# come off the shoulder sooner. Never stretch a frame of the actual cut.
func brace(remaining:float)->float:
	var id=a.painter.weapon
	var duration=a.length_sec
	var before=seconds(id,duration,BIND)-seconds(id,duration,a.swing)
	var bite=seconds(id,duration,.38)-seconds(id,duration,BIND)
	draw_rate=clampf(before/maxf(.001,remaining-bite),.417,1.67)
	return before/draw_rate-before

# Make space for a planted turn when a chained stroke changes target.
# Only the preparation slows. The active edge, hit stop and recovery
# all keep their original clock and the input queue stays live.
func gather(seconds_needed:float)->float:
	var id=a.painter.weapon
	var before=seconds(id,a.length_sec,BIND)-seconds(id,a.length_sec,a.swing)
	if before>=seconds_needed or before<=.0:return .0
	draw_rate=before/seconds_needed
	return seconds_needed-before

func progress(phase:float,dt:float)->float:
	var id=a.painter.weapon
	var duration=a.length_sec
	if draw_rate!=1. and phase<BIND:
		var rest=(seconds(id,duration,BIND)-seconds(id,duration,phase))/draw_rate
		dt+=minf(dt,rest)*(draw_rate-1.)
	if id==0:return minf(1.,phase+dt/duration)
	return minf(1.,position(id,duration,seconds(id,duration,phase)+dt))

func drive(before:float,after:float,band:int)->float:
	var start=.15
	var end=.385
	if a.painter.weapon==GLASS and (band==0 or band==3):
		start=.188
		end=.398
	elif a.painter.weapon==KEEL and band==2:
		start=.109
		end=.395
	# A linked swing starts partway through the draw. Begin the shift
	# from that frame, or the heel loses part of the promised stride.
	start=maxf(start,lift)
	return smoothstep(start,end,after)-smoothstep(start,end,before)

# Intersect the actual ground point at full extension with the
# opponent's body. A diagonal, foreshortened blade and a horizontal
# one do not have the same reach. Leave room to plant before contact,
# including on the half-frames between the sixteen drawn headings.
static func width(m,dir:Vector2)->float:
	return 52. if m.boss else 37.+9.5*absf(dir.y)

func span(m,dir:Vector2,band:int)->float:
	var point=a.painter.ground(dir,a.painter.CONTACT,band).end
	var radius=width(m,dir)-9.
	var side=point.cross(dir)
	return point.dot(dir)+sqrt(maxf(.0,radius*radius-side*side))

func limit(m,dir:Vector2,band:int)->float:
	var id=a.painter.weapon
	var stride=STEP[id][band]
	if band==3:return RANGE[id][band]
	var length=span(m,dir,band)+stride+31./(dir*GROUND).length()
	return minf(RANGE[id][band],length)

func step(m,band:int)->float:
	var id=a.painter.weapon
	lead=.0
	align_step=Vector2.ZERO
	lift=maxf(.02,a.swing)
	if m==null:return EMPTY[id][band]
	var distance=a.hero.distance_to(m.p)
	if m.get("mirror",false):
		var gap=a.ground_distance(a.hero,m.p)
		return clampf((gap-188.)*distance/gap,.0,STEP[id][band])
	# Meet an approaching blade at its point. A full automatic lunge
	# could carry the chest through the point ahead of our own sword.
	# Leave reverse cuts, movement input and attacks on the flank alone.
	if band<3 and m.phase>=.0 and (m.pattern==a.TACTICS.LANCE or a.arena.is_sweep(m)):
		var contact=BEATS[id][band]*.38-seconds(id,BEATS[id][band],lift)
		var when=m.phase+contact/m.duration
		if when>=(.512 if m.boss else .398) and when<=(.63 if m.boss else .59):
			var ground=a.ground_distance(a.hero,m.p)
			if ground>135. and ground<=224. and m.dir.dot(m.p.direction_to(a.hero))>.87:
				# The painted heading can land on either side of the actual
				# lane. Lead with the outside foot to bring the foible onto
				# the line of engagement without pivoting the sword in midair.
				var side=(a.face*GROUND).normalized().orthogonal()
				var tip=a.painter.ground(a.face,a.painter.CONTACT,band).end*GROUND
				var correction=clampf(-.8*side.dot(tip),-24.,24.)
				align_step=side*correction*FLAT
				var settle=184. if m.boss else 174.
				return clampf((ground-settle)*distance/ground,.0,STEP[id][band])
	var advance=clampf(distance-STANDOFF[id][band],.0,STEP[id][band])
	if band!=3:lead=clampf(distance-span(m,a.face,band)-advance,.0,31.)
	return advance

func travel(before:float,after:float,band:int)->Vector2:
	var shift=(a.face*a.advance+align_step)*drive(before,after,band)
	# Spend the extra half-step on the windup. This also handles a
	# chained draw that starts with one heel already off the floor.
	if lead>.0:
		shift+=a.face*lead*(smoothstep(lift,.318,after)-smoothstep(lift,.318,before))
	return shift

func tint(band:int)->Color:
	return preload("res://steel.gd").tone(a,a.painter.weapon,band)

# The water blade travels along the projected thrust after the steel has
# come out. The stroke has one origin and can strike each body once.
const TIDE=preload("res://art/tide.png")
const LANE=281.
const SPEED=1395.
const BRANCH=246.
const SOUNDS=[
	["first_cut","cross_cut","last_cut","reversal"],
	["needle","curl","unwind","riposte"],
	["cleave","hew","plunge","stormturn"]]
const SPECIAL=["ripple","tempest"]

func draw_blade():
	var weapon=a.painter.weapon
	var band=a.stroke()
	a.mix.swing(SOUNDS[weapon][band],band)

func contact(phase:float):
	if spent or not a.cut_hits:return
	var id=a.painter.weapon
	if id==GLASS and a.stroke() in [0,3] and phase>=.364:
		spent=true
		undertow()
	elif id==KEEL and a.stroke() in [2,3] and phase>=.393:
		spent=true
		thunder()

func undertow():
	var band=a.stroke()
	var grip=a.painter.ground(a.face,a.painter.CONTACT,band)
	var vector:Vector2=grip.size*GROUND
	if vector.is_zero_approx():return
	var axis=vector.normalized()
	var dir=axis*FLAT
	var total=LANE+(36. if band==3 else .0)
	var reach=a.prop_distance(a.hero,dir,total)
	if reach<20.:return
	var hilt=a.painter.edge(a.face,a.painter.CONTACT,band)
	var raised=clampf(grip.position.y-hilt.y,32.,58.)
	# Kills release the phantom too. Hitting a corpse alone does not.
	lances.append({"t":-.042,"root":a.hero,"p":a.hero,"height":raised,"dir":dir,
		"axis":axis,"reach":reach,"r":.0,"scale":.0,"fall":-.1,"struck":[],
		"power":(181. if band==3 else 69.)*(1.+a.skills[0]*a.blessings.STEEL*.01),
		"solid":reach<total-.01})

func advance(q,dt:float):
	var past=q.t
	q.t+=dt
	if q.t<=.0:return
	if past<=.0:a.sound("ripple",-7.,1.03,q.root)
	if q.fall>=.0:
		q.fall+=dt
		return
	var before=q.r
	q.r=minf(q.reach,31.+SPEED*q.t)
	q.p=q.root+q.dir*q.r
	q.scale=minf(q.r/157.,1.)
	for m in a.enemies:
		if not a.can_hit(m) or q.struck.has(m.id):continue
		var point=(m.p-q.root)*GROUND
		var along=point.dot(q.axis)
		var radius=45. if m.boss else 29.
		if along<.0 or along>q.r+radius or along<before-radius:continue
		if absf(point.cross(q.axis))>radius+8.:continue
		if not a.visible_line(q.root,m.p):continue
		q.struck.append(m.id)
		a.strike(m,q.power,q.dir.normalized(),FOAM,.39)
	if q.r==q.reach:
		q.fall=.0
		a.sparks(q.p-Vector2(0,q.height),FOAM,8 if q.solid else 4,.66 if q.solid else .37,-q.dir)

# The falling point strikes once at the enemy. The discharge can jump
# twice. It picks a new visible target at each hop and can never return
# to a body, a shut gate or an opponent on a different island.
func thunder():
	var head=a.cut_hits[0]
	var band=a.stroke()
	var tip=a.hero+a.painter.tip(a.face,a.swing,band)
	var floor_point=head.p
	var projected=a.hero+a.painter.ground(a.face,a.swing,band).end
	if not a.visible_line(a.hero,floor_point):return
	var cell=posmod(a.kills+head.id+band,4)
	var carving=projected if a.supported(projected) and a.visible_line(a.hero,projected) else floor_point
	if band==3 or carving.distance_squared_to(floor_point)>106.*106. or not a.visible_line(carving,floor_point):
		carving=floor_point
	var mark={"t":-.035,"root":carving,"p":floor_point,"tip":tip,"cell":cell,
		"from":tip,"primary":head,"room":head.room,"used":[head.id],"links":[],"hop":0,
		"power":(97. if band==3 else 61.)*(1.+a.skills[0]*a.blessings.STEEL*.01)}
	bolts.append(mark)

func through(link,dt:float):
	var old=link.t
	link.t+=dt
	if link.t<.0:return
	if old<.0:
		var head=link.primary
		var strike=link.root
		a.effects.append({"type":"scorch","cell":link.cell,"p":strike,"t":.0,"len":1.81})
		a.drift.skid(strike,(strike-a.hero).normalized(),1.14)
		a.sound("tempest",-5.6,1.,strike,2)
		if a.can_hit(head) and head.p.distance_to(link.p)<74. and a.visible_line(strike,head.p):
			a.strike(head,link.power,link.p.direction_to(head.p) if head.p!=link.p else a.hero.direction_to(head.p),CHARGE,.63)
		link.from=strike
		link.primary=null
	while link.hop<2 and link.t>=(1.+link.hop)*.06:
		var start=link.p
		var best=BRANCH*BRANCH
		var target=null
		for m in a.enemies:
			if m.room!=link.room or not a.can_hit(m) or link.used.has(m.id):continue
			var d=((m.p-start)*GROUND).length_squared()
			if d>=best or not a.visible_line(start,m.p):continue
			if link.hop==0 and not a.visible_line(link.root,m.p):continue
			target=m
			best=d
		if target==null:
			link.hop=2
			break
		link.used.append(target.id)
		var crown=target.p-Vector2(0,59 if target.boss else 43)
		link.links.append([link.from,crown,link.t,link.cell*2+link.hop,target.p])
		link.hop+=1
		link.p=target.p
		link.from=crown
		a.strike(target,link.power*(2.14 if link.hop==1 else 1.57),start.direction_to(link.p),CHARGE,.76)

func tick(dt:float):
	for i in range(lances.size()-1,-1,-1):
		advance(lances[i],dt)
		if lances[i].fall>.092:lances.remove_at(i)
	for i in range(bolts.size()-1,-1,-1):
		through(bolts[i],dt)
		if bolts[i].t>.438:bolts.remove_at(i)

static func shimmer(q):
	return smoothstep(.0,.046,q.t)*(1.-smoothstep(.0,.092,q.fall))

static func voltage(t:float):
	return smoothstep(-.036,.0,t)*(1.-smoothstep(.023,.321,t))

# A perfect step lights the stars in the mantle. A ripple passes from
# the far end of the silk to the guard, then runs the length of the edge.
const VIGIL=1.55
const REFRACTION=preload("res://art/glint.png")
const GLINT=Color("f1ffff")

func glint(at:Vector2,age:float,size:float,gain:float):
	if gain<.02:return
	var k=posmod(roundi(age*44.99),24)
	var tile=Rect2(Vector2(k%8,k/8)*48.,Vector2(48.,48.))
	var span=Vector2.ONE*size
	a.draw_texture_rect_region(REFRACTION,Rect2((at-.5*span).round(),span),tile,Color(GLINT,gain))

func on_steel(key:PackedInt32Array,u:float)->Vector2:
	return a.hero.round()+Vector2(key[2],key[3]).lerp(Vector2(key[0],key[1]),u)

func counter_glint(key:PackedInt32Array):
	var age=VIGIL-a.counter
	var power=smoothstep(.0,.162,a.counter)
	if a.soft_light:power*=.66
	if age<.258:
		var cloth=a.painter.fabric
		var point=a.hero.round()+cloth.pin
		# A wave in fabric space, including as the scarf doubles back.
		for i in 3:
			var u=(age-i*.042)/.174
			if u<=.0 or u>=1.:continue
			var span=clampf((.9-u*.69)*cloth.RIBS,.0,cloth.RIBS-.001)
			var k=floori(span)
			var q=point+cloth.project(cloth.center[k].lerp(cloth.center[k+1],span-k))
			var intensity=sin(u*PI)*power*a.figures.flutter(q)
			glint(q,age+.155,33.-i*7.,intensity*.88)
	var pulse=fposmod(maxf(.0,age-.094),.533)/.533
	var r=smoothstep(.0,.21,pulse)*(1.-smoothstep(.72,1.,pulse))
	var glow=on_steel(key,.968)
	var sheen=power*(.83+.14*sin(age*12.))*a.figures.flutter(glow)
	a.halo(glow,FOAM,45.,.29*sheen)
	glint(glow,age-.144,48.,sheen)
	if r>.0:
		var p=on_steel(key,.17+.81*smoothstep(.08,.81,pulse))
		var intensity=r*power*a.figures.flutter(p)
		glint(p,age+.164,26.,intensity)

func light():
	if a.counter>.0:
		var edge=on_steel(a.painter.key_at(a.face,a.hero_key()),.91)
		a.bounce(edge,FOAM,119.,.31*smoothstep(.0,.124,a.counter))
	for q in lances:
		a.bounce(q.p,FOAM,131.,.51*shimmer(q))
	for b in bolts:
		a.bounce(b.root,CHARGE,215.,.85*voltage(b.t))
		for stroke in b.links:a.bounce(stroke[4],CHARGE,136.,.53*voltage(b.t-stroke[2]))

func floor_marks():
	var gain=.52 if a.soft_light else 1.
	for q in lances:
		if q.t>.0:a.pool(q.p,FOAM,86.,.62*shimmer(q)*gain)
	for b in bolts:
		var charge=voltage(b.t)
		a.pool(b.root,CHARGE,153.,.64*charge*gain)
		a.storm.charred(b.cell,b.root,.87*charge*gain,true)
		for stroke in b.links:a.pool(stroke[4],CHARGE,85.,.42*voltage(b.t-stroke[2])*gain)

func queue(stack):
	for q in lances:
		if q.t>.0:stack.append({"z":q.p.y+9.,"tide":q})

func tide(q):
	var alpha=shimmer(q)*(.68 if a.soft_light else .96)
	if alpha<.01:return
	var p=q.p-Vector2(0,q.height)
	var frame=posmod(floori(q.t*57.),12)
	var part=Rect2(192*(frame%2),64*(frame/2),192,64)
	var across=q.dir.angle()
	var size=Vector2(q.scale*q.dir.length(),.74+.11*q.scale)
	a.halo(p,FOAM,49.,.46*alpha)
	a.draw_set_transform(p,across,size)
	a.draw_texture_rect_region(TIDE,Rect2(-182,-32,192,64),part,Color(1.09,1.02,1.12,alpha))
	a.draw_set_transform(Vector2.ZERO)
	a.flare(p,a.IVORY,30.,across,alpha*.93)

func flash():
	var shine=.5 if a.soft_light else 1.
	for link in bolts:
		var t=link.t
		var charge=voltage(t)
		var p=link.root
		var strength=charge*shine
		a.storm.cable(link.tip,p,link.cell,.99,strength)
		if t>=.0:
			var start=1.-smoothstep(.017,.117,t)
			a.storm.rainpath(link.cell,p,false,start*shine)
			a.storm.rainpath(link.cell,p,true,strength)
			a.halo(p,CHARGE,138.,.57*strength)
			a.flare(p,a.IVORY,85.+109.*t,-t,strength)
		for line in link.links:
			var age=t-line[2]
			var alpha=(1.-smoothstep(.021,.198,age))*shine
			if alpha<.006:continue
			# The entire channel is drawn on the hit, with a much
			# weaker branching stroke as the source is exhausted.
			a.storm.cable(line[0],line[1],line[3],1.,alpha)
			a.halo(line[1],CHARGE,64.,alpha*.553)
			a.flare(line[1],a.IVORY,51.,-age,alpha)
