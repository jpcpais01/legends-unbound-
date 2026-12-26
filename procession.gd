extends RefCounted

# Different doors for the three courts that can call reinforcements.
# Their geometry, the actor, its shadow, and the targeting window use
# one clock. Pausing mid-entrance or taking a hit cannot split the cues.
const DURATION=.688
const FORMED=DURATION*.57
const LEAF=["chrysalis0","chrysalis1","chrysalis2"]
const SEAL=["summon0","summon1","summon2"]
const SOUND=["silkwake","lockstep","quartz"]
const RIM=[3,4,5]
const STRUTS=[5,6,5]
const HEIGHT=[119.,169.,91.]
const WIDTH=[57.,56.,54.]
const HUE=[Color("f48cff"),Color("ffbb57"),Color("78eaff")]
var a

func _init(world):
	a=world

static func progress(m)->float:
	return clampf(1.-m.arrival/DURATION,.0,1.)

static func solid(m)->float:
	return smoothstep(.08,.414,progress(m))

static func reveal(m)->float:
	return smoothstep(.354,.472,progress(m))

static func strength(t:float)->float:
	return smoothstep(.0,.32,t)*(1.-smoothstep(.42,.93,t))

func chime(m):
	var j=clampi(m.room-1,0,2)
	a.sound(SOUND[j],-8.5,1.+.037*sin(m.seed),m.home,2)

# The seal belongs to its original paving stone even if the
# first hit throws its occupant across the room.
func spill(m):
	var u=progress(m)
	var j=clampi(m.room-1,0,2)
	a.bounce(m.home,HUE[j],173.,.38*strength(u))

func footprint(m):
	var u=progress(m)
	var j=clampi(m.room-1,0,2)
	var gain=smoothstep(.0,.157,u)*(1.-smoothstep(.51,.987,u))
	var phase=.05*m.seed+.873*(1.-pow(1.-u,2.4))
	var r=(64.+WIDTH[j]*.35)*(.44+.56*smoothstep(.0,.26,u))
	a.seal(SEAL[j],m.home,r,phase,gain)
	a.pool(m.home,HUE[j],r*1.65,.55*strength(u))
	var impact=smoothstep(.29,.76,u)
	if impact>.0:
		a.edge_wave(m.home,r*(.5+.81*impact),Color(HUE[j],.71*sin(impact*PI)),1.6)

func petals(m,front:bool):
	var t=progress(m)
	var j=clampi(m.room-1,0,2)
	var seed=m.seed*.369
	var hinge=smoothstep(.236,.669,t)
	var rise=smoothstep(.0,.243,t)
	var tail=1.-smoothstep(.381,.82,t)
	var gain=rise*tail
	if gain>.012:
		var n:int=STRUTS[j]
		for k in n:
			var u=seed+TAU*k/n
			var azimuth=u+.61*rise+.221*hinge
			var x=cos(azimuth)
			var z=sin(azimuth)
			if (z>.0)!=front:continue
			# The outer edge turns away as the hinge opens. Shrink
			# in perspective, keeping the root on the same ellipse.
			var anchor=m.home+Vector2(x,z*.695)*(WIDTH[j]*(.49+.51*hinge))
			var angle=x*(hinge*(1.28 if j!=1 else .79)-.217)
			var length=HEIGHT[j]*rise*(1.+.114*sin(4.5*u))*(1.-.55*hinge)
			var size=Vector2(WIDTH[j]*(.17+.83*absf(z)),length)
			var tint=Color(1.09,1.04,1.,gain*(.83 if front else .94))
			a.rune(LEAF[j],anchor,size,angle,tint,Vector2(.5,.956))
			var point=anchor+Vector2.UP.rotated(angle)*length*.926
			a.flare(point,HUE[j],22.,angle,gain)
	if not front:
		a.halo(m.home-Vector2(0,HEIGHT[j]*.41),HUE[j],141.,.6*strength(t))
		return
	# Loose facets drift upwards as the gate empties. They never
	# obscure the actor's face after the health gauge illuminates.
	for k in 9:
		var v=(t-.181-.028*k)*1.69
		if v<=.0 or v>=1.:continue
		var b=k*2.39+seed+.34*v
		var p=m.home+Vector2(63.*cos(b),36.*sin(b))*(.62+v*.49)
		p.y-=(1.-pow(1.-v,2.1))*(HEIGHT[j]*.72+22.*sin(b*5.31))
		var amount=sin(PI*v)
		a.rune("glass",p,Vector2(6.7,14.)*amount,b+v*2.37,Color(HUE[j],.9*amount))
		if k%3==0:a.flare(p,a.IVORY,17.,b,amount*.79)
