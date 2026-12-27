extends RefCounted

# A folded letter brings a sunrise to the courier. This is a pose in
# the live room, so the first press can turn straight into a real cut.
const PAPER=preload("res://art/dispatch.png")
const GOLD=Color("ffb849")
const LEMON=Color("fff3aa")
const INK=Color("22112b")
const HOME=PI/8.
const WEST=PI*7./8.
const ARRIVE=1.69
const RETURN=3.12
const END=3.62
const PALM=.65625
const CLOCKS=[.45,.78,1.21,1.535]
var a
var age:=-1.
var kneel:=.0
var pin:=Vector2.ZERO
var contact:=Vector2.ZERO
var light:=.0
var size:=1.
var opacity:=.0
var frame:=0
var backing:=Vector2.ZERO
var wake:=.0
var rest:=.0
var waking:=.0

func _init(world):
	a=world

func begin():
	if a.cleared[0] or a.ascension>0 or a.started or a.panel!="":return
	age=.0
	rest=1.
	waking=.0
	a.face=Vector2.from_angle(WEST)
	compose()
	a.camera=a.hero+a.camera_bias()+backing
	a.painter.fabric.set_up=false

func cancel(interrupt:=false):
	if not interrupt:
		rest=.0
		waking=.0
	if age<.0:return
	age=-1.
	kneel=.0
	wake=.0
	opacity=.0
	light=.0
	backing=Vector2.ZERO
	if not interrupt:a.face=Vector2.from_angle(HOME)

func sleepy(m)->float:
	if rest<=.0 or m.room!=0 or m.phase>=.0:return .0
	var lag=.0 if m.boss else .156 if m.kind==a.TACTICS.JAW else .249
	return smoothstep(lag,lag+.65,rest)*(1.-smoothstep(.0,.184,waking))

func advance(dt:float):
	if age<.0:
		waking+=dt
		if waking>=.184:rest=.0
		return
	if a.started or age+dt>=END:
		cancel(a.started)
		return
	var before=age
	age+=dt
	compose()
	for j in CLOCKS.size():
		if before<CLOCKS[j] and age>=CLOCKS[j]:
			a.sound("vellum",-6. if j>1 else -7.,1.16-j*.071,pin)
	if before<1.676 and age>=1.676:a.sound("signet",-6.,1.,pin,2)

func glove(phase:float)->Vector2:
	# The same projected knuckle used in the garden. There is no
	# dedicated hand offset in the cover or for a different blade.
	var poses=a.painter.KNEEL
	var finger=a.lumen.palm[7*poses+roundi(phase*(poses-1))]
	return a.hero.round()+Vector2(finger.x,finger.y)

func arc(t:float)->Vector2:
	var u=clampf((t-.237)/(ARRIVE-.237),.0,1.)
	var p=glove(PALM)
	var approach=Vector2(-24.,-31.)
	var path=Vector2(-517.,-77.).bezier_interpolate(
		Vector2(-345.,101.),Vector2(-205.,-181.),approach,u)
	return p+path+Vector2(0,16.*sin(u*TAU*1.7)*sin(PI*u))

func compose():
	rest=1.-smoothstep(2.121,3.389,age)
	kneel=PALM*smoothstep(.57,1.61,age)*(1.-smoothstep(2.27,2.895,age))
	var turn=smoothstep(2.81,RETURN+.075,age)
	a.face=Vector2.from_angle(lerpf(WEST,HOME,turn))
	if not a.calm:
		backing=Vector2(-163.,-29.)*(1.-smoothstep(.431,1.584,age))
	var fold=smoothstep(ARRIVE,1.988,age)
	var close=smoothstep(2.072,2.398,age)
	var at=glove(kneel)
	pin=arc(age).lerp(at-Vector2(0,8),fold)
	pin=pin.lerp(a.hero-Vector2(6.,61.),close)
	var drop=1.-smoothstep(.39,1.716,age)
	contact=pin+Vector2(23.+drop*53.,49.+drop*81.)
	frame=clampi(roundi((age-.36)*42.),0,71)
	size=(1.34-.39*smoothstep(.513,1.72,age))*(1.-close*.72)
	opacity=smoothstep(.22,.476,age)*(1.-smoothstep(2.294,2.417,age))
	wake=smoothstep(.41,.69,age)*(1.-smoothstep(1.678,2.14,age))
	light=smoothstep(.28,.66,age)*(1.-smoothstep(2.337,2.72,age))
	light*=.29+.44*sin(PI*smoothstep(1.72,2.296,age))

