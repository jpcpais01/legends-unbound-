extends RefCounted

# The chapel windows answer the King. The wings supply four detachable
# blades and, on his next call, the opposed beams of the turning crown.
const FLAT=Vector2(1.,.695)
const DIRECT=Vector2(1.,1./.695)
const RED=Color("ff425f")
const GLASS=Color("ff7691")
const GOLD=Color("ffb454")
const PALE=Color("fff0b0")
const ICE=Color("94fffc")
const HEAT=Color("ff603a")
const OFFSET=Vector2(0,42)
const POINTS=[2,5]
const FIRE=482.
const TURN=2.48
const SWEEP=.938
const RIM=332.
const CORE=89.
const WIDTH=18.
const PIVOT=95.
const LEAF=132.
var a
var art
var dusk:=.0
var windows=[Vector2.ZERO,Vector2.ZERO]
const BEAT=.53

func mount(s):
	if not s.lamps.is_empty():windows[int(s.flip)]=s.lamps[0][0]

func _init(world,book):
	a=world
	art=book

func begin(s,wheel:bool):
	s.wheel=wheel
	s.name="Crownwheel" if wheel else "Glassfall"
	s.hue=Color("ff934d") if wheel else Color("ff5177")
	s.power=roundf(a.arena.power(s.m)*(1.13 if wheel else .91))
	if wheel:
		s.end=s.delay+SWEEP+.411
		s.turn=1. if s.m.vowed%4==3 else -1.
		s.start=s.aim.rotated(-s.turn*TURN*.419)
		# Short strokes instead of a translucent blanket over the whole
		# floor. Cache their actual endpoints against the pillars.
		for k in 2:
			var segments=[]
			for i in 23:segments.append(spoke(s,k,i/22.))
			s.paths.append(segments)
	else:
		s.start=s.origin
		s.initial=s.aim
		s.origin=retreat(s)
		s.m.landing=s.origin
		s.aim=((s.mark-s.origin)*DIRECT).normalized()
		if s.aim==Vector2.ZERO:s.aim=s.initial
		var side=Vector2(-s.aim.y,s.aim.x)
		for hand in [-1,1]:
			for i in 2:
				var lane=side*hand
				var left=76.+i*72.
				var lead=-33.+i*58.
				var from=a.vows.fence(4,s.origin,(lane*left+s.aim*lead)*FLAT,1.)
				var end=s.mark+lane*(.0 if i==0 else 116.)*FLAT
				var d=((end-from)*DIRECT).normalized()
				if d==Vector2.ZERO:d=s.aim
				var span=clampf(a.ground_distance(from,end)+149.,245.,531.)
				var to=a.vows.fence(4,from,d*FLAT,span)
				if a.ground_distance(from,to)<64. or (i==0 and not a.visible_line(from,end)):
					# At an outer wall keep one clear central lane. A
					# blade must never be able to shoot through a plinth.
					if i==1:continue
					from=s.origin
					to=a.vows.fence(4,from,s.aim*FLAT,span)
					if a.ground_distance(from,to)<34.:continue
				var t=s.delay+.122*i+(.062 if hand>0 else .0)
				var path=a.vows.line(from,to,29.,t,.0)
				path.leaf=POINTS[i]
				path.hand=hand
				path.rank=i
				s.paths.append(path)
	a.mix.warning(s.m)
	if wheel:a.sound("bellows",-12.,.9,s.origin,2)
	else:a.sound("panes",-6.4,1.,s.start,2)

func spoke(s,k:int,u:float):
	var axis=s.start.rotated(k*PI+u*TURN*s.turn)
	var end=a.vows.fence(4,s.origin,axis*FLAT,RIM)
	var span=a.ground_distance(s.origin,end)
	var start=s.origin+axis*FLAT*minf(span,CORE)
	return {"from":start,"to":end,"span":maxf(.0,span-CORE),"axis":axis}

func velocity(u:float)->float:
	var x=clampf(u,.0,1.)
	return x*.422+.578*x*x*(3.-2.*x)

