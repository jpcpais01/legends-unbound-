extends RefCounted

# A Nightjaw snaps at shoulder height. The hunter throws its weight
# forward from the hind paws and lands on the front pair first. Its
# flanks remain safe even when the target backs into an obstacle.
const FLAT=Vector2(1.,.695)
const DIRECT=Vector2(1.,1./.695)
const OPEN=.568
const CLOSE=.656
const SNAP=.62
const RADIUS=32.
const FANG=19.
const CUES=["gnash","scuff","sail"]

static func reach(m,committed:=false)->float:
	return 221. if m.room!=0 and m.cycle%2==int(committed) else 142.

static func head(load_up:float,strike:float,hurt:float)->float:
	return 41.+17.*strike-(8.*load_up+6.*hurt)*(1.-strike)

static func extension(u:float)->float:
	var crouch=smoothstep(.0,.36,u)*(1.-smoothstep(.44,.60,u))
	var strike=smoothstep(.409,.616,u)*(1.-smoothstep(.654,.96,u))
	return head(crouch,strike,.0)+FANG

static func travel(u:float)->float:
	return smoothstep(.34,.614,u)

static func aim(a,m):
	# A tilted floor foreshortens the leap, never its stopping distance.
	# Follow the projection of the two fangs on the actual bearing.
	var to=(a.hero-m.p)*DIRECT
	var axis=to.normalized() if to.length_squared()>1. else m.aim*DIRECT
	var snout=extension(SNAP)
	var forward=axis.dot(m.aim*DIRECT)*snout
	var dist=maxf(.0,minf(to.length(),reach(m,true))-forward)
	m.landing=a.vows.fence(m.room,m.start,axis*FLAT,dist)
	var stride=a.ground_distance(m.landing,m.start)
	m.pounce=smoothstep(12.,143.,stride)
	m.target=m.landing+m.aim*a.prop_distance(m.landing,m.aim,snout)
	m.bite_from=m.start.lerp(m.landing,travel(OPEN))+m.aim*extension(OPEN)

static func teeth(m,u:float,before:float,old:Vector2)->Vector2:
	var high=travel(m.phase)
	var low=travel(before)
	var along=clampf((travel(u)-low)/maxf(.00001,high-low),.0,1.)
	return old.lerp(m.p,along)+m.aim*extension(u)

static func attack(a,m,before:float,old:Vector2):
	if before<.343 and m.phase>=.343 and m.pounce>.23:
		a.sound("sail",-12.,1.16-.24*m.pounce,m.p)
	if not m.connected and m.phase>=OPEN and before<CLOSE:
		# Clip the active stroke to the current tick. Even a frame that
		# contains the entire leap only tests the closing of the jaws.
		var first=teeth(m,maxf(OPEN,before),before,old)
		var last=teeth(m,minf(CLOSE,m.phase),before,old)
		if a.visible_line(m.p,last) and a.arena.crosses(first,last,RADIUS):
			a.arena.impact(m)
	if before<SNAP and m.phase>=SNAP:
		var fang=teeth(m,SNAP,before,old)
		# Teeth meet above the ground. Evaluate the same neck, nose and
		# jump at the exact snap even when a frame spans the whole bite.
		var sample=m.duplicate(false)
		sample.erase("harness")
		sample.phase=SNAP
		a.bestiary.pose(sample,a.time-(m.phase-SNAP)*m.duration)
		var where=fang+sample.muzzle-sample.fang
		a.sparks(where,Color("ffb365") if m.connected else Color("c89aff"),8 if m.connected else 4,.54,m.aim)
		a.sound("gnash",-7.7 if m.connected else -11.,1.+.067*sin(m.seed),where,2)
	if before<.677 and m.phase>=.677 and m.pounce>.07:
		var heel=m.p+m.aim*38.
		a.sound("scuff",-15.+3.7*m.pounce,1.1-.14*m.pounce,heel)
		a.sparks(heel,Color("e4c9a0"),5,.36+m.pounce*.16,-m.aim)
