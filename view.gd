extends "res://game.gd"
const PAVING=preload("res://art/paving.png")
const VOID=preload("res://art/sea.png")
const HAZE=preload("res://art/vapor.png")
const SOFT=preload("res://art/bloom.png")
const FLARE=preload("res://art/lightning.png")
const BODY=preload("res://fonts/barlowcondensed.ttf")
const SERIF=preload("res://fonts/cinzel.ttf")
const UI=preload("res://interface.gd")
var painter=preload("res://hero.gd").new()
var bestiary=preload("res://beasts.gd").new()
var scenery=[]
var visible_scenery=[]
var glimmers=[]
var timbers={}
var focus=Vector2.ZERO
var plates=[]
var indices=PackedInt32Array()
const GLOWS={"reactor":[-37,-132,"ffbf56",118],"amber":[0,-61,"ffac40",83],"purple":[0,-48,"e14bff",74],"mint":[0,-25,"1affe0",71],"gate":[0,-104,"d467ff",152],"shroom":[0,-127,"ff8953",111],"cap":[10,-84,"ffc54d",78],"lamp":[0,-100,"6bfdef",70]}
func _ready():
	prepare()
	for q in range(0,68,2):
		indices.append_array(PackedInt32Array([q,q+1,q+2,q+2,q+1,q+3]))
	var front=CanvasLayer.new()
	add_child(front)
	overlay=UI.new()
	overlay.a=self
	front.add_child(overlay)
	hud=overlay.dock
	for k in ["roots","shroom","reactor","mint","purple","gate","pillar","amber","cap","lamp"]:
		timbers[k]=load("res://art/decor_"+k+".png")
	dress()
	get_viewport().size_changed.connect(resized)
	resized()
func resized():
	bounds=get_viewport_rect().size
	center=bounds*.5
func prop(key,p,s=1.,flip=false):
	var tex=timbers[key]
	var size=tex.get_size()*s
	scenery.append({"z":p.y,"key":key,"p":p,"size":size,"flip":flip,"tex":tex,"s":s,"rect":Rect2(p-Vector2(size.x/2,size.y),size)})
func cluster(i,x,y,name,s=1.,rev=false):
	var p=centers[i]+Vector2(x,y)
	var side=-1 if rev else 1
	prop(name,p,s,rev)
	if name in ["reactor","pillar","shroom"]:
		prop("roots",p+Vector2(-11*side,18)*s,s*.55,rev)
	if name=="reactor":
		prop("mint",p+Vector2(88*side,12)*s,s,rev)
		prop("purple",p+Vector2(-94*side,17)*s,s*.69,rev)
	if name=="shroom":
		prop("purple",p+Vector2(47*side,13)*s,s*.66,rev)
		prop("mint",p+Vector2(-32*side,25)*s,s*.67,rev)
	if name=="gate":
		for signum in [-1,1]:
			prop("purple",p+Vector2(112*signum,8)*s,.75*s,rev)
			prop("mint",p+Vector2(147*signum,2)*s,.74*s,rev)
