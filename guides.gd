extends RefCounted

const MOTH=preload("res://lanternwing.gd")
const NAMES=["Vesper","Sol","Rill"]
const NESTS=["The Violet Eyrie","Sunwatch","The Dew Garden"]
const TALENTS=["Echoes your finishing cut","Strikes when you cast a spell","Gathers shards to mend your wounds"]
const HUES=[Color("d593ff"),Color("ffb151"),Color("69ffe3")]
const ROOST=0
const LEAP=1
const FLY=2
const DART=3
const FETCH=4
const BACK=5
const LOOK_BACK=PI*1.5
var a
var wings=[]
var gallery=[]
var map_key=[]
var badges=[]
var airborne=[]
var unmet=false
var altars=[null,null,null]

func _init(world):
	a=world
	for i in 3:
		gallery.append(MOTH.new(i))
		map_key.append(MOTH.new(i))
		badges.append(MOTH.new(i))
		airborne.append(MOTH.new(i))

func start():
	wings.clear()
	unmet=false
	for i in 3:
		var tame=a.rescued[i]
		var at=a.hero+station(i) if tame else altars[i][0] if altars[i] else a.aeries[i]-Vector2(0,103)
		wings.append({"slot":i,"pose":FLY if tame else ROOST,"at":at,
			"phase":i*.31,"angle":LOOK_BACK,"age":.0,"velocity":Vector2.ZERO,
			"origin":at,"destination":at,"target":null,"duration":.0,
			"dust":[],"beat":.0,"bank":.0,"dive":.0,
			"wingspan":.36 if tame else .745,"height":114. if tame else 147.,
			"shown":false})

func bind_pose(entry):
	var i=entry.room-a.WORLD.FIRST_AERIE
	altars[i]=[entry.p-Vector2(0,150.)*entry.s,entry.p-Vector2(0,102.)*entry.s]
	if wings[i].pose==ROOST:wings[i].at=altars[i][0]

func station(i:int):
	var heading=a.face
	var n=a.time*(1.72+i*.086)+i*2.39
	var o=Vector2([52.,-54.,13.][i]+12.*cos(n),[-83.,-112.,-137.][i]+7.*sin(n*1.63))
	# Keep the tail of the scarf clear. The orbit lags the shoulder in turns.
	o.x-=heading.x*12.
	o.y-=heading.y*12.
	o-=a.velocity.limit_length(265.)*.091
	return o

func takeoff(m,pose:int,target,duration:float):
	m.target=target
	m.origin=m.at
	m.age=.0
	m.pose=pose
	m.duration=duration

func greet(m):
	var slot=m.slot
	var host=a.navigator.host(slot)
	if not a.cleared[host]:
		if not unmet:
			unmet=true
			a.note("Free Oryn at the wreck" if host==a.WRECK else "Play the Bellwater chimes" if host==a.BELLWATER else "First restore "+a.TITLES[host].trim_prefix("The "))
		return
	unmet=false
	a.rescued[slot]=true
	var gift=a.records.rescued<3 and a.rescued.count(true)==3
	a.records.rescued=maxi(a.records.rescued,a.rescued.count(true))
	a.rites.light(slot+a.WORLD.FIRST_AERIE)
	a.checkpoint=host
	a.roost=slot
	a.effects.append({"type":"arrival","p":a.aeries[slot],"t":.0,"len":1.04,"c":HUES[slot]})
	a.sparks(m.at,HUES[slot],23,1.08,Vector2.UP)
	a.ring_fx(a.aeries[slot],HUES[slot],188.,.83)
	a.note(NAMES[slot]+"   ·   "+("Lanternmoth unlocked" if gift else TALENTS[slot]))
	a.message_time=3.38
	a.energy=100.
	a.sound("level",-7.,[1.09,.92,1.23][slot])
	takeoff(m,LEAP,null,.93)
	a.save()

func call_to(i:int,prey=null):
	if not a.rescued[i]:return
	var m=wings[i]
	if m.pose not in [FLY,BACK]:return
	if prey==null or prey.hp<=.0:prey=a.nearest(463.)
	if prey==null:return
	takeoff(m,DART,prey,clampf(m.at.distance_to(prey.p)/983.,.222,.49))
	m.destination=prey.p-Vector2(0,59)
	a.sound("bolt",-18.,1.42 if i==0 else .88)

