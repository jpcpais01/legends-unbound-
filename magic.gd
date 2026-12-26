extends "res://landscape.gd"

const RUNES = preload("res://art/spells.png")
const ARCS = preload("res://art/arcs.png")
const BLADE_STEPS = 32
const FX_COLORS = [RED,AQUA,GOLD,MAUVE,Color("65ffe3")]
const TINTS = [Color("c673ff"),Color("fe6b67"),Color("60ffe0")]
const MISSES = ["missile0","missile1","missile2","missile3","missile4"]
const IMPACTS = ["clash0","clash1","clash2","clash3","clash4"]
const BARBS = ["barb0","barb1","barb2","barb3","barb4"]
const SPOILS = ["Ruin Shard","Flask","Star Lotus"]
var etchings={}
var plates=[]
var sky_layer:=Node2D.new()
var paint_layer:=Node2D.new()
var shadow_layer=preload("res://shadows.gd").new()
var floor_ink:=ShaderMaterial.new()
var chord_lengths:=PackedFloat32Array()
var path_points=PackedVector2Array()
var path_uv=PackedVector2Array()
var path_colors=PackedColorArray()
var path_indices=PackedInt32Array()

func prepare_fx():
	paper=self
	sky_layer.z_index=-3
	shadow_layer.z_index=-2
	shadow_layer.game=self
	paint_layer.z_index=-1
	sky_layer.draw.connect(backdrop.bind(sky_layer))
	paint_layer.draw.connect(project_lights)
	floor_ink.shader=preload("res://projection.gdshader")
	floor_ink.set_shader_parameter("field",preload("res://art/surface.png"))
	paint_layer.material=floor_ink
	shadow_layer.material=floor_ink.duplicate()
	shadow_layer.material.set_shader_parameter("silhouette",true)
	add_child(shadow_layer)
	add_child(sky_layer)
	add_child(paint_layer)
	chord_lengths.resize(32)
	var boxes=JSON.parse_string(FileAccess.get_file_as_string("res://art/spells.json"))
	for key in boxes:
		var b=boxes[key]
		etchings[key]=Rect2(b[0],b[1],b[2],b[3])
	for j in BLADE_STEPS:
		var q=j*2
		path_indices.append_array(PackedInt32Array([q,q+1,q+2,q+2,q+1,q+3]))
	path_points.resize((BLADE_STEPS+1)*2)
	path_uv.resize((BLADE_STEPS+1)*2)
	path_colors.resize((BLADE_STEPS+1)*2)

func lighting_pass():
	bounce_points.clear()
	bounce_radii.clear()
	bounce_materials.clear()
	for f in effects:
		match f.type:
			"nova":bounce(f.p,GOLD,438.,.73*(1.-f.t/f.len))
			"flash":bounce(f.p,f.c,184.,.62*(1.-f.t/f.len))
			"ring":
				if f.val>=85.:bounce(f.p,f.c,f.val*1.38,.21*(1.-f.t/f.len))
	if swing>.235 and swing<.66:
		var tint=GOLD if combo==2 or empowered else AQUA
		bounce(hero+face*67,tint,183.,.34*sin((swing-.235)/.425*PI))
	if cast and cast_progress<CAST_RELEASE[cast]:
		bounce(hero,MAUVE if cast==2 else GOLD,211.,cast_progress)
	for shot in shots:
		bounce(shot.p,RED if shot.foe else MAUVE,132.,.21)

func rune(key:String,at:Vector2,size:Vector2,angle:float=0.,tint:Color=Color.WHITE,pivot:=Vector2(.5,.5)):
	draw_set_transform(at,angle)
	draw_texture_rect_region(RUNES,Rect2(-pivot*size,size),etchings[key],tint)
	draw_set_transform(Vector2.ZERO)

func seal(key:String,at:Vector2,radius:float,angle:float,gain:float):
	if radius<1. or gain<.012:return
	var x=Vector2.from_angle(angle)
	var y=Vector2(-x.y,x.x)
	var axis=Vector2(1.,FLOOR_Y)*radius/220.
	paper.draw_set_transform_matrix(Transform2D(x*axis,y*axis,at))
	paper.draw_texture_rect_region(RUNES,Rect2(-240,-240,480,480),etchings[key],Color(1.13,1.11,1.12,gain))
	paper.draw_set_transform(Vector2.ZERO)

func edge_wave(at:Vector2,radius:float,hue:Color,width:float):
	if radius<1. or hue.a<.02:return
	paper.draw_set_transform(at,0.,Vector2(1.,FLOOR_Y))
	paper.draw_arc(Vector2.ZERO,radius,0.,TAU,80,hue,width,true)
	paper.draw_set_transform(Vector2.ZERO)