func sweep(s,before:float):
	if s.dealt or before>s.delay+SWEEP:return
	var start=velocity((before-s.delay)/SWEEP)
	var end=velocity((s.age-s.delay)/SWEEP)
	# Subdivide rotation along the outer track. The motion between two
	# samples is smaller than the width even with a long simulation slice.
	var count=maxi(1,ceili((end-start)*TURN*RIM/(WIDTH*.67)))
	for k in 2:
		for i in count+1:
			var ray=spoke(s,k,lerpf(start,end,i/float(count)))
			if ray.span<.01:continue
			var was=a.dodged
			if a.arena.crosses(ray.from,ray.to,WIDTH):
				a.vows.damage(s.origin)
				return
			if not was and a.dodged:
				s.dealt=true
				return

func tick(s,before:float):
	if not s.wheel and before<=BEAT:launch(s,before)
	if s.age<s.delay:return
	if not s.released:
		s.released=true
		if s.wheel:a.sound("spin",-5.1,1.,s.origin,2)
		a.shake=maxf(a.shake,3.8 if s.wheel else 2.4)
	if s.wheel:
		sweep(s,before)
		return
	for path in s.paths:
		if before>=path.delay or s.age<path.delay:continue
		var point=path.from
		var d=path.axis*FLAT
		a.shots.append({"p":point,"v":d*FIRE,"len":path.span/FIRE,"age":.0,
			"foe":true,"id":1,"ink":0,"damage":s.power,"source":point-OFFSET,
			"glass":s.m})
		a.sparks(point-OFFSET,GLASS,4,.63,d)
		a.sound("splinter",-10.8,.96+.086*path.rank,point,2)

func light(s):
	var u=s.age/s.delay
	var brightness=smoothstep(.04,.44,u)*(1.-smoothstep(s.delay,s.end,s.age))
	a.bounce(s.origin,s.hue,266.,brightness*.34)
	if s.wheel:
		var step=velocity((s.age-s.delay)/SWEEP)
		for k in 2:
			var ray=spoke(s,k,step)
			var p=ray.from.lerp(ray.to,.76)
			a.bounce(p,GOLD,189.,brightness*.53)
	else:
		for r in s.paths:
			if s.age<r.delay:a.bounce(r.from,GLASS,121.,brightness*.34)

func fan_warning(s):
	for r in s.paths:
		var u=s.age/r.delay
		var opacity=smoothstep(.33,.51,u)*(1.-smoothstep(.96,1.06,u))
		if opacity<.012:continue
		a.tells.ground_stamp("lane",r.from,r.axis*r.span,r.side*67.66667,
			Vector2(.0,.5),Color(1.13,.77,1.19,opacity*(.34+.42*u)))
		var front=r.from.lerp(r.to,smoothstep(.22,1.,u))
		a.paper.draw_line(r.from,front,Color(GLASS,.85*opacity),1.6)
		for side in [-1,1]:
			var p=front+r.side*FLAT*29.*side
			a.flare(p,PALE,26.,u*2.,.81*opacity)
		a.pool(r.from,RED,61.,opacity*.62)
		a.edge_wave(r.from,24.,Color(GLASS,opacity),2.)

