extends RefCounted

# A letter that never reached the palace. Three guardians can open it in
# an Ascent. Its author takes the Courier's blade, one cut at each court.
const ACTOR=preload("res://hero.gd")
const LIGHT=preload("res://steel.gd")
const PAIR=preload("res://parry.gd")
const FLAT=PAIR.PLANE
const DIRECT=Vector2(1.,1./FLAT.y)
const COURTS=[0,3,4]
const PACE=[1.09,1.,1.146]
const LEAD=[1.343,1.228,1.277]
const OPEN=.277
const CLOSE=.167
const OFFSET=[[.045,.027,.035],[.079,.023,.039],[.051,.045,.036]]
const SIGNAL=Color("ff647b")
const WAX=Color("b12a58")
const EMBER=Color("ff9c53")
const HERALD=Color("ffefb0")
const REPLY=.323
const RISE=.304
const LINE=Vector2(.0,59.)
var a
var silk=LIGHT.new()

func _init(world):
	a=world

# Work backwards from the actual cutting pose. A foreshortened thrust
# bears past the mark by the same amount as its horizontal counterpart.
func place(mark:Vector2,dir:Vector2,band:int):
	var tip:Vector2=a.painter.ground(dir,ACTOR.CONTACT,band).end
	var heading=(dir*DIRECT).normalized()
	var plant=mark-tip+heading*13.*FLAT
	var foot=plant-heading*(207.-tip.dot(heading*DIRECT)+13.)*FLAT
	return {"dir":dir,"start":foot,"plant":plant,"axis":heading}

func lane(m,mark:Vector2,band:int):
	var best=-INF
	var choice={}
	var toward=mark.direction_to(m.p)
	for i in 16:
		var dir=Vector2.from_angle(i*PI/8.)
		var shape=place(mark,dir,band)
		var start=shape.start
		var plant=shape.plant
		if not a.floors[m.room].has_point(a.grid(start)):continue
		if not a.floors[m.room].has_point(a.grid(plant)):continue
		if not a.visible_line(start,mark) or not a.visible_line(start,m.p):continue
		if not a.visible_line(plant,m.p) or not a.visible_line(start,plant):continue
		# The seal can open on either flank. Keep a clean silhouette
		# against the summoner, approaching creatures and the HUD.
		var gap=minf(start.distance_to(m.p),plant.distance_to(m.p))
		if gap<102.:continue
		var air=minf(gap,182.)
		for enemy in a.enemies:
			if enemy.room!=m.room or enemy.boss or enemy.hp<=.0:continue
			air=minf(air,minf(start.distance_to(enemy.p),plant.distance_to(enemy.p)))
		var score=air*.72+55.*absf(dir.x)-44.*dir.dot(toward)+dir.y*8.
		if score>best:
			best=score
			choice=shape
	return choice

func offer(m)->bool:
	if a.ascension<=0 or not m.boss or m.room not in COURTS or m.get("inscribed",false):return false
	if a.vows.active or m.vow or not a.visible_line(a.hero,m.p):return false
	var band=COURTS.find(m.room)
	var slot=lane(m,a.hero,band)
	if slot.is_empty():return false
	begin(m,a.hero,band,slot)
	return true

func begin(m,mark:Vector2,band:int,slot:Dictionary):
	# Borrow the loaded pages, with independent cloth and trail history.
	var rig=ACTOR.new(a.painter.book)
	rig.weapon=a.painter.weapon
	rig.shadow=a.painter.shadow
	rig.costume=4
	var d=slot.dir
	var fighter={"p":slot.start,"dir":d,"push":Vector2.ZERO,"boss":false,"mirror":true,
		"speed_vec":Vector2.ZERO,"trails":[],"phase":.0,"connected":false,"broken":.0}
	var call={"m":m,"room":m.room,"age":.0,"delay":LEAD[band],"pace":PACE[band],"released":false,
		"end":LEAD[band]+PACE[band]*.483,"mark":mark,"band":band,"mirror":fighter,
		"rig":rig,"slot":slot,"name":"The Unsent","hue":SIGNAL,"edge":[],"dealt":false,
		"power":roundf(a.arena.power(m)*.91),"reply":-.1,"dismissed":-.1,"returned":false}
	a.vows.active=call
	stencil(call)
	m.inscribed=true
	m.pattern=a.TACTICS.THORNS if m.room!=3 else a.TACTICS.VOLLEY
	m.vow=true
	m.phase=.0
	m.duration=call.end
	m.trails.clear()
	m.broken=.0
	m.connected=false
	m.dir=m.p.direction_to(mark)
	m.aim=a.arena.facing(m.dir)
	m.start=m.p
	m.landing=m.p
	m.push=Vector2.ZERO
	m.target=slot.start
	m.thorns=[]
	m.rays=[]
	m.speed_vec=Vector2.ZERO
	a.sound("vellum",-5.,.66,m.p)
	a.sound("hinge",-13.,1.19,m.p)
	project(call,.0)

