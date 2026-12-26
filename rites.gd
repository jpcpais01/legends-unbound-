extends RefCounted

# When a guardian gives way, the last trace of its light returns to the
# mechanism of that court. After the first burst the clockwork, organ
# manuals and orrery keep moving at their own quiet rates.
const TOTEMS=["reactor","moon","choir","orrery","crown","sanctuary"]
const CHIMES=["unlock","crystal","bellows","alignment","hinge","blossom"]
const MOON=Color("df98ff")
const SPRING=Color("6dffcc")
const HEAT=Color("ff942f")
const SUN=Color("ffd982")
var a
var dates=PackedFloat64Array()
var anchors=[null,null,null,null,null,null]
var waves=[]
var cues=[]

func _init(world):
	a=world
	dates.resize(a.WORLD.SITE_COUNT)
	reset()

func reset():
	waves.clear()
	cues.clear()
	dates.fill(-100.)

func mount(s):
	anchors[TOTEMS.find(s.key)]=s

func since(i:int)->float:
	return a.time-dates[i]

func light(i:int):
	dates[i]=a.time
	if i>=6:return
	var s=anchors[i]
	var p=a.centers[i]
	if s:p=s.lamps[0][0]
	var h=a.HUES[i]
	var start=a.hero-Vector2(0,51)
	for j in range(a.effects.size()-1,-1,-1):
		var f=a.effects[j]
		if f.type!="fall" or f.m.room!=i:continue
		start=f.m.p-Vector2(0,91 if f.m.boss else 46)
		break
	cues.append([a.time+.36,i,p])
	var bend=Vector2(52. if p.x<start.x else -52.,-116.)
	var lead=start.lerp(p,.42)+bend
	var reach=start.lerp(p,.61)+Vector2(-bend.x,34.)
	waves.append({"from":start,"to":p,"lead":lead,"reach":reach,"tone":h,"index":i})

func tick():
	while cues and cues[0][0]<=a.time:
		var job=cues.pop_front()
		a.sound(CHIMES[job[1]],-6.,1.,job[2],3)
	for j in range(waves.size()-1,-1,-1):
		if since(waves[j].index)>1.82:waves.remove_at(j)

func point(w,u):
	var t=smoothstep(.03,.73,u)
	return w.from.bezier_interpolate(w.lead,w.reach,w.to,t)

func bounce():
	for w in waves:
		var u=since(w.index)
		var strength=smoothstep(.0,.21,u)*(1.-smoothstep(.72,1.51,u))
		a.bounce(point(w,u),w.tone,226.,strength*.71)

func traces(view):
	for w in waves:
		var u=since(w.index)
		if u>.97:continue
		var strength=smoothstep(.0,.27,u)*(1.-smoothstep(.71,.97,u))
		var p=point(w,u)
		if not view.grow(350).has_point(p):continue
		var head=a.hero-Vector2(0,59)
		var light=w.tone
		# Three fine silk streamers separate in flight. They meet again
		# at the measured light source, even on an offset courtyard.
		for j in [-1,0,1]:
			var former=p
			for i in range(1,17):
				var t=i/16.
				var q=u-.28*t
				var pos=point(w,q)
				var wobble=sin(clampf(q/.72,0.,1.)*PI)
				pos+=Vector2(cos(q*8.),sin(q*14.))*j*wobble*24.
				var m=1.-t
				var c=strength*m*smoothstep(.02,.15,q)*(.17+.83*smoothstep(29.,79.,pos.distance_to(head)))
				if j==0:
					a.draw_line(former,pos,Color(light,c*.25),6.*m+1.)
					if i%4==0:a.halo(pos,light,37.,c*.72)
				var tone=light.lerp(a.IVORY,.67 if j==0 else .19)
				a.draw_line(former,pos,Color(tone,c),1.+m*(1.71 if j==0 else .46))
				if i%5==1:a.flare(pos,tone,14.+m*11.,q*9.,c)
				former=pos
		a.halo(p,light,65.,strength*.57)
		a.flare(p,a.IVORY,55.,u*4.,strength)

