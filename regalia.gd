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
				path.hand=hand if side.x>=.0 else -hand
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

# The hinge is attached to the same point as the back of the mantle.
# Its yaw and projection follow the King's hips, while the longer feathers
# trail the wrist. The hinge remains legible even when viewed end on.
func hinge(m,k:int):
	var start=m.p+m.get("socket_back",Vector2(0,-123))
	var age=m.mantle
	var spread=smoothstep(.204,.698,age)
	var u=m.phase
	var strain=smoothstep(.04,.44,u)*(1.-smoothstep(.48,.796,u))
	var release=smoothstep(.447,.62,u)*(1.-smoothstep(.633,.982,u))
	var breakage=smoothstep(.0,.38,m.broken)
	var beat=sin(a.time*3.1+k*.11)*(.062+.04*m.speed)
	var fall=m.get("fallen",.0)
	var bend=beat+strain*.31-release*.192-.65*breakage+.07*k*m.dir.x
	var f=k*m.dir.x
	var travel=-1.23+(.852+.123*f-bend*.72)*spread+.98*fall
	var angle=travel if k>0 else PI-travel
	var ratio=.966-.151*absf(f)-.084*f
	var span=ratio*spread*(1.218-.56*breakage)
	var center=start+Vector2.from_angle(angle)*PIVOT*span
	return [start,center,angle,span,spread,bend,f,fall]

func leaf(m,h:Array,k:int,j:int):
	var u=j/7.
	var t=a.time*3.1+(.224*k-.32*j)
	# Motion travels outward along the spar. The first vane leads,
	# and the short lower vanes tuck together on the return stroke.
	var gliding=sin(t)*(.029+.023*u)+.014*cos(t*.62+u)
	var bend=h[5]*(.86+.25*sin(u*PI))
	var step=smoothstep(.262+j*.034,.821+j*.022,m.mantle)
	var span=-.69+u*1.878+.028*sin(PI*u*2.)
	var angle=lerpf(-1.16,span+gliding-.67*bend,step)
	var size=1.24-.51*u+.136*sin(u*PI)+.021*sin(t*1.14)
	if j==0 or j==5:size+=.084
	var reach=size*(1.-absf(h[6])*.133-.11*h[6])*step
	var cant=angle if k>0 else PI-angle
	var at=h[1]+Vector2.from_angle(h[2])*(12.-5.*j)
	var width=step*(1.01+.045*cos(t*1.12))
	var cell=mini(4,floori(j*.66))+(0 if k>0 else 5)
	return [at,cant,Vector2(reach,width),cell]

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

func wings(m):
	var s=a.vows.active
	var pinned=s and is_same(s.m,m) and s.has("wheel") and not s.wheel
	var life=1.-smoothstep(.24,.59,m.get("fallen",.0))
	if life<.01:return
	for k in [-1,1]:
		var h=hinge(m,k)
		var x=h[4]
		var center=h[1]
		if m.mantle<.894:fly_in(m,k,center)
		if x<.012:continue
		a.halo(center,RED,141.,x*life*(.45+.16*h[5]))
		var pigment=Color(.944,.937,1.044,life)
		if h[6]>.0:pigment*=Color(.89,.82,.86,1.)
		var cool=smoothstep(.0,.31,m.broken)
		pigment=Color(pigment.lerp(Color(.82,.83,1.13),cool),life)
		if m.p.y>=a.hero.y and absf(m.p.x-a.hero.x)<358.:pigment.r+=6.
		for j in range(7,-1,-1):
			var part=leaf(m,h,k,j)
			var sc=part[2]
			if sc.x<.047:continue
			var at=part[0]
			var angle=part[1]
			var shape=part[3]
			if pinned and j in POINTS:
				for r in s.paths:
					if r.hand!=k or r.leaf!=j:continue
					var t=s.age/r.delay
					sc*=1.-smoothstep(.34,.54,t)*(1.-smoothstep(1.108,1.39,t))
				if sc.x<.04:continue
			# When the crown falls, light scatters along the existing
			# blade angles and the broken panes tumble under their weight.
			var u=smoothstep(.035+.016*j,.542,h[7])
			if u>.0:
				at+=Vector2.from_angle(angle)*u*85.+Vector2(k*27.*u,135.*u*u)
				angle+=k*u*(.87+.34*j)
				sc*=1.-.52*u
			var tip=at+Vector2.from_angle(angle)*LEAF*sc.x
			var brightness=.5+.5*sin(j*.823-a.time*5.)
			var c=pigment*Color(1.,.854+.227*brightness,.912+.154*brightness,dim(at.lerp(tip,.68)))
			art.glyph("plume",shape,at,sc,c,angle)
			if brightness>.72:
				var glint=clampf((brightness-.72)/.28,.0,1.)*life*x
				var lit=at.lerp(tip,.68+.23*brightness)
				a.halo(lit,GLASS,51.,glint*.49)
				a.flare(lit,PALE,29.,angle,glint*.84)
			if brightness>.76 or u>.0:
				a.halo(tip,RED,44.,life*x*(brightness-.47+u))
		for j in range(5,-1,-1):
			var u=j/5.
			var fill=smoothstep(.382+.061*u,.875+.12*u,m.mantle)
			if fill<.02:continue
			var turn=-.59+u*1.651-.51*h[5]+.045*sin(a.time*3.1-.29*j)
			var joint=center+Vector2(k*(9.-j*4.),.64*j)
			var size=Vector2(1.09-.29*u,.93)*fill
			var v=smoothstep(.019,.341,h[7])
			joint+=Vector2(k*(65.-9.*j)*v,81.*v*v)
			turn+=v*(1.12-.211*j)
			art.glyph("covert",j%3+(3 if k<0 else 0),joint,size,pigment,turn if k>0 else PI-turn)
		art.glyph("strut",int(k<0),h[0],Vector2(h[3],x),pigment,h[2])
		art.glyph("rose",int(k<0),center,Vector2.ONE*x,pigment,h[5]*k*.273)
		a.halo(center,RED,40.,life*x*.35)
		a.flare(center,GLASS,36.,a.time*.96,life*x*.57)

func cast(m):
	# Broken panes and light pass through the tracery. The same painter
	# that clips the actors' shadows to the court masks these penumbrae.
	var alpha=(.63+.19*sin(a.time*3.1))*smoothstep(.248,.814,m.mantle)
	if alpha<.01:return
	for k in [-1,1]:
		var h=hinge(m,k)
		var upper=m.p.y-h[1].y
		var center=h[1]+Vector2(.48,1.31)*upper
		var shade=Color(.071,.036,.13,.33*alpha)
		for j in 8:
			var blade=leaf(m,h,k,j)
			var q=blade[0]+Vector2.from_angle(blade[1])*LEAF*blade[2].x
			var ray=q+Vector2(.48,1.31)*(m.p.y-q.y)-center
			var g=center+ray*.5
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
	var h=hinge(f.m,path.hand)
	var origin=leaf(f.m,h,path.hand,path.leaf)
	var ray=path.axis*FLAT
	var u=f.u
	var x=smoothstep(.372,.931,u)
	var lift=sin(PI*x)
	var start=origin[0]+Vector2.from_angle(origin[1])*LEAF*.72*origin[2].x
	var point=start.lerp(path.from-OFFSET,x)+Vector2(path.hand*31.,-77.)*lift
	var scale=smoothstep(.342,.54,u)
	var alpha=scale*dim(point)
	var theta=lerp_angle(origin[1],ray.angle(),x)-path.hand*lift*.367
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
