extends RefCounted

# A stem is a column in the same foreshortened space as a blade.
# Blades and shocks shed petals. The lighter footfalls only flex it.
const SEEDS=preload("res://art/seedlings.png")
const PLANE=Vector2(1.,.695)
const FAMILY={
	"bracken":0,"fern":1,"rose":2,"foxglove":3,"waterlily":4,"candle":5,
	"shroom":6,"cap":6,"carpet":6,"spill":6,"kopje":6,
	"lanternvine":6,"trumpets":6,"tinder":6,"mint":7,"fan":7,"bells":7,
	"purple":8,"flint":8,"geode":8,"bud":8,"amber":8,"spinel":8}
const CRYSTAL=8
const WAVE_REACH=336.
const EDGE_REACH=251.
const FOOT_REACH=116.
const LIFE=1.5
var a
var flowering:Array[Stem]=[]
var walking={}
var waving={}
var swinging={}
var live:Array[Stem]=[]
var stroke_id=0

class Stem:
	var kind:int
	var p:Vector2
	var base:Vector2
	var root:Vector2
	var peak:Vector2
	var height:float
	var width:float
	var seedling:float
	var hue:Color
	var softness:float
	var size:float
	var radius:float
	var pulses:Array[Vector4]=[]
	var blade:int=-1
	var shift:=Vector2.ZERO
	var breeze:=.0
	var shine:=.0
	var born:=-10.
	var cast:=Vector2.ZERO
	var gain:=.0
	var fading:=-10.
	var fixed:=false

	func bend(proportion:float)->Vector2:
		# The stem turns from its root. The tip follows the tangent.
		var r=clampf(proportion,.0,1.)
		return Vector2(breeze*r,.0)+shift*(r*r*(1.55-.55*r))

	func sample(now:float,quiet:bool):
		var tug=Vector2.ZERO
		var strength=.0
		for pulse in pulses:
			var t=now-pulse.z
			if t<.0 or t>=LIFE:continue
			var force=pulse.w*exp(-4.7*t)
			strength+=force*smoothstep(0.,.068,t)
			var freq=14.75-2.9*softness+1.6*cos(seedling)
			tug+=Vector2(pulse.x,pulse.y)*force*sin(t*freq)
		if quiet:
			strength*=.43
			tug*=.42
		shine=minf(.94,strength)
		if kind==CRYSTAL:return
		var arc=tug.limit_length(1.09)*softness
		shift.x=arc.x*height*.39
		shift.y=(arc.y*.183+.196*arc.length_squared())*height

func _init(world):
	a=world

func plant(piece):
	if not FAMILY.has(piece.key):return
	var s=Stem.new()
	s.kind=FAMILY[piece.key]
	s.base=piece.p
	s.height=piece.size.y
	s.width=piece.size.x
	s.seedling=piece.phase
	s.size=piece.s
	s.softness=[1.11,1.08,.97,.97,.85,.98,.44,.74,.0][s.kind]
	s.fixed=piece.key in ["shroom","spill","kopje","tinder","lanternvine"]
	s.root=piece.p-Vector2(0,14.*piece.s if s.fixed else .09*s.height)
	s.p=s.root/PLANE
	s.peak=piece.p-Vector2(0,s.height*.64) if piece.lamps.is_empty() else piece.lamps[0][0]
	s.hue=Color("82daae") if piece.lamps.is_empty() else piece.lamps[0][1]
	s.radius=clampf(s.width*.29,11.,34.)
	flowering.append(s)
	piece.growth=s
	var spot=Rect2(s.root,Vector2.ZERO)
	a.occupy(walking,spot.grow(FOOT_REACH),s)
	a.occupy(waving,spot.grow(WAVE_REACH),s)
	a.occupy(swinging,spot.grow(EDGE_REACH),s)

func reset():
	stroke_id=0
	for s in flowering:
		s.pulses.clear()
		s.blade=-1
		s.shift=Vector2.ZERO
		s.shine=.0
		s.fading=-10.
		s.born=-10.
	live.clear()

func impulse(s:Stem,dir:Vector2,force:float,delay:float,shed:bool):
	var t=a.time+delay
	if s.pulses.is_empty():live.append(s)
	if s.pulses.size()>=5:s.pulses.pop_front()
	s.pulses.append(Vector4(dir.x,dir.y,t,force))
	s.fading=maxf(s.fading,t+LIFE)
	if shed and t>=s.born+.342:
		s.born=t
		s.cast=dir*PLANE
		s.gain=minf(1.6,force)

func exposed(origin:Vector2,s:Stem)->bool:
	# Leave room for the wide stalk's own solid footprint.
	var dir=s.root-origin
	var span=dir.length()
	var inset=35.*s.size if s.fixed else .0
	return span<=inset or a.visible_line(origin,s.root-dir*(inset/span))

