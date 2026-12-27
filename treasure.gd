extends RefCounted

# Every treasure keeps the floor tile it belongs to, even while in flight.
# This is also the point serialized if Android suspends a half-finished catch.
const JEWELS=preload("res://art/jewels.png")
const PALETTES=[Color("c673ff"),Color("ff94ce"),Color("b895ff"),Color("ffbb3c"),Color("57f7e5"),Color("ff7249")]
const SPOILS=["Ruin Shard","Flask","Star Lotus"]
const FLASK=Color("ff7060")
const LOTUS=Color("60ffe0")
const RING=TAU/18.
const REACH=148.
var a
var canopies={}
var labels=[]
var groups=[]
var amounts=[0,0]
var received=[-20.,-20.]

func _init(world):
	a=world

func reset():
	amounts.fill(0)
	received.fill(-20.)

func collect(k:int,n:int):
	if a.time-received[k]>.46:amounts[k]=0
	amounts[k]+=n
	received[k]=a.time

# The inventory confirms a pickup while the world keeps the flare at
# the hand. A pair of drops in one stride shares a single total.
func receipt(ui,k:int,at:Vector2,to:Vector2):
	var age=a.time-received[k]
	if age<.0 or age>.921 or amounts[k]==0:return
	var hue=Color("f7caff") if k==0 else Color("ffae7a")
	var rise=smoothstep(.0,.32,age)
	var gain=smoothstep(.0,.093,age)*(1.-smoothstep(.59,.921,age))
	var wave=1.-smoothstep(.037,.463,age)
	if a.soft_light:wave*=.54
	var where=at+to*(.713+.287*rise)
	ui.glow(at,69.,59.,hue,.65*wave)
	for i in range(3):
		var dir=Vector2.from_angle((i-1)*1.3+2.35*wave)
		var pin=at+dir*(13.+21.*(1.-wave))
		ui.gem(pin,(3.+i)*wave,Color(a.IVORY,wave))
	ui.glow(where,72.,38.,a.INK,.93*gain)
	ui.centered(where,"+%d"%amounts[k],22,Color(hue,gain))

func index_scenery():
	for prop in a.scenery:
		if prop.size.y<44.:continue
		a.occupy(canopies,prop.rect.grow(41.),prop)

func site(foot:Vector2,offset:Vector2)->Vector2:
	# Start with the requested arc, then look left and right for a free
	# landing. Try a second, wider orbit along walls and crowded bridges.
	var best=INF
	var point=foot
	for band in 2:
		for i in 18:
			var side=1. if i%2 else -1.
			var turn=side*ceilf(i*.5)*RING
			var displacement=(offset/Vector2(1.,a.FLOOR_Y)).rotated(turn)
			var q=foot+displacement*Vector2(1.,a.FLOOR_Y)*(1.+band*.56)
			var cost=absf(turn)*10.+band*14.
			if cost>=best or not a.supported(q):continue
			for test in [Vector2(0,14),Vector2(-16,0),Vector2(16,0),Vector2(0,-14)]:
				if not a.supported(q+test):cost+=18.
			for other in a.items:
				var d=q.distance_squared_to(other.home)
				if d<1936.:cost+=10000.+(1936.-d)
				if d<4700.:cost+=110.*(1.-smoothstep(1024.,4700.,d))
			if cost>=best:continue
			for prop in canopies.get(a.bucket(q),a.NONE):
				if prop.z<=q.y:continue
				var bounds:Rect2=prop.rect
				var box=Rect2(q-Vector2(13,42),Vector2(26.,38.))
				var coverage=box.intersection(bounds.grow(-6.)).get_area()
				cost+=.095*coverage
				if cost>=best:break
			if cost<best:
				best=cost
				point=q
				if best<=.01:return point
	return point

func scatter(m,flask:bool):
	var side=1. if m.p.x>=a.hero.x else -1.
	var grade=m.room+1 if m.boss else 0
	var above=51. if m.boss else 33.
	place(site(m.p,Vector2(51.*side,27.)),0,true,m.p-Vector2(0,above),grade,m.p)
	if flask:place(site(m.p,Vector2(-53.*side,33.)),1,true,m.p-Vector2(0,above),0,m.p)

