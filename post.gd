extends RefCounted

# A letter is entrusted to a local keeper when the swallow leaves
# the Courier's hand. Until that instant any input can break the pose.
# The scene continues beside the player if they walk away afterwards.
var sheet:=preload("res://frame_index.gd").cast_page("visitors")
const SHADOW=preload("res://art/penfriends.png")
const NAMES=["Mara","Sena","Orso"]
const CRAFT=["Lamplighter","Silk dyer","Organ tuner"]
const SPOTS=[Vector2(-139,-134),Vector2(-259,12),Vector2(268,-51)]
const FACES=[3.,3.,5.]
const PULSE=[Color("ffb454"),Color("ff86aa"),Color("ffd487")]
const BITS=[1,2,4]
const WORDS=[
	["My boy drew every lamp on his way home.", "See that little green hat? That’s me."],
	["My sister wants my sky blue again.", "There’s going to be a wedding."],
	["They’ve asked me to play at first light.", "I’d better find my good shoes."]]
const COUNT=3
const STANCE=7
const WAIT=20
const OPEN=32
const READ=18
const OUT=.61
const IN=1.43
const SPAN=2.21
const REST=5.94
# Eighth frame of the greeting shares the first pose of low guard.
const LOWER=.25
const END=7.68
const OFFSET=19
const BREATH=[.487,.411,.528]
const PLANE=Vector2(1.,.695)
const STEP=55.
var a
var layout:PackedInt32Array
var data:PackedInt32Array
var spots:=PackedVector2Array()
var frames:=PackedInt32Array()
var tilt:=PackedFloat32Array()
var light:=PackedFloat32Array()
var idle:=PackedFloat32Array()
var showing:=-1
var age:=.0
var courtesy:=.0
var still:=.0
var breath:=.0
var route:=0
var offer:=.0
var forward:=.0
var hold:=.0
var target:=-1
var paper:=Vector2.ZERO
var launch:=Vector2.ZERO
var reach:=Vector2.ZERO
var leaf:=0
var interrupted:=false
var visibility:=.0

func _init(world):
	a=world
	var raw=FileAccess.get_file_as_bytes("res://art/visitors.folio")
	data=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_ZSTD).to_int32_array()
	layout.resize(data[0])
	var cursor=1
	for j in data[0]:
		layout[j]=cursor
		cursor+=OFFSET+6*data[cursor+OFFSET-1]
	assert(cursor==data.size() and layout.size()==COUNT*STANCE*(WAIT+OPEN+READ))
	frames.resize(COUNT)
	spots.resize(COUNT)
	tilt.resize(COUNT)
	light.resize(COUNT)
	idle.resize(COUNT)

func reset():
	showing=-1
	age=.0
	courtesy=.0
	still=.0
	breath=.0
	offer=.0
	hold=.0
	target=-1
	visibility=.0
	for i in COUNT:
		spots[i]=a.centers[i]+SPOTS[i]
		tilt[i]=FACES[i]
		light[i]=1. if a.cleared[i] else .0
		idle[i]=.27*i
		pose(i)

func delivered(i:int)->bool:
	return bool(a.posted&BITS[i])

func count()->int:
	return int(delivered(0))+int(delivered(1))+int(delivered(2))

func saved()->int:
	var count=a.records.get("letters",0)
	return count&7 if count is int else 0

func active(i:int)->bool:
	return i>=0 and i<COUNT and a.cleared[i]

func avoid(p:Vector2,v:Vector2)->Vector2:
	var i:int=a.region
	if i>=COUNT or light[i]<.25:return v
	var d=(spots[i]-p)/PLANE
	if d.length_squared()>87.*87.:return v
	var distance=d.length()
	if distance<.1:return v
	var to=d/distance
	var shift=v/PLANE
	var inward=shift.dot(to)
	var limit=maxf(.0,distance-STEP)
	if inward>limit:shift-=(inward-limit)*to
	return shift*PLANE

func key(i:int,k:int,gaze:int)->int:
	return layout[(i*(WAIT+OPEN+READ)+k)*STANCE+gaze-1]

func pose(i:int):
	var k=int(idle[i]*WAIT)%WAIT
	if i==showing:
		if age<SPAN:k=WAIT+roundi((OPEN-1)*age/SPAN)
		elif age<REST:k=WAIT+OPEN+int((age-SPAN)*READ*2./(REST-SPAN))%READ
		else:k=WAIT+roundi((OPEN-1)*clampf((END-age)/(END-REST),.0,1.))
	frames[i]=key(i,k,clampi(roundi(tilt[i]),1,7))

