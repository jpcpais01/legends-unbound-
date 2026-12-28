extends RefCounted

# Suspended and travelling parts of guardian spells are sorted alongside
# the creatures. Floor warnings, pools and cast shadows share the deck mask.
const EMBERS=preload("res://art/embers.png")
const SECTORS=12
const CURVE=9
const ART=preload("res://art/omens.png")
const FLAT=Vector2(1.,.695)
const HEAT=Color("f55036")
const HOT=Color("ffb446")
const SILVER=Color("fff1ba")
const TEAL=Color("74f8eb")
const SCARLET=Color("ff4964")
var fire_points=PackedVector2Array()
var fire_colors=PackedColorArray()
var fire_uv=PackedVector2Array()
var fire_indices=PackedInt32Array()
var cels=[]
var names={}
var a

func _init(world):
	a=world
	fire_points.resize((CURVE+1)*2)
	fire_colors.resize((CURVE+1)*2)
	fire_uv.resize((CURVE+1)*2)
	for j in CURVE:
		var b=j*2
		fire_indices.append_array(PackedInt32Array([b,b+1,b+3,b,b+3,b+2]))
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://art/omens.json"))
	for row in data.cels:
		cels.append([Rect2(row[0],row[1],row[2],row[3]),Rect2(row[4],row[5],row[2],row[3])])
	for key in data.names:names[key]=int(data.names[key][0])

func glyph(key:String,frame:int,p:Vector2,scale:Vector2,hue:Color,theta:=.0,depth:=.0,ground:=false):
	if hue.a<.01:return
	var part=cels[names[key]+frame]
	var src:Rect2=part[0]
	var dest:Rect2=part[1]
	if depth>.0:
		src.size.y-=depth
		dest.size.y-=depth
		if src.size.y<1.:return
	var target=a.paper if ground else a
	target.draw_set_transform(p.round(),theta,scale)
	target.draw_texture_rect_region(ART,dest,src,hue)
	target.draw_set_transform(Vector2.ZERO)

func lane(path,age:float,leaves:bool):
	var charge=clampf(age/path.delay,.0,1.)
	var u=clampf((age-path.delay)/path.length,.0,1.)
	var opacity=smoothstep(.0,.116,age)*(1.-smoothstep(.42,1.,u))
	if opacity<.01:return
	var origin=path.from.lerp(path.to,u)
	var front=origin.lerp(path.to,.13+.84*charge)
	var across=path.side*FLAT*path.width
	var w=path.width*112./48.
	a.tells.ground_stamp("lane",origin,path.axis*path.span*(1.-u),path.side*w,
		Vector2(.0,.5),Color(1.,.89,.9,opacity*(.55+.33*charge)))
	for signum in [-1,1]:
		var brim=across*signum
		a.paper.draw_line(origin+brim,front+brim,Color(SILVER,.77*opacity),1.6)
		a.flare(front+brim,HOT,29.,charge*PI,.76*opacity)
		if leaves:
			for n in 5:
				var pos=origin.lerp(front,n*.206+.11)+brim
				var tangent=path.axis*FLAT
				a.paper.draw_line(pos-tangent*11.-brim*.218,pos,Color(HEAT,opacity),2.6)
				a.paper.draw_line(pos-tangent*9.+brim*.13,pos,Color(HOT,opacity),1.5)
	a.edge_wave(path.to,path.width,Color(SCARLET,.77*opacity),2.)
	a.flare(front,SILVER,39.,.62,.76*opacity)

