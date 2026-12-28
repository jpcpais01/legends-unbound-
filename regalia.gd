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
var dusk:=.0
var windows=[Vector2.ZERO,Vector2.ZERO]
const BEAT=.53
const LIFT=.548
const AIM=.949
const STUDIO=preload("res://studio.gd")

func mount(s):
	if not s.lamps.is_empty():windows[int(s.flip)]=s.lamps[0][0]

func _init(world):
	a=world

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
			"glass":s.m,"side":path.hand,"leaf":path.leaf})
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
	var axis=Vector3.ZERO
	var across=Vector3.ZERO
	var socket:Vector2
	var point:Vector2

class Wing:
	var side:int
	var start:Vector2
	var center:Vector2
	var spread:float
	var bend:float
	var depth:float
	var fall:float
	var altitude:float
	var turn:float
	var arm:Vector3
	var outer:Vector3
	var down:Vector3
	var across:Vector2
	var front:bool
	var leaves:Array[Quill]=[]
	var windows:Array=[]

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
	h.bend=beat+strain*.31-release*.192-.65*breakage+.14*k*h.turn
	# Keep the pose intrinsic to the bird. Foreshortening, including a
	# near wing crossing the far one, follows from one projection.
	var sweep=.404+h.bend*.14-.121*k*h.turn
	h.outer=flank*cos(sweep)-facing*sin(sweep)
	var normal=-flank*sin(sweep)-facing*cos(sweep)
	h.down=normal*.281-Vector3(0,0,.96)
	h.across=project(h.outer)
	h.depth=h.outer.y
	h.front=h.depth-.56*ray.y>.0
	var lift=-1.24+(.964-h.bend*.64)*h.spread+.94*h.fall
	var arm=(h.outer*cos(lift)+h.down*sin(lift))*(1.16-.46*breakage)*h.spread
	h.arm=arm
	var line=project(arm)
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
	var camber=.51+.12*cos(t*.81)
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
	q.size=Vector2(plane.length(),width)
	q.socket=q.at
	q.point=q.tip
	q.axis=quill
	q.across=(-outer*sin(angle)+down*cos(angle))*width
	return q

func hinges(m):
	if not m.has("plumage"):
		var left=hinge(m,-1)
		var right=hinge(m,1)
		m.plumage=[left,right] if left.depth<right.depth else [right,left]
	return m.plumage


func dim(at:Vector2):
	return .21+.79*smoothstep(29.,87.,at.distance_to(a.hero-Vector2(0,63)))

func lozenges(m):
	# A ribbon of pieces peels off the two rose windows and converges
	# on the wing hinge. The same geometry becomes a lance on release.
	for h in hinges(m):
		h.windows.clear()
		var k=h.side*m.get("sun_window",1 if m.dir.y<=.0 else -1)
		var start=windows[int(k>0)]
		for j in 9:
			var u=(m.mantle-.042*j)/.529
			if u<=.0 or u>=1.:continue
			var b=smoothstep(.0,1.,u)
			var arc=Vector2(k*(17.-4.*j),-54.+26.*sin(j*3.794))
			var at=start.lerp(h.center,b)+arc*sin(PI*b)
			var tangent=h.center-start+arc*PI*cos(PI*b)
			var shine=sin(u*PI)
			if shine<.03:continue
			var high=lerpf(221.,h.altitude,b)-arc.y*shine
			var rise=h.altitude-221.-arc.y*PI*cos(PI*b)
			var pose=a.quiver.axis(joint(tangent,rise),k*(u*7.68+.72*j))
			var size=Vector3(.237,.46,.54)*shine
			var tile=a.quiver.place(a.quiver.PANE,pose.scaled_local(size),at,high,
				a.quiver.BLOOD,shine,.62,u,256.,.12,1.14)
			h.windows.append([at,shine,tangent.angle(),tile])

func fly_in(h):
	for fragment in h.windows:
		var at=fragment[0]
		var shine=fragment[1]
		var angle=fragment[2]
		a.halo(at,GLASS,67.,shine*.63)
		a.rune("missile0",at,Vector2(89.,36.)*shine,angle,
			Color(1.,.85,1.3,shine),Vector2(.94,.5))
		fragment[3].draw(a)
		a.flare(at,PALE,33.,angle*.5,shine)

# Fit the two wheels of blades to the same depth buffer as the King.
# From this point on the positions are measured in world units, without
# the King's 1.09 body scale or the rise of his leap applied twice.
static func joint(p:Vector2,z:float)->Vector3:
	return Vector3(p.x,(p.y+z)/FLAT.y,z)

static func place(data:PackedVector4Array,i:int,x:Vector3,y:Vector3,p:Vector3):
	var across=x.cross(y).normalized()
	var z=across*minf(1.,y.length())
	STUDIO.write(data,i,Basis(x,y,z),p)