func sweep(origin:Vector2,heading:Vector2,radius:float,power:float,travel:bool):
	var index=walking if radius<=FOOT_REACH else waving
	var forward=(heading/PLANE).normalized()
	for s in index.get(a.bucket(origin),a.NONE):
		var d:Vector2=(s.root-origin)/PLANE
		if d.length_squared()>=radius*radius:continue
		if not exposed(origin,s):continue
		var u=d.length()/radius
		var dir=d.normalized()
		if forward!=Vector2.ZERO:dir=(dir*.55+forward*.74).normalized()
		if dir==Vector2.ZERO:dir=Vector2.from_angle(s.seedling)
		var delay=(1.-sqrt(1.-u))*a.SUN_RISE if travel else .0
		var lift=power*(1.-.57*u)
		if s.kind==CRYSTAL and lift<.58:continue
		impulse(s,dir,lift,delay,lift>.82 and power>1.01)

func blade(origin:Vector2,hand:Vector3,edge:Vector3,old:Vector3,power:float):
	var h=Vector2(hand.x,hand.y)
	var tip=Vector2(edge.x,edge.y)
	var prev=Vector2(old.x,old.y)
	for s in swinging.get(a.bucket(origin),a.NONE):
		if s.blade==stroke_id:continue
		var low=Geometry2D.get_closest_point_to_segment(s.p,h,tip)
		var cross=Geometry2D.get_closest_point_to_segment(s.p,prev,tip)
		# Test height on each segment before rejecting the other.
		var contact=false
		if low.distance_squared_to(s.p)<=s.radius*s.radius:
			var along=h.distance_to(low)/maxf(h.distance_to(tip),.001)
			contact=lerpf(hand.z,edge.z,along)<=s.height
		if not contact and cross.distance_squared_to(s.p)<=s.radius*s.radius:
			var along=prev.distance_to(cross)/maxf(prev.distance_to(tip),.001)
			contact=lerpf(old.z,edge.z,along)<=s.height
		if not contact or not exposed(origin,s):continue
		s.blade=stroke_id
		var axis=(tip-prev).normalized()
		if axis==Vector2.ZERO:axis=(tip-h).normalized()
		impulse(s,axis,power,.0,true)

func light():
	for i in range(live.size()-1,-1,-1):
		var s=live[i]
		if a.time>=s.fading:
			s.pulses.clear()
			s.shine=.0
			s.shift=Vector2.ZERO
			live.remove_at(i)
			continue
		s.sample(a.time,a.calm)
		if s.kind<2 or s.shine<.016:continue
		a.bounce(s.peak+s.shift,s.hue,116.,s.shine*(.42 if s.kind==CRYSTAL else .17))

func flecks(s:Stem,occluders:Array,now:float):
	var age=now-s.born
	if age<.0 or age>=LIFE:return
	var seed_value=s.seedling+s.born*2.39
	var spore=s.kind>=6
	var gem=s.kind==CRYSTAL
	var gain=.62 if a.calm else 1.
	var count=ceili((5.1 if spore else 3.2)*s.gain*gain)
	for j in count:
		var t=age-.023*j
		if t<=.0:continue
		var theta=seed_value+j*2.4
		var side=cos(theta)
		var life=(.486 if gem else .927 if spore else .756)+.148*sin(theta*1.71)
		if t>life:continue
		var u=t/life
		var origin=s.peak+Vector2(side*s.width*.151,sin(theta)*s.height*.119)
		var direction=s.cast.rotated(side*.986)
		var at=origin+direction*(1.-pow(1.-u,2.52))*(26.+34.*s.gain+15.*side)
		if spore:
			at.y-=u*(54.+21.*side)*s.gain
			at.x+=sin(u*8.+theta)*6.*u
		else:
			at.y+=u*u*(s.root.y-origin.y)-u*(1.-u)*(106.+49.*side)
			at.x+=sin(theta+7.*u)*18.*u
		var vis=smoothstep(.0,.08,u)*(1.-smoothstep(.59,1.,u))*gain
		for mark in occluders:vis*=1.-.83*a.light_cover(mark,at,Vector2.ONE,20.,66.)
		var size=roundf((18.+5.*sin(theta))*(.74+.28*s.size))
		var frame=posmod(floori(13.*side+u*(24.+12.*side)),24)
		var col=Color.WHITE if not spore else s.hue.lerp(Color.WHITE,.58)
		if spore:a.halo(at,s.hue,11.,vis*.44)
		a.draw_texture_rect_region(SEEDS,Rect2((at-Vector2.ONE*size*.5).round(),Vector2.ONE*size),
			Rect2(frame*24,s.kind*24,24,24),Color(col,vis))