func pickup_shadow(item):
	var at=item.p
	var born=smoothstep(.04,.51,item.t)
	var col=TINTS[item.k]
	pool(at,INK,34.,.79*born)
	pool(at,col,62.,born*(.43+.06*sin(item.phase+time*3.1)))
	if item.k==2:
		seal("lotus_seal",at,92.,time*.28,.87)
		for j in 4:
			var u=j*PI*.5+time*.71
			var q=at+Vector2(cos(u),sin(u)*FLOOR_Y)*82.
			flare(q,AQUA,23.,u,.81)

func threads(at:Vector2,hue:Color,age:float,radius:float,height:float,count:int,gain:float):
	for j in count:
		var u=fposmod(age*1.3+.712*j,1.)
		var t=j*2.39+u*1.7
		var point=at+Vector2(cos(t)*radius*(.54+.45*sin(j*9.67)),sin(t)*radius*.37-u*height)
		var pulse=gain*sin(u*PI)
		if j%4==0:flare(point,hue,14.+6.*sin(j),t,pulse)
		else:
			paper.draw_line(point,point+Vector2(0,2.+3.*pulse),Color(hue,pulse),1.6)
			if j%3==0:halo(point,hue,11.,.4*pulse)

func pickup_view(item):
	var age=item.t
	var p=item.p
	var col=TINTS[item.k]
	var t=minf(age/.51,1.)
	var settle=clampf((age-.51)/.22,0.,1.)
	var lift=sin(t*PI)*67.+sin(settle*PI)*10.
	var high=(32. if item.k==2 else 21.)+3.4*sin(item.phase+time*3.1)
	var at=item.source.lerp(p-Vector2(0,high),t)-Vector2(0,lift)
	var pulse=1.-smoothstep(.0,.44,absf(age-.51))
	var size=.59+.05*pulse
	var tilt=sin(t*PI)*cos(t*3.)*.45
	var key="gem"+str(floori(fposmod(time*8.+item.phase*5.+t*9.,8.)))
	if item.k==1:
		key="flask"
		size=.67+.05*pulse
	elif item.k==2:
		key="lotus"
		size=.98
	if pulse>0.:
		rune("ray",p,Vector2(68.,126.+59.*pulse),0.,Color(col,.67*pulse),Vector2(.5,1.))
	halo(at,col,(89. if item.k==2 else 46.)+pulse*14.,.74)
	rune(key,at,etchings[key].size*size,tilt)
	var gleam=pow(.5+.5*sin(item.phase+time*3.7),6.)
	flare(at-Vector2(3,8),IVORY,17.+19.*gleam,time*.37,.28+.69*gleam)
	threads(p,col,time*.44+item.phase,29. if item.k!=2 else 84.,71.,6 if item.k!=2 else 15,.89)
	if not item.get("headline",true):return
	var distance=p.distance_to(hero)
	var name_visibility=smoothstep(.51,.89,age)*(1. if item.k==2 else smoothstep(132.,210.,distance))
	if name_visibility>.02:
		var q=at-Vector2(0,51 if item.k==2 else 39)
		# A prize name must never sit across a combatant's face.
		for pos in visible_scenery:
			if absf(pos.x-q.x)<87. and q.y>pos.y-139. and q.y<pos.y+24.:
				name_visibility*=smoothstep(52.,87.,absf(pos.x-q.x))
		if name_visibility<.23:return
		for j in plates.size():
			var overlap=false
			for r in plates:
				if absf(q.x-r.x)<116. and absf(q.y-r.y)<29.:
					q.y=r.y-29.
					overlap=true
					break
			if not overlap:break
		plates.append(q)
		var count=item.get("pack",1)
		var label=SPOILS[item.k]+("  ×"+str(count) if count>1 else "")
		name_plate(q,label,col,name_visibility)

func pickup_pass(view:Rect2):
	plates.clear()
	var clustered=[]
	for item in items:
		if not view.grow(108).has_point(item.p):continue
		item.headline=true
		item.pack=1
		if item.t<.51:continue
		for other in clustered:
			if item.k==other.k and item.p.distance_squared_to(other.p)<125.*125.:
				item.headline=false
				other.pack+=1
				break
		if item.headline:clustered.append(item)
	for item in items:
		if view.grow(138).has_point(item.p):pickup_view(item)