func enamel(m)->Array:
	var life=1.-smoothstep(.277,.589,m.get("fallen",.0))
	if life<=.002:return []
	var mounted=[]
	var s=a.vows.active
	var pinned=s and is_same(s.m,m) and s.has("wheel") and not s.wheel
	var offset=m.p-Vector2(0,m.get("aloft",.0))
	var height=m.get("aloft",.0)
	var unit=1./m.harness.scale
	for h in hinges(m):
		var data=PackedVector4Array()
		data.resize(STUDIO.JOINTS*3)
		var root=joint(h.start-offset,m.socket_height-height)*unit
		var point=root+h.arm*PIVOT*unit
		var side=h.side
		var width=h.spread*life*unit
		for j in 8:
			var blade:Quill=h.leaves[j]
			var size=1.
			if pinned and j in POINTS:
				for path in s.paths:
					if path.hand==side and path.leaf==j:
						var t=s.age/path.delay
						if t>=LIFT:size=smoothstep(1.108,1.39,t)
						break
			var u=smoothstep(.035+.016*j,.542,h.fall)
			var line=blade.axis
			var across=blade.across
			var start=joint(blade.at-offset,blade.height-height)
			# The fittings let go in sequence. Tumbling pieces fall on
			# the floor plane instead of stretching down the screen.
			if u>.0:
				start+=line*55.*u+h.outer*31.*u
				start.z=maxf(3.,start.z+42.*u-219.*u*u)
				var tumble=Basis(Vector3.BACK,side*u*(.87+.34*j))*Basis(h.outer,.9*u)
				line=tumble*line
				across=tumble*across
				size*=(1.-.52*u)*life
			blade.socket=offset+project(start)
			blade.point=offset+project(start+line*LEAF*size)
			place(data,j,line*size*unit,across*size*unit,start*unit)
		for j in 6:
			var u=j/5.
			var fill=smoothstep(.382+.061*u,.875+.12*u,m.mantle)
			var turn=-.59+u*1.651-.51*h.bend+.045*sin(a.time*3.1-.29*j)
			var right=h.outer*cos(turn)+h.down*sin(turn)
			var down=-h.outer*sin(turn)+h.down*cos(turn)
			var angle=h.outer.cross(h.down).normalized()
			var pivot=point+unit*(h.outer*(9.-j*4.)+h.down*(.64*j)+angle*(9.+u*2.7))
			var v=smoothstep(.019,.341,h.fall)
			pivot+=(h.outer*(65.-9.*j)*v-Vector3.BACK*81.*v*v)*unit
			var pull=Basis(h.outer,.47*side*v)
			place(data,8+j,pull*right*(1.09-.29*u)*fill*width,pull*down*fill*width,pivot)
		var arm=h.arm.normalized()
		var tangent=h.outer.cross(h.down).normalized().cross(arm)
		place(data,14,h.arm*unit,tangent*width,root)
		var spin=.23*h.bend*side+.27*h.turn-.16*h.fall
		var x=h.outer*cos(spin)+h.down*sin(spin)
		var y=-h.outer*sin(spin)+h.down*cos(spin)
		place(data,15,x*width,y*width,point)
		if side>0:
			var right=Vector3(-m.harness.look.y,m.harness.look.x,.0)
			place(data,16,right*.78*width,Vector3.FORWARD*.78*width,root)
		mounted.append(data)
	return mounted

func wings(m,front:=false):
	# Draw the local glints only. The glass itself has already been
	# depth-tested against the crown, sword, gauntlets and far wing.
	var life=1.-smoothstep(.24,.59,m.get("fallen",.0))
	if life<.01:return
	for h in hinges(m):
		if h.front!=front:continue
		if h.windows:fly_in(h)
		var x=h.spread
		if x<.012:continue
		a.halo(h.center,RED,141.,x*life*(.36+.14*h.bend))
		for j in 8:
			var part:Quill=h.leaves[j]
			var extent=part.socket.distance_to(part.point)/LEAF
			if extent<.047:continue
			var brightness=.5+.5*sin(j*.823-a.time*5.)
			if brightness<.72:continue
			var point=part.point
			var lit=part.socket.lerp(point,.68+.23*brightness)
			var glint=clampf((brightness-.72)/.28,.0,1.)*life*x*smoothstep(.15,.73,extent)*dim(lit)
			a.halo(lit,GLASS,51.,glint*.49)
			a.flare(lit,PALE,29.,(point-part.socket).angle(),glint*.84)
			a.halo(point,RED,44.,glint*.31)
		a.halo(h.center,RED,40.,life*x*.35)
		a.flare(h.center,GLASS,36.,a.time*.96,life*x*.57)

