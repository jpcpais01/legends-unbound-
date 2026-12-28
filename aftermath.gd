extends RefCounted

# A finishing hit hands the live pose to a short physical follow-through.
# The same clock drives the puppet, cast shadow and fragments. No sampled
# sprite positions or spawning timers depend on the display refresh rate.
const BUD=preload("res://art/regrowth.png")
const TINT=[Color("d996ff"), Color("ff7a31"), Color("c3ff80"),
	Color("ff90ed"), Color("ffac52"), Color("6affe1"),
	Color("ffcf76"), Color("89edff"), Color("8cbeff")]
const SPAN=[.813,.886,1.39,1.18,1.23,1.39,1.77,.739,.993]
const CUES=["shards","cinders","sprout","fritillary","vent","pinion","knell","wings","shaft"]
const CONTACT=[.36,.397,.376,.492,.395,.385,.418,.385,.392]
const WIDTH=[71.,53.,92.,74.,94.,139.,104.,42.,61.]
const LIFT=[39.,34.,55.,91.,66.,58.,91.,22.,36.]
const PIECES=[8,7,10,7,11,14,12,6,8]
var a

func _init(world):
	a=world

func begin(m):
	var form:int=a.mix.species(m)
	m.fallen=.0
	m.cinder=form
	m.cutting=false
	var hue:Color=TINT[form]
	var fall={"type":"fall","p":m.p,"t":.0,"len":SPAN[form],"m":m,"c":hue,
		"id":form,"start":a.time,"wash":m.hit,"arrival":m.get("arrival",.0),"parts":[],"ash":.0,"lift":m.get("aloft",.0)}
	var n:int=PIECES[form]
	# Anchor the colour and bearing of each splinter once. Decorative
	# randomness must never change where a future enemy walks.
	for i in n:
		var w=m.seed*.07+2.399963*i
		var turn=cos(w*3.1)
		var heading=Vector2.from_angle(w)
		var air=(.59+.27*sin(w*5.7))
		var drift=Vector2(heading.x,heading.y*.47)
		var foot=drift*(.49+.54*air)*WIDTH[form]
		var piece=1 if form==2 else i%3
		var spin=1.1+.77*sin(w*1.71)
		fall.parts.append(["fleck%d_%d"%[form,piece],w,foot,
			.296+.139*air+.04*turn,91.+air*78.,(.71+.31*turn)*(.83 if m.boss else .61),spin])
	a.effects.append(fall)
	if form==2:a.effects.append({"type":"regrowth","p":m.p,"t":-.514,"len":23.})
	a.sound("collapse" if m.boss else "perish",-9.6 if m.boss else -13.1,.99-.026*m.kind,m.p)
	return fall

func advance(f):
	# A fallen opponent can no longer warn, block, or move. Keep its
	# velocity on the final live frame for the stride and recoil.
	var u:float=f.t/f.len
	var m=f.m
	# The landing, vent or escaping wings follow the contact frame even
	# when a single simulation slice crosses the mark during a hit stop.
	if m.fallen<CONTACT[f.id] and u>=CONTACT[f.id]:
		a.sound(CUES[f.id],-6.1 if m.boss else -9.4,.983+.053*sin(m.seed),f.p,2 if m.boss else 1)
	if f.arrival>.0:m.arrival=maxf(.0,f.arrival-f.t)
	m.hit=maxf(.0,f.wash-f.t)
	if f.lift>.0:m.aloft=f.lift*(1.-smoothstep(.0,.13,u))
	m.fallen=u
	f.ash=smoothstep(.312,.743,u)

func opacity(f)->float:
	return 1.-smoothstep(.062,.802,f.ash)

func pose(f):
	if f.ash>=1.:return
	# Slow the muscles and breath into stillness without stopping time
	# for the canopy, insects, spell residue, and free-flying sparks.
	var dt=.165*(1.-exp(-f.t/.165))
	a.bestiary.pose(f.m,f.start+dt)