# Move on the same ellipse as the walk animation. Reserve the player's
# escape route without moving a committed attacker or changing collisions.
func perimeter(m,s)->Vector2:
	var line=(s.slot.plant-s.mark)*DIRECT
	var foot=(m.p-s.mark)*DIRECT
	var nearest=Geometry2D.get_closest_point_to_segment(foot,Vector2.ZERO,line)
	var apart=foot-nearest
	var gap=apart.length()
	var radius=221. if m.kind==a.TACTICS.CASTER else 177.
	if gap>=radius+96. or s.age>s.delay+.134:return Vector2.ZERO
	var axis=apart.normalized() if gap>1. else line.normalized().orthogonal()
	var side=-1. if axis.cross(line)<.0 else 1.
	if m.kind==a.TACTICS.CASTER:side=-side
	var route=axis*clampf((radius-gap)/71.,-.87,.94)+axis.orthogonal()*side*.42
	for other in a.enemies:
		if other.room!=m.room or is_same(other,m) or other.hp<=.0:continue
		var delta=m.p-other.p
		var room=166. if other.boss else 134.
		var screen=delta*Vector2(1.,.79)
		var d=screen.length()
		if d<room:route+=screen.normalized()*clampf((room-d)/48.,.0,1.31)
	return route.limit_length(1.)

func focus():
	var s=a.vows.active
	if not s.has("mirror") or s.mirror.connected or s.m.hp<=.0:return null
	var left=s.delay-s.age
	if left<CLOSE or left>OPEN:return null
	var q=s.mirror.p
	var gap=a.ground_distance(q,a.hero)
	if gap<64. or gap>259. or not a.visible_line(q,a.hero):return null
	var look=a.orders.bearing()
	if look==Vector2.ZERO and a.walk.length()>.24:look=a.walk.normalized()
	if look!=Vector2.ZERO and look.dot(a.hero.direction_to(q))<.494:return null
	return s.mirror

# Time between full extension and the meeting of two edges, measured
# on the three blades. The signet shines while a fresh draw can catch.
func timing()->float:
	var s=a.vows.active
	return s.delay-s.age-OFFSET[s.rig.weapon][s.band]

func phase(s,t:float)->float:
	var f=ACTOR.CONTACT+(t-s.delay)/s.pace
	if f<.17:return .17*smoothstep(RISE,s.delay-.21*s.pace,t)
	return minf(1.,f)

static func position_on(s,u:float)->Vector2:
	return s.slot.start.lerp(s.slot.plant,smoothstep(.154,.38,u))

func probe(s,u:float):
	var finger=s.mirror
	var phase_index=a.painter.strike_frame(u)
	var index=a.painter._row(finger.dir)+ACTOR.FIGHT+ACTOR.STRIKE*s.band+floori(phase_index)
	var lo:PackedInt32Array=a.painter.frames[index]
	var hi:PackedInt32Array=a.painter.frames[index+1]
	var t=phase_index-floorf(phase_index)
	return [PAIR.joint(lo,0).lerp(PAIR.joint(hi,0),t),PAIR.joint(lo,1).lerp(PAIR.joint(hi,1),t)]

