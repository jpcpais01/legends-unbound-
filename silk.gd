extends RefCounted

# A Spindle throws one visible thread, pulls it tight, then uses it to
# launch the dive. A swift cut through taut silk releases that tension.
# The sweep is measured in world space with the height of both ends.
const TAUT=.158
const LAUNCH=.445
const STRIKE=.652
const EYE=23.
const BREADTH=19.5
const THREAD=Color("f9a0ff")
const PEARL=Color("fff0d6")
const VIOLET=Color("b93bfb")
const SHADE=Color("381445")
const FLOOR=.695
const CUES=["filament","unravel"]
var a

func _init(world):
	a=world

static func head(t:float,charge:float,strike:float,beat:float)->Vector2:
	return Vector2(2.*sin(t*2.83)+9.*strike,55.+sin(t*3.3)*7.+1.45*beat+charge*20.-strike*22.)

static func project(p:Vector3)->Vector2:
	return Vector2(p.x,p.y*FLOOR-p.z)

static func pin(p:Vector2,h:float)->Vector3:
	return Vector3(p.x,p.y/FLOOR,h)

static func source(m,clock:float)->Vector3:
	var t=clock+m.seed
	var charge=smoothstep(.0,.36,m.phase)*(1.-smoothstep(.44,.60,m.phase))
	var strike=smoothstep(.409,.616,m.phase)*(1.-smoothstep(.654,.96,m.phase))
	var offset=head(t,charge,strike,sin(t*21.))
	var forward=(m.dir/Vector2(1.,FLOOR)).normalized()
	return pin(m.p,offset.y-5.)+Vector3(forward.x,forward.y,.0)*(16.+offset.x)

func spool(m):
	m.skein=a.ground_distance(m.start,m.landing)>88.
	if not m.skein:return
	a.sound("filament",-11.,1.+.04*sin(m.seed),m.p,1)

static func ready(m)->bool:
	return m.get("skein",false) and m.phase>=TAUT and m.phase<LAUNCH

func thread(m)->Vector3:
	return pin(m.landing,EYE)

func slacken(m,first:Vector3,last:Vector3,through:Vector3,cut:bool):
	m.skein=false
	var end=project(through)
	for root in [first,last]:
		var start=project(root)
		a.effects.append({"type":"fray","p":start,"end":end,"t":.0,"len":.287 if cut else .185,
			"phase":m.seed,"live":cut,"c":THREAD if cut else VIOLET})
	if cut:
		a.arena.interrupt(m)
		m.broken=.617
		m.push+=m.aim*-158.
		a.feats.breaks+=1
		a.sound("unravel",-6.,.97+.04*sin(m.seed),end,2)
		a.energy=minf(100.,a.energy+8.)
		a.sparks(end,THREAD,9,.72,-m.aim)
		a.effects.append({"type":"flash","p":end,"t":.0,"len":.127,"val":.84,"c":a.AQUA})

func disarm(m):
	# A stroke through the creature holding the line releases the
	# same tension as a cut through the middle.
	if not ready(m):return
	var first=source(m,a.time)
	slacken(m,first,thread(m),first,true)

func abandon(m):
	if ready(m):
		var first=source(m,a.time)
		var last=thread(m)
		slacken(m,first,last,first.lerp(last,.53),false)

func sever(m,body:Vector2,grip:Vector3,edge:Vector3,old:Vector3):
	var start=source(m,a.time)
	var end=thread(m)
	for stem in [grip,old]:
		var pair=Geometry3D.get_closest_points_between_segments(stem,edge,start,end)
		var contact:Vector3=pair[1]
		if pair[0].distance_squared_to(contact)>BREADTH*BREADTH:continue
		var point=Vector2(contact.x,contact.y*FLOOR)
		if not a.visible_line(body,point) or not a.visible_line(m.p,point):continue
		slacken(m,start,end,contact,true)
		return