func name_plate(at:Vector2,label:String,hue:Color,opacity:float):
	var half=BODY.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x*.5+8.
	var color=hue.lightened(.11)
	var plinth=Color(INK,opacity*.92)
	var light=Color(hue,opacity*.78)
	draw_set_transform(at.round())
	draw_rect(Rect2(-half,-12,half*2.,24),plinth)
	for side in [-1,1]:
		var x=side*half
		var end=x+side*25
		draw_polygon(PackedVector2Array([Vector2(x,-12),Vector2(x,12),Vector2(end,12),Vector2(end,-12)]),
			PackedColorArray([plinth,plinth,Color(plinth,.0),Color(plinth,.0)]))
		for y in [-12,12]:
			draw_line(Vector2(0,y),Vector2(x,y),Color(light,opacity*(.74 if y<0 else .44)))
			draw_line(Vector2(x,y),Vector2(x+side*8,y-sign(y)),Color(light,.37*opacity))
		flare(at+Vector2(x,-12.),hue,14.,.13,.61*opacity)
		draw_set_transform(at.round())
	draw_set_transform(Vector2.ZERO)
	txt(at+Vector2(0,6),label,18,Color(color,opacity))

# The flat coordinates used for hit testing are distinct from the drawn
# edge. Build one continuous piece of silk around the last few real poses.
func ribbon():
	if swing<.223 or swing>.675 or blade_path.size()<2:return
	var fade=(1.-smoothstep(.479,.675,swing))*smoothstep(.217,.336,swing)
	var n=blade_path.size()
	# Discard the reversal at the backswing. Use the actual leading-edge
	# distance for the taper, so compressed frames cannot fold the ribbon.
	var first=n-2
	var base=painter.FIGHT+combo*painter.STRIKE+(5 if combo==0 else 6)
	var cutoff=maxf(.0,swing-.259)
	while first>0 and blade_path[first][3]>base and blade_path[first][2]>cutoff:first-=1
	if blade_path[first][3]<base:return
	chord_lengths[first]=0.
	for i in range(first+1,n):
		chord_lengths[i]=chord_lengths[i-1]+blade_path[i][0].distance_to(blade_path[i-1][0])
	var total=chord_lengths[n-1]
	if total<8.:return
	fade*=smoothstep(8.,103.,total)
	var trail=minf(total,415. if combo==2 else 357.)
	var band=2 if empowered else combo
	var hue=[AQUA,Color("ae8bff"),GOLD][band]
	var variant=band*96.
	var i=first
	for j in BLADE_STEPS+1:
		var u=float(j)/BLADE_STEPS
		var distance=total-trail*(1.-u)
		while i<n-2 and chord_lengths[i+1]<distance:i+=1
		var f=i+clampf((distance-chord_lengths[i])/maxf(.001,chord_lengths[i+1]-chord_lengths[i]),0.,1.)
		var p=blade_path[i]
		var q=blade_path[i+1]
		var prev=blade_path[maxi(i-1,first)]
		var next=blade_path[mini(i+2,n-1)]
		var tip:Vector2=p[0].cubic_interpolate(q[0],prev[0],next[0],f-i)
		var grip:Vector2=p[1].cubic_interpolate(q[1],prev[1],next[1],f-i)
		var blade=tip-grip
		var width=pow(maxf(.0,sin(u*2.91)),.68)*(.91 if band==2 else .735)
		var across=blade.normalized()*(maxf(48.,blade.length())*width)
		# Two bevels follow either side of the tip. End in a pinpoint at
		# the leading edge, keeping the drawn weapon visible.
		path_points[2*j]=tip+across*.302
		path_points[2*j+1]=tip-across*.698
		path_uv[2*j]=Vector2(u,(variant+1.)/384.)
		path_uv[2*j+1]=Vector2(u,(variant+95.)/384.)
		path_colors[2*j]=Color(1.28,1.29,1.25,fade)
		path_colors[2*j+1]=Color(1.14,1.18,1.19,fade*.9)
		if j%4==2:
			halo(tip-across*.13,hue,40.,.28*fade*u)
			if j%8==2:
				var mote=tip+across*(.38+.17*sin(j))
				flare(mote,[GOLD,hue,IVORY][(j/4)%3],11.+u*9.,f,fade)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),path_indices,path_points,path_colors,path_uv,
		PackedInt32Array(),PackedFloat32Array(),ARCS.get_rid())
	var end=blade_path[-1][0]
	halo(end,hue,38.,fade*.57)
	flare(end,IVORY,40.,time*3.,fade)