# Clip the actual moving blade to the height of the Courier. Both the
# weapon and the player are measured at the very same subframe.
func contact(s,u:float,offset:float):
	var q=position_on(s,u)
	var edge=probe(s,u)
	var h=edge[0]
	var e=edge[1]
	var grip=q+Vector2(h.x,h.y*FLAT.y)
	var tip=q+Vector2(e.x,e.y*FLAT.y)
	var foot=a.hero
	if a.parry.slice>.0:
		var dt=clampf(a.parry.slice-offset,.0,a.parry.slice)
		var f=a.swords.progress(a.parry.prior,dt)
		foot=a.parry.footstep(f,dt/a.parry.slice)
		if a.parry.bind_blades(s.mirror,grip,h.z,tip,e.z,q,u,f,foot):
			s.dismissed=s.age
			s.dealt=true
			s.catch_at=s.mirror.meeting
			s.marker=u
			if s.mirror.broken>.4:s.reply=s.age
			return
	if u<.306 or u>.475:return
	var pair=project_edge(q,h,e,grip,tip)
	if pair.is_empty():return
	grip=pair[0]
	tip=pair[1]
	var before=a.dodged
	if a.arena.crosses(grip,tip,27.+PAIR.METAL[s.rig.weapon],foot):
		a.damage(s.power,q.direction_to(foot),s.m,"The Unsent")
		s.dealt=true
	elif a.dodged!=before:s.dealt=true
	if s.dealt:s.mirror.connected=true

# Hold the foot at the physical contact, then pick the closer of the two
# adjacent recoil drawings relative to the Courier's latched blade.
func match_edge(point:Vector2,foot:Vector2,u:float)->Vector2:
	var s=a.vows.active
	var blade:PackedInt32Array=a.painter.frames[a.hero_key()]
	var hilt=a.hero.round()+Vector2(blade[2],blade[3])
	var tip=a.hero.round()+Vector2(blade[0],blade[1])
	var near=PAIR.near_contact(point,hilt,tip)
	var frame=s.rig.strike_frame(u)
	var best=INF
	var pin=point
	for k in range(floori(frame),ceili(frame)+1):
		var index=s.rig._row(s.mirror.dir)+ACTOR.FIGHT+ACTOR.STRIKE*s.band+k
		var cel=s.rig.frames[index]
		var grip=foot.round()+Vector2(cel[2],cel[3])
		var edge=foot.round()+Vector2(cel[0],cel[1])
		var foe=PAIR.near_contact(point,grip,edge)
		var pair=Geometry2D.get_closest_points_between_segments(near.position,near.end,foe.position,foe.end)
		var at=pair[0].lerp(pair[1],.5)
		var score=pair[0].distance_to(pair[1])+.42*point.distance_to(at)+3.*absf(k-frame)
		if score>=best:continue
		best=score
		pin=at
		s.turn=ACTOR.CONTACT+(k-10)*.042
	return pin

func project(s,dt:float):
	var m=s.mirror
	var old=m.p
	var u=phase(s,s.age)
	if s.dismissed>=.0:
		u=s.turn-.061*smoothstep(.0,.215,s.age-s.dismissed)
		m.p=position_on(s,s.marker)+m.push*(1.-exp(-12.*(s.age-s.dismissed)))/12.
	else:
		m.p=position_on(s,u)
		m.phase=u
	s.swing=u
	s.key=s.rig.pose(m.dir,s.age,.0,0,u,s.band,.0)
	var cel=s.rig.frames[s.key]
	var tip=m.p+Vector2(cel[0],cel[1])
	var grip=m.p+Vector2(cel[2],cel[3])
	var index=s.key%ACTOR.STRIDE
	if s.dismissed<.0 and u>=.145:
		var y=m.p.y+lerpf(cel[7],cel[9],.86)
		var point=[tip,grip,u,index,y]
		if s.edge and s.edge[-1][3]==index:s.edge[-1]=point
		else:s.edge.append(point)
	s.tip=tip
	s.grip=grip
	m.speed_vec=(m.p-old)/dt if dt>0. else Vector2.ZERO
	s.rig.stream(dt,m.p,m.dir,m.speed_vec,u,.0,s.band,s.key)
	s.formed=smoothstep(RISE-.082,RISE+.29,s.age)
	s.fall=smoothstep(s.end-.359,s.end,s.age)
	if s.dismissed>=.0:s.fall=smoothstep(s.dismissed+.056,s.dismissed+.32,s.age)
	s.opacity=s.formed*(1.-s.fall)

