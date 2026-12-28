extends RefCounted

# A guardian can call its court to arms. A broken guard stops the call
# until the moment of release. Mark, animation and collision all use the
# same footprint, including the radius of a moving front.
const FLAT=Vector2(1.,.695)
const DIRECT=Vector2(1.,1./.695)
const POSE=[0,1,2,1,3]
const NAMES=["Briarwake","Silken Volley","Ring of Cinders","Twin Hunt","King’s Verdict"]
const DURATIONS=[1.54,1.68,1.76,1.71,1.92]
const SIGNS=[.71,.82,.86,.82,.84]
const CAST=.62
const EYE=64.
const EXTENT=348.
const HEAT=28.
const CINDERS=.789
const HUES=[Color("bf85ff"),Color("fa8fff"),Color("ff852a"),Color("6fe9eb"),Color("ff596e")]
var a
var active={}
var art
var crown
var unsent

func _init(world):
	a=world
	art=preload("res://apparitions.gd").new(world)
	crown=preload("res://regalia.gd").new(world)
	unsent=preload("res://unsent.gd").new(world)

func reset():
	active={}
	crown.dusk=.0

func eligible(m)->bool:
	if active or not m.boss:return false
	if m.room==0 and m.cycle==0:return false
	if m.room==4 and m.enraged:
		if m.vowed<2:return true
		if m.vowed==2:return m.hp<=m.max*.32 or m.cycle>=1
		return m.cycle>=3
	return m.vowed==0 and m.hp<=m.max*SIGNS[m.room]

func line(from:Vector2,to:Vector2,width:float,delay:float,length:float):
	var course=(to-from)*DIRECT
	var direction=course.normalized()
	return {"from":from,"to":to,"width":width,"delay":delay,"length":length,
		"axis":direction,"side":Vector2(-direction.y,direction.x),"span":course.length()}

func segment(q:Vector2,d:Vector2,reach:float)->Vector2:
	return fence(active.room,q,d,reach)

func fence(room:int,q:Vector2,d:Vector2,reach:float)->Vector2:
	# Solve the first intersection in floor coordinates, then against
	# the actual ellipses under the scenery. A fine point can skim a
	# plinth between two samples, even if both endpoints are clear.
	var bounds:Rect2=a.floors[room]
	var origin:Vector2=a.grid(q)
	var v:Vector2=a.grid(d)
	for j in 2:
		if v[j]>.0000001:reach=minf(reach,(bounds.end[j]-origin[j])/v[j])
		elif v[j]<-.0000001:reach=minf(reach,(bounds.position[j]-origin[j])/v[j])
	if reach<=.1:return q
	return q+d*maxf(.0,a.prop_distance(q,d,reach)-.055)

func open_end(p:Vector2,heading:Vector2,reach:float)->Vector2:
	var choice=p
	var best=.0
	for step in [0,1,-1,2,-2,3,-3,4,-4,5,-5,6,-6,7,-7,8]:
		var d=heading.rotated(step*PI/8.)
		var end=segment(p,d*FLAT,reach)
		var distance=a.ground_distance(p,end)
		if distance>=96.:return end
		if distance>best:
			choice=end
			best=distance
	return choice

func hunt(call,aim:Vector2,side:float):
	var mark=call.mark
	var best=.0
	var choice={}
	for step in [0,1,-1,2,-2,3,-3,4]:
		var d=aim.rotated(side*.783+step*PI/8.)
		if call.paths and absf(d.dot(call.paths[0].axis))>.946:continue
		var p=segment(mark,d*FLAT,292.)
		var q=segment(mark,-d*FLAT,292.)
		var length=a.ground_distance(q,p)
		if length>best:
			best=length
			choice=line(q,p,48.,call.delay+(.204 if side>0 else .0),.636)
		if best>=131.:break
	if best<25.:return
	choice.cel=posmod(roundi(choice.axis.angle()*8./PI),16)
	call.paths.append(choice)

func verdict(call,m):
	var mark=call.mark
	for i in [0,4,8,12,2,6,10,14,1,5,9,13,3,7,11,15]:
		# Preserve the four-way pattern in open space. At a corner
		# turn a missing outer blade inwards, leaving dodge-sized gaps.
		if i%4!=0 and call.points.size()>=2:break
		var p=mark+call.aim.rotated(TAU*i/16.+.55*m.vowed)*179.*FLAT
		if not a.supported(p):continue
		var clear=true
		for b in call.points:
			if a.ground_distance(b.p,p)<155.:clear=false
		if not clear:continue
		var j=call.points.size()
		call.points.append({"p":p,"delay":call.delay+j*.099,"variant":1+j%2,"radius":61.})
	call.points.append({"p":mark,"delay":call.delay+.418,"variant":0,"radius":84.})
	call.end=call.delay+1.157