func dress():
	# First island: the two bridges frame the star engine and the garden.
	cluster(0,338,-25,"reactor",1.0)
	cluster(0,481,13,"pillar",1.35)
	cluster(0,539,16,"lamp",.92)
	cluster(0,-487,-7,"shroom",1.16)
	cluster(0,-400,-51,"cap",.92)
	cluster(0,-466,48,"mint",1.)
	cluster(0,-183,-177,"pillar",1.23)
	cluster(0,-122,-201,"purple",1.02)
	cluster(0,-47,-224,"mint",1.16)
	cluster(0,36,-220,"cap",1.02)
	cluster(0,145,-196,"purple",.81)
	cluster(0,-493,-236,"gate",1.07)
	cluster(0,-391,-265,"shroom",.86)
	cluster(0,-609,-211,"cap",1.15)
	cluster(0,-547,240,"shroom",1.26)
	cluster(0,-427,269,"cap",.89,true)
	cluster(0,-246,147,"purple",.83)
	cluster(0,-170,206,"mint",.93)
	cluster(0,96,238,"pillar",.68,true)
	cluster(0,176,208,"cap",1.05,true)
	cluster(0,264,172,"mint",.82)
	cluster(0,416,88,"cap",.85)
	# Far courts have their own skyline, repeated colors and landmarks.
	for i in [1,2,3,4,5]:
		var radius=ISLES[i].z
		var palette=["","purple","amber","mint","purple","shroom"][i]
		for side in [-1,1]:
			var x=radius*1.65*side
			cluster(i,x,8,"pillar" if i in [2,3,4] else "shroom",1.12,side>0)
			cluster(i,x*.91,-28,palette,.93,side>0)
			cluster(i,x*.84,48,"cap" if i%2==0 else "mint",.86,side<0)
			cluster(i,x*.33,-radius*.55,"lamp" if i!=5 else "cap",.82,side<0)
			cluster(i,x*.25,radius*.72,palette,.71,side<0)
			cluster(i,x*.37,radius*.59,"mint",.84)
			cluster(i,x*.51,-radius*.39,"cap" if i in [1,5] else "pillar",.87)
			if i==4:
				cluster(i,x*.55,-radius*.40,"reactor",1.2,side>0)
				cluster(i,x*.27,-radius*.66,"pillar",1.58)
				cluster(i,x*.71,radius*.23,"lamp",.98)
		cluster(i,0,-radius*.683,["","gate","reactor","pillar","gate","shroom"][i],1.33 if i!=4 else 1.58)
		if i==3:
			cluster(i,86,-202,"amber")
			cluster(i,-90,-202,"purple")
		if i==5:
			cluster(i,-207,59,"cap")
			cluster(i,270,56,"shroom",.86)
	for i in ROADS.size():
		if i==0: continue
		var p=plane(ROADS[i].get_center())
		for j in [-1,1]:
			var side=Vector2(j*84,j*(42 if i!=3 else -42))
			prop("lamp" if i in [1,4] else "purple",p+side,.82)
	var r=RandomNumberGenerator.new()
	r.seed=9412
	for i in 182:
		glimmers.append(Vector3(r.randf(),r.randf(),r.randf()))
func _process(dt):
	click_lock=maxf(0.,click_lock-dt)
	var remain=minf(.086,dt)
	while remain>.00001:
		var step=minf(remain,1./60.)
		play_tick(step)
		remain-=step
	focus=camera
	if not calm and shake>0: focus+=Vector2(sin(time*164.),cos(time*215.))*shake
	position=(center-focus).round()
	queue_redraw()
	overlay.queue_redraw()

func halo(p,c,r,gain=.45):
	draw_texture_rect(SOFT,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,Color(c,gain))
func pool(p,c,r,gain=.45):
	var size=Vector2(r,r*.43)
	draw_texture_rect(SOFT,Rect2(p-size,size*2.),false,Color(c,gain))
func flare(p,c,r,angle=0.,gain=1.):
	draw_set_transform(p,angle)
	draw_texture_rect(FLARE,Rect2(-r,-r,2*r,2*r),false,Color(c,gain))
	draw_set_transform(Vector2.ZERO)