func answer(s):
	var m=s.m
	s.returned=true
	if not a.can_hit(m) or not a.visible_line(s.mirror.p,m.p):return
	var dir=s.mirror.p.direction_to(m.p)
	var damage=m.max*[.149,.093,.069][s.band]
	a.strike(m,damage,dir,a.AQUA,2.)
	a.sound("parry",-5.,.91,m.p,2)
	a.ring_fx(m.p,a.AQUA,120.,.393)
	a.shake=maxf(a.shake,3.8)

func tick(s,before:float):
	var dt=s.age-before
	if before<RISE and s.age>=RISE:a.sound("signet",-7.7,.76,s.slot.start)
	if before<s.delay-OPEN and s.age>=s.delay-OPEN:a.sound("pin",-10.,1.24,s.mirror.p)
	var prev=phase(s,before)
	var current=phase(s,s.age)
	if prev<.241 and current>=.241:
		a.sound(a.CUT.SOUNDS[s.rig.weapon][s.band],-6.,.76,s.mirror.p)
	if not s.dealt and prev<.49 and current>=.226:
		var lo=maxi(113,floori(prev*500.)+1)
		var hi=mini(245,floori(current*500.))
		for k in range(lo,hi+1):
			var u=float(k)/500.
			contact(s,u,(current-u)*s.pace)
			if s.dealt:break
	if current>=ACTOR.CONTACT:s.released=true
	project(s,dt)
	if s.reply>=.0 and not s.returned and s.age>=s.reply+REPLY:answer(s)

func reach(s,u:float):
	var both=probe(s,u)
	var pos=position_on(s,u)
	var h=both[0]
	var e=both[1]
	var grip=pos+Vector2(h.x,h.y*FLAT.y)
	var tip=pos+Vector2(e.x,e.y*FLAT.y)
	return project_edge(pos,h,e,grip,tip)

func project_edge(pos:Vector2,h:Vector3,e:Vector3,grip:Vector2,tip:Vector2):
	if maxf(h.z,e.z)>105.:
		if minf(h.z,e.z)>105.:return []
		var crown=grip.lerp(tip,inverse_lerp(h.z,e.z,105.))
		if h.z>105.:grip=crown
		else:tip=crown
	if not a.visible_line(pos,grip):return []
	var d=tip-grip
	return [grip,grip+d*a.prop_distance(grip,d,1.)]

# A regular step along the curve avoids tiny bumps where two round
# ends meet. Keep the forecast within a few pixels of the moving point.
static func polish(mask:PackedVector2Array)->PackedVector2Array:
	var pts=PackedVector2Array()
	var length=PackedFloat32Array([.0])
	var n=mask.size()
	for i in n:length.append(length[i]+mask[i].distance_to(mask[(i+1)%n]))
	var count=maxi(16,ceili(length[n]/8.))
	var k=0
	for j in count:
		var at=length[n]*j/count
		while k+1<n and length[k+1]<=at:k+=1
		var t=(at-length[k])/maxf(.001,length[k+1]-length[k])
		pts.append(mask[k].lerp(mask[(k+1)%n],t))
	var line=PackedVector2Array()
	for i in count:
		var q=6.*pts[i]+4.*(pts[i-1]+pts[(i+1)%count])
		line.append((q+pts[i-2]+pts[(i+2)%count])/16.)
	return line

func stencil(s):
	# Form a single inlay from overlapping capsules. In particular a
	# thrust leaves a narrow tongue instead of a half-circle warning.
	var inks=[]
	var radius=27.+PAIR.METAL[s.rig.weapon]
	for i in 18:
		var pair=reach(s,.306+i*.01)
		if pair.is_empty():continue
		var point=PackedVector2Array()
		for q in pair:
			for j in 12:point.append(q+Vector2.from_angle(j*PI/6.)*FLAT*radius)
		var hull=Geometry2D.convex_hull(point)
		hull.resize(hull.size()-1)
		if inks.is_empty():
			inks.append(hull)
			continue
		var fill=Geometry2D.merge_polygons(inks[-1],hull)
		if fill.size()==1:inks[-1]=fill[0]
		else:inks.append(hull)
	s.inlays=[]
	for outline in inks:
		var mask=polish(outline)
		var tris=Geometry2D.triangulate_polygon(mask)
		if tris.is_empty():continue
		var line=mask.duplicate()
		line.append(mask[0])
		s.inlays.append({"mask":mask,"line":line,"tris":tris})