func place(p:Vector2,k:int,thrown:=true,origin=null,grade:=0,base=null):
	var color=FLASK if k==1 else LOTUS if k==2 else PALETTES[grade]
	var air=.613 if grade else (.455 if k==1 else .49)
	var high=51. if grade else 33.
	var src:Vector2=origin if origin!=null else p-Vector2(0,high)
	var ground=src+Vector2(0,high) if base==null else base
	high=ground.y-src.y
	var q=ground if thrown else p
	var phase=randf()*TAU
	var item={"k":k,"p":q,"home":p,"from":ground,"above":high,"hue":color,
		"grade":grade,"value":2 if grade else 1,"phase":phase,"air":air,
		"ready":(air+(.215 if grade else .126)) if thrown else .0,
		"t":.0 if thrown else 2.,"pull":.0,"fetched":false,"claimed":false,
		"caption":.0 if thrown else 1.,"last":a.time}
	a.items.append(item)

func impact(it):
	var col=it.hue
	var rare=it.grade>0
	a.ring_fx(it.home,col,93. if rare else (28. if it.k==1 else 47.),.42 if rare else .294)
	a.sparks(it.home-Vector2(0,7),col,13 if rare else 4,.66 if rare else .31,Vector2.UP)
	var cue="diadem" if rare else "bottle" if it.k==1 else "pin"
	a.sound(cue,-7. if rare else -12.,.93+it.grade*.036 if rare else 1.13,it.home)
	if rare:
		a.effects.append({"type":"flash","p":it.home-Vector2(0,18),"val":.53,"t":.0,"len":.248,"c":col})

func step(it,dt:float)->bool:
	var before:float=it.t
	# A close sword kill or a dash through a falling shard can precede
	# the landing. Honour the catch after the bounce finishes, even if
	# the Courier is already moving out of reach by then.
	if before<it.ready and it.k==0 and not it.claimed and a.started:
		it.claimed=it.p.distance_squared_to(a.hero)<=REACH*REACH
	it.t+=dt
	if it.t<it.air:
		it.p=it.from.lerp(it.home,it.t/it.air)
		return false
	if before<it.air:
		it.p=it.home
		impact(it)
	if it.t<it.ready or not a.started:return false
	if it.k==1 and a.potions>=6:
		# Two bottles may have been returning to the last available slot.
		# The spare comes to rest where it was originally left.
		if it.pull>0.:
			it.p=it.p.move_toward(it.home,dt*568.)
			it.pull=maxf(.001,it.pull-dt) if it.p!=it.home else .0
		return false
	if it.pull==.0 and not it.claimed and not it.fetched and it.p.distance_squared_to(a.hero)>REACH*REACH:return false
	it.pull+=dt
	# Once called, commit to the catch. A dodge must never strand a prize
	# over empty sky or send Rill chasing a shard that's already on its way.
	var speed=(571. if it.fetched else 268.)+minf(606.,it.pull*2490.)
	it.p=it.p.move_toward(a.hero,dt*speed)
	return it.p.distance_squared_to(a.hero)<324. and (it.k==2 or it.pull>=.092)

func height(it)->float:
	var rise=19. if it.k==1 else 25. if it.grade else 15.
	var fall=it.t-it.air
	if fall<.0:
		var t=it.t/it.air
		var apex=117. if it.grade else 53. if it.k==1 else 76.
		return lerpf(it.above,rise,t)+4.*t*(1.-t)*apex
	var rebound=clampf(fall/(.222 if it.grade else .149),.0,1.)
	var h=rise+4.*rebound*(1.-rebound)*(19. if it.grade else 8.)
	if it.k!=1:
		var drift=(44. if it.k==2 else 40. if it.grade else 27.)+3.1*sin(it.phase+a.time*3.1)
		h=lerpf(h,drift,smoothstep(.094,.455,fall))
	if it.pull>0.:
		var t=smoothstep(.0,.189,it.pull)
		h=lerpf(h,56.,t)+12.*sin(t*PI)
	return h

func position_of(it)->Vector2:
	var drift=sin(PI*smoothstep(.0,.38,it.pull))*13.*sin(it.phase)
	return it.p+Vector2(drift,-height(it))

func shadow(it):
	var col=it.hue
	var at=it.p
	var born=smoothstep(.03,it.air,it.t)
	var distance=height(it)
	var depth=1.-smoothstep(38.,171.,distance)
	var light=.44+.075*sin(it.phase+a.time*3.1)
	a.pool(at,a.INK,21.+.18*distance,.96*depth)
	a.pool(at,col,84. if it.grade else 53.,light*born*depth)
	if it.k==2:
		a.seal("lotus_seal",at,92.,a.time*.28,.87)
		for j in 4:
			var u=j*PI*.5+a.time*.71
			var q=at+Vector2(cos(u),sin(u)*a.FLOOR_Y)*82.
			a.flare(q,a.AQUA,23.,u,.81)