func wheel_warning(s):
	var u=s.age/s.delay
	var t=(s.age-s.delay)/SWEEP
	var phase=velocity(t)
	var alpha=smoothstep(.0,.21,u)*(1.-smoothstep(.91,1.29,t))
	if alpha<.007:return
	var trail=smoothstep(.15,1.,u)
	for k in 2:
		var spans=s.paths[k]
		var last=spans[0]
		for i in range(1,spans.size()):
			var r=spans[i]
			var progress=i/22.
			if progress>=phase and minf(r.span,last.span)>3.:
				var strength=alpha*(.29+.54*(1.-smoothstep(.0,.43,progress-phase)))
				if progress<phase+.021:strength=alpha
				var near=r.from-r.axis*WIDTH*FLAT
				var far=r.to
				var d=last.axis*WIDTH*FLAT
				a.paper.draw_line(near,last.from-d,Color(HEAT,strength),2.1)
				if absf(r.span-last.span)<88.:
					a.paper.draw_line(far,last.to,Color(RED,strength),3.)
					if i%2==0:
						var p=r.to-r.axis*16.*FLAT
						a.paper.draw_line(p,last.to-last.axis*8.*FLAT,Color(PALE,strength),2.)
						a.paper.draw_line(p,last.to-last.axis*24.*FLAT,Color(GOLD,strength),2.)
			last=r
		var ray=spoke(s,k,phase)
		if ray.span<.1:continue
		var hot=1. if t>=.0 else .21+.57*trail
		var side=Vector2(-ray.axis.y,ray.axis.x)
		var gain=alpha*hot
		var p=ray.from
		var q=ray.to
		a.tells.ground_stamp("lane",p,ray.axis*ray.span,side*WIDTH*112./48.,
			Vector2(.0,.5),Color(1.3,1.1,.92,gain))
		for width in [13.,5.,1.4]:
			var tint=Color(PALE,gain) if width<2. else Color(HEAT,gain*.32)
			a.paper.draw_line(p,q,tint,width)
		a.pool(q,GOLD,84.,gain*.45)
	a.edge_wave(s.origin,CORE-WIDTH,Color(ICE,.36*alpha),1.7)

func danger(s):
	if s.wheel:wheel_warning(s)
	else:fan_warning(s)

# A pair of swept wings on the King's back. Each panel of glass
# has one set of joints in the court. Project those same joints for
# painting, the shadows on the paving and the start of Glassfall.
class Quill:
	var at:Vector2
	var tip:Vector2
	var height:float
	var end_height:float
	var angle:float
	var size:Vector2
	var cell:int

class Wing:
	var side:int
	var start:Vector2
	var center:Vector2
	var angle:float
	var reach:float
	var spread:float
	var bend:float
	var depth:float
	var fall:float
	var altitude:float
	var turn:float
	var outer:Vector3
	var down:Vector3
	var across:Vector2
	var forward:Vector2
	var reverse:bool
	var front:bool
	var leaves:Array[Quill]=[]

static func project(p:Vector3)->Vector2:
	return Vector2(p.x,p.y*.695-p.z)

func swivel(m,dt:float):
	# A damped yaw around the clasp. The intent locks instantly for hit
	# tests. The much heavier glass catches up over the next few steps.
	var goal=(m.dir*DIRECT).angle()
	var yaw=m.get("wing_yaw",goal)
	var omega=m.get("wing_speed",.0)
	var offset=angle_difference(goal,yaw)
	var decay=exp(-24.*dt)
	var v=omega+24.*offset
	var delta=(offset+v*dt)*decay-offset
	m.wing_speed=clampf((omega-24.*v*dt)*decay,-13.,13.)
	m.wing_yaw=wrapf(yaw+clampf(delta,-13.*dt,13.*dt),-PI,PI)
	m.erase("plumage")

func hinge(m,k:int)->Wing:
	var h=Wing.new()
	h.side=k
	var ray=Vector2.from_angle(m.wing_yaw) if m.has("wing_yaw") else (m.dir*DIRECT).normalized()
	if ray==Vector2.ZERO:ray=Vector2.DOWN
	h.turn=clampf(m.get("wing_speed",.0)/13.,-1.,1.)
	var facing=Vector3(ray.x,ray.y,.0)
	var flank=Vector3(-ray.y,ray.x,.0)*k
	h.start=m.p+m.get("socket_back",Vector2(0,-123))
	h.spread=smoothstep(.204,.698,m.mantle)
	var u=m.phase
	var strain=smoothstep(.04,.44,u)*(1.-smoothstep(.48,.796,u))
	var release=smoothstep(.447,.62,u)*(1.-smoothstep(.633,.982,u))
	var breakage=smoothstep(.0,.38,m.broken)
	var beat=sin(a.time*3.1+k*.11)*(.062+.04*m.speed)
	h.fall=m.get("fallen",.0)
	h.bend=beat+strain*.31-release*.192-.65*breakage+.07*k*ray.x+.14*k*h.turn
	# Both spars sweep behind the king. At a side view their wrists
	# pass on opposite sides of the shoulder, one higher than the other.
	var sweep=.214+.425*absf(ray.x)+h.bend*.14-.121*k*h.turn
	h.outer=flank*cos(sweep)-facing*sin(sweep)
	var normal=-flank*sin(sweep)-facing*cos(sweep)
	h.down=normal*.281-Vector3(0,0,.96)
	h.across=project(h.outer)
	h.forward=project(h.down)
	h.depth=h.outer.y
	h.front=h.depth-.56*ray.y>.0
	h.reverse=h.across.cross(h.forward)<.0
	var lift=-1.24+(.981-.109*h.depth-h.bend*.64)*h.spread+.94*h.fall
	var arm=(h.outer*cos(lift)+h.down*sin(lift))*(1.16-.46*breakage)*h.spread
	var line=project(arm)
	h.angle=line.angle()
	h.reach=line.length()
	h.center=h.start+line*PIVOT
	h.altitude=m.get("socket_height",123.)+arm.z*PIVOT
	for j in 8:h.leaves.append(leaf(m,h,arm,j))
	return h