func point(i:int,field:int)->Vector2:
	var j=frames[i]+field
	return spots[i]+Vector2(data[j],data[j+1])

func glove()->Vector2:
	var bone=a.painter.KNEEL
	var pin=posmod(roundi(a.face.angle()*8./PI),16)*bone+roundi(offer*(bone-1))
	var hand=a.lumen.palm[pin]
	return a.hero.round()+Vector2(hand.x,hand.y)

func near_hand(i:int)->bool:
	if a.region!=i or not active(i) or a.unspent_blessings>0 or a.hero_hp<=.0:return false
	return light[i]>=.947 and a.ground_distance(a.hero,spots[i])<=143. and a.visible_line(a.hero,spots[i])

func refrain():
	offer=.0
	hold=.0
	if age<OUT:
		idle[showing]=.0
		showing=-1
		target=-1
	else:interrupted=true

func receive(i:int):
	showing=i
	target=-1
	hold=.0
	age=.0
	interrupted=false
	forward=(spots[i]-a.hero).angle()
	visibility=.0

func grant(i:int):
	launch=glove()-Vector2(0,6)
	# Lock the direction at takeoff. The hand continues to move but
	# cannot choose a different flight partway through a wingbeat.
	var k=key(i,WAIT+roundi((OPEN-1)*IN/SPAN),clampi(roundi(tilt[i]),1,7))
	var end=spots[i]+Vector2(data[k],data[k+1]-6)
	route=posmod(roundi((end-launch).angle()*2./PI),4)
	a.posted|=BITS[i]
	a.records["letters"]=saved()|BITS[i]
	a.sound("vellum",-4.,.96,launch)
	a.save()

func advance(dt:float):
	var i=showing
	if not interrupted and (not near_hand(i) or not a.lumen.quiet_enough()):
		refrain()
		if showing<0:return
	var before=age
	age+=dt
	if age>=END:
		offer=.0
		showing=-1
		idle[i]=.0
		pose(i)
		return
	if not interrupted:
		a.face=Vector2.from_angle(rotate_toward(a.face.angle(),forward,dt*8.34))
		offer=courtesy+(.72-courtesy)*smoothstep(.13,OUT,age)*(1.-smoothstep(.88,1.47,age))
	pose(i)
	if before<OUT and age>=OUT:grant(i)
	if age<OUT:
		paper=glove()-Vector2(0,6)
		leaf=71
	else:
		var u=clampf((age-OUT)/(IN-OUT),.0,1.)
		reach=point(i,0)-Vector2(0,6)
		var arc=Vector2(-signf(reach.x-launch.x)*25.,-63.)
		paper=launch.bezier_interpolate(launch+arc,reach+Vector2(0,-95.),reach,u)
		leaf=96+route*48+roundi(u*47.)
	if before<.29 and age>=.29:a.sound("leaf",-8.,.92)
	if before<1.09 and age>=1.09:a.sound("vellum",-8.,1.16,paper)
	if before<IN and age>=IN:
		a.sound("signet",-6.,.94+.08*i,reach,2)
		a.sparks(reach,PULSE[i],8,.41,Vector2.UP)
	if before<1.8 and age>=1.8:a.sound("leaf",-6.,1.07,point(i,0))

func listening(dt:float):
	# A courier need not threaten a bystander. Out on the road wait
	# for a longer pause, and never yield the blade in a live court.
	var i:int=a.region
	if not a.cleared[i] or a.hero_hp<=.0 or a.chain>.0 or a.counter>.0 or a.unspent_blessings>0 or a.lumen.offer>.0 or a.dispatch.kneel>.0 or a.swing>=.0 or a.cast or a.dash>.0 or a.hurt>.0 or a.settle>.0:
		courtesy=.0
		still=.0
		breath=.0
		return
	var near=active(i) and light[i]>.13 and a.ground_distance(a.hero,spots[i])<=188.
	var quiet=a.started and a.walk.length_squared()<=.0064 and a.pace<.21 and not a.attack_held()
	still=still+dt if quiet else .0
	var lower=quiet and (near or still>.92) and not (a.lumen.safe() and not a.lumen.visited)
	var rate=1.36 if near else .85
	courtesy=move_toward(courtesy,LOWER if lower else .0,dt*(rate if lower else 3.75))
	if courtesy==LOWER and offer<=LOWER:
		breath=fposmod(breath+dt*.394,1.)
	else:breath=.0