func danger(s):
	var elapsed=s.age-s.delay
	var progress=clampf(s.age/s.delay,.0,1.)
	match s.room:
		0,3:
			for bud in s.points:
				var u=s.age-bud.delay
				if u<-.057 or u>.478:continue
				var shine=smoothstep(-.057,.011,u)*(1.-smoothstep(.211,.469,u))
				var step=bud.p-bud.base
				a.pool(bud.p,a.INK,66.,shine*.89)
				glyph("wound",1,bud.p,Vector2.ONE*.48,Color(1.13,.91,1.34,.9*shine),.0,.0,true)
				glyph("root",bud.variant%4,bud.base,Vector2(step.length()/62.,.54+.46*shine),
					Color(1.,.88,1.15,shine),step.angle(),.0,true)
			for path in s.paths:
				lane(path,s.age,s.room==0)
				var u=(s.age-path.delay)/path.length
				if u>=1.:continue
				var at=a.vows.position_on(path,s.age)
				if s.room==3:
					a.pool(at,a.INK,73.,.53)
					a.pool(at,TEAL,77.,.245)
				elif u>.0:
					a.pool(at,s.hue,87.,.61)
					a.seal("field",at,path.width,u,.57)
		1:
			for path in s.paths:
				if s.age>path.delay:continue
				var f=s.age/path.delay
				var v=smoothstep(.021,.291,f)
				a.tells.ground_stamp("salvo",path.from,path.axis*path.span,path.side*54.,
					Vector2(.0,.5),Color(1.13,.77,1.08,(.39+.34*f)*v))
				var pointer=path.from.lerp(path.to,.83*pow(f,1.63))
				a.flare(pointer,HOT,26.,f*.75,.74*v)
				a.pool(path.from,s.hue,57.,.36*v)
		2:
			var alpha=1.-smoothstep(.52,.86,elapsed)
			if alpha<.01:return
			var center=s.origin
			if elapsed<.0:
				a.pool(center,HEAT,374.,.17+.19*progress)
				a.seal("glyph",center,a.vows.EYE,.36,.83)
				for k in 12:
					var v=Vector2.from_angle(k*TAU/12.)
					var p=center+v*FLAT*(a.vows.EYE+8.)
					a.tells.ground_stamp("salvo",p,v*211.,Vector2(-v.y,v.x)*36.,Vector2(.0,.5),
						Color(1.,.83,.77,.32+.44*progress))
				a.edge_wave(center,lerpf(a.vows.EXTENT,a.vows.EYE,progress),Color(SILVER,.62),1.6)
			else:
				var r=a.vows.wave(elapsed)
				a.edge_wave(center,r,Color(HEAT,.28*alpha),a.vows.HEAT*2.)
				a.edge_wave(center,r,Color(SILVER,.88*alpha),2.5)
				a.edge_wave(center,r+a.vows.HEAT,Color(HOT,.66*alpha),2.)
				a.edge_wave(center,r-a.vows.HEAT,Color(HEAT,.91*alpha),2.)
				for i in 16:
					var at=center+Vector2.from_angle(TAU*i/16.)*r*FLAT
					a.pool(at,HEAT,86.,.42*alpha)
			a.edge_wave(center,a.vows.EXTENT,Color(SCARLET,.72*alpha),2.)
			a.edge_wave(center,a.vows.EYE,Color(HOT,.81*alpha),2.)
		4:
			for b in s.points:
				if s.age>b.delay:
					var contact=s.age-b.delay
					var gain=1.-smoothstep(.12,.684,contact)
					var w=b.radius*.0181*(.76+.24*smoothstep(.0,.07,contact))
					a.pool(b.p,SCARLET,w*105.,gain*.47)
					glyph("wound",0,b.p,Vector2.ONE*w,Color(1.31,1.23,1.17,gain),.0,.0,true)
					continue
				var v=clampf((s.age-.22*(b.delay-s.delay))/(b.delay-.22*(b.delay-s.delay)),.0,1.)
				a.warn_ground(b.p,b.radius,v,true)
				a.pool(b.p,a.INK,56.+22.*v,.98)
				a.flare(b.p,HOT,39.,v*.34,.91*v)