func txt(p,s,size,c,font=BODY):
	var x=p.x-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	var at=Vector2(x,p.y).round()
	draw_string_outline(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color("090718e8"))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func backdrop():
	var p=focus*.074
	var offset=(focus-center-Vector2(fposmod(p.x,VOID.get_width()),fposmod(p.y,VOID.get_height()))).round()
	var tex=VOID.get_size()
	for i in range(-1,ceili(bounds.x/tex.x)+1):
		for j in range(-1,ceili(bounds.y/tex.y)+1):
			var corner=offset+Vector2(i,j)*tex
			if Rect2(corner,tex).intersects(Rect2(focus-center,bounds)):
				draw_texture(VOID,corner)
	for i in 14:
		var u=fposmod(i*.6673+time*.008,1.)
		var corner=focus+Vector2(u*bounds.x*1.62-center.x*1.62,(fposmod(i*.381,1.)-.5)*bounds.y*1.4+sin(time*.36+i)*78)
		draw_texture_rect(HAZE,Rect2(corner-Vector2(301,151),Vector2(602,302)),false,Color(.42,.52,.67,.22*sin(u*PI)))
	for i in range(0,126):
		var g=glimmers[i]
		var point=focus-center+Vector2(fposmod(g.x*bounds.x-focus.x*.19,bounds.x),fposmod(g.y*bounds.y-focus.y*.19,bounds.y))
		var v=.55+.45*sin(i+time*2.7)
		draw_rect(Rect2(point,Vector2.ONE*1.56),Color(.76,.83,1.,v))
		if i%14==0: flare(point,AQUA,10.,0.,v*.8)

func set_piece(s):
	var opacity=1.
	var p=s.p
	for actor in visible_scenery:
		if actor.y>=p.y or not s.rect.has_point(actor-Vector2(0,57)): continue
		var f=(actor-Vector2(0,56)-s.rect.position)/s.size
		var d=minf(minf(f.x,1.-f.x),minf(f.y,1.-f.y))
		opacity=minf(opacity,1.-smoothstep(.0,.11,d)*.78)
	var tilt=0.
	if s.key in ["cap","shroom"]: tilt=.019*sin(time*1.75+p.x)
	draw_set_transform(p.round(),tilt,Vector2(-s.s if s.flip else s.s,s.s))
	var tint=Color(.80,.80,.89,opacity)
	if s.key=="gate" and p.y< -1500 and not cleared[4]: tint=Color(.42,.46,.54,opacity)
	if s.key=="roots": tint=Color(.82,.83,.72,opacity)
	if s.key=="gate" and p.y< -1500 and cleared[4]: halo(Vector2(0,-94),AQUA,133,.48*opacity)
	draw_texture(s.tex,Vector2(-s.tex.get_width()*.5,-s.tex.get_height()),tint)
	draw_set_transform(Vector2.ZERO)
	if not GLOWS.has(s.key): return
	var spec=GLOWS[s.key]
	var lamp=p+Vector2(spec[0]*(-1 if s.flip else 1),spec[1])*s.s
	var c=Color(spec[2])
	var v=.82+.17*sin(p.x*3.+time*2.18)
	halo(lamp,c,spec[3]*s.s,opacity*.49*v)
	if s.key in ["lamp","reactor","mint"]:
		flare(lamp,c,39*s.s,time*.35,v*opacity*.79)
	if s.key=="reactor":
		halo(p-Vector2(0,248*s.s),GOLD,168*s.s,opacity*.18*v)
		flare(p+Vector2(87,-295)*s.s,IVORY,56.,time*.33,v*.7)
	if s.key=="gate":
		for pair in [Vector2(-89,-122),Vector2(71,-86)]: halo(p+pair*s.s,AQUA,55.*s.s,.47)
	if s.key in ["reactor","gate","shroom","purple","mint"]:
		for n in 9:
			var u=fposmod(n*.618+time*(.21+.047*(n%3)),1.)
			var pt=lamp+Vector2(sin(4.7*n+p.x)+.16*cos(u*6.+n),.43-u)*spec[3]*.71
			halo(pt,c,9.,sin(u*PI)*opacity*.58)
			draw_rect(Rect2(pt.round(),Vector2(2,3)),Color(c,sin(u*PI)*opacity))