func tick(dt:float):
	target=-1
	listening(dt)
	for i in COUNT:
		if not active(i):continue
		var q=(a.hero-spots[i])/PLANE
		# A keeper must never materialize on top of the player.
		if a.rites.since(i)>.73 and (light[i]>.0 or q.length_squared()>(STEP+4.)*(STEP+4.)):
			light[i]=minf(1.,light[i]+dt*1.39)
		if light[i]<=.0 or i==showing or q.length_squared()>1420.*1420.:continue
		var watching=1.-smoothstep(191.,504.,q.length())
		var normal=FACES[i]+.67*sin(a.time*.87+i)
		var goal=clampf(Vector2(q.x,maxf(11.,q.y)).angle()*8./PI,1.,7.)
		tilt[i]=move_toward(tilt[i],lerpf(normal,goal,watching),dt*8.8)
		idle[i]=fposmod(idle[i]+dt*BREATH[i],1.)
		pose(i)
		if showing<0 and not delivered(i) and near_hand(i):target=i
	if showing>=0:
		advance(dt)
	elif target>=0 and a.lumen.quiet_enough():
		hold+=dt
		if hold>=.275:receive(target)
	else:hold=.0
	var open=showing>=0 and age>IN and a.region==showing and a.ground_distance(a.hero,spots[showing])<319.
	visibility=move_toward(visibility,float(open),dt*4.8)


func queue(stack,view:Rect2):
	var box=view.grow(152.)
	for i in COUNT:
		if light[i]>.0 and box.has_point(spots[i]):
			stack.append({"z":spots[i].y,"keeper":i})

func paint_cel(surface,id:int,p:Vector2,tint:Color,extent:=1.):
	var pos=p.round()
	for k in data[id+OFFSET-1]:
		var j=id+OFFSET+6*k
		var src=Rect2(data[j],data[j+1],data[j+2],data[j+3])
		var target_pos=pos+Vector2(data[j+4],data[j+5])*extent
		surface.draw_texture_rect_region(sheet,Rect2(target_pos,src.size*extent),src,tint)

func paint(i:int):
	var at=spots[i]
	var fade=smoothstep(.04,.987,light[i])
	var tint=a.light_at(at).lerp(Color(1.09,1.05,1.08),.46)
	var spark=PULSE[i]
	if light[i]<.999:tint=Color(1.54,1.35,1.27).lerp(tint,fade)
	tint.a=fade
	if at.y>=a.hero.y-.1:tint.r+=6.
	paint_cel(a,frames[i],at,tint)
	if i==0:
		var lamp=point(i,2)
		a.halo(lamp,spark,68.,(.44+.09*sin(a.time*4.3))*fade)
		a.flare(lamp,Color("ffe7a4"),17.,a.time*.08,.8*fade)
	if i==1:
		var comb=point(i,2)+Vector2(12.,-12.)
		a.flare(comb,a.IVORY,17.,a.time*.36,pow(maxf(.0,sin(a.time*1.52)),16.)*fade)
	if light[i]<.999:
		a.dispatch.scatter(at-Vector2(0,27.),light[i]*1.18,1.-fade*fade)
		a.halo(at-Vector2(0,58.),spark,161.,.41*sin(PI*light[i]))

func shadow(layer,view:Rect2):
	for i in COUNT:
		if light[i]<=.0 or not view.has_point(spots[i]):continue
		var j=frames[i]+6
		var src=Rect2(data[j],data[j+1],data[j+2],data[j+3])
		var pos=spots[i]+Vector2(data[j+4],data[j+5])
		layer.draw_texture_rect_region(SHADOW,Rect2(pos,src.size*3.),src,Color(1.,1.,1.,.51*light[i]))

func ground(view:Rect2):
	for i in COUNT:
		if light[i]<=.0 or not view.has_point(spots[i]):continue
		a.pool(spots[i],a.INK,59.,.72*light[i])
		for j in [12,15]:
			a.pool(point(i,j),a.INK,18.,.79*light[i])
	if showing>=0 and age>OUT and age<IN:
		var u=(age-OUT)/(IN-OUT)
		a.pool(launch.lerp(reach,u)+Vector2(11.,52.),a.INK,38.,.36*sin(PI*u))