func line(from:Vector2,to:Vector2,bend:float,gain:float,wave:float,pitch:float,light:Color):
	var delta=to-from
	var length=delta.length()
	if length<3. or gain<.02:return
	var n=clampi(ceili(length/9.),7,44)
	var axis=delta.orthogonal()/length
	var top=PackedVector2Array()
	var bottom=PackedVector2Array()
	var ridge=PackedVector2Array()
	top.resize(n+1)
	bottom.resize(n+1)
	ridge.resize(n+1)
	for i in n+1:
		var u=float(i)/n
		var w=4.*u*(1.-u)
		var y=from+delta*u+Vector2(0,bend*w)
		var turn=sin(wave+u*length*.136)*pitch*w
		top[i]=y+axis*turn
		bottom[i]=y-axis*turn
		ridge[i]=y
	a.draw_polyline(ridge,Color(SHADE,.83*gain),3.)
	a.draw_polyline(top,Color(light,gain),1.58)
	a.draw_polyline(bottom,Color(PEARL,.87*gain),1.1)

func set_needle(m):
	# A live Spindle and the illustration in the guide use the same
	# beak, thread height and glass casting. Once set, the barb does not
	# reverse when the diving moth crosses the mark.
	m.erase("bobbin")
	var u:float=m.phase
	if not m.get("skein",false) or u<=.0 or u>=STRIKE:return
	var start=source(m,a.time)
	var end=thread(m)
	var bind=smoothstep(.0,TAUT,u)
	var marker=start.lerp(end,bind)
	var fade=1.-smoothstep(.467,STRIKE,u)
	var gain=fade*minf(1.,u*13.)
	var flight=Vector3(m.aim.x,m.aim.y/FLOOR,-.248)
	var dir=(end-start).normalized().lerp(flight.normalized(),bind)
	var spread=sin(PI*bind)
	marker.z+=18.*spread
	dir.z+=.144*(1.-2.*bind)
	var spin=.519+.81*smoothstep(.0,TAUT,u)
	var shape=a.quiver.axis(dir,spin).scaled_local(Vector3(.485,.62,.75)*smoothstep(.0,.091,u))
	m.bobbin=a.quiver.place(a.quiver.LOOM,shape,project(marker),marker.z,a.quiver.VIOLET,gain,
		.7,1.3*u,256.,.35,1.23)

func show(m):
	var u:float=m.phase
	if not m.get("skein",false) or u<=.0 or u>=STRIKE:return
	var first=project(source(m,a.time))
	var end=project(thread(m))
	var bind=smoothstep(.0,TAUT,u)
	var fade=1.-smoothstep(.467,STRIKE,u)
	var gold=smoothstep(.277,.42,u)
	var gain=fade*minf(1.,u*13.)
	var flight=m.bobbin.location if m.has("bobbin") else first.lerp(end,bind)
	var strain=sin(bind*PI)*18.+5.*(1.-fade)
	var ink=THREAD.lerp(a.AQUA,gold*.61)
	line(first,flight,strain,gain,19.*a.time+m.seed,2.1+strain*.31,ink)
	# Tension travels back along the wire toward the waiting moth.
	var angle=(flight-first).angle()
	if bind>=1.:
		var f=clampf((u-TAUT)/(LAUNCH-TAUT),.0,1.)
		for j in 3:
			var v=f*(1.+j*.177)-j*.177
			if v<=.0 or v>=1.:continue
			var knot=flight.lerp(first,v)
			var energy=gain*sin(v*PI)
			a.rune("glass",knot,Vector2(8.,12.)*energy,angle,Color(ink,energy))
			a.flare(knot,PEARL,20.,angle,energy*.64)
	a.halo(flight,ink,39.,gain*.64)
	if m.has("bobbin"):m.bobbin.draw(a)
	a.flare(flight,ink,23.,angle,gain)
	a.halo(first,VIOLET,29.,gain*.24)

func loose(f):
	var u=f.t/f.len
	var off=(f.end-f.p).orthogonal().normalized()
	var tip=f.p.lerp(f.end,(1.-u)*(1.-u))
	tip+=off*28.*sin(PI*u)
	var gain=1.-smoothstep(.22,.96,u)
	line(f.p,tip,-18.*sin(u*PI),gain,f.phase+u*21.,5.2,f.c)
	for i in 3:
		var flint=tip.lerp(f.end,(i+1)*.19)+off*(i-1)*u*24.
		a.flare(flint,PEARL if f.live else THREAD,19.,u*3.14,gain*(.77 if f.live else .4))