func pickup_view(item):
	var age=item.t
	var p=item.p
	var col=[MAUVE,RED,AQUA][item.k]
	var lift=maxf(0.,sin(minf(age/.51,1.)*PI))*63.
	var at=p-Vector2(0,20.+lift+4.*sin(item.phase+time*3.1))
	pool(p,col,56.,.47)
	halo(at,col,46,.65)
	flare(at,col,41,time*.5)
	var size=1.+.11*sin(item.phase+time*4.)
	draw_set_transform(at,0.,Vector2(size,1.))
	if item.k==1:
		draw_circle(Vector2.ZERO,9,Color("301334"))
		draw_circle(Vector2.ZERO,7,Color("e4265b"))
		draw_rect(Rect2(-4,-13,8,7),Color("ad6746"))
		draw_rect(Rect2(-3,-8,6,6),Color("ffb098"))
		draw_circle(Vector2(-3,-2),2,IVORY)
	else:
		var corners=PackedVector2Array([Vector2(0,-17),Vector2(9,1),Vector2(0,16),Vector2(-9,1)])
		draw_colored_polygon(corners,INK)
		for j in 4:
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO,corners[j]*.79,corners[(j+1)%4]*.79]),[IVORY,col,col.darkened(.56),col.lightened(.13)][j])
	draw_set_transform(Vector2.ZERO)
	var key=["Ruin Shard","Flask","Star Lotus"][item.k]
	if age>.46 and (item.k==2 or p.distance_to(hero)>170.):
		var q=at-Vector2(0,42)
		for j in plates.size():
			var overlap=false
			for r in plates:
				if absf(q.x-r.x)<111 and absf(q.y-r.y)<31:
					q.y=r.y-31
					overlap=true
					break
			if not overlap: break
		plates.append(q)
		draw_rect(Rect2(q-Vector2(54,14),Vector2(108,28)),Color("100c1dc9"))
		draw_line(q-Vector2(59,14),q+Vector2(59,-14),Color(col,.58))
		txt(q+Vector2(0,6),key,19,col)

func strokes(origin,turn,side,flip,tip,fade,head,tail):
	# A line of light grows from a hairline behind the blade to the cutting edge.
	var trim=[.01,.22,.07,.29,.12,.02,.22,.08]
	var spectrum=["6636df","c453ff","ff7138","ffdc95","f5ffff","44edff","5177ff","52dcff"]
	var size=[122.,119.,112.,108.,102.,94.,85.,132.]
	var width=[15.,7.,6.,5.,8.,5.,4.,2.]
	for row in 8:
		var path=PackedVector2Array()
		var colors=PackedColorArray()
		var hue=Color(spectrum[row])
		var prev=Vector2.ZERO
		for j in 35:
			var u=j/34.
			var progress=lerpf(trim[row],1.,u)
			var angle=turn+lerpf(tail,head,progress)*side
			var radial=Vector2(cos(angle)*flip,sin(angle)*.58)
			var radius=size[row]*(1.14 if combo==2 else 1.)*(.76+.24*progress)
			var at=origin+radial*radius
			at=at.lerp(tip,pow(progress,7.)*(1.-smoothstep(.39,.55,swing)))
			var normal=(at-prev).orthogonal().normalized() if j else radial
			var d=normal*width[row]*(.03+smoothstep(.0,.66,u))*smoothstep(-.04,.21,1.-u)
			var color=Color(hue,fade*pow(u,.48)*(.40 if row in [0,6] else .92))
			path.append(at+d)
			path.append(at-d)
			colors.append(color)
			colors.append(color)
			if row==5 and j%4==0: halo(at,AQUA,42,fade*.23)
			if row in [2,7] and j%5==1:
				var speck=at+radial*(sin(j*3.73+row)*19.)
				draw_line(speck,speck+normal.orthogonal()*6.,color,2.)
			prev=at
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,path,colors)
func ribbon():
	if swing<.14 or swing>.82: return
	var fade=(1.-smoothstep(.48,.82,swing))*smoothstep(.14,.28,swing)
	var mirror=-1. if face.x<0 else 1.
	var dir=atan2(face.y*1.44,absf(face.x))
	var signum=1. if combo==0 else -1.
	var origin=hero-Vector2(0,45)
	var head=clampf((swing-.38)*9.1,-1.69,1.62)
	var tail=maxf(-2.6,head-2.88*(1.-smoothstep(.44,.82,swing)))
	var point=painter.tip(face,swing,combo)+hero
	strokes(origin,dir,signum,mirror,point,fade,head,tail)
	flare(point,IVORY,73.,time*3.,fade)
	halo(point,AQUA,48.,fade*.55)