func landmark(s,actors):
	var i=s.room
	var core=s.lamps[0][0]
	var t=since(i)
	var awake=a.illuminated[i]
	var gain=.0
	if a.cleared[i]:
		var alpha=smoothstep(.56,.77,t)
		gain=alpha*(1.-smoothstep(.79,1.58,t))
	var shade=1.
	for pt in actors:
		shade*=1.-.89*a.light_cover(pt,core,Vector2.ONE,46.,98.)
	if a.soft_light:shade*=.58
	gain*=shade
	if gain>.01:
		var color=a.HUES[i]
		var phase=clampf((t-.53)/1.08,.0,1.)
		a.halo(core,color,185.*s.s,gain*.69)
		a.flare(core,a.IVORY,s.s*152.,.19+t*.64,gain)
		for j in 17:
			var theta=j*2.39
			var axis=Vector2(cos(theta),sin(theta))
			var v=1.-(1.-phase)*(1.-phase)
			var pos=core+axis*s.s*v*(84.+sin(j*3.1)*61.)
			var alpha=gain*(.6+.23*cos(j))
			a.draw_line(pos-axis*16.*(1.-v),pos,Color(color,alpha),2.)
			a.flare(pos,a.IVORY,17.,theta,alpha)
	if i==1 and awake>.0:moon(s,core,shade*awake)
	if i==2 and awake>.0:keyboard(s,shade*awake,t)
	if i==3:orrery(s,core,shade)
	if i==5 and awake>.0:petals(s,shade*awake,t)

func moon(s,p,gain):
	for j in 7:
		var r=a.time*.38+j*TAU/7.
		var size=1.+.093*sin(a.time*3.+j*.79)
		var v=Vector2(cos(r),sin(r)+cos(r)*.16)
		var at=p+v*75.*s.s
		var tip=p+v*(94.+7.*size)*s.s
		var across=Vector2(-v.y,v.x)*4.5*s.s
		a.draw_line(at,tip,Color(MOON,gain*.68),2.)
		for signum in [-1,1]:
			var q=at.lerp(tip,.43)+across*signum
			a.draw_line(at,q,Color(SUN,gain*.78))
			a.draw_line(q,tip,Color(a.IVORY,gain*.82))
		a.flare(tip,a.IVORY,18.,r,gain)
		a.halo(tip,MOON,21.,gain*.42)

func keyboard(s,gain,t):
	# A matching pair of keys sinks below each flue. Air and embers
	# leave its upper lip a moment later, from low pipes to high.
	var pulse=fposmod(t-.52,6.1)
	if pulse>1.82:return
	for j in 7:
		var dt=pulse-.13*j
		if dt<.0 or dt>.94:continue
		var strength=gain*smoothstep(.0,.067,dt)*(1.-smoothstep(.14,.67,dt))
		for signum in [-1,1]:
			var dx=5.+j*14.
			var key=s.p+Vector2(signum*dx+1.,-105.-dx*.39)*s.s
			var edge=key+Vector2(7.*signum,-3.)*s.s
			var front=edge+Vector2(9.*signum,9.)*s.s
			a.draw_line(key,edge,Color(a.IVORY,strength),3.)
			a.draw_line(edge,front,Color(HEAT,strength),2.)
			a.halo(key,HEAT,24.*s.s,strength*.89)
			var height=47.+sin(j*.8)*35.+absf(3.-j)*13.
			var vent=s.p+Vector2(1.+signum*(31.+21.*j),height-416.)*s.s
			var vapor=gain*sin(dt/.94*PI)
			a.halo(vent,SUN,45.,vapor*.62)
			var ember=vent+Vector2(8.*cos(11.*dt+j),-102.*dt)*s.s
			a.draw_line(ember,ember+Vector2(0,7.),Color(HEAT,vapor),2.)
			a.flare(ember,SUN,21.,.0,vapor)

func orrery(s,core,gain):
	for i in [1,2]:
		var power=a.illuminated[i]
		if power<=.0:continue
		var d=-1. if i==1 else 1.
		var p=s.lamps[i][0]
		var k=a.time*.62*d+i*PI
		var satellite=core+Vector2(96.*cos(k),64.*sin(k)+37.*cos(k))*s.s
		var color=MOON if i==1 else SUN
		var f=gain*power
		a.halo(p,color,61.*s.s,.79*f)
		a.flare(p,color,49.*s.s,k,f)
		a.halo(satellite,color,44.*s.s,.62*f)
		a.draw_circle(satellite,8.*s.s,Color(a.INK,.93*f))
		a.draw_circle(satellite,6.*s.s,Color(color,.96*f))
		if i==1:a.draw_circle(satellite+Vector2(2.,-2.)*s.s,4.78*s.s,Color("471575",.93*f))
		else:a.flare(satellite,a.IVORY,28.*s.s,k,f)

func petals(s,gain,t):
	for j in 24:
		var u=fposmod(j*.429+t*(.24+.036*sin(j)),1.)
		var h=s.lamps[j%4][0]
		var v=Vector2(44.*cos(j*4.+u*5.3),-155.*u)
		var q=h+v*s.s
		var alpha=sin(PI*u)*gain
		var k=Vector2.from_angle(a.time*2.21+j*.77)
		a.draw_line(q-3.*k,q+3.*k,Color(SPRING,alpha),2.)
		a.halo(q,SPRING,13.,alpha*.45)
		if j%4==0:a.flare(q,a.IVORY,17.,k.angle(),alpha)