func begin(m):
	m.duration=DURATIONS[m.room]*(.95 if m.enraged else 1.)
	var coronation=m.room==4 and m.enraged
	var wheel=coronation and m.vowed>=2 and m.vowed%2==0
	if coronation:
		m.duration=1.75 if wheel else 2.273
		m.vowed=maxi(1,m.vowed)
		m.cycle=0
	m.pattern=1 if coronation else POSE[m.room]
	m.connected=false
	m.phase=.0
	m.vow=true
	m.vowed+=1
	m.trails.clear()
	m.speed_vec=Vector2.ZERO
	m.push=Vector2.ZERO
	var mark=a.arena.footing(m.room,a.hero+a.velocity.limit_length(158.)*.126)
	var aim=((mark-m.p)*DIRECT).normalized()
	if aim==Vector2.ZERO:aim=Vector2.RIGHT
	m.dir=(aim*FLAT).normalized()
	m.aim=a.arena.ray(m.dir)
	m.start=m.p
	m.landing=m.p
	m.target=mark
	m.thorns=[]
	m.rays=[]
	var call={"m":m,"room":m.room,"age":.0,"delay":m.duration*CAST,"end":m.duration,
		"paths":[],"points":[],"name":NAMES[m.room],"hue":HUES[m.room],"origin":m.p,"aim":aim,"mark":mark,
		"power":roundf(a.arena.power(m)*1.12),"dealt":false,"released":false}
	active=call
	if coronation:
		crown.begin(call,wheel)
		return
	match m.room:
		0:
			# One hooked briar, the width of a single stride. Keep
			# a generous flank on both sides in the opening duel.
			var ahead=open_end(m.p,aim,a.ground_distance(m.p,mark)+158.)
			var path=line(m.p,ahead,44.,call.delay,.535)
			m.dir=(path.axis*FLAT).normalized()
			m.aim=a.arena.ray(m.dir)
			call.paths.append(path)
			var n=maxi(4,ceili(path.span/29.))
			var base=path.from
			for j in n:
				var u=float(j+1)/n
				var side=path.side*13.*sin(j*3.759)
				var at=path.from.lerp(path.to,u)
				var p=at+side*FLAT
				if not a.supported(p):p=at
				call.points.append({"p":p,"base":base,"delay":call.delay+u*path.length,"variant":j%6})
				base=p
			call.end=call.delay+path.length+.56
		1:
			# A fan closes like a loom. Every needle is a real missile
			# and can be sent back by the moving sword.
			var ortho=Vector2(-aim.y,aim.x)
			for i in [-2,-1,0,1,2]:
				var p=m.p+(-aim*(55.-12.*i*i)+ortho*64.*i)*FLAT
				p=a.arena.footing(1,p)
				var target=mark+ortho*FLAT*38.*i
				var d=((target-p)*DIRECT).normalized()
				if d==Vector2.ZERO:d=aim
				var length=clampf(a.ground_distance(p,target)+175.,227.,548.)
				var end=segment(p,d*FLAT,length)
				if a.ground_distance(p,end)<84.:
					if i!=0:continue
					p=m.p
					end=open_end(p,aim,length)
					# A fan opened with its back against a column has
					# room to cast its middle needle over either shoulder.
					if a.ground_distance(p,end)<75.:
						p=a.arena.footing(1,m.p.lerp(a.centers[1],.54))
						d=((mark-p)*DIRECT).normalized()
						end=open_end(p,d if d!=Vector2.ZERO else aim,length)
				var path=line(p,end,29.,call.delay+abs(i)*.07,.0)
				path.index=i
				call.paths.append(path)
		2:
			# Stand under the lifted hammer or cross the expanding ring.
			m.target=a.arena.footing(2,m.p+m.aim*108.)
			call.origin=m.target
			call.end=call.delay+CINDERS+.255
		3:
			# Two echoes of the hunt cross the marked floor. There is
			# no second collision after a player answers the first.
			hunt(call,aim,-1.)
			hunt(call,aim,1.)
			call.end=call.delay+1.062
		4:
			# The four blades of the crown land from the outside in.
			# The final blade strikes exactly where the King pointed.
			verdict(call,m)
	a.mix.warning(m)
	a.sound(["roots","fan_draw","bellows","alignment","hinge"][m.room],-12.,1.16,m.p)