func paint(it):
	var rare=it.grade>0
	var bottle=it.k==1
	var at=position_of(it)
	var col=it.hue
	var t=clampf(it.t/it.air,.0,1.)
	var ft=it.t-it.air
	var shine=smoothstep(-.215,.0,ft)*(1.-smoothstep(.0,.68 if rare else .273,ft))
	var tilt=sin(t*PI)*(.34 if bottle else .84)*cos(t*3.)*signf(it.home.x-it.from.x)
	if ft>=.0 and ft<.36:tilt=.146*sin(ft*34.)*(1.-ft/.36)
	var size=(.71 if rare else .526 if bottle else .58)*lerpf(.36,1.,smoothstep(.0,.29,t))
	size*=1.+.081*shine-.19*smoothstep(.07,.371,it.pull)
	if shine>.002 and not bottle:
		var length=(255. if rare else 117.)*(.44+.56*shine)
		var beam=Vector2(99. if rare else 43.,length)
		a.rune("ray",it.home,beam,.0,Color(col,shine*.77),Vector2(.5,1.))
		if rare:a.rune("ray",it.home,beam*Vector2(.32,1.28),.0,Color(a.IVORY,shine*.69),Vector2(.5,1.))
	a.halo(at,col,(89. if it.k==2 else 62. if rare else 38.)+shine*14.,.52 if bottle else .69)
	if it.k==2:
		a.rune("lotus",at,a.etchings.lotus.size*.98,.0)
	else:
		var spin=fposmod(a.time*(8. if bottle else 11.)+it.phase*5.+t*13.,20.)
		var rect=Rect2(floorf(spin)*96.,104.*(6 if bottle else it.grade),96.,104.)
		a.draw_set_transform(at.round(),tilt)
		a.draw_texture_rect_region(JEWELS,Rect2(-rect.size*size*.5,rect.size*size),rect)
		a.draw_set_transform(Vector2.ZERO)
	var gleam=pow(.5+.5*sin(it.phase+a.time*3.7),6.)
	a.flare(at-Vector2(6,5 if bottle else 11),a.IVORY,12.+21.*gleam,a.time*.37,.26+.69*gleam)
	if not bottle and ft>.0:
		var r=75. if it.k==2 else 33. if rare else 23.
		a.threads(it.p,col,a.time*.44+it.phase,r,84. if rare else 63.,14 if it.k==2 else 8 if rare else 4,.88)

func queue(view:Rect2,stack:Array):
	groups.clear()
	for it in a.items:
		if not view.grow(204.).has_point(it.p):continue
		stack.append({"z":it.p.y,"jewel":it})
		if it.t<it.air or it.pull>0. or (it.k==1 and a.potions>=6):continue
		it.count=it.value
		var join=false
		for other in groups:
			if it.k==other.k and it.p.distance_squared_to(other.p)<143.*143.:
				other.count+=it.value
				join=true
				break
		if not join:groups.append(it)

func captions(prepared:bool):
	labels.clear()
	if groups.is_empty():return
	if not prepared:a.figures.prepare()
	for it in groups:
		var dt=clampf(a.time-it.last,.0,.08)
		it.last=a.time
		var gap=it.p.distance_to(a.hero)
		var aim=smoothstep(.08,.375,it.t-it.air)
		if a.dispatch.age>=.0:aim*=smoothstep(2.923,3.587,a.dispatch.age)
		if it.k!=2:aim*=smoothstep(130.,201.,gap)
		if it.k==1:
			aim*=1.-smoothstep(225.,419.,gap)
			if a.overlay.chief:aim*=1.-smoothstep(2.,2.8,it.t)
		var title=SPOILS[it.k]+("  ×"+str(it.count) if it.count>1 else "")
		var half=a.BODY.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x*.5+16.
		var q=it.home+a.position-Vector2(0,93. if it.k==2 else 92. if it.grade else 65.)
		var box=Rect2(q-Vector2(half,16),Vector2(2.*half,32.))
		var safe=a.figures.safe(q,half)
		# Labels have lower priority than an enemy tell, a face or a hit.
		# Stay anchored above the prize and fade instead of changing lanes.
		if safe.distance_squared_to(q)>36. or a.figures.overlap(box)>.0:aim=.0
		for face in a.figures.faces:
			if box.intersects(face):aim=.0
		for r in labels:
			if r.intersects(box):aim=.0
		it.caption=move_toward(it.caption,aim,dt*10.)
		if it.caption<.04:continue
		labels.append(box)
		var reach=a.figures.space(q-a.position,box.size*.5)
		a.name_plate(q-a.position,title,a.GOLD if it.grade else it.hue,it.caption*reach)