func light(s):
	var weight=.57*smoothstep(.0,.2,s.age)*(1.-s.fall)
	a.bounce(s.mirror.p,SIGNAL,226.,weight)
	if s.swing>.113 and s.swing<.626:
		a.bounce(s.tip+LINE,EMBER,169.,weight*.74)

func danger(s):
	var pulse=smoothstep(.421,1.,s.age/s.delay)
	var fade=smoothstep(.09,.386,s.age)*(1.-smoothstep(.325,.465,s.swing))
	if s.dismissed>=.0:fade*=1.-smoothstep(s.dismissed,s.dismissed+.116,s.age)
	if fade>.003:
		var tint=Color(SIGNAL,fade*(.085+.123*pulse))
		var limb=Color(SIGNAL.lerp(EMBER,pulse),fade*(.6+.34*pulse))
		for patch in s.inlays:
			RenderingServer.canvas_item_add_triangle_array(a.paper.get_canvas_item(),
				patch.tris,patch.mask,PackedColorArray([tint]))
			a.paper.draw_polyline(patch.line,Color(WAX,.44*fade),5.,true)
			a.paper.draw_polyline(patch.line,limb,1.7,true)
		var t=smoothstep(.0,s.delay-.052,s.age)
		var axis=s.slot.axis
		var glint=s.slot.start.lerp(s.mark,t)
		a.tells.ground_stamp("salvo",glint-axis*38.*FLAT,axis*76.,axis.orthogonal()*56.,
			Vector2(.0,.5),Color(1.,.85,1.,fade))
		var open=s.delay-s.age
		var call=smoothstep(CLOSE-.041,CLOSE,open)*(1.-smoothstep(OPEN,OPEN+.129,open))
		var radius=27.+(1.-t)*21.
		a.edge_wave(s.mark,radius,Color(EMBER.lerp(HERALD,call),fade*.9),1.6+call*1.65)
		if call>.0:
			for side in [-1,1]:
				var pin=s.mark+axis.orthogonal()*side*radius*FLAT
				a.flare(pin,HERALD,49.,.68,call*(.48 if a.soft_light else .86))
		a.pool(s.mark,SIGNAL,96.,fade*.38)
		a.flare(glint,HERALD,(17.+31.*t)*fade,.74,fade)
	var place=s.mirror.p
	a.pool(place,Color("3c0d29"),100.,s.opacity*.83)
	a.seal("glyph",place,60.+15.*s.formed,s.age*.761,.54*s.opacity)
	a.edge_wave(place,64.-7.*pulse,Color(SIGNAL,.79*s.opacity),1.52)

func shadow(s,surface):
	var frame:PackedInt32Array=s.rig.frames[s.key]
	var size=Vector2(frame[12],frame[13])
	var source=Rect2(Vector2(frame[10],frame[11]),size)
	var target=Rect2(s.mirror.p.round()+Vector2(frame[14],frame[15]),size*3.)
	surface.draw_texture_rect_region(s.rig.shadow[s.key/ACTOR.STRIDE],target,source,Color(1.,1.,1.,.36*s.opacity))

func queue(s,stack):
	if s.opacity>.001:stack.append({"z":s.mirror.p.y,"author":s})
	if s.age<=RISE+.135:stack.append({"z":maxf(s.m.p.y,s.mirror.p.y)+1.,"epistle":s})
	if s.reply>=.0 and not s.returned:stack.append({"z":maxf(s.m.p.y,s.mirror.p.y)+1.,"epistle":s})

