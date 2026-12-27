extends RefCounted

# A wild fox wakes beneath the lantern tree. The invitation is simply
# standing still. Nothing here consumes a press, steers the player or
# changes how much time is available for an attack or an evasive step.
var fur:=preload("res://frame_index.gd").cast_page("lumen")
const CAST=preload("res://art/vulpine.png")
const GARDEN=5
const PEACH=Color("ffba69")
const STAR=Color("8afffd")
const BLUE=Color("848afa")
const PLANE=Vector2(1.,.695)
const STEP=TAU/16.
const AT_EASE=9./32.
enum {ASLEEP, WAKING, WATCH, RISE, CROSS, INQUIRE, INVITE, SETTLE, WELCOME, PAUSE, HOME, CURL, HIDE}
var a
var clips:Dictionary
var span:int
var cels:Array[PackedInt32Array]=[]
var evening:Array[PackedInt32Array]=[]
var palm:PackedVector3Array
var p:Vector2
var den:Vector2
var center:Vector2
var angle:=.0
var stride:=.0
var speed:=.0
var timer:=.0
var mode:=ASLEEP
var cel:=0
var quiet:=.0
var shy:=.0
var target:Vector2
var visitor:=Vector2.ZERO
var looking:=Vector2.ZERO
var offer:=.0
var scurry:=false
var step_aside:=Vector2.INF
var put_down:=false
var stroked:=false
var visited:=false
var glint:=-16.
var lantern:Vector2

func _init(world):
	a=world
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/lumen.json"))
	span=int(info.stride)
	for data in info.evening:evening.append(PackedInt32Array(data))
	clips=info.names
	for data in info.cels:cels.append(PackedInt32Array(data))
	for v in JSON.parse_string(FileAccess.get_file_as_string("res://art/glove.json")):
		palm.append(Vector3(v[0],v[1],v[2]))

func reset():
	center=a.centers[GARDEN]
	den=center+Vector2(-127,-48)
	angle=STEP
	p=den
	timer=.0
	quiet=.0
	shy=.0
	speed=.0
	offer=.0
	stride=.0
	mode=ASLEEP
	glint=-16.
	visited=false
	step_aside=Vector2.INF
	stroked=false
	pose("sleep",.0)

func clip_index(which:String,direction:int,age:float,loop:=true)->int:
	var pos=clips[which]
	var n=int(pos[1])
	var ix=floori(fposmod(age,1.)*n) if loop else roundi(clampf(age,.0,1.)*(n-1))
	return posmod(direction,16)*span+int(pos[0])+mini(ix,n-1)

func pose(which:String,age:float,loop:=true):
	cel=clip_index(which,roundi(angle/STEP),age,loop)

func set_mode(key:int):
	mode=key
	timer=.0

func gaze(direction:Vector2,dt:float):
	if direction.length_squared()>.01:
		var goal=(direction/PLANE).angle()
		angle=rotate_toward(angle,goal,dt*7.7)

func travel(dt:float,rush:bool)->bool:
	# Solve in the animal's unprojected frame. One turn of either gait
	# covers the distance used to draw the planted paws in lumen.py.
	var gap:Vector2=(target-p)/PLANE
	var dist=gap.length()
	if dist<.5:
		p=target
		speed=.0
		pose("idle",.0)
		return true
	var dir=gap/dist
	var top=279. if rush else 142.
	var accel=1090. if rush else 648.
	var turn=dt*(13.9 if rush else 10.1)
	angle=rotate_toward(angle,dir.angle(),turn)
	var forward=Vector2.from_angle(angle)
	var along=forward.dot(dir)
	var goal=minf(top,sqrt(2.*dist*accel)) * smoothstep(.08,.78,along)
	speed=move_toward(speed,goal,dt*accel)
	if speed<2.:
		pose("idle",timer*.52)
		return false
	var step=minf(dist,speed*dt)
	if dist>55. and along>.46:
		# A curved approach settles into its last two planted steps.
		dir=dir.lerp(forward,.48).normalized()
	p+=dir*PLANE*step
	var running= speed>182.
	stride=fposmod(stride+step/(94. if running else 55.),1.)
	pose("bound" if running else "trot",stride)
	return false

func back_home(rush:bool):
	target=den
	scurry=rush
	offer=.0
	speed=.0
	set_mode(HOME)

func get_up(goal:Vector2,rush:bool):
	target=goal
	scurry=rush
	speed=.0
	set_mode(RISE)

func settle(hide:bool):
	put_down=hide
	set_mode(SETTLE)