func warn_ground(p:Vector2,radius:float,u:float,many:=false):
	var light=RED.lerp(Color("ff7a47"),u)
	pool(p,light,radius*1.52,.19+.21*u)
	seal("field" if many else "glyph",p,radius,.16+.49*u,.88)
	edge_wave(p,radius,Color(RED,.87),2.)
	edge_wave(p,radius*(.13+.87*sqrt(u)),Color(GOLD,.96),1.6+u*.85)
	if u>.74:
		var burn=smoothstep(.74,1.,u)
		for j in 4:
			var a=j*PI*.5+u*.49+.16
			flare(p+Vector2(cos(a),FLOOR_Y*sin(a))*radius,GOLD,27.,a,burn)
		threads(p,RED,u,radius,56.,7,burn)

func telegraph(m):
	var u=m.phase/.62
	if u<0 or u>=1:return
	if m.pattern==3:
		for q in m.thorns:warn_ground(q,THORN_RADIUS,u,true)
	elif m.pattern==1:
		var start=m.p-Vector2(0,42)
		var count=2 if m.boss else 0
		for i in range(-count,count+1):
			var dir=m.dir.rotated(i*.235)
			var to=start+dir*328.
			var perp=dir.orthogonal()
			var fill=Color(RED,.19+.25*u)
			paper.draw_polygon(PackedVector2Array([start-perp*6,start+perp*6,to]),
				PackedColorArray([fill,fill,Color(RED,0.)]))
			for j in 3:
				var p=start+dir*(40.+fposmod(u*146.+j*89.,267.))
				var w=1.-float(j)*.12
				paper.draw_polyline(PackedVector2Array([p-perp*6,p+dir*11.,p+perp*6]),Color(RED.lerp(GOLD,u),(.57+.36*u)*w),1.55)
		halo(start,RED,61.,u)
	else:warn_ground(m.target,blast_radius(m),u)

func shot_view(s):
	var p=s.p-Vector2(0,42)
	var id=0 if s.foe else 3
	var tint=FX_COLORS[id]
	var k=smoothstep(.0,.068,s.get("age",.1))
	var a=s.v.angle()
	var w=(.27+.11*k if s.foe else .29+.32*k)
	var v=Vector2(w,.55 if s.foe else .63)
	var opacity=smoothstep(.0,.14,s.len)
	var q=p-s.v.normalized()*(34.*w)
	pool(s.p,tint,67.,.34*opacity)
	halo(q,tint,45.,.71*opacity)
	rune(MISSES[id],p,Vector2(192,96)*v,a,Color(1.17,1.14,1.2,opacity),Vector2(.984375,.5))
	flare(q,IVORY,17.,a,opacity*.72)

func energy_view():
	if not cast or cast_progress>=CAST_RELEASE[cast]:return
	var u=cast_progress/CAST_RELEASE[cast]
	var tip=hero+painter.cast_tip(face,cast,cast_progress)
	var c=MAUVE if cast==2 else GOLD
	var contact=smoothstep(.0,.44,u)
	halo(tip,c,42.+u*17.,.49*contact)
	flare(tip,c,38.+32.*u,time*2.,contact)
	if cast==3:
		var at=hero+painter.cast_tip(face,cast,CAST_RELEASE[cast])
		threads(at,GOLD,u*.71,62.,94.,16,contact)

func project_lights():
	paper=paint_layer
	var view=Rect2(focus-center,bounds).grow(260.)
	if cast==3 and cast_progress<CAST_RELEASE[cast]:
		var u=cast_progress/CAST_RELEASE[cast]
		var at=hero+painter.cast_tip(face,cast,CAST_RELEASE[cast])
		var contact=smoothstep(.0,.44,u)
		seal("halo",at,80.+72.*u,time*.66,.86*contact)
		pool(at,GOLD,163.,.44*contact)
	for item in items:
		if view.has_point(item.p):pickup_shadow(item)
	for f in effects:
		if f.type=="ring" or f.type=="nova":ground_fx(f)
	for m in enemies:
		if m.hp<=0 or not view.has_point(m.p):continue
		if m.has("paint"):bestiary.shadow(paper,m)
		pool(m.p,INK,90 if m.boss else 64,.94)
		telegraph(m)
	var pose=painter.pose(face,time,gait,locomotion,swing,combo,dash/.173,cast,cast_progress,linking)
	painter.book.shadow(paper,pose,hero,.54)
	pool(hero,INK,63.,.89)
	if swing>=0:pool(hero+face*58,AQUA,141.,.28*sin(swing*PI))
	paper=self