func leaf(m,h:Wing,arm:Vector3,j:int)->Quill:
	var u=j/7.
	var t=a.time*3.1+(.224*h.side-.32*j)
	var gliding=sin(t)*(.029+.023*u)+.014*cos(t*.62+u)
	var bend=h.bend*(.86+.25*sin(u*PI))
	var step=smoothstep(.262+j*.034,.821+j*.022,m.mantle)
	var span=-.69+u*1.878+.028*sin(PI*u*2.)
	var angle=lerpf(-1.16,span+gliding-.67*bend,step)
	var size=1.24-.51*u+.136*sin(u*PI)+.021*sin(t*1.14)
	if j==0 or j==5:size+=.084
	var q=Quill.new()
	var joint=arm*(12.-5.*j)
	q.at=h.center+project(joint)
	q.height=h.altitude+joint.z
	# Camber along the wrist keeps the primaries moving relative to the
	# coverts, including when a fan is viewed almost edge on.
	var camber=.141+.859*smoothstep(.27,.907,absf(h.depth))
	var cant=h.side*(.155-.39*u+(.091-.2*u+.47*sin(u*PI))*camber+.097*h.bend+.037*sin(t+.43))-.135*h.turn
	var outer=h.outer.rotated(Vector3.BACK,cant)
	var down=h.down.rotated(Vector3.BACK,cant).rotated(outer,h.side*(.29-.62*u)*camber)
	var quill=(outer*cos(angle)+down*sin(angle))*size*step
	if quill.z<.0:quill*=clampf((q.height-3.)/(-quill.z*LEAF),.0,1.)
	var plane=project(quill)
	q.end_height=q.height+quill.z*LEAF
	q.tip=q.at+plane*LEAF
	q.angle=plane.angle()
	var width=step*(1.01+.045*cos(t*1.12))
	var surface=project(outer).cross(project(down))
	q.size=Vector2(plane.length(),width*(.29+.71*minf(1.,absf(surface))))
	q.cell=mini(4,floori(j*.66))+(5 if surface<.0 else 0)
	return q

func hinges(m):
	if not m.has("plumage"):
		var left=hinge(m,-1)
		var right=hinge(m,1)
		m.plumage=[left,right] if left.depth<right.depth else [right,left]
	return m.plumage


func dim(at:Vector2):
	return .21+.79*smoothstep(29.,87.,at.distance_to(a.hero-Vector2(0,63)))

func fly_in(m,k:int,end:Vector2):
	# A ribbon of pieces peels off the two rose windows and converges
	# on the wing hinge. Each star spark has a different arc and clock.
	var start=windows[int(k>0)]
	for j in 9:
		var u=(m.mantle-.042*j)/.529
		if u<=.0 or u>=1.:continue
		var b=smoothstep(.0,1.,u)
		var arc=Vector2(k*(17.-4.*j),-54.+26.*sin(j*3.794))
		var at=start.lerp(end,b)+arc*sin(PI*b)
		var tangent=end-start+arc*PI*cos(PI*b)
		var angle=tangent.angle()
		var shine=sin(u*PI)
		a.halo(at,GLASS,67.,shine*.63)
		a.rune("missile0",at,Vector2(89.,36.)*shine,angle,
			Color(1.,.85,1.3,shine),Vector2(.94,.5))
		art.glyph("pane",0,at,Vector2(.43,.67)*shine,Color(1.37,1.07,1.15,shine),angle)
		a.flare(at,PALE,33.,u*4.,shine)