func telegraph(m):
	var u=m.phase/.62
	if u<0 or u>=1: return
	var p=m.target
	if m.pattern==3:
		for q in m.thorns:
			pool(q,RED,86.,.55*u)
			draw_arc(q,57.,0,TAU,36,Color(RED,.89),2.1,true)
			draw_arc(q,57.*u,0,TAU,36,Color(GOLD,.73),2.1,true)
			for i in 5:
				var off=Vector2.from_angle(i*TAU/5+u*.44)*57.
				draw_line(q+off,q+off*.74,RED,2.)
	elif m.pattern==1:
		var start=m.p-Vector2(0,41)
		var radius=2 if m.boss else 0
		for i in range(-radius,radius+1):
			draw_line(start,start+m.dir.rotated(i*.235)*327,Color(RED,.36+.33*u),2.)
		halo(start,RED,61.,u)
	else:
		var r=blast_radius(m)
		draw_circle(p,r,Color(RED,.11+.07*u))
		draw_arc(p,r,0,TAU,48,Color(RED,.76),1.6,true)
		draw_arc(p,r*sqrt(u),0,TAU,48,Color(GOLD,.96),2.,true)
func effect(f):
	var u=f.t/f.len
	var v=1.-u
	match f.type:
		"thorn":
			var height=smoothstep(.0,.13,u)*(1.-smoothstep(.48,1.,u))
			var tex=timbers.purple
			draw_set_transform(f.p,0.,Vector2(.86,maxf(height,.01)))
			draw_texture(tex,Vector2(-tex.get_width()*.5,-tex.get_height()),Color(1.8,.71,.83,height))
			draw_set_transform(Vector2.ZERO)
			halo(f.p-Vector2(0,32*height),RED,91.,.55*v)
		"spark":
			draw_line(f.p-f.v*.037,f.p,Color(f.c,v),maxf(1.,f.val*v),true)
			halo(f.p,f.c,10.,.52*v)
		"flash":
			halo(f.p,f.c,108.*f.val,v*.69)
			flare(f.p,IVORY,103.*f.val,.5+u*.36,v)
			flare(f.p,GOLD,58.*f.val,-.33,v)
		"ring":
			var radius=f.val*(1.-v*v*v)
			pool(f.p,f.c,radius*1.5,v*.28)
			for j in 3:
				draw_arc(f.p,radius*(1.-.025*j),0,TAU,62,Color(f.c,v*(.8-.2*j)),2.+v*2.,true)
			for j in 16:
				var radial=Vector2.from_angle(j*PI/8.)
				draw_line(f.p+radial*radius*.79,f.p+radial*radius,Color(f.c,.74*v),2.)
		"text": txt(f.p,f.val,26 if f.val.begins_with("CRIT") else 23,Color(f.c,minf(1.,v*3.)))
		"echo":
			var q=f.p-Vector2(0,48)
			halo(q,MAUVE,68.,.46*v)
			draw_line(q-f.dir*56,q,Color(AQUA,v*.7),v*7.)
