extends "res://kin.gd"

# A wrist and the bird in free flight share this rig. The root is
# the breast, so banking never moves the point the player can parry.
const REST=Vector3(0.,0.,39.)
const PINS=17

static func fold(host,k:int,pivot:Vector3):
	var zero=Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
	for n in PINS:host.place(k+n,pivot,zero)

static func beat(host,k:int,pivot:Vector3,t:float,body:Basis,stretch:float):
	var phase=t*TAU*4.85
	var pulse:=sin(phase)
	body=body*pitch(.0,.109*cos(phase-.22),.0)
	host.place(k,pivot,body)
	var gaze=body*pitch(.083*sin(t*9.39),-.063-.103*stretch,.0)
	host.place(k+1,pivot+body*Vector3(5.47,.0,1.53),gaze)
	var fan=body*pitch(.105*cos(phase*.5),.211*sin(phase-.87)+.09*(1.-stretch))
	fan.y*=1.-.39*stretch
	host.place(k+2,pivot+body*Vector3(-4.76,.0,.22),fan)
	for j in 2:
		var s:=1.-2.*j
		var h=k+3+7*j
		var shoulder=pivot+body*Vector3(.34,2.38*s,.0)
		var strain:=.22+.78*stretch
		# The elbow starts the downstroke, the wrist and the longest
		# primaries reverse later. Let the tips lag through the air.
		var reach:=.51*(1.-stretch)-.134
		var sweep:=reach+.175*cos(phase)*strain
		var angle:=.119+.569*pulse-.265*stretch
		var arm=body*pitch(sweep*s,.12*cos(phase-.43),angle*s)
		host.place(h,shoulder,arm)
		var elbow=shoulder+arm*Vector3(-1.,6.52*s,.27)
		var wrist=body*pitch((-sweep-.177)*s,.0,s*(.29+.964*sin(phase-.544)-.313*stretch))
		host.place(h+1,elbow,wrist)
		var knuckle=elbow+wrist*Vector3(.04,6.99*s,.77)
		for i in 5:
			var lead=-.133+.292*i+.19*stretch+.139*cos(phase-.34*i)
			var bend=.183+1.084*sin(phase-.886+.074*i)-.233*stretch
			var feather=body*pitch(s*lead,.09+.309*strain*cos(phase-.67),bend*s)
			host.place(h+2+i,knuckle-wrist.x*.896*i,feather)

func free_flight(s,t:float):
	look=(s.v/FLAT).normalized()
	var clock:float=s.age
	var run=smoothstep(.0,.142,clock)
	var yaw=.0
	var bank=.0
	var rise=.0
	var dive=.0
	var flare=.0
	var swell=1.+.245*run
	if s.foe:
		var f=clampf(clock/s.falcon,.0,1.)
		var arc=sin(TAU*f)
		rise=.39*arc
		bank=.217*sin(PI*f)
		dive=smoothstep(.25,.78,f)*(1.-smoothstep(.88,1.,f))
	else:
		var turn:float=s.get("wheel",.0)
		var exchange=smoothstep(.0,.109,clock)
		yaw=-turn*(1.-exchange)
		bank=1.12*signf(turn)*sin(PI*exchange)
		flare=1.-exchange
		swell=1.245
		dive=.61*exchange
	var frame=pitch(yaw,.07+rise+.161*flare,bank).scaled(Vector3.ONE*swell)
	beat(self,0,REST,t,frame,dive)
	pigment=CASTER if s.foe else EMBER
	flash=.99+flare*.2
	study_scale=1.83
	gleam=fposmod(t*1.11,1.84)-.73
	measure()
