extends RefCounted

# A Choir familiar. Its wings follow the wrist, arc over the floor and
# close on a locked line. The same arc positions the visible bird, its
# travelling light, cast shadow and collision against the raised blade.
const BIRD=preload("res://emberwing.gd")
const SPEED=396.
const FLAT=Vector2(1.,.695)
const OFFSET=Vector2(0,42)
const SUN=Vector2(.48,.31)
const FIRE=Color("ff7321")
const ASH=Color("ffe590")
const FROST=Color("63edff")
const REACH=93.
var a

func _init(world):
	a=world

static func chosen(m,range_to:float)->bool:
	return m.room==2 and (m.cycle+m.id)%2==1 and range_to>143.

static func fledge(m,s,pin):
	var span=clampf(m.perch,36.,365.)
	s.falcon=clampf((span-68.)/SPEED,.17,.71)
	s.rise=smoothstep(83.,278.,span)*74.
	# The floor directly under the wrist is not the centre of the
	# collision lane. Keep it until the bird is clear of the fingers.
	s.floor_y=s.offset.y-42.+pin.perch_height
	s.wings=m.seed+m.duration*preload("res://encounters.gd").CONTACT

func loose(m,s,pin):
	fledge(m,s,pin)
	a.sparks(s.source,ASH,5,.44,m.aim)

static func height(s,age:float)->float:
	var offset=42.-s.offset.y*(1.-smoothstep(.0,.206,age))
	if not s.foe or age>=s.falcon:return offset
	var u=clampf(age/s.falcon,.0,1.)
	var up=4.*u*(1.-u)
	return offset+s.rise*up*up

static func point(s,age:float)->Vector2:
	var p=s.p+s.v*(age-s.age)
	return p+Vector2(s.offset.x*(1.-smoothstep(.0,.206,age)),-height(s,age))

func crosses(s,before:Vector2,elapsed:float)->bool:
	# Flying above the hood must not hurt the player or trigger a dodge.
	var h0=height(s,s.age-elapsed)
	var h1=height(s,s.age)
	if minf(h0,h1)>REACH:return false
	if maxf(h0,h1)<=REACH:return a.arena.crosses(before,s.p,29.)
	var cross=before.lerp(s.p,clampf((REACH-h0)/(h1-h0),.0,1.))
	return a.arena.crosses(before,cross,29.) if h0<=REACH else a.arena.crosses(cross,s.p,29.)

func break_up(s):
	var p=point(s,s.age)
	a.effects.append({"type":"quills","p":p,"axis":s.v.normalized(),"c":FIRE if s.foe else FROST,"t":.0,"len":.337})
	a.sound("ashfall",-7.7,1. if s.foe else 1.17,p)

func scatter(f):
	var u=f.t/f.len
	var v=1.-u
	var power=1.-v*v*v
	for j in 7:
		var delta=f.axis.rotated((j-3)*.65)
		var pos=f.p+delta*power*(51.-(j%3)*8.)+Vector2(.0,83.*u*u-39.*u)
		var tilt=delta.angle()+u*1.63+j*.5
		a.rune("glass",pos,Vector2(6.+v*4.,21.*v+3.),tilt,Color(f.c,v))
		a.flare(pos,f.c,15.,tilt,v*v)
	a.flare(f.p,a.IVORY,66.,u*1.57,v*v*(.4 if a.soft_light else .86))

func expose(s,flock,study:=false):
	if not s.has("wren"):s.wren=BIRD.new(BIRD.EMBER)
	s.wren.free_flight(s,s.age+s.wings)
	flock.expose(a,s.wren,study)

func flight(flock,area:Rect2):
	for s in a.shots:
		if s.has("falcon") and not s.get("spent",false) and area.has_point(s.p):
			expose(s,flock)

func reflect(s,dir:Vector2):
	s.wheel=(s.v/FLAT).angle_to(dir/FLAT)
	s.wings+=s.age
	s.floor_y=.0

func kindle(m):
	var u=m.phase
	if u<=.0 or u>=a.TACTICS.CONTACT:return
	var p=m.p+m.muzzle
	var glow=smoothstep(.0,.19,u)
	var t=m.seed+m.duration*u
	var w=1.-smoothstep(.31,.59,u)
	a.halo(p,FIRE,68.,.65*glow)
	a.flare(p,ASH,58.,t,.78*glow*w)
	a.threads(p,FIRE,u,31.,34.,6,.73*w*glow)

static func cast_on(canvas:Node2D,s):
	if not s.has("wren") or s.get("spent",false):return
	var delta=1.-smoothstep(.0,.206,s.age)
	var floor_point=s.p+Vector2(s.offset.x,s.floor_y)*delta
	var h=height(s,s.age)+s.floor_y*delta
	s.wren.cast_on(canvas,floor_point+SUN*(h-BIRD.REST.z),smoothstep(.0,.087,s.len)*.51)

func shadow(s):
	var h=height(s,s.age)
	var alpha=smoothstep(.0,.087,s.len)
	a.pool(s.p,FIRE if s.foe else FROST,96.,alpha*.29*(1.-h*.0052))
	# When the arc projects towards the camera, let a small hot
	# arrow on the floor show the direction and actual distance.
	if s.foe:
		var dir=(s.v/FLAT).normalized()
		var n=Vector2(-dir.y,dir.x)
		for side in [-1,1]:
			var stem=dir*.91-side*.51*n
			var start=s.p+dir*13.*FLAT
			a.tells.ground_stamp("fanglit",start,stem*23.,(n*.91+dir*.51*side)*9.*side,
				Vector2(.98,.21),Color(1.34,.97,.86,.97*alpha))

func display(s):
	var p=point(s,s.age)
	var alpha=smoothstep(.0,.101,s.len)
	var c=FIRE if s.foe else FROST
	var dir=s.v.normalized()
	var t=s.age+s.wings
	var side=dir.orthogonal()
	var gain=.57 if a.soft_light else 1.
	var length=minf(s.age,.196 if s.foe else .125)
	if length>.005:
		var path=PackedVector2Array()
		var tint=PackedColorArray()
		var outer=PackedColorArray()
		var rim=Color("ff2e46") if s.foe else Color("4a6dff")
		for j in 12:
			var u=float(j)/11.
			var bend=sin(t*19.-u*7.)*u
			var pos=point(s,s.age-length*u)-dir*(16.-u*4.)+side*bend*5.
			path.append(pos)
			tint.append(Color(c.lerp(a.IVORY,(1.-u)*.79),alpha*(1.-u)))
			outer.append(Color(rim,.52*alpha*(1.-u)*(1.-u)))
			if j%3==0:
				a.halo(pos,c,41.,alpha*.26*(1.-u)*gain)
			if j in [3,6,9]:
				var q=pos+side*(1. if j%2 else -1.)*(8.+u*22.)
				a.rune("glass",q,Vector2(6.,12.),dir.angle()+1.57+bend*.5,Color(c,alpha*(1.-u)))
		a.draw_polyline_colors(path,outer,7.)
		a.draw_polyline_colors(path,tint,2.4)
	a.halo(p,c,65.,alpha*.53*gain)
	if s.has("wren"):
		s.wren.draw(a,p+Vector2(.0,BIRD.REST.z),Color(1.17,1.071,1.052,alpha))
	a.flare(p+dir*11.,ASH if s.foe else FROST,27.,dir.angle(),alpha*.63*gain)