func light(s):
	var dt=s.age-s.delay
	var strength=sin(PI*s.age/s.end)
	a.bounce(s.origin,s.hue,223.,strength*.28)
	match s.room:
		0,3:
			for path in s.paths:
				var p=a.vows.position_on(path,s.age)
				a.bounce(p,s.hue,152.,.32*strength)
		1:
			for path in s.paths:
				if s.age<path.delay:a.bounce(path.from,s.hue,98.,.31*strength)
		2:
			if dt>=.0:
				var r=a.vows.wave(dt)
				for j in 8:
					var p=s.origin+Vector2.from_angle(j*TAU/8.)*FLAT*r
					a.bounce(p,HOT,178.,.49*strength)
		4:
			for blade in s.points:
				var k=absf(s.age-blade.delay)
				a.bounce(blade.p,s.hue,186.,.52*(1.-smoothstep(.0,.37,k)))

func queue(s,stack:Array):
	var age=s.age
	var dt=age-s.delay
	match s.room:
		0:
			for bud in s.points:
				var u=age-bud.delay
				if u<-.043 or u>.478:continue
				stack.append({"omen":0,"z":bud.p.y,"p":bud.p,"u":u,"n":bud.variant})
		1:
			for path in s.paths:
				var u=age/path.delay
				if u>1.:continue
				var loom={"omen":1,"z":path.from.y,"p":path.from,"u":u,"path":path}
				lift(loom)
				stack.append(loom)
		2:
			if dt<.0 or dt>.979:return
			var r=a.vows.wave(dt)
			for i in SECTORS:
				var p=s.origin+Vector2.from_angle((i+.5)*TAU/SECTORS)*r*FLAT
				stack.append({"omen":2,"z":p.y,"p":s.origin,"u":dt,"n":i})
		3:
			for path in s.paths:
				var u=(age-path.delay)/path.length
				if u>1.31:continue
				var p=a.vows.position_on(path,age)
				stack.append({"omen":3,"z":p.y,"p":p,"u":u,"path":path})
		4:
			for b in s.points:
				var u=age-b.delay
				if u<-.907 or u>.68:continue
				var lean=clampf((b.p-s.mark).x/179.,-1.,1.)
				var sword={"omen":4,"z":b.p.y,"p":b.p,"u":u,"n":b.variant,"lean":lean}
				suspend(sword)
				stack.append(sword)

func lift(f):
	var q=a.quiver
	var path=f.path
	var turning=smoothstep(.0,.55,f.u)
	var shine=smoothstep(.0,.32,f.u)
	var high=42.+64.*sin(turning*PI)
	var at=f.p-Vector2(0,high)+path.side*FLAT*24.*float(path.index)*(1.-turning)
	var tilt=path.index*.68*(1.-turning)
	var basis=q.turn(tilt)*q.loom(path.axis*FLAT,path.index,.0)
	var spin=Basis(basis.x,sin(turning*PI)*.91)*basis
	f.point=at
	f.angle=q.project(basis.x).angle()
	f.model=q.place(q.LOOM,spin.scaled_local(Vector3.ONE*(.45+.55*shine)),at,high,
		q.VIOLET,shine,.4,f.u*1.57,256.,.24,1.12)