func safe()->bool:
	return a.region==GARDEN and a.cleared[GARDEN] and a.unspent_blessings==0 and a.hero_hp>0. and a.ground_distance(center,a.hero)<155.

func quiet_enough()->bool:
	return a.started and a.swing<.0 and a.settle<=.0 and a.dash<=.0 and not a.cast and a.hurt<=.0 and not a.attack_held() and a.walk.length_squared()<=.0064 and a.velocity.length_squared()<1.

func invite()->bool:
	# Use the actual projected glove and the mark between both ears.
	# Pick a flank with free space, never move the Courier to a mark.
	var side=-1. if p.x<a.hero.x else 1.
	if absf(a.hero.x-center.x)>67.:side=signf(center.x-a.hero.x)
	for k in [side,-side]:
		var aim=Vector2(k,.0)
		var heading=0 if k>0. else 8
		var glove=palm[heading*a.painter.KNEEL+roundi(.813*(a.painter.KNEEL-1))]
		var animal=cels[clip_index("listen",heading+8,.0)]
		var mark=(a.hero+Vector2(glove.x-animal[10],glove.y-animal[11])).round()
		if mark.y<center.y-70. or mark.y>center.y+103.:continue
		if a.clear_bases(mark).distance_to(mark)>1. or not a.visible_line(p,mark):continue
		visitor=a.hero
		target=mark
		looking=aim
		stroked=false
		speed=.0
		step_aside=Vector2.INF
		# Circle the leading boot if the mark is across the player.
		var nearest=Geometry2D.get_closest_point_to_segment(visitor,p,mark)
		if nearest.distance_to(visitor)<34.:
			step_aside=visitor+Vector2(looking.x*21.,44. if p.y>visitor.y else -43.)
			target=step_aside
			step_aside=mark
		set_mode(INVITE)
		return true
	return false

func first_touch():
	stroked=true
	glint=a.time
	lantern=p+Vector2(cels[cel][12],cels[cel][13])
	a.sound("nuzzle",-7.,1.,p,1)
	if not a.records.get("lumen",false):
		a.records.lumen=true
		a.save_settings()
		a.note("You befriended Lumen")

func play(dt:float):
	# A brief settle, two strokes, then rise using the same leading leg.
	var age=timer
	if age<.64:
		offer=lerpf(AT_EASE,.65,smoothstep(.0,.64,age))
		pose("listen",.0)
	elif age<2.29:
		var u=(age-.64)/1.65
		offer=.65+.35*(.5-.5*cos(u*TAU*2.))
		pose("nuzzle",fposmod(u*2.,1.),false)
		if u>.079 and not stroked:first_touch()
	elif age<2.99:
		offer=lerpf(.65,AT_EASE,smoothstep(2.29,2.99,age))
		pose("listen",(age-2.29)*.53)
	else:
		offer=AT_EASE
		visited=true
		set_mode(PAUSE)