func retrieve(m):
	# A nearby shard already reaches the player on its own. Only fetch
	# a prize when doing so saves a real detour over the paving.
	var nearest=null
	var distance=397.
	for it in a.items:
		if it.k!=0 or it.t<it.ready or it.fetched or it.claimed or it.pull>0.:continue
		var d=it.p.distance_to(a.hero)
		if d<a.finds.REACH or d>distance:continue
		distance=d
		nearest=it
	if nearest:
		takeoff(m,FETCH,nearest,clampf(distance/602.,.32,.68))
		m.destination=nearest.p-Vector2(0,23)

func complete(m):
	var prey=m.target
	if m.pose==FETCH:
		if a.items.has(prey):
			prey.fetched=true
			a.ring_fx(prey.p,HUES[2],57.,.29)
			a.sound("shard",-13.,1.19)
	elif a.can_hit(prey):
		var color=HUES[m.slot]
		a.feats.darts+=1
		a.strike(prey,151. if m.slot==0 else 126.,m.origin.direction_to(m.at),color,.48)
		a.effects.append({"type":"flash","p":m.at,"val":.76,"t":.0,"len":.158,"c":color})
		a.sound("shard",-11.,1.27)
	takeoff(m,BACK,null,.438)

func sailing(m,dt:float):
	var destination=a.hero+station(m.slot)
	var diff=destination-m.at
	# Critically damped pursuit lets the visitor round off a quick change
	# of heading, even when a dodge carries its owner across a whole bridge.
	var omega=13.7 if diff.length_squared()<12100. else 19.
	var initial=diff*omega-m.velocity
	var decay=exp(-omega*dt)
	m.at=destination-(diff+initial*dt)*decay
	m.velocity=(m.velocity+initial*omega*dt)*decay
	if m.slot==2 and a.started:retrieve(m)

func tick(dt:float):
	for m in wings:
		m.age+=dt
		var i=m.slot
		var prev=m.at
		var speed=3.4+.34*i
		if m.pose==ROOST:
			var d=a.ground_distance(a.aeries[i],a.hero)
			if d>1470.:continue
			speed=1.8+i*.23
			var flit=a.time*1.84+i*.47
			m.at=altars[i][0]+Vector2(3.1*sin(flit),4.4*sin(1.7*flit))
			m.angle=LOOK_BACK+.28*sin(.7*flit)
			if d<107. and a.started and a.dash<=.0:greet(m)
		elif m.pose==FLY:sailing(m,dt)
		else:
			var u=clampf(m.age/m.duration,.0,1.)
			var t=smoothstep(.0,1.,u)
			var elevation=0.
			var drift=.0
			if m.pose in [DART,FETCH]:
				var dive=m.pose==DART
				if (dive and m.target.hp>.0) or (not dive and a.items.has(m.target)):
					m.destination=m.target.p-Vector2(0,59 if dive else 23)
				var arc=sin(u*PI)
				elevation=(42. if dive else 73.)*arc
				drift=arc*(26. if i==1 else -22.)
				if dive:t=u*u*(1.91-.91*u)
				speed=5.81
			else:
				m.destination=a.hero+station(i)
				var leave=m.pose==LEAP
				elevation=(71. if leave else 37.)*sin(u*PI)
				drift=(51. if leave else 17.)*sin(u*TAU)*(1.-u*.61)
				speed=4.37
			m.at=m.origin.lerp(m.destination,t)+Vector2(drift,-elevation)
			if u>=1.:
				if m.pose in [DART,FETCH]:complete(m)
				else:
					m.pose=FLY
					m.velocity=Vector2.ZERO
		m.phase=fposmod(m.phase+speed*dt,1.)
		if m.pose==ROOST:continue
		var change=m.at-prev
		var rushing=m.pose in [DART,FETCH]
		var mobile=change.length_squared()>dt*dt*136.*136.
		var dir=change.angle() if mobile else LOOK_BACK+sin(a.time*2.7+i)*.37
		var turn=angle_difference(m.angle,dir)
		var lean=clampf(-turn*.56,-.63,.63)
		m.bank=lerpf(m.bank,lean,1.-exp(-dt*13.4))
		m.angle=rotate_toward(m.angle,dir,dt*(19. if rushing else 11.7))
		var plunge=clampf(change.y/(maxf(.0001,dt)*322.),-.78,1.)
		m.dive=lerpf(m.dive,plunge,1.-exp(-dt*15.3))
		var width=.36 if m.pose==FLY else .46
		if m.pose==LEAP:width=lerpf(.745,.39,smoothstep(.22,.96,m.age))
		m.wingspan=move_toward(m.wingspan,width,dt*1.83)
		var ground=a.hero.y-m.at.y
		if rushing and m.target!=null:
			ground=lerpf(a.hero.y,m.target.p.y,clampf(m.age/m.duration,.0,1.))-m.at.y
		m.height=lerpf(m.height,clampf(ground,21.,187.),1.-exp(-dt*23.))
		m.beat-=dt
		if m.beat<=.0:
			m.dust.append(m.at)
			if m.dust.size()>8:m.dust.pop_front()
			m.beat+=.021