func pulse(f)->float:
	var amount:float=f.m.fallen-CONTACT[f.id]
	return smoothstep(-.075,.03,amount)*(1.-smoothstep(.041,.37,amount))

func reflect(f):
	if f.m.arrival>.0:a.gates.spill(f.m)
	var p:float=pulse(f)
	if p<.021:return
	a.bounce(f.p,f.c,236. if f.m.boss else 161.,p*(.41 if f.m.boss else .32))

func base(f):
	var m=f.m
	if m.arrival>.0:a.gates.footprint(m)
	var strength=opacity(f)
	var r:float=WIDTH[f.id]
	if strength>.01:
		if m.has("harness"):a.bestiary.shadow(a.paper,m,strength)
		a.pool(f.p,a.INK,r+22.,.91*strength)
	var k=pulse(f)
	if k<.002:return
	a.pool(f.p,f.c,r*1.71,k*.43)
	if f.id in [4,6,8]:
		var edge:Vector2=m.get("mallet",m.get("edge",Vector2.ZERO))
		a.pool(f.p+edge,f.c,60.,.74*k)

func embers(f):
	# Three overlapping breaths head off in the direction of the wind.
	var size=.91 if f.id==4 else .61
	var cloud=Color("dfd0c8") if f.id==4 else Color("c57193")
	for j in 6:
		var u=(f.m.fallen-.23-j*.042)/.55
		if u<=.0 or u>=1.:continue
		var side=1. if j%2==0 else -1.
		var q=f.m.vents[j%2][0] if f.id==4 else Vector2(side*11.,-36.)
		var p=f.p+q+Vector2(61.*u*u+side*11.*u,-134.*u)*size
		var extent=Vector2(100,111)*size*(.56+.83*u)
		a.draw_texture_rect(a.HAZE,Rect2(p-extent*.5,extent),false,Color(cloud,.46*sin(u*PI)))
		a.halo(p,f.c,32.*size,(1.-u)*.31)

func growth(f):
	return smoothstep(.0,.38,f.t)*(1.-smoothstep(f.len-1.6,f.len,f.t))

func blossom(f):
	# A last breath of green stays where the Bramble-Terror lay. The
	# five bells open one at a time and then move in the courtyard air.
	var root:Vector2=f.p
	var stage=clampi(int(f.t*43.),0,39)
	var weight=growth(f)
	var wind=sin(a.time*3.+.16)+.31*cos(a.time*5.2)
	var cover=smoothstep(19.,69.,root.distance_to(a.hero))
	var slant=wind*.039+.086*(1.-cover)*signf(root.x-a.hero.x)
	var axis=Transform2D(Vector2.RIGHT,Vector2(-slant,1.),root.round())
	var material=a.light_at(root)
	var light=Color(material,weight*(.45+.55*cover))
	a.draw_set_transform_matrix(axis)
	a.draw_texture_rect_region(BUD,Rect2(-77,-106,158,126),Rect2(stage%8*158,stage/8*126,158,126),light)
	a.draw_set_transform(Vector2.ZERO)
	if f.t<.45:return
	var bud=axis*Vector2(7,-82)
	var warm=smoothstep(.45,.81,f.t)*(1.-smoothstep(1.02,2.52,f.t))
	a.halo(bud,Color("ff7ec2"),44.,(.16+.27*warm)*weight)
	if warm>.04:a.flare(bud,a.IVORY,29.,f.t*.58,warm)
	for j in 7:
		var u=fposmod(.434*f.t+j*.532,1.)
		var t=float(j)*2.3999+u*3.14
		var point=root+Vector2(57.*sin(t),-19.-u*95.+cos(t)*13.)
		var glow=sin(PI*u)*weight
		a.halo(point,TINT[2],11.,glow*.52)
		a.draw_rect(Rect2(point.round(),Vector2(2.,2.)),Color("fffbba",glow))