func cast(m):
	# Exact feather and rib silhouettes share the cast of the armor.
	# Let a little transmitted garnet light reach the stone below.
	var clear=1.-smoothstep(.21,.56,m.get("fallen",.0))
	var alpha=(.63+.19*sin(a.time*3.1))*smoothstep(.248,.814,m.mantle)*clear
	if alpha<.01:return
	for h in hinges(m):
		var center=h.center+Vector2(.48,1.31)*h.altitude
		a.pool(center,RED,91.,.083*alpha)

func queue(s,stack:Array):
	if s.wheel:
		var u=(s.age-s.delay)/SWEEP
		var plane=velocity(u)
		for k in 2:
			var ray=spoke(s,k,plane)
			if ray.span<.1:continue
			var blade=ray.from.lerp(ray.to,.76)
			var part={"pane":false,"z":blade.y,"ray":ray,"u":u,"s":s}
			mount_wheel(part)
			stack.append(part)
		return
	for path in s.paths:
		var u=s.age/path.delay
		if u<LIFT or u>=1.:continue
		var part={"pane":true,"z":path.from.y,"path":path,"u":u,"m":s.m}
		break_away(part)
		stack.append(part)

# Until the point lifts out of its socket it is part of the King's
# miniature. Continue that exact transform through the launch arc,
# finishing with the orientation of the first frame of free flight.
func break_away(f):
	var q=a.quiver
	var path=f.path
	var pair=hinges(f.m)
	var h=pair[0] if pair[0].side==path.hand else pair[1]
	var origin=h.leaves[path.leaf]
	var x=smoothstep(LIFT,AIM,f.u)
	var lift=sin(PI*x)
	var point=origin.tip.lerp(path.from-OFFSET,x)+(h.across*31.+Vector2.UP*77.)*lift
	var high=lerpf(origin.end_height,42.,x)+(h.outer.z*31.+77.)*lift
	var root=origin.axis
	var limb=origin.across
	var face=root.cross(limb).normalized()
	var start=Basis(root,limb,face*minf(1.,limb.length()))
	var final=q.glass(path.axis*FLAT,path.hand,.0)
	var spin=Basis(start.orthonormalized().get_rotation_quaternion().slerp(
		final.orthonormalized().get_rotation_quaternion(),x))
	spin=spin.rotated(spin.x,-path.hand*lift*.367)
	spin=spin.scaled_local(start.get_scale().lerp(final.get_scale(),x))
	f.point=point
	f.theta=project(spin.x).angle()
	var alpha=lerpf(1.,dim(point),x)*(1.-.21*sin(PI*x))
	var index=q.SHORT if path.leaf==5 else q.PANE
	f.model=q.place(index,spin,point,high,q.BLOOD,alpha,.18+.34*x,f.u*2.-2.,256.,.32,1.+.16*x)

func paint(f):
	if not f.pane:
		wheel(f)
		return
	var alpha=smoothstep(LIFT,.74,f.u)*dim(f.point)
	a.halo(f.point,RED,91.,alpha*.46)
	f.model.draw(a)
	a.flare(f.point,PALE,33.+24.*f.u,f.theta,alpha*.67)

func mount_wheel(f):
	var q=a.quiver
	var ray=f.ray
	var s=f.s
	var u=f.u
	var charge=smoothstep(.0,.91,s.age/s.delay)
	var alpha=smoothstep(.0,.31,s.age/s.delay)*(1.-smoothstep(1.,1.43,u))
	var edge=smoothstep(-.123,.013,u)*(1.-smoothstep(.97,1.27,u))
	var h=40.+67.*(1.-charge)
	var tip=ray.from.lerp(ray.to,charge)-Vector2(0.,h)
	if charge<.001 or alpha<.01 or ray.span<2.:return
	var width=.56+.47*edge
	var angle=-.64-.37*charge+.32*sin(u*TAU)
	var basis=q.axis(q.vector(ray.axis*FLAT),angle*s.turn)
	var transform=basis.scaled_local(Vector3(ray.span*charge/LEAF,width,width))
	f.model=q.place(q.PANE,transform,tip,h,q.BLOOD,alpha,.65*edge,u,256.,.36,1.23+.32*edge)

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
	if f.has("model"):f.model.draw(a)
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
	m.aim=a.arena.ray(m.dir)
	m.aloft=sin(u*PI)*minf(42.,a.ground_distance(s.start,s.origin)*.26)
	if before<.094 and s.age>=.094:
		a.sound("unfurl",-10.7,.74,m.p)
		a.sparks(m.p,RED,12,.73,Vector2.UP)
	if s.age>=BEAT:
		m.aloft=.0
		a.sound("leather",-8.,.61,m.p)
		a.ring_fx(m.p,RED,112.,.31)
		a.sparks(m.p,GOLD,14,.67,Vector2.UP)