# Stage before drawing. The pause gallery, chart and a live flight may
# all show the same visitor in different poses on one frame.
func prepare(ui):
	var time=ui.clock
	var layer=ui.book.salon
	for i in 3:
		if a.panel=="map":
			var id=i+a.WORLD.FIRST_AERIE
			var key=map_key[i]
			key.animate(-PI*.5,.13+.12*sin(time*2.+id))
			layer.expose(ui,key,false)
			if id!=a.navigator.selected:continue
			badges[i].animate(-PI*.5,time*.64)
			layer.expose(ui,badges[i],false)
		elif a.rescued[i]:
			var rig=gallery[i]
			if a.panel=="dance":
				rig.scale=1.
				rig.animate(-PI*.5-.79*cos(ui.wedding.time*.91+i*3.),ui.wedding.clock*1.26+.2*i)
			else:
				rig.scale=1.1
				var heading=.42*sin(time*1.53+i*.93)-PI*.5
				rig.animate(heading,time*(1.21+.068*i)+.22*i,.144*cos(time*1.51+i*.8))
			layer.expose(ui,rig,false)

func expose(view:Rect2):
	for m in wings:
		var j=m.slot
		m.shown=view.has_point(m.at)
		if not m.shown:continue
		var rig=airborne[j]
		rig.scale=m.wingspan
		if a.threshold.age>=.0 and a.rescued[j]:
			rig.animate(-PI*.5+.26*cos(a.time*2.+j),a.time*1.2+.22*j)
		else:
			rig.animate(m.angle,m.phase,m.bank,m.dive)
		a.bestiary.flock.expose(a,rig,false)

func shadows(canvas:Node2D):
	if a.threshold.age>=.0:return
	for m in wings:
		if not m.shown or m.pose==ROOST:continue
		airborne[m.slot].shadow_at(canvas,m.at,m.height,.36-.19*smoothstep(42.,139.,m.height))

func light():
	for m in wings:
		var z=.28 if m.pose==ROOST else .064 if m.pose==FLY else .32
		a.bounce(m.at+Vector2(0,78),HUES[m.slot],176.,z)

func draw_roost(i):
	var m=wings[i]
	var p=altars[i][1]
	var base=HUES[i]
	if a.rescued[i]:
		a.halo(p,base,43.,.53)
		a.flare(p,a.IVORY,29.,a.time*.26,.83)
		return
	var awake=a.cleared[a.navigator.host(i)]
	var gain=1. if awake else .53
	a.threads(p,base,a.time*.34,55.,92.,19,gain)
	a.pool(p,base,108.,.52*gain)
	a.halo(m.at,base,87.,.61*gain)
	if not awake:
		a.draw_arc(m.at,31.,.0,TAU,55,Color(base,.53),1.6,true)
		for j in 6:
			a.flare(m.at+31.*Vector2.from_angle(j*TAU/6.+a.time*.48),base,17.,a.time,.74)
	if m.shown:airborne[i].present(a,m.at,m.wingspan,Color(.86+.29*gain,.79+.31*gain,1.,.96))
	var distance=a.hero.distance_to(a.aeries[i])
	var y=a.position.y+m.at.y-63.
	if distance<356. and y>66.:
		a.name_plate(m.at-Vector2(0,63),NAMES[i],base,gain*(1.-smoothstep(312.,356.,distance))*smoothstep(66.,72.,y))

func draw_flock():
	for m in wings:
		if m.pose==ROOST or not m.shown:continue
		var i=m.slot
		var hue=HUES[i]
		var bright=m.pose!=FLY
		var opacity=.91 if bright else .77
		var obscures=(m.at-a.hero+Vector2(0,64)).length()
		opacity*=.53+.47*smoothstep(9.,42.,obscures)
		for j in m.dust.size():
			var u=(j+1.)/8.
			var q:Vector2=m.dust[j]
			if j and bright:
				a.draw_line(m.dust[j-1],q,Color(hue,u*.48),.52+1.6*u)
			if j%3!=0:continue
			var point=q+Vector2(3.*cos(j+a.time*3.),sin(j)*9.+u*12.)
			a.draw_rect(Rect2(point.round(),Vector2(2,2)),Color(hue,u*.72))
		a.halo(m.at,hue,51. if bright else 32.,.37*opacity)
		airborne[i].present(a,m.at,m.wingspan,Color(1.21,1.28,1.16,opacity))
