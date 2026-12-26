extends "res://game.gd"
const PAVING=preload("res://art/paving.png")
const VOID=preload("res://art/sea.png")
const HAZE=preload("res://art/vapor.png")
const SOFT=preload("res://art/bloom.png")
const FLARE=preload("res://art/lightning.png")
const BODY=preload("res://fonts/barlowcondensed.ttf")
const SERIF=preload("res://fonts/cinzel.ttf")
const UI=preload("res://interface.gd")
var bestiary=preload("res://beasts.gd").new()
var scenery=[]
var visible_scenery=[]
var glimmers=[]
var timbers={}
var focus=Vector2.ZERO
var plates=[]
var indices=PackedInt32Array()
const GLOWS={"moon":[-1,-165,"dd78ff",103],"reactor":[-37,-132,"ffbf56",118],"amber":[0,-61,"ffac40",83],"purple":[0,-48,"e14bff",74],"mint":[0,-25,"1affe0",71],"gate":[0,-104,"d467ff",152],"shroom":[0,-127,"ff8953",111],"cap":[10,-84,"ffc54d",78],"lamp":[0,-100,"6bfdef",70]}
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
	for k in ["moon","roots","shroom","reactor","mint","purple","gate","pillar","amber","cap","lamp"]:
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
	var shape={"reactor":Vector2(124,52),"pillar":Vector2(42,21),"shroom":Vector2(26,15),"moon":Vector2(91,37),"lamp":Vector2(28,15)}
	if shape.has(key):
		var radius=shape[key]*s
		obstacles.append([p-Vector2(0,radius.y*.78),radius])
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
			prop("mint",p+Vector2(146*signum,7)*s,.74*s,rev)
func dress():
	# Keep the six causeways open. Each court has its own skyline and
	# the only gateway is the actual exit, set back beyond the king.
	var layouts=[
		[
			[366,-27,"reactor",.97],[521,13,"lamp",.94],[-486,-7,"shroom",1.17],
			[-403,-50,"cap",.92],[-464,51,"mint",1.],[-147,-187,"pillar",1.07],
			[-59,-220,"purple",1.07],[45,-239,"mint",1.24],[99,-209,"cap",1.],
			[156,-177,"purple",.72],[-112,216,"mint",.93],[-216,161,"purple",.74],
			[53,257,"pillar",.83],[146,207,"cap",.91],[232,161,"mint",.89],[424,73,"cap",.73]
		],[
			[0,-184,"moon",1.14],[-159,-176,"purple",.95],[157,-164,"mint",1.14],
			[-471,-7,"shroom",1.22],[-359,-61,"cap",.86],[-412,52,"mint",1.2],
			[476,6,"pillar",1.16],[427,-34,"purple",1.19],[379,47,"mint",1.15],
			[-94,206,"cap",.95],[27,234,"purple",1.14],[100,211,"mint",.93]
		],[
			[6,-185,"reactor",1.10],[-156,-164,"amber",.92],[169,-159,"lamp",1.01],
			[-495,4,"pillar",1.31],[-392,32,"amber",1.08],[-423,-41,"mint",.9],
			[472,7,"pillar",.96],[359,-50,"amber",1.29],[422,60,"cap",.89],
			[-130,203,"mint",.9],[-30,244,"amber",1.15],[98,196,"lamp",.89]
		],[
			[3,-237,"pillar",1.37],[81,-231,"amber",1.15],[-76,-239,"purple",1.03],
			[-569,7,"lamp",1.04],[-445,-48,"pillar",1.1],[-408,64,"purple",.9],
			[537,-14,"pillar",1.32],[434,31,"amber",.98],[371,85,"mint",.93],
			[-87,254,"lamp",.89],[93,250,"lamp",.89],[0,286,"mint",1.03]
		],[
			[12,-235,"gate",1.42],[-383,-167,"reactor",1.17],[383,-167,"reactor",1.17,true],
			[-700,9,"pillar",1.58],[700,9,"pillar",1.58,true],
			[-604,56,"purple",1.23],[604,56,"purple",1.23],[-513,100,"lamp",1.11],[513,100,"lamp",1.11],
			[-130,299,"lamp",1.04],[130,299,"lamp",1.04],[0,357,"purple",.95],
			[-461,147,"mint",1.05],[461,147,"mint",1.05]
		],[
			[-49,-165,"shroom",1.32],[66,-185,"cap",1.04],[-121,-136,"mint",1.14],
			[-372,5,"shroom",1.05],[-304,-39,"cap",.86],[-267,69,"mint",.91],
			[385,1,"shroom",1.12,true],[293,40,"cap",.81],[264,80,"purple",.72],
			[-76,166,"mint",1.12],[13,204,"cap",.75],[91,148,"shroom",.91]
		]
	]
	for i in layouts.size():
		for entry in layouts[i]:
			cluster(i,entry[0],entry[1],entry[2],entry[3],entry.size()>4)
	# The normal of a bridge is its short axis in ground space.
	for i in ROADS.size():
		var road=ROADS[i]
		var is_x=road.size.x>road.size.y
		var lateral=Vector2.DOWN if is_x else Vector2.RIGHT
		var offset=minf(road.size.x,road.size.y)*.5-16.
		for j in [-1,1]:
			var p=plane(road.get_center()+lateral*offset*j)
			prop(["purple","lamp","mint","amber","lamp","cap"][i],p,.74 if i!=4 else .93,j>0)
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
	# A single, overscanned star field. The camera can pan anywhere on the
	# six islands without a tiled edge or wrap, even in ultrawide view.
	var sky=VOID.get_size()
	var span=sky*maxf((bounds.x+340.)/sky.x,(bounds.y+240.)/sky.y)
	var drift=((focus-Vector2(160,-600))*.074).clamp((bounds-span)*.5,(span-bounds)*.5)
	draw_texture_rect(VOID,Rect2((focus-drift-span*.5).round(),span.ceil()),false)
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
	if s.key=="gate" and not cleared[4]: tint=Color(.55,.53,.58,opacity)
	if s.key=="roots": tint=Color(.82,.83,.72,opacity)
	if s.key=="gate" and cleared[4]: tint=Color(.94,.95,1.,opacity)
	draw_texture(s.tex,Vector2(-s.tex.get_width()*.5,-s.tex.get_height()),tint)
	draw_set_transform(Vector2.ZERO)
	if s.key=="gate":
		gateway(s,opacity)
		if not cleared[4]: return
	if not GLOWS.has(s.key): return
	var spec=GLOWS[s.key]
	var lamp=p+Vector2(spec[0]*(-1 if s.flip else 1),spec[1])*s.s
	var c=Color(spec[2])
	var v=.82+.17*sin(p.x*3.+time*2.18)
	halo(lamp,c,spec[3]*s.s,opacity*.49*v)
	if s.key in ["lamp","reactor","mint","moon"]:
		flare(lamp,c,39*s.s,time*.35,v*opacity*.79)
	if s.key=="moon":
		for j in 6:
			var angle=j*PI/3.+time*.36
			var q=lamp+Vector2(cos(angle),sin(angle)+.16*cos(angle))*56.*s.s
			flare(q,MAUVE,28.,angle,opacity)
			draw_circle(q,1.8,Color(IVORY,opacity))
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