func paint(f):
	var p:Vector2=f.p
	var u=f.u
	# Keep the danger clearly outlined without hiding the sword hand
	# or the centre of a dodge under the solid blade of a foreground omen.
	var near=absf(p.x-a.hero.x)
	var cover=1.-.68*(1.-smoothstep(29.,73.,near))*smoothstep(-2.,26.,p.y-a.hero.y)*(1.-smoothstep(143.,219.,p.y-a.hero.y))
	match f.omen:
		0:
			var progress=smoothstep(-.043,.121,u)
			var life=1.-smoothstep(.18,.478,u)
			var grow=(1.26-.26*smoothstep(.102,.216,u))*progress
			var width=.84+.175*sin(f.n)
			var twist=.23*sin(f.n*2.311)*(1.-progress)
			var scale=Vector2(width,.25+.75*grow*life)
			a.halo(p-Vector2(0,21.*grow),Color("b723da"),52.,(.16+.51*grow)*life*progress)
			var petal=p+Vector2(16.*sin(4.1*f.n+u*31.),-8.-81.*sin(5.*u))
			a.flare(petal,Color("ffc4ff"),21.,u*4.,.91*life*progress)
			glyph("thorn",f.n,p,scale,Color(1.16,1.04,1.21,progress*life*cover),twist)
			a.flare(p-Vector2(0,39.*grow),Color("fd80ff"),31.,twist,.72*life*progress)
		1:
			var shine=smoothstep(.0,.32,u)
			a.halo(f.point,Color("d250ff"),53.,.47*shine)
			f.model.brush.a=shine*cover
			f.model.draw(a)
			a.flare(f.point,SILVER,31.,f.angle,u)
		2:fire_arc(p,u,f.n)
		3:
			var path=f.path
			var plane=path.axis*FLAT
			var t=clampf(u,.0,1.)
			var rise=1.-smoothstep(-.93,.132,u)+smoothstep(.89,1.31,u)
			var tail=1.-smoothstep(.977,1.31,u)
			var at=p-Vector2(0,31.+71.*rise+3.*sin(u*8.))
			var life=smoothstep(-1.48,-.57,u)*tail*cover
			var beat=posmod(floori(36.*u),12)
			var id="kite%d"%path.cel
			if u>0.:
				var slip=at-plane*(31.+sin(t*PI)*18.)
				for j in [-1,1]:
					var start=at-plane*21.+path.side*FLAT*24.*j
					var end=start-plane*(69.+44.*sin(PI*t))
					var knee=start.lerp(end,.48)+Vector2(0,sin(u*12.+j)*9.)
					var light=Color(TEAL,.75*life*smoothstep(.0,.21,u))
					a.draw_line(start,knee,light,2.4)
					a.draw_line(knee,end,Color(light,light.a*.57),1.4)
					a.flare(end,TEAL,20.,plane.angle(),light.a*.9)
				a.rune("missile4",slip,Vector2(137,58),plane.angle(),Color(1.,1.,1.,.61*life),Vector2(.84,.5))
			a.halo(at,TEAL,97.,.44*life)
			glyph(id,beat,at,Vector2.ONE*1.04,Color(1.25,1.43,1.43,life))
			a.flare(at+plane*15.,TEAL,24.,.346,.64*life)
		4:verdict(f)

func suspend(f):
	# A sliver of red joins each tip to its place on the floor. The
	# blade tilts in, strikes and sinks through that same spot.
	var p:Vector2=f.p
	var u=f.u
	var lead=1.-smoothstep(-.233,.0,u)
	var fade=smoothstep(-.88,-.559,u)*(1.-smoothstep(.324,.601,u))
	if fade<.01:return
	var high=(124.+sin(u*8.+f.n)*7.)*lead
	var mass=1. if f.n==0 else .78
	var lean=f.lean*(.132+.086*sin(8.*u))*lead
	var depth=(21.*smoothstep(-.025,.045,u)+159.*smoothstep(.246,.547,u))
	# The guard turns on the long axis as the steel falls point first.
	# Hold that axis and the cutting plane constant once it is planted.
	var q=a.quiver
	var point=Vector3(-sin(lean),.0,-cos(lean))
	var cross=Vector3(cos(lean),.0,-sin(lean))
	var turn=f.lean*.42+lead*(.97+f.n*.67)+.25*sin(f.n*2.35)
	cross=cross.rotated(point,turn)
	var direction=Basis(point,cross,point.cross(cross))
	var origin=p-q.project(point)*(high-depth*mass)
	var hilt=origin-q.project(point)*112.*mass
	var center=hilt.lerp(origin,.37)
	var slope=clampf((p.y-a.hero.y)*.038,.0,1.)
	var obstruction=1.-smoothstep(24.,73.,absf(center.x-a.hero.x))
	obstruction*=1.-smoothstep(63.,154.,absf(center.y-a.hero.y+59.))
	var cover=1.-.81*obstruction*slope
	var m=a.vows.active.m
	var head:Rect2=m.get("head_box",Rect2())
	if head.has_area():
		var d=m.p+head.get_center()-center
		cover*=1.-.62*(1.-smoothstep(27.,81.,absf(d.x)))*(1.-smoothstep(34.,122.,absf(d.y)))
	var gain=fade*cover
	var glow=1.-smoothstep(.0,.36,absf(u))
	var rigid=direction.scaled_local(Vector3.ONE*mass)
	f.center=center
	f.tip=origin
	f.hilt=hilt
	f.depth=depth
	f.high=high
	f.gain=gain
	f.glow=glow
	f.tilt=lean
	f.model=q.place(q.VERDICT+f.n,rigid,origin,(high-depth*mass)*cos(lean),
		q.GOLD if f.n==2 else q.BLOOD,gain,.25+.75*glow,u*.64,256.,.45,1.08+.31*glow)