func _draw():
	if not overlay: return
	backdrop()
	draw_texture(PAVING,Vector2(-1664,-2048),Color(.93,.975,.97))
	var view=Rect2(focus-center,bounds)
	var stack=[]
	visible_scenery=[hero]
	for prop_data in scenery:
		if not view.grow(85).intersects(prop_data.rect): continue
		stack.append(prop_data)
		var shade=prop_data.size.x*.53
		var base=prop_data.p-Vector2(0,prop_data.size.y*.058)
		pool(base+Vector2(10,4),Color("030415"),shade*1.13,.81)
		pool(base,INK,shade*.68,.87)
		if GLOWS.has(prop_data.key):
			var hue=Color(GLOWS[prop_data.key][2])
			pool(base,hue,maxf(98.,shade*1.58),.24+.043*sin(time*2.18+base.x*3.))
	if not cleared[0]:
		for i in [0,1,5]:
			var q=plane([Vector2(-338,0),Vector2(0,-338),Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2(0,338)][i])
			var step=Vector2(10,-5 if i==0 else 5)
			for j in 17:
				var p=q+step*(j-8.)
				draw_line(p,p-Vector2(0,18.+11.*sin(time*5.+j)),Color(MAUVE,.42),1.6)
				halo(p,MAUVE,28,.32)
	if not cleared[3] or not cleared[1] or not cleared[2]:
		var q=plane(Vector2(-950,-1293))
		for j in 17:
			var pin=q+Vector2(11,5.5)*(j-8.)
			halo(pin-Vector2(0,33),MAUVE,57.,.29)
			draw_line(pin,pin-Vector2(0,72+21*sin(time*4.+j*.7)),Color(MAUVE,.65),2.)
	for m in enemies:
		if m.hp<=0 or not view.grow(190).has_point(m.p): continue
		visible_scenery.append(m.p)
		stack.append({"z":m.p.y,"m":m})
		pool(m.p,INK,90 if m.boss else 64,.94)
		telegraph(m)
	pool(hero,INK,65,.92)
	if counter>0.:
		halo(hero-Vector2(0,65),AQUA,109.,.51)
		for j in 3:
			var u=time*6.+j*TAU/3.
			flare(hero+Vector2(62*cos(u),23*sin(u)-39),AQUA,28.,u,.87)
	if swing>=0: pool(hero+face*58,AQUA,141.,.28*sin(swing*PI))
	stack.append({"z":hero.y})
	stack.sort_custom(func(x,y): return x.z<y.z)
	for s in stack:
		if s.has("key"): set_piece(s)
		elif s.has("m"):
			var m=s.m
			bestiary.draw(self,m.kind,m.p,m.dir,time+m.seed,m.speed,m.phase,m.hit/.15,1.,m.room)
		else:
			painter.draw(self,hero,face,time,velocity.length()/262.,swing,combo,dash/.173,hurt/.27)
	plates.clear()
	for item in items:
		if view.grow(70).has_point(item.p): pickup_view(item)
	for s in shots:
		var p=s.p-Vector2(0,42)
		var c=RED if s.foe else MAUVE
		draw_line(p,p-s.v*.062,Color(c,.54),6.)
		halo(p,c,43,.66)
		flare(p,c,30.,s.v.angle(),1.)
		draw_line(p,p-s.v.normalized()*16,IVORY,2.7)
	ribbon()
	for m in enemies:
		if m.hp<=0 or m.p.distance_to(hero)>620: continue
		var p=m.p-Vector2(29,[98,110,177][m.kind]*(1.28 if m.room==4 and m.boss else 1.))
		draw_rect(Rect2(p,Vector2(58,9)),Color("110e1b"))
		draw_rect(Rect2(p,Vector2(58,9)),Color("6d5943"),false)
		draw_rect(Rect2(p+Vector2(2,2),Vector2(54*m.hp/m.max,5)),Color("b33339"))
		draw_line(p+Vector2(2,2),p+Vector2(2+54*m.hp/m.max,2),Color("ff7c68"))
	for f in effects: effect(f)
	for i in range(126,182):
		var g=glimmers[i]
		var pt=focus-center+Vector2(fposmod(g.x*bounds.x-focus.x*1.2+sin(g.z*43+time*.87)*20,bounds.x),fposmod(g.y*bounds.y-focus.y*1.2-time*18,bounds.y))
		var alpha=.36+.33*sin(time*2.+g.y*31.)
		halo(pt,GOLD,10.,alpha*.6)
		draw_rect(Rect2(pt,Vector2(2,3)),Color(GOLD,alpha))