func ground_fx(f):
	var u=f.t/f.len
	var v=1.-u
	match f.type:
		"echo":
			var q=f.p-Vector2(0,48)
			halo(q,MAUVE,73.,.45*v)
			painter.book.draw(self,f.key,f.p,Color(.81,1.43,2.1,.61*v))
			var c=GOLD if skills[2] else AQUA
			draw_line(q-f.dir*53,q,Color(c,v*.57),v*3.)
			flare(q-Vector2(0,21),c,39.,f.dir.angle()+1.,v*.67)
		"ring":
			var r=f.val*(1.-v*v*v)
			pool(f.p,f.c,r*1.43,v*.26)
			if f.c==RED:
				seal("glyph",f.p,r,.16+u*.32,v)
				edge_wave(f.p,r,Color(RED,v*.86),v*6.+1.)
			else:
				var id="halo" if f.c==GOLD else "lotus_seal"
				if f.val>=70.:seal(id,f.p,r,-u*.68,v*.83)
				edge_wave(f.p,r,Color(f.c,v*.91),v*3.+1.)
				for j in (9 if r>=70. else 4):
					var a=(j*2.39+u*.28)
					var q=f.p+Vector2(cos(a),sin(a)*FLOOR_Y)*r
					flare(q,f.c,33.,a,.81*v)
		"nova":
			var r=sun_radius(f.t)
			var reveal=1.-smoothstep(.15,.98,u)
			var fire=1.-smoothstep(.04,.40,u)
			pool(f.p,Color("ff742b"),r*1.29,.49*reveal)
			seal("halo",f.p,r,.3+u*.38,.86*reveal)
			edge_wave(f.p,r,Color(IVORY,fire),2.+7.*fire)
			if fire>.02:
				edge_wave(f.p,r-14.,Color(GOLD,fire*.68),2.)
				for j in 12:
					var a=j*PI/6.+.3+u*.38
					var p=f.p+Vector2(cos(a),FLOOR_Y*sin(a))*r
					halo(p,GOLD,62.,.51*fire)
					flare(p,IVORY,68.,a,fire*.94)

func effect(f):
	var u=f.t/f.len
	var v=1.-u
	match f.type:
		"thorn":
			var height=smoothstep(.0,.139,u)*(1.-smoothstep(.52,1.,u))
			var id=[0,1,2,3,4][f.val]
			var size=Vector2(127.+14.*sin(f.p.x),119.+25.*cos(f.p.y))
			rune(BARBS[id],f.p+Vector2(0,10.),size*Vector2(.97,height),.13*sin(f.p.x),
				Color(1.,1.,1.,minf(1.,height*2.)),Vector2(.5,1.))
			halo(f.p-Vector2(0,34*height),f.c,72.,.49*v)
		"spark":
			var q=f.p-f.v*(.032+f.val*.009)*v
			draw_line(q,f.p,Color(f.c,minf(v*2.,1.)),maxf(1.,f.val*v))
			if f.val>1.91:
				draw_rect(Rect2(f.p-Vector2.ONE,Vector2.ONE*2.),Color(IVORY,v))
				halo(f.p,f.c,13.,.65*v)
		"flash":
			var index=FX_COLORS.find(f.c)
			if index<0:index=1
			var size=Vector2.ONE*138.*f.val*(.74+.26*sin(PI*u)-.45*u)
			halo(f.p,f.c,93.*f.val,v*.69)
			rune(IMPACTS[index],f.p,size,f.get("angle",.17)+u*.26,Color(1.,1.,1.,minf(1.,v*1.6)))
			flare(f.p,IVORY,55.*f.val,.17+u*.67,v)
		"nova":
			var rise=smoothstep(.0,.21,u)
			var burn=(1.-smoothstep(.24,.91,u))
			rune("ray",f.p,Vector2(191.-u*49.,123.+rise*241.),0.,Color(1.,1.,1.,burn*.78),Vector2(.5,1.))
			flare(f.p,GOLD,196.,.07+u,burn*.83)
			threads(f.p,GOLD,u*.46,133.,211.,26,burn)
		"pillar":
			rune("ray",f.p,Vector2(127.-u*33.,183.+u*159.),0.,Color(1.,1.,1.,v*.69),Vector2(.5,1.))
			halo(f.p,GOLD,83.,.52*v)
		"text":
			var critical=f.val.begins_with("CRIT")
			var position_y=f.p-Vector2(0,11.*sin(u*2.41))
			var number_size=27 if critical else 23
			var size=number_size+roundi(5.*(1.-smoothstep(.0,.215,u)))
			txt(position_y,f.val,size,Color(f.c,minf(1.,v*3.1)))