func release_wings(f):
	if f.m.fallen<=.37:return
	if not f.has("flies"):
		f.flies=[]
		for j in (4 if f.id==3 else 1):
			f.flies.append(a.companions.MOTH.new(j%3))
	for j in f.flies.size():
		var u=(f.m.fallen-j*.042-.37)/(.624-.042*j)
		if u<=.0 or u>=1.:continue
		var rig=f.flies[j]
		rig.animate((-.84 if not j%2 else -2.31)+.16*sin(u*13.),f.t*6.37+j*.34,.24*sin(u*9.+j))
		a.bestiary.flock.expose(a,rig,false)

func silk(f):
	if not f.has("flies"):return
	var count=4 if f.id==3 else 1
	for j in count:
		var u=(f.m.fallen-j*.042-.37)/(.624-.042*j)
		if u<=.0 or u>=1.:continue
		var start=f.p-Vector2(0,LIFT[f.id])
		var w=j*.47+f.m.seed
		var turn=-1. if j%2 else 1.
		var rise=Vector2(turn*(113.*u+cos(w+8.*u)*28.),-154.*u+14.*sin(w+12.*u))
		var gain=smoothstep(.0,.13,u)*(1.-smoothstep(.71,.99,u))
		var q=start+rise*(.74+.11*j)
		var size=.27+.08*cos(w+4.31*u)
		a.halo(q,f.c,37.,gain*.6)
		f.flies[j].present(a,q,size,Color(1.91,1.78,1.92,gain))

func scatter(f):
	var soft=f.id in [2,3,5,7]
	var heavy=f.id in [4,6,8]
	var phase:float=f.m.fallen
	for part in f.parts:
		var u=(phase-part[3])/(1.-part[3])
		if u<=.0 or u>=1.:continue
		var q=part[2]
		var w:float=part[1]
		var amount=1.-(1.-u)*(1.-u)
		var pivot=f.p+q*(.36+1.07*amount)
		var height:float=LIFT[f.id]
		var spin=w+u*part[6]*4.37
		var gain=smoothstep(.0,.116,u)*(1.-smoothstep(.55,1.,u))
		if soft:
			height+=part[4]*u*(1.-.88*u)+13.*sin(w+u*6.2)
			pivot.x+=34.*sin(w+u*4.32)*u
			spin=w+.83*sin(u*4.8+w)
		elif heavy:
			# Brass and steel drop, bounce once, then skid on stone.
			var air=minf(1.,u/.64)
			var kick=maxf(.0,(u-.64)/.36)
			height=height*(1.-air*air)+part[4]*air*(1.-air)*.91
			height+=part[4]*.31*kick*(1.-kick)
			spin=w+minf(.73,u)*part[6]*8.
		else:
			height+=u*part[4]*(1.-u*.62)
			pivot.x+=15.*u*cos(w+u*11.)
		var at=pivot-Vector2(0,height)
		var shape=Vector2(22.,18.*(.42+.58*absf(sin(spin))))*part[5]
		var ink=1.3-.25*u
		a.rune(part[0],at,shape,spin,Color(ink,ink,1.25,gain))
		if part[6]>1.13:a.halo(at,f.c,19.,gain*.44)
		if u<.45:a.flare(at,f.c,11.,spin,gain*.91)

func draw(f):
	var u:float=f.m.fallen
	var m=f.m
	if f.ash<1.:
		if not m.has("harness"):pose(f)
		if m.arrival>.0:a.gates.petals(m,false)
		a.bestiary.draw(a,m,a.light_at(m.p),f.ash)
		if m.arrival>.0:a.gates.petals(m,true)
	if u<.211:return
	var weight=pulse(f)
	if weight>.0:
		var p=f.p-Vector2(0,LIFT[f.id])
		a.halo(p,f.c,WIDTH[f.id]*.93,.36*weight)
		if f.id in [4,6,8]:
			var pin=m.get("mallet",m.get("edge",Vector2.ZERO))
			a.flare(f.p+pin,f.c,42.,f.t*1.3,weight)
	if f.id==1 or (f.id==4 and m.has("vents") and not m.vents.is_empty()):embers(f)
	elif f.id in [3,7]:silk(f)
	scatter(f)
