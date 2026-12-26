extends "res://landscape.gd"
const UI=preload("res://interface.gd")
var bestiary=preload("res://beasts.gd").new()
var plates=[]
var indices=PackedInt32Array()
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
	dress()
	get_viewport().size_changed.connect(resized)
	resized()
func resized():
	bounds=get_viewport_rect().size
	center=bounds*.5
func _process(dt):
	click_lock=maxf(0.,click_lock-dt)
	var remain=minf(.086,dt)
	while remain>.00001:
		var step=minf(remain,1./60.)
		play_tick(step)
		remain-=step
	if panel=="":
		breathe(dt)
		painter.stream(minf(dt,.086),hero,face,velocity,swing,dash,combo)
	focus=camera
	if not calm and shake>0: focus+=Vector2(sin(time*164.),cos(time*215.))*shake
	position=(center-focus).round()
	queue_redraw()
	overlay.queue_redraw()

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
	draw_texture(PAVING,-WORLD.ORIGIN,Color(.953,.971,.993))
	var view=Rect2(focus-center,bounds)
	var stack=[]
	visible_scenery=[hero]
	place_props(stack,view)
	for m in enemies:
		if m.hp<=0 or not view.grow(190).has_point(m.p): continue
		visible_scenery.append(m.p)
		stack.append({"z":m.p.y,"m":m})
		pool(m.p,INK,90 if m.boss else 64,.94)
		telegraph(m)
	var hero_pose=painter.pose(face,time,gait,locomotion,swing,combo,dash/.173,cast,cast_progress,linking)
	painter.book.shadow(self,hero_pose,hero,.54)
	pool(hero,INK,63,.89)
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
		elif s.has("chain"): hedge(s)
		elif s.has("m"):
			var m=s.m
			bestiary.draw(self,m.kind,m.p,m.dir,time+m.seed,m.speed,m.phase,m.hit/.15,1.,m.room)
		else:
			painter.draw(self,hero,face,hero_pose,hurt/.27,light_at(hero))
	garden_air(view)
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
	draw_texture_rect(EDGES,Rect2(-position,bounds),false)