func tick(dt:float):
	var far=(center-a.hero).length_squared()>600.*600.
	timer+=dt
	if mode==ASLEEP:
		offer=.0
		pose("sleep",timer*.32)
		if a.ground_distance(center,a.hero)>224.:visited=false
		if far or visited:return
		if a.started and a.ground_distance(a.hero,p)<358.:
			set_mode(WAKING)
		return
	var quiet_now=quiet_enough()
	quiet=quiet+dt if quiet_now else .0
	if a.hero.distance_squared_to(p)<240.*240. and (a.swing>=.0 or a.cast or a.dash>.0):shy=1.6
	else:shy=maxf(.0,shy-dt)
	var gone=far or a.ground_distance(a.hero,center)>425.
	if mode==PAUSE and not quiet_now:
		offer=.0
	if mode in [RISE,HOME] and offer>.0:
		if not quiet_now:offer=.0
		elif p.distance_to(a.hero)>101. or mode==HOME and timer>.54:
			offer=move_toward(offer,.0,dt*.81)
	if gone:visited=false
	# Interruptions happen before the pose is selected, including an
	# incoming hit while the hero is kneeling. Even the first attack
	# tick must display its weapon, not the outstretched glove.
	if mode in [INVITE,WELCOME] or (mode==SETTLE and not put_down):
		if not quiet_now or visitor.distance_squared_to(a.hero)>1. or not safe():
			offer=.0
			if mode==WELCOME:
				get_up(den,shy>.0)
			else:back_home(shy>.0)
		else:
			var turn=clampf(a.face.angle_to(looking),-dt*7.3,dt*7.3)
			a.face=a.face.rotated(turn).normalized()
	if (gone or shy>.0) and mode in [CROSS,INQUIRE]:back_home(shy>.0)
	if mode==WAKING:
		pose("nest",1.-timer/.45,false)
		if timer>=.45:
			set_mode(WATCH)
			a.sound("stir",-11.,1.,p,1)
	elif mode==WATCH:
		gaze(a.hero-p,dt)
		pose("listen",timer*.53)
		if gone and timer>.64:set_mode(CURL)
		elif timer>.39 and shy<=.0 and a.ground_distance(center,a.hero)<286.:
			get_up(center+Vector2(-95,8),false)
	elif mode==RISE:
		pose("sit",1.-timer/(.17 if scurry else .34),false)
		if timer>=(.17 if scurry else .34):set_mode(HOME if target==den else CROSS)
	elif mode==CROSS:
		if travel(dt,false):set_mode(INQUIRE)
	elif mode==INQUIRE:
		gaze(a.hero-p,dt)
		if timer>.55 and timer<1.65:pose("sniff",(timer-.55)/1.1,false)
		else:pose("idle",timer*.49)
		if not visited and quiet>.72 and safe() and shy<=.0:invite()
		elif timer>6. or (a.hero.distance_to(p)<37. and not quiet_now):back_home(false)
	elif mode==INVITE:
		# Pull the blade behind the hip before Lumen closes the gap.
		offer=AT_EASE*smoothstep(.0,.393,timer)
		if timer>.28 and travel(dt,false):
			if step_aside==Vector2.INF:settle(false)
			else:
				target=step_aside
				step_aside=Vector2.INF
	elif mode==SETTLE:
		if put_down:offer=move_toward(offer,.0,dt*.81) if quiet_now else .0
		else:offer=AT_EASE
		gaze(center-p if put_down else -looking,dt)
		pose("sit",timer/.47,false)
		if timer>=.47:
			if put_down:set_mode(HIDE)
			else:
				# Exactly align the two authored headings before contact.
				a.face=looking
				angle=(-looking).angle()
				set_mode(WELCOME)
	elif mode==WELCOME:play(dt)
	elif mode==PAUSE:
		gaze(a.hero-p,dt)
		pose("listen",timer*.53)
		if gone or shy>.0 or timer>4.5 or a.hero.distance_to(p)<35. or a.hero.distance_to(p)>145.:
			get_up(den,shy>.0)
	elif mode==HOME:
		if travel(dt,scurry):settle(true)
	elif mode==HIDE:
		gaze(center-p if gone else a.hero-p,dt)
		pose("listen",timer*.53)
		if gone or visited or timer>5.6:set_mode(CURL)
		elif shy<=.0 and timer>.87 and safe() and quiet>.5:get_up(center+Vector2(-95,8),false)
	elif mode==CURL:
		pose("nest",timer/.71,false)
		if timer>=.71:set_mode(ASLEEP)
	if a.ground_distance(center,a.hero)>224.:visited=false


func shadow(layer,view:Rect2):
	if not view.has_point(p):return
	var f=cels[cel]
	var size=Vector2(f[28],f[29])
	var src=Rect2(Vector2(f[26],f[27]),size)
	var dest=Rect2(p.round()+Vector2(f[30],f[31]),size*3.)
	layer.draw_texture_rect_region(CAST,dest,src,Color(1.,1.,1.,.51))

func lighting():
	if a.hero.distance_squared_to(p)>813.*813.:return
	var age=a.time-glint
	if age<2.8:a.bounce(lantern,PEACH,179.,.31*sin(PI*age/2.8))
	a.bounce(p,PEACH,82.,.16)

func contact(view:Rect2):
	if not view.has_point(p):return
	var f=cels[cel]
	a.pool(p,a.INK,44.,.58)
	for i in [14,17,20,23]:
		if f[i+2]<6:a.pool(p+Vector2(f[i],f[i+1]),a.INK,12.,.67-.10*f[i+2])

func queue(stack,view:Rect2):
	if view.grow(107.).has_point(p):
		# When the hand reaches over the near ear, it belongs on top.
		stack.append({"z":minf(p.y,a.hero.y-1.) if offer>.0 else p.y,"fox":true})

func ink(canvas:Node2D,where:Vector2,f:PackedInt32Array,light:Color):
	var size=Vector2(f[2],f[3])
	var src=Rect2(Vector2(f[0],f[1]),size)
	var dest=Rect2(where.round()+Vector2(f[4],f[5]),size)
	canvas.draw_texture_rect_region(fur,dest,src,light)