func verdict(f):
	if not f.has("model"):return
	var p=f.p
	var origin=f.tip
	var u=f.u
	var glow=f.glow
	var gain=f.gain
	if f.high>.0:
		a.draw_line(p,origin,Color("d33151",.82*gain),3.)
		a.draw_line(p,origin,Color("ffc375",.91*gain),1.)
		a.flare(origin,Color("fff0ba"),34.+23.*glow,u*.76,.87*gain)
	if glow>.0:
		a.rune("ray",p,Vector2(79.,286.),f.tilt,Color(SCARLET,.76*glow*gain),Vector2(.5,1.))
	a.halo(f.center.min(Vector2(INF,p.y)),Color("81132c"),88.,gain*.86)
	f.model.draw(a)
	if f.depth<105.:
		a.halo(f.hilt,Color("ff6a42"),51.,.51*gain)
		a.flare(f.hilt,SILVER,29.+11.*glow,u*1.41,.84*gain)
	a.flare(p,SILVER,81.+44.*glow,.03,pow(glow,6.)*gain)
	if u>.0 and u<.44:
		a.threads(p,Color("ff7768"),u,38.,92.,8,gain*.91)


func fire_arc(center:Vector2,t:float,sector:int):
	# A sector can be sorted in front of one enemy and behind another.
	# Share positions at the seams. The flame front stays on the marked
	# ring while the crest leans out into the air.
	var strength=smoothstep(.0,.051,t)*(1.-smoothstep(.765,.979,t))
	if strength<.005:return
	var r=a.vows.wave(t)
	var frame=t*28.
	var v=floorf(fposmod(frame,21.))
	var c=Color(fposmod(frame,1.),1.,1.,strength)
	var size=clampf(sqrt(r*.0049),.77,1.12)
	for i in CURVE+1:
		var u=(sector*CURVE+i)/float(SECTORS*CURVE)
		var heading=Vector2.from_angle(u*TAU)*FLAT
		var point=center+heading*r
		var edge=a.snap_floor(point).distance_squared_to(point)
		var fade=1.-smoothstep(27.,620.,edge)
		var near=point-a.hero
		if near.y>.0:
			fade*=.51+.49*smoothstep(29.,74.,absf(near.x)+near.y*.59)
		var scale=size*(.87+.28*strength+.061*sin(t*9.+u*TAU*7.))
		c.a=fade*strength
		fire_points[i*2]=point+(heading*11.-Vector2(0,69.))*scale
		fire_points[i*2+1]=point+Vector2(0,13.)*scale
		fire_colors[i*2]=c
		fire_colors[i*2+1]=c
		fire_uv[i*2]=Vector2(u,(v+.005)/21.)
		fire_uv[i*2+1]=Vector2(u,(v+.995)/21.)
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),fire_indices,fire_points,fire_colors,fire_uv,
		PackedInt32Array(),PackedFloat32Array(),EMBERS.get_rid())