func cancel():
	if not active:return
	var m=active.m
	if active.has("wheel") and not active.released:
		# An interrupted call can be tried again once the King recovers.
		m.vowed=maxi(1,m.vowed-1)
	if m.vow:
		m.vow=false
		m.phase=-1.
		m.wait=.48
	active={}

static func position_on(path,t:float):
	return path.from.lerp(path.to,clampf((t-path.delay)/path.length,.0,1.))

static func wave(t:float):
	return lerpf(EYE+HEAT,EXTENT-HEAT,clampf(t/CINDERS,.0,1.))

func damage(at:Vector2):
	if active.dealt:return
	active.dealt=true
	a.damage(active.power,at.direction_to(a.hero),active.m,active.name)

func pass_front(t:float,dt:float):
	var inside=wave(t-dt)-HEAT
	var outside=wave(t)+HEAT
	var d=a.ground_distance(a.hero,active.origin)
	if d>=inside and d<=outside:
		damage(active.origin)
	elif a.arena.trailing():
		var echo=a.ground_distance(a.takeoff,active.origin)
		if echo>=inside and echo<=outside:
			a.perfect_step(a.takeoff)
			active.dealt=true

func tick(dt:float):
	if not active:return
	var s=active
	var m=s.m
	if m.hp<=.0 or a.region!=s.room or (m.broken>.0 and (not s.released or s.get("wheel",false) or s.has("mirror"))):
		cancel()
		return
	var before=s.age
	s.age+=dt
	var t=s.age-s.delay
	if m.vow:
		if s.get("wheel",false) and s.age>s.delay:
			m.phase=CAST+(1.-CAST)*(s.age-s.delay)/(s.end-s.delay)
		else:m.phase=s.age/m.duration
		if m.phase>=1. or m.broken>.0:
			m.vow=false
			m.phase=-1.
			m.wait=.46
			m.recovery=.18
	if s.has("mirror"):
		unsent.tick(s,before)
		if s.age>=s.end:active={}
		return
	if s.has("wheel"):
		crown.tick(s,before)
		if s.age>=s.end:active={}
		return
	if t<.0:return
	if not s.released:
		s.released=true
		var cue=["roots","spit","hammer","dash","last_cut"][s.room]
		a.sound(cue,-7.,.85 if s.room!=3 else 1.13,s.origin,2)
		if s.room==2:
			a.shake=maxf(a.shake,4.1)
			a.sparks(s.origin,a.GOLD,19,.98)
		if s.room==3:a.sound("keeper",-11.,1.32,s.origin)
	match s.room:
		0,3:
			for path in s.paths:
				if s.age<path.delay or before>path.delay+path.length:continue
				var p=position_on(path,before)
				var q=position_on(path,s.age)
				if not s.dealt:
					var was=a.dodged
					if a.arena.crosses(p,q,path.width):damage(p)
					elif not was and a.dodged:s.dealt=true
			if s.room==0:
				for bud in s.points:
					if before<bud.delay and s.age>=bud.delay:
						a.sparks(bud.p,s.hue,3,.44,Vector2.UP)
		1:
			for path in s.paths:
				if before>=path.delay or s.age<path.delay:continue
				# The target plane of the needle and the indicated
				# route coincide from the first simulated frame.
				var d=path.axis*FLAT
				var p=path.from
				a.shots.append({"p":p,"v":d*472.,"len":path.span/472.,"age":.0,
					"foe":true,"id":1,"ink":3,"damage":roundf(s.power*.72),
					"source":p-Vector2(0,42),"needle":true,"sender":s.m,"rank":path.index})
		2:
			if not s.dealt and t-dt<=CINDERS:pass_front(t,dt)
		4:
			for blade in s.points:
				if before>=blade.delay or s.age<blade.delay:continue
				var p=blade.p
				var r=blade.radius
				if not s.dealt:
					if a.ground_distance(a.hero,p)<=r:damage(p)
					elif a.arena.trailing() and a.ground_distance(a.takeoff,p)<=r:
						a.perfect_step(a.takeoff)
						s.dealt=true
				a.sparks(p-Vector2(0,5),s.hue,11,.94,Vector2.UP)
				a.ring_fx(p,s.hue,r,.338)
				a.sound("steel",-8. if blade.variant==0 else -12.,1.+.11*blade.variant,p,2)
	if s.age>=s.end:active={}