func wings(m,front:=false):
	var s=a.vows.active
	var pinned=s and is_same(s.m,m) and s.has("wheel") and not s.wheel
	var life=1.-smoothstep(.24,.59,m.get("fallen",.0))
	if life<.01:return
	for h in hinges(m):
		if h.front!=front:continue
		var k=h.side
		var reverse=h.reverse
		var x=h.spread
		var center=h.center
		if m.mantle<.894:fly_in(m,k*m.get("sun_window",1 if m.dir.y<=.0 else -1),center)
		if x<.012:continue
		a.halo(center,RED,141.,x*life*(.45+.16*h.bend))
		var pigment=Color(.944,.937,1.044,life)
		if h.depth<-.26:pigment*=Color(.81,.8,.93,1.)
		var cool=smoothstep(.0,.31,m.broken)
		pigment=Color(pigment.lerp(Color(.82,.83,1.13),cool),life)
		if m.p.y>=a.hero.y and absf(m.p.x-a.hero.x)<358.:pigment.r+=6.
		var yields=a.tells.sheltered and h.fall==.0
		var feathers=pigment
		if yields:pigment.g+=6.
		for j in range(7,-1,-1):
			var part=h.leaves[j]
			var sc=part.size
			if sc.x<.047:continue
			var at=part.at
			var angle=part.angle
			var shape=part.cell
			if pinned and j in POINTS:
				for r in s.paths:
					if r.hand!=k or r.leaf!=j:continue
					var t=s.age/r.delay
					sc*=1.-smoothstep(.34,.54,t)*(1.-smoothstep(1.108,1.39,t))
				if sc.x<.04:continue
			# When the crown falls, light scatters along the existing
			# blade angles and the broken panes tumble under their weight.
			var u=smoothstep(.035+.016*j,.542,h.fall)
			if u>.0:
				at+=Vector2.from_angle(angle)*u*85.+h.across*27.*u+Vector2.DOWN*135.*u*u
				angle+=k*u*(.87+.34*j)
				sc*=1.-.52*u
			var tip=at+Vector2.from_angle(angle)*LEAF*sc.x
			var brightness=.5+.5*sin(j*.823-a.time*5.)
			var c=feathers*Color(1.,.854+.227*brightness,.912+.154*brightness,dim(at.lerp(tip,.68)))
			if yields:c.g+=6.
			art.glyph("plume",shape,at,sc,c,angle)
			if brightness>.72:
				var glint=clampf((brightness-.72)/.28,.0,1.)*life*x*smoothstep(.15,.73,sc.x)
				var lit=at.lerp(tip,.68+.23*brightness)
				a.halo(lit,GLASS,51.,glint*.49)
				a.flare(lit,PALE,29.,angle,glint*.84)
			if brightness>.76 or u>.0:
				a.halo(tip,RED,44.,life*x*(brightness-.51+u)*smoothstep(.21,.61,sc.x)*.79)
		for j in range(5,-1,-1):
			var u=j/5.
			var fill=smoothstep(.382+.061*u,.875+.12*u,m.mantle)
			if fill<.02:continue
			var turn=-.59+u*1.651-.51*h.bend+.045*sin(a.time*3.1-.29*j)
			var joint=center+h.across*(9.-j*4.)+h.forward*(.64*j)
			var v=smoothstep(.019,.341,h.fall)
			joint+=h.across*(65.-9.*j)*v+Vector2(0,81.*v*v)
			turn+=v*(1.12-.211*j)
			var axis=h.across*cos(turn)+h.forward*sin(turn)
			var size=Vector2((1.09-.29*u)*axis.length(),.93-.29*absf(h.depth))*fill
			art.glyph("covert",j%3+(3 if reverse else 0),joint,size,pigment,axis.angle())
		art.glyph("strut",int(reverse),h.start,Vector2(h.reach,x),pigment,h.angle)
		art.glyph("rose",int(reverse),center,Vector2(1.-.39*absf(h.depth),1.)*x,pigment,h.bend*k*.273)
		a.halo(center,RED,40.,life*x*.35)
		a.flare(center,GLASS,36.,a.time*.96,life*x*.57)

	if front and m.mantle>.21:
		var h=hinges(m)[1]
		if not h.front:return
		var yaw=m.get("wing_yaw",(m.dir*DIRECT).angle())
		var breadth=clampf(-sin(yaw)*1.25+.07,.0,1.)
		if breadth<.04:return
		var color=Color(1.13,1.04,1.06,life)
		if m.p.y>=a.hero.y and absf(m.p.x-a.hero.x)<358.:color.r+=6.
		if a.tells.sheltered and not m.has("fallen"):color.g+=6.
		var size=Vector2(.86*breadth,.87)*h.spread
		art.glyph("rose",0,h.start,size,color,.076*sin(a.time*3.1))
		a.flare(h.start,GLASS,31.,a.time*.96,life*h.spread*breadth*.64)