func lighting():
	for i in COUNT:
		if light[i]<=.0 or a.hero.distance_squared_to(spots[i])>955.*955.:continue
		if i==0:a.bounce(point(i,2)+Vector2(0,21),PULSE[0],176.,(.41+.02*sin(a.time*7.))*light[i])
		var amt=.16 if delivered(i) else .24
		a.bounce(spots[i],PULSE[i],155.,(amt+.43*sin(PI*light[i]))*light[i])
	if showing>=0 and age<2.1:
		var u=sin(PI*age/2.1)
		a.bounce(paper+Vector2(0,47),PULSE[showing],236.,.53*u)

# The survey and mail register use the same poses, on the separate menu
# clock. Opening either leaves the delivery and its IK targets untouched.
func portrait(ui,i:int,p:Vector2,read:bool=false):
	var u=ui.clock*BREATH[i]+i*.21
	var k=WAIT+OPEN+int(fposmod(u,1.)*READ) if read else int(fposmod(u,1.)*WAIT)
	var gaze=FACES[i]+.73*sin(1.59*ui.clock+3.1*i)
	var id=key(i,k,roundi(gaze))
	ui.glow(p,116.,28.,Color("090515"),.97)
	paint_cel(ui,id,p,Color.WHITE)
	var lamp=p+Vector2(data[id+2],data[id+3])
	if i==0:ui.glow(lamp,97.,94.,PULSE[0],.49+.07*sin(ui.clock*6.))
	elif i==1:ui.glow(lamp,59.,50.,PULSE[1],.2+.07*sin(ui.clock*3.1))

func seal(ui,p:Vector2,size:float,alpha:=1.):
	var extent=Vector2.ONE*size
	ui.draw_texture_rect_region(a.dispatch.PAPER,Rect2((p-extent*.5).round(),extent),Rect2(1056,480,96,96),Color(1.,1.,1.,alpha))

func invitation(i:int):
	var pin=point(i,4)-Vector2(0,52.-3.*sin(a.time*2.+i))
	var d=a.ground_distance(spots[i],a.hero)
	var pulse=.64+.17*sin(a.time*2.7+.45)
	var fade=smoothstep(.58,.982,light[i])*(1.-smoothstep(380.,504.,d))
	var clear=smoothstep(29.,92.,pin.distance_to(a.hero-Vector2(0,77)))
	if i==showing:fade*=1.-smoothstep(.0,.28,age)
	fade*=clear
	if fade<.01:return
	a.halo(pin,PULSE[i],64.,pulse*fade)
	a.dispatch.ink(71,pin,.91+.11*pulse,fade)
	if target==i and hold>.02:
		a.draw_arc(pin,21.,-PI*.5,-PI*.5+TAU*hold/.275,18,Color(a.GOLD,fade),1.6,true)

func flight():
	for i in COUNT:
		if i==a.region and light[i]>.57 and not delivered(i):invitation(i)
	if showing<0 or age<.19 or age>2.43:return
	var u=smoothstep(.195,.456,age)*(1.-smoothstep(IN,IN+.125,age))
	var hue=PULSE[showing]
	if u>.0:
		var phase=clampf((age-OUT)/(IN-OUT),.0,1.)
		var airborne=sin(PI*phase)
		# The bird turns into its flight, then folds flat across the
		# keeper's palm. Neither endpoint is a screen space guess.
		a.halo(paper,hue,82.+71.*airborne,.43*u)
		a.flare(paper,a.IVORY,38.*u,.13,.51*u)
		a.dispatch.ink(leaf,paper,.704+.182*airborne,u)
	if age>IN:
		a.dispatch.scatter(reach,(age-IN)*1.21,.85*(1.-smoothstep(1.95,2.4,age)))

func caption(ui,p:Vector2)->bool:
	if showing>=0 and visibility>.0:
		var t=visibility
		var j=showing
		var ink=PULSE[j]
		var at=p-Vector2(.0,24. if a.touch else 3.)
		ui.glow(at,697.,160.,Color("080614"),.91*t)
		ui.glow(at,561.,114.,Color("130920"),.78*t)
		var title=NAMES[j]+"    ·    "+CRAFT[j]
		ui.caption(at-Vector2(0,31),title,ink,21,t)
		for k in 2:
			var line=WORDS[j][k]
			var alpha=t*smoothstep(IN+.17*k,IN+.29+.17*k,age)
			ui.centered(at+Vector2(0,26*k+4.),line,23,Color(ui.PEARL,alpha))
		return true
	if target>=0 and a.hints and a.message_time<.68:
		ui.caption(p,"Stand still to deliver   ·   "+NAMES[target],a.GOLD,22)
		return true
	return false