func letter(s):
	var send=s.reply>=.0
	var u=clampf((s.age-s.reply)/REPLY if send else s.age/RISE,.0,1.)
	var source=s.catch_at if send else s.m.p-LINE*1.83
	var target=s.m.p-LINE*1.45 if send else s.slot.start-LINE
	var route=posmod(roundi((target-source).angle()*2./PI),4)
	var at=source.lerp(target,u)-Vector2(0,82.*sin(PI*u))
	var opacity=smoothstep(.0,.076,u)*(1.-smoothstep(.813,1.,u))
	var cell=96+route*48+roundi(u*47.)
	var tone=HERALD if send else SIGNAL
	for j in 6:
		var t=maxf(.0,u-(6-j)*.023)
		var p=source.lerp(target,t)-Vector2(0,82.*sin(PI*t))
		a.halo(p,a.AQUA if send else WAX,16.+j*3.6,.083*opacity*j)
		if j%2==1:a.flare(p,tone,13.+j,t*2.,.57*opacity)
	a.halo(at,tone,103.,.37*opacity)
	a.dispatch.ink(cell,at,1.044,opacity,.0,Color.WHITE if send else Color("ff857f"))

func paint(s):
	var p=s.mirror.p
	var eye=p+s.rig.hood(s.key)
	var close=s.dismissed>=.0
	var glimmer=smoothstep(.113,.249,s.swing)*(1.-smoothstep(.334,.457,s.swing))
	var strength=swing_light(s,eye)
	var cloth=s.rig.fabric
	var key=s.rig.frames[s.key]
	var pin=p+Vector2(key[4],key[5])
	var room=smoothstep(20.,73.,pin.distance_to(a.eye_line))
	var tint=Color(1.11,.48,.715,strength*room)
	cloth.show(a,pin,tint,false)
	var params=Color(7.+s.formed,(p.y+4096.)/8192.,s.fall,.953)
	s.rig.book.draw(a,s.key,p,params)
	cloth.show(a,pin,tint,true)
	if not close:
		silk.draw(a,silk.path_front)
		var gain=.59 if a.soft_light else 1.
		var shine=glimmer*gain*(.1+.9*smoothstep(10.,45.,s.tip.distance_to(a.eye_line)))
		a.halo(s.tip,SIGNAL,65.,.63*shine)
		a.flare(s.tip,HERALD,49.,.54+s.age*.33,shine)
	if s.age<.664 or s.fall>.0:
		var u=s.formed if s.age<.664 else 1.-s.fall
		var phase=PI*u
		for i in 13:
			var spin=(i*2.39+u*2.4)
			var q=p+Vector2(cos(spin)*(23.+73.*(1.-u)),sin(spin)*26.-105.*fposmod(i*.725,1.)+14.*u)
			var color=SIGNAL if i%2 else HERALD
			var opacity=sin(phase)*smoothstep(8.,45.,q.distance_to(a.eye_line))
			a.rune("glass",q,Vector2(6.,19.)*sin(phase),spin+1.57,Color(color,opacity))
			if i%3==0:a.flare(q,color,27.,spin,opacity*.69)

func swing_light(s,eye:Vector2):
	a.halo(eye,SIGNAL,103.,.46*s.opacity)
	if s.dismissed<.0:
		silk.layout(a,s.edge,s.rig.weapon,s.band,s.swing,s.mirror.p.y,eye,true,s.opacity)
		if silk.trail_alpha>.0:
			for i in silk.path_colors.size():silk.path_colors[i]*=Color(1.67,.42,.53,1.)
			silk.draw(a,silk.path_behind)
	return smoothstep(.49,.928,s.formed)*(1.-smoothstep(.028,.44,s.fall))

func invite(ui,p:Vector2,r:float):
	var s=a.vows.active
	if s.mirror.connected or a.counter>.0:return
	var time=s.delay-s.age
	var alpha=smoothstep(CLOSE-.048,CLOSE,time)*(1.-smoothstep(OPEN,OPEN+.36,time))
	if alpha<=.001:return
	var fraction=1.-smoothstep(OPEN,OPEN+.36,time)
	var radius=r*(.96+(1.-fraction)*.39)
	var tone=Color(EMBER.lerp(HERALD,fraction),alpha)
	if a.touch:ui.draw_circle(p,radius,tone,false,2.4,true)
	for j in [-1,1]:
		var at=p+Vector2(j*radius,.0)
		ui.glow(at,r*1.41,r*1.47,HERALD,.52*alpha)
		ui.gem(at,r*.134,tone)