func cast(m):
	# Broken panes and light pass through the tracery. The same painter
	# that clips the actors' shadows to the court masks these penumbrae.
	var alpha=(.63+.19*sin(a.time*3.1))*smoothstep(.248,.814,m.mantle)
	if alpha<.01:return
	for h in hinges(m):
		var center=h.center+Vector2(.48,1.31)*h.altitude
		var shade=Color(.071,.036,.13,.33*alpha)
		for blade in h.leaves:
			var start=blade.at+Vector2(.48,1.31)*blade.height
			var end=blade.tip+Vector2(.48,1.31)*blade.end_height
			var ray=end-start
			var g=start+ray*.5
			a.paper.draw_set_transform(g,ray.angle(),Vector2.ONE)
			var r=ray.length()*.81
			a.paper.draw_texture_rect(a.SOFT,Rect2(-r,-21.,2.*r,42.),false,shade)
		a.paper.draw_set_transform(Vector2.ZERO)
		a.pool(center,RED,91.,.083*alpha)

func queue(s,stack:Array):
	if s.wheel:
		var u=(s.age-s.delay)/SWEEP
		var plane=velocity(u)
		for k in 2:
			var ray=spoke(s,k,plane)
			if ray.span<.1:continue
			var blade=ray.from.lerp(ray.to,.76)
			stack.append({"pane":false,"z":blade.y,"ray":ray,"u":u,"s":s})
		return
	for path in s.paths:
		var u=s.age/path.delay
		if u<.342 or u>=1.:continue
		stack.append({"pane":true,"z":path.from.y,"path":path,"u":u,"m":s.m})

func paint(f):
	if not f.pane:
		wheel(f)
		return
	var path=f.path
	var pair=hinges(f.m)
	var h=pair[0] if pair[0].side==path.hand else pair[1]
	var origin=h.leaves[path.leaf]
	var ray=path.axis*FLAT
	var u=f.u
	var x=smoothstep(.372,.931,u)
	var lift=sin(PI*x)
	var start=origin.at.lerp(origin.tip,.72)
	var point=start.lerp(path.from-OFFSET,x)+(h.across*31.+Vector2.UP*77.)*lift
	var scale=smoothstep(.342,.54,u)
	var alpha=scale*dim(point)
	var theta=lerp_angle(origin.angle,ray.angle(),x)-path.hand*lift*.367
	a.halo(point,RED,91.,alpha*.46)
	a.flare(point,PALE,33.+24.*x,theta,alpha*.67)
	art.glyph("pane",0,point,Vector2.ONE*.91*scale,Color(1.37,1.14,1.08,alpha),theta)