func gateway(s,opacity):
	var core=s.p+Vector2(-8,-127)*s.s
	if not cleared[4]:
		for side in [-1,1]:
			var a=core+Vector2(-59,side*46-14)*s.s
			var b=core+Vector2(58,-side*46+14)*s.s
			draw_line(a,b,Color(INK,opacity),7.)
			for j in 22:
				var p=a.lerp(b,(j+.5)/22.)
				draw_arc(p,4.+j%2,0,TAU,8,Color("94755a",opacity),1.3)
		halo(core,RED,56.,opacity*.62)
		flare(core,GOLD,39.,time*.24,opacity)
	else:
		pool(exit_point(),MAUVE,182.,.78*opacity)
		for j in 36:
			var u=fposmod(j*.47+time*.38,1.)
			var angle=j*2.39+time*1.72+u*2.7
			var q=core+Vector2(48*cos(angle),68*sin(angle))*(1.-u)*s.s
			flare(q,AQUA if j%2==0 else IVORY,17.,angle,opacity*sin(u*PI))
		halo(core,MAUVE,143.,.6*opacity)
		flare(core,IVORY,90.,time*.28,.9*opacity)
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

func ribbon():
	if swing<.225 or swing>.69 or blade_path.size()<3: return
	var fade=(1.-smoothstep(.46,.69,swing))*smoothstep(.21,.325,swing)
	var n=blade_path.size()
	var leading=blade_path[-1]
	var start=n-2
	while start>0 and blade_path[start][2]>swing-.235: start-=1
	var hue=GOLD if combo==2 or empowered else AQUA
	# Sample the actual blade in world space, including forward travel,
	# and draw a tapered sheet between its previous edge positions.
	var path=PackedVector2Array()
	var colors=PackedColorArray()
	var corners=[]
	var blades=[]
	for j in 35:
		var f=start+(n-1.-start)*j/34.
		var i=mini(floori(f),n-2)
		var h=blade_path[maxi(i-1,0)]
		var p=blade_path[i]
		var q=blade_path[i+1]
		var next=blade_path[mini(i+2,n-1)]
		var at=p[0].cubic_interpolate(q[0],h[0],next[0],f-i)
		var hand=p[1].lerp(q[1],f-i)
		corners.append(at)
		blades.append(at-hand)
		if j%5==1: halo(at,hue,33.,.26*fade*j/34.)
	for band in 5:
		path.clear()
		colors.clear()
		var tint=[Color("8854ff"),Color("ff8259"),hue,IVORY,hue][band]
		var weight=[.38,.79,.79,.98,.89][band]
		for j in 35:
			var u=j/34.
			var width=(.04+.96*pow(sin(u*2.7),.67))*(1.18 if combo==2 else 1.)
			var offset=[.10,.045,-.065,.0,-.37][band]*width
			var edge=[.42,.155,.31,.06,.03][band]*width
			var normal=(corners[mini(34,j+1)]-corners[maxi(0,j-1)]).orthogonal().normalized()
			if normal.dot(blades[j])<0: normal=-normal
			var blade=blades[j]+normal*maxf(0.,29.-absf(normal.dot(blades[j])))
			var at=corners[j]+blade*offset
			path.append(at)
			path.append(at-blade*edge)
			var alpha=fade*weight*pow(u,.66)
			colors.append(Color(tint,alpha))
			colors.append(Color(tint,alpha*(.04 if band in [0,2] else .89)))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,path,colors)
	flare(leading[0],IVORY,56.,time*3.,fade)
	halo(leading[0],hue,44.,fade*.55)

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
			painter.draw(self,hero,face,time,gait,locomotion,swing,combo,dash/.173,hurt/.27)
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