func paint():
	var f=cels[cel]
	var light=a.light_at(p).lerp(Color(1.09,1.04,1.01),.38)
	ink(a,p,f,light)
	var lit=p+Vector2(f[6],f[7])
	var gain=.59+.204*sin(a.time*3.4)
	a.halo(lit,BLUE,27.,gain*.85)
	a.flare(lit,STAR,12.,.15*sin(a.time*5.31),gain)
	if mode!=ASLEEP:
		var bell=p+Vector2(f[12],f[13])
		var shine=pow(maxf(.0,sin(a.time*1.73)),7.)
		if shine>.03:a.flare(bell,PEACH,18.,.1,shine*.77)
	if a.time-glint<3.69:starlight()

# The lantern's spark takes the shape of a leaping fox before drifting
# into the canopy. Draw the stars from the bell, then connect pairs as
# they arrive, so the contour is readable even without a flash.
const STARS=[
	Vector2(-32,-6),Vector2(-13,-12),Vector2(7,-7),Vector2(19,-17),
	Vector2(19,-29),Vector2(28,-21),Vector2(39,-20),Vector2(49,-16),
	Vector2(30,-9),Vector2(24,-1),Vector2(40,5),Vector2(13,5),
	Vector2(-12,1),Vector2(-31,13),Vector2(-43,12),Vector2(-33,4),
	Vector2(-52,3),Vector2(-64,-14),Vector2(-47,-8)]
const THREADS=[0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,
	13,14,14,15,15,0,15,16,16,17,17,18,18,0]

func starlight():
	var age=a.time-glint
	var gain=smoothstep(.08,.51,age)*(1.-smoothstep(2.28,3.69,age))
	if gain<.001:return
	var x=lantern.x+sin(age*2.)*9.+(50. if lantern.x>a.hero.x else -46.)
	var y=lantern.y-72.-22.*age
	var points=PackedVector2Array()
	var alpha=PackedFloat32Array()
	for i in STARS.size():
		var final=Vector2(x,y)+STARS[i]*1.62
		var lag=fposmod(i*.39,.63)
		var settle=smoothstep(lag,lag+.69,age)
		var flicker=.94+.06*sin(age*6.+1.78*i)
		var pos=lantern.lerp(final,settle)
		pos+=Vector2(23.*sin(lag*26.+age*3.),-29.)*sin(settle*PI)
		pos+=Vector2(sin(i*3.17),-.85-.63*sin(i*2.7))*smoothstep(2.47,3.69,age)*65.
		points.append(pos)
		alpha.append(gain*flicker*settle)
	a.halo(lerp(lantern,Vector2(x,y),smoothstep(.0,.92,age)),BLUE,99.,gain*.29)
	var outline=smoothstep(1.33,1.49,age)*(1.-smoothstep(2.23,2.46,age))
	if outline>.0:
		var shade=Color("120f3a",outline*.79)
		a.draw_colored_polygon(points,shade)
		a.draw_line(points[0],points[15],Color(PEACH,.42*outline))
		a.draw_line(points[1],points[12],Color(PEACH,.36*outline))
		a.draw_line(points[2],points[9],Color(STAR,.39*outline))
		a.draw_line(points[3],points[8],Color(PEACH,.36*outline))
	for j in range(0,THREADS.size(),2):
		var k=THREADS[j]
		var l=THREADS[j+1]
		var q=minf(alpha[k],alpha[l])
		if q>.37:
			a.draw_line(points[k],points[l],Color(STAR,(q-.37)*1.63),1.35)
	for i in points.size():
		var col=PEACH if i<9 else STAR
		var spot=points[i].round()
		if alpha[i]<.03:continue
		a.halo(spot,col,13.,alpha[i]*.77)
		if i%4==1:a.flare(spot,col,21.,age*.44,alpha[i])
		a.draw_rect(Rect2(spot-Vector2.ONE,Vector2(2,2)),Color(1.,1.,.91,alpha[i]))

func portrait(ui,foot:Vector2,time:float):
	if not a.records.get("lumen",false):return
	var f=evening[floori(fposmod(time*.187,1.)*evening.size())]
	var at=foot+Vector2(-139,25)
	ui.glow(at,166.,35.,a.INK,.87)
	ui.draw_texture(preload("res://art/cushion.png"),at-Vector2(85,33))
	ui.glow(at-Vector2(0,27),157.,108.,PEACH,.16)
	ink(ui,at,f,Color(1.09,1.06,1.12))
	ui.glow(at+Vector2(f[6],f[7]),37.,39.,STAR,.47+.14*sin(time*4.62))