func wheel(f):
	var ray=f.ray
	var s=f.s
	var u=f.u
	var charge=smoothstep(.0,.91,s.age/s.delay)
	var alpha=smoothstep(.0,.31,s.age/s.delay)*(1.-smoothstep(1.,1.43,u))
	var edge=smoothstep(-.123,.013,u)*(1.-smoothstep(.97,1.27,u))
	var width=ray.span/RIM
	var axis=(ray.axis*FLAT).normalized()
	var along=ray.from.distance_to(ray.to)
	if along<5. or alpha<.01:return
	var high=Vector2(0,40.+67.*(1.-charge))
	var p=ray.from-high
	var tip=p+axis*along*charge
	var angle=axis.angle()
	# The cutting edge has a point, a split spine and a thin glowing
	# contact on the stone. Both stop at the very same piece of scenery.
	var gain=alpha*(.23+.72*edge)
	if edge>.01:
		var near=Vector2.ZERO
		var far=Vector2.ZERO
		for i in 7:
			var phase=velocity(u-.017*(6-i))
			var trailing=spoke(s,0 if ray.axis.dot(s.start.rotated(TURN*s.turn*phase))>.0 else 1,phase)
			var head=trailing.to-high
			var tail=trailing.from-high
			if i>0 and near.distance_squared_to(tail)>.01 and far.distance_squared_to(head)<76.*76.:
				var c=Color(HEAT,i*.037*edge)
				a.draw_colored_polygon(PackedVector2Array([near,tail,head,far]),c)
				a.draw_line(far,head,Color(GOLD,c.a*3.),2.)
			near=tail
			far=head
	a.rune("missile0",tip,Vector2(along*1.14*charge,93.*width),angle,
		Color(1.04,1.,1.,gain),Vector2(.92,.5))
	var extent=Vector2(along*charge/LEAF,.53+.4*edge)
	art.glyph("plume",2,p,extent,Color(1.27+.54*edge,1.01,1.03,alpha*.91),angle)
	a.flare(p,GOLD,37.,a.time,alpha)
	a.halo(tip,RED,101.,gain*.83)
	a.flare(tip,PALE,61.,u,alpha)

func retreat(s)->Vector2:
	# The first downbeat draws him out of melee if the room permits.
	# Prefer a diagonal toward the mosaic. Avoid shooting from behind
	# a brazier, crossing through a player, or backing into an alcove.
	var q=s.origin
	var away=-s.aim
	var center=a.centers[4]
	var best=-INF
	var choice=q
	for i in [3,-3,4,-4,2,-2,5,-5,1,-1,0]:
		var dir=away.rotated(i*PI/8.)
		var p=a.vows.fence(4,q,dir*FLAT,222.)
		var travel=a.ground_distance(q,p)
		if travel<56. or not a.visible_line(p,s.mark):continue
		var closest=Geometry2D.get_closest_point_to_segment(a.hero*DIRECT,q*DIRECT,p*DIRECT)
		if closest.distance_squared_to(a.hero*DIRECT)<minf(84.*84.,((q-a.hero)*DIRECT).length_squared()-.01):continue
		var d=a.ground_distance(a.hero,p)
		if d<147.:continue
		var score=-absf(d-261.)-.42*a.ground_distance(center,p)+travel*.39
		if p.y<a.hero.y-118.:score-=(a.hero.y-p.y-118.)*.86
		if score>best:
			best=score
			choice=p
	return choice

func launch(s,before:float):
	var u=smoothstep(.058,BEAT,s.age)
	var m=s.m
	m.p=s.start.lerp(s.origin,u)
	m.dir=(s.initial.rotated(s.initial.angle_to(s.aim)*u)*FLAT).normalized()
	m.aim=a.arena.facing(m.dir)
	m.aloft=sin(u*PI)*minf(42.,a.ground_distance(s.start,s.origin)*.26)
	if before<.094 and s.age>=.094:
		a.sound("unfurl",-10.7,.74,m.p)
		a.sparks(m.p,RED,12,.73,Vector2.UP)
	if s.age>=BEAT:
		m.aloft=.0
		a.sound("leather",-8.,.61,m.p)
		a.ring_fx(m.p,RED,112.,.31)
		a.sparks(m.p,GOLD,14,.67,Vector2.UP)