func lighting():
	if light>.001:
		a.bounce(pin+Vector2(0,33),GOLD,221.*size+57.,light)

func shadow():
	if opacity>.001:a.pool(contact,INK,37.+36.*size,opacity*.54)

func ink(i:int,p:Vector2,scale:float,alpha:float,rot:=.0,tint:=Color.WHITE):
	var origin=Vector2(i%12,floori(i/12.))*96.
	a.draw_set_transform(p.round(),rot,Vector2.ONE*scale)
	a.draw_texture_rect_region(PAPER,Rect2(-48,-48,96,96),Rect2(origin,Vector2(96,96)),Color(tint,alpha))
	a.draw_set_transform(Vector2.ZERO)

func scatter(at:Vector2,time:float,gain:float):
	for j in 17:
		var u=clampf(time-.026*j,.0,1.)
		var d=Vector2.from_angle(j*2.39+u*.44)*Vector2(1.,.693)
		var q=at+d*(13.+(j%7*9.+23.)*u)-Vector2(0,57.*u*u)
		var v=gain*sin(u*PI)
		if v<.01:continue
		a.flare(q,LEMON,(9.+(j%4)*3.)*v,j+u*.98,v)
		a.draw_rect(Rect2(q.round(),Vector2(2.,2.)),Color(GOLD,v*.7))

func paint():
	if age<.0 or age>=2.963:return
	if wake>.0:
		for j in 18:
			var u=fposmod(j*.433+age*1.95,1.)
			var q=arc(age-u*.337)-Vector2(size*(26.+j%5),.0)
			q+=Vector2(3.*cos(j*3.),sin(j*3.4+age*2.3)*(5.+u*36.)+21.*u)
			var gain=sin(PI*u)*wake*.86
			a.flare(q,LEMON,8.+6.*gain+j%6,j+u*.63,gain)
			a.draw_rect(Rect2(q.round(),Vector2.ONE*2.),Color(LEMON,gain))
	if light>.0:
		a.halo(pin,GOLD,148.*size,light)
		a.flare(pin,LEMON,83.*light,age*.17,light)
	if opacity>.0:
		ink(frame,pin,size,opacity,-.15*smoothstep(1.57,2.,age))
	if age>=1.712:
		scatter(glove(PALM)-Vector2(0,8),(age-1.712)*1.24,1.-smoothstep(2.25,2.963,age))
		var close=sin(PI*smoothstep(2.12,2.483,age))
		if close>.0:a.flare(pin,LEMON,67.*close,age*.471,close)

# The wax breaks on the far side of the door. The paper leads us into
# the daylight city, launching from the shoulder opposite the scarf.
func delivered(t:float,feet:Vector2,gate:Vector2):
	if t>=.976:return
	var u=smoothstep(.0,.926,t)
	var sign_x=-a.painter.fabric.leeward
	var p=feet+Vector2(sign_x*28.,-64.)
	var at=p.bezier_interpolate(gate+Vector2(134.*sign_x,-85.),gate+Vector2(-17.*sign_x,-207.),gate-Vector2(0,193.),u)
	var alpha=smoothstep(.0,.142,t)*(1.-smoothstep(.633,.967,t))
	var z=1.05*(1.-u*.873)
	var launch=smoothstep(.036,.235,t)
	var id=71-roundi(launch*16) if t<.223 else 72+posmod(roundi((t-.102)*100.),24)
	a.halo(at,GOLD,134.*z,alpha*.67)
	ink(id,at,z,alpha,-PI*.5*launch if id<72 else .0)
	if t>.092:scatter(at,(t-.092)*1.53,alpha)
