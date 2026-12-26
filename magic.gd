extends "res://landscape.gd"

const ZEPHYR = preload("res://art/zephyr.png")
const RUNES = preload("res://art/spells.png")
const ARCS = preload("res://art/arcs.png")
const BLADES=[ARCS,preload("res://art/arcs1.png"),preload("res://art/arcs2.png"),
	preload("res://art/arcs3.png"),preload("res://art/arcs4.png")]
const STROKE=preload("res://steel.gd")
const FX_COLORS = [RED,AQUA,GOLD,MAUVE,Color("65ffe3")]
const FLETCHING = preload("res://art/fletching.png")
const GLASS = [Color("8cf0ff"), Color("fca5ff"), Color("8ba3fc")]
const IMPACTS = ["clash0","clash1","clash2","clash3","clash4"]
var tells=preload("res://tells.gd").new(self)
var etchings={}
var sky_layer:=Node2D.new()
var paint_layer:=Node2D.new()
var mirror_layer:=Node2D.new()
var shadow_layer=preload("res://shadows.gd").new()
var floor_ink:=ShaderMaterial.new()
var blade_trail=STROKE.new()

func prepare_fx():
	paper=self
	sky_layer.z_index=-4
	mirror_layer.z_index=-3
	shadow_layer.z_index=-2
	shadow_layer.game=self
	paint_layer.z_index=-1
	sky_layer.draw.connect(backdrop.bind(sky_layer))
	paint_layer.draw.connect(project_lights)
	floor_ink.shader=preload("res://projection.gdshader")
	floor_ink.set_shader_parameter("field",preload("res://art/surface.png"))
	floor_ink.set_shader_parameter("omen_page",preload("res://art/omens.png").get_size())
	floor_ink.set_shader_parameter("pigment",preload("res://art/pigment.png"))
	paint_layer.material=floor_ink
	shadow_layer.material=floor_ink.duplicate()
	shadow_layer.material.set_shader_parameter("silhouette",true)
	var silver=ShaderMaterial.new()
	silver.shader=preload("res://reflection.gdshader")
	silver.set_shader_parameter("field",preload("res://art/surface.png"))
	mirror_layer.material=silver
	mirror_layer.draw.connect(floor_reflections)
	add_child(mirror_layer)
	add_child(shadow_layer)
	add_child(sky_layer)
	add_child(paint_layer)
	var boxes=JSON.parse_string(FileAccess.get_file_as_string("res://art/spells.json"))
	for key in boxes:
		var b=boxes[key]
		etchings[key]=Rect2(b[0],b[1],b[2],b[3])

func lighting_pass():
	bounce_points.clear()
	bounce_radii.clear()
	bounce_materials.clear()
	renown.light()
	blessings.light()
	swords.light()
	companions.light()
	music_box.lighting()
	lumen.lighting()
	storm.light()
	threshold.light()
	dispatch.lighting()
	if vows.active:
		if vows.active.has("wheel"):vows.crown.light(vows.active)
		else:vows.art.light(vows.active)
	for item in items:
		if hero.distance_squared_to(item.p)>696960.:continue
		bounce(item.p,item.hue,127. if item.grade else 98.,.14 if item.grade else .079)
	rites.bounce()
	for f in effects:
		match f.type:
			"fall":aftermath.reflect(f)
			"regrowth":bounce(f.p,aftermath.TINT[2],165.,aftermath.growth(f)*(.09+.2*(1.-smoothstep(.72,2.,f.t))))
			"wake":
				var mid=f.p.lerp(f.end,.56)
				bounce(mid,GOLD if f.fire else AQUA,128.,.23*sin(PI*f.t/f.len))
			"nova":bounce(f.p,GOLD,438.,.73*(1.-f.t/f.len))
			"prism":bounce(f.p,MAUVE,132.,.27*(1.-f.t/f.len))
			"ricochet":bounce(f.p+Vector2(0,42),f.c,171. if f.full else 108.,(.53 if f.full else .26)*pow(1.-f.t/f.len,3.))
			"flash":bounce(f.p,f.c,184.,.62*(1.-f.t/f.len))
			"cut":
				if f.t<.235:bounce(f.p,f.c.lerp(f.accent,.35),202.,.74*(1.-f.t/.235))
			"ring":
				if f.val>=85.:bounce(f.p,f.c,f.val*1.38,.21*(1.-f.t/f.len))
	if swing>.235 and swing<.66:
		var tint=swords.tint(stroke())
		bounce(hero+face*67,tint,183.,.34*sin((swing-.235)/.425*PI))
	if cast and cast_progress<CAST_RELEASE[cast]:
		bounce(hero,MAUVE if cast==2 else GOLD,211.,cast_progress)
	for shot in shots:
		if shot.has("falcon"):
			bounce(shot.p,firebird.FIRE if shot.foe else firebird.FROST,171.,.39-.0018*firebird.height(shot,shot.age))
		elif shot.get("fan",false):
			var intensity=.075+.083*smoothstep(.03,.25,shot.age)
			bounce(shot.p,GLASS[absi(shot.id)],106.,intensity)
		else:bounce(shot.p,FX_COLORS[shot.get("ink",3)],132.,.21)
	for m in enemies:
		if m.hp<=0. or m.room==WRECK:continue
		if m.arrival>.0:gates.spill(m)
		if m.phase<=.0 or m.phase>=.69 or m.vow:continue
		var strength=smoothstep(.04,.33,m.phase)*(1.-smoothstep(.565,.69,m.phase))
		bounce(m.p,RED,140. if m.boss else 97.,.36*strength)
		if m.pattern==TACTICS.THORNS:
			for q in m.thorns:bounce(q,RED,132.,.23*strength)
		elif m.pattern!=TACTICS.VOLLEY:bounce(m.target,RED,172.,.28*strength)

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

func name_plate(at:Vector2,label:String,hue:Color,opacity:float):
	var half=BODY.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x*.5+8.
	var color=hue.lightened(.38)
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

func ribbon():
	blade_trail.layout(self,blade_path,painter.weapon,stroke(),swing,hero.y,eye_line)
	blade_trail.draw(self,blade_trail.path_behind)
	if blade_trail.path_front.is_empty():edge_flash()

func edge_flash():
	var k=blade_trail
	if k.trail_alpha<.001:return
	halo(k.trail_end,k.trail_color,38.,k.trail_alpha*.57)
	flare(k.trail_end,IVORY,40.,time*3.,k.trail_alpha)

func finish_ribbon():
	if blade_trail.path_front.is_empty():return
	blade_trail.draw(self,blade_trail.path_front)
	edge_flash()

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

func shot_tip(s,lead=.0)->Vector2:
	if s.has("falcon"):return firebird.point(s,s.age+lead)
	var tip=s.p-Vector2(0,42)
	if lead>.0:tip+=s.v*lead
	return tip+s.get("offset",Vector2.ZERO)*(1.-smoothstep(.0,.206,s.get("age",.0)+lead))

func shot_view(s):
	if s.has("falcon"):
		firebird.display(s)
		return
	var age:float=s.get("age",.0)
	var p=shot_tip(s)
	var v:Vector2=s.v.normalized()
	var a=v.angle()
	var opacity=smoothstep(.0,.107,s.len)
	var phase=floori(age*47.)
	var id=s.get("ink",0 if s.foe else 3)
	var shade:Color=FX_COLORS[id]
	var warm=smoothstep(.0,.11,age)
	var extent=Vector2(.59+.14*warm,.76)
	var halo_size=46.
	var power=.65
	if s.get("fan",false):
		var lane=absi(s.id)
		id=5+lane
		shade=GLASS[lane]
		phase+=s.id*7
		extent=Vector2(.18+.69*warm,.27+.60*warm)
		# The separate tips arrive before their tails open. Retain the
		# black edge between the facets in the first few frames.
		extent*=1.-lane*.09
		opacity*=.72+.28*warm
		halo_size=29.+17.*warm
		power=.18+.41*smoothstep(.05,.19,age)
	elif s.get("returned",false):
		extent=Vector2(.86,.95)
		power=.87
	elif s.get("harpoon",false) or s.get("needle",false):
		extent=Vector2(.57,.61)
		opacity*=.89
	var center_point=p-v*(25.*extent.x)
	var glow=power*opacity*(.56 if soft_light else 1.)
	pool(s.p,shade,halo_size*1.35,.49*glow)
	halo(center_point,shade,halo_size,glow)
	draw_set_transform(p,a,extent)
	draw_texture_rect_region(FLETCHING,Rect2(-140.,-29.,144.,58.),
		Rect2(144*id,58*posmod(phase,24),144,58),Color(1.11,1.07,1.12,opacity))
	draw_set_transform(Vector2.ZERO)
	if s.get("harpoon",false):storm.harpoon(s,p,a,opacity)
	if s.has("glass"):
		vows.art.glyph("pane",int(not s.foe),p,Vector2.ONE*.91,Color(1.3,1.14,1.16,opacity),a)
	if s.get("needle",false):
		vows.art.glyph("needle",0,p,Vector2(.94,.94),Color(1.23,1.12,1.38,opacity),a)
	if not s.get("fan",false) or s.id==0:
		flare(center_point,IVORY,17.,a+age*.72,glow)

func energy_view(index:int):
	if not cast or cast_progress>=CAST_RELEASE[cast]:return
	var u=cast_progress/CAST_RELEASE[cast]
	var frame:PackedInt32Array=painter.frames[index]
	var tip=hero+Vector2(frame[0],frame[1])
	var c=MAUVE if cast==2 else GOLD
	var contact=smoothstep(.0,.44,u)
	halo(tip,c,42.+u*17.,.49*contact)
	flare(tip,c,38.+32.*u,time*2.,contact)
	if cast==3:
		var at=hero+painter.cast_tip(face,cast,CAST_RELEASE[cast])
		threads(at,GOLD,u*.71,62.,94.,16,contact)

func graze(p:Vector2,c:Color,r:float,gain:float):
	if gain<.005:return
	var size=Vector2(r,r*.617)
	var extent=Rect2(p-size,size*2.)
	if not extent.intersects(Rect2(-position,bounds)):return
	mirror_layer.draw_texture_rect(SOFT,extent,false,Color(c,gain))

func floor_reflections():
	var soft=.57 if soft_light else 1.
	for i in bounce_points.size():
		var ink=bounce_materials[i]
		var strength=maxf(ink.r,maxf(ink.g,ink.b))
		if strength<.03:continue
		var r=1./sqrt(bounce_radii[i])
		graze(bounce_points[i],ink/strength,r,strength*(.25 if r<300 else .12))
	if threshold.age>=.0:return
	# Continue the blade down onto the stone at the actual sword point.
	# In profile the ribbon is longest. A high guard breaks it up.
	var key=painter.frames[hero_key()]
	var hilt=hero+Vector2(key[6],key[7])
	var point=hero+Vector2(key[8],key[9])
	var tint=MAUVE if cast==2 else GOLD if cast==3 else swords.tint(stroke() if swing>=.0 else 0)
	var charge=(.49 if dash>.0 else .44 if swing>=.0 and swing<=.6 or cast else .25)*soft
	var lo=point.y-hero.y-key[1]
	var gain=1.-clampf(lo/163.,.0,.73)
	graze(hero-Vector2(0,7),Color("68abff"),132.,.16*soft)
	graze(hilt.lerp(point,.67),tint,86.,charge*gain)
	graze(point,tint,41.,charge*.67*gain)
	var d=point-hilt
	if d.length_squared()>332.:
		var w=d.length()
		var base=hilt.lerp(point,.64)
		mirror_layer.draw_set_transform(base,d.angle())
		mirror_layer.draw_texture_rect(SOFT,Rect2(-.61*w,-13.,1.22*w,26.),false,Color(tint,charge*gain*.73))
		mirror_layer.draw_set_transform(Vector2.ZERO)
	# Discreet warm pulses from the instruments and lamps that face
	# polished stone. Their larger vertical reflections are prepainted.
	var fringe=Rect2(-position,bounds).grow(180.)
	for s in scenery:
		if not fringe.has_point(s.p) or s.key not in ["glasshouse","stoker","meridian","herald","lamp","reactor","choir","brazier","orrery","moon","shroom","spill","kiln","mainsail","stern","foredeck","cargo"]:continue
		var z=s.s
		var lamp=s.lamps[0]
		var u=.41+.28*sin(s.phase+time*2.35)
		if s.key in ["brazier","kiln"]:u+=.18*sin(time*10.+s.phase)
		var pos=Vector2(lamp[0].x,s.p.y+34.*z)
		graze(pos,lamp[1],lamp[2]*z,u*.21*soft)


func project_lights():
	paper=paint_layer
	drift.paint(paper,Rect2(focus-center,bounds))
	navigator.waylight()
	blessings.floor_marks()
	swords.floor_marks()
	var view=Rect2(focus-center,bounds).grow(260.)
	if cast==3 and cast_progress<CAST_RELEASE[cast]:
		var u=cast_progress/CAST_RELEASE[cast]
		var at=hero+painter.cast_tip(face,cast,CAST_RELEASE[cast])
		var contact=smoothstep(.0,.44,u)
		seal("halo",at,80.+72.*u,time*.66,.86*contact)
		pool(at,GOLD,163.,.44*contact)
	for item in items:
		if view.has_point(item.p):finds.shadow(item)
	for f in effects:
		if f.type=="ring" or f.type=="nova":ground_fx(f)
		if f.type=="fall" and view.has_point(f.p):aftermath.base(f)
		if f.type=="regrowth" and f.t>.0 and view.has_point(f.p):pool(f.p,INK,65.,.9*aftermath.growth(f))
		if f.type=="cut":impacts.floor_view(f)
		if f.type in ["thorn","rift"]:tells.floor_impact(f)
		elif f.type=="scorch":storm.scorch(f)
	for m in enemies:
		if m.room==WRECK or m.hp<=0 or not view.has_point(m.p):continue
		var shade=GATE.solid(m) if m.arrival>.0 else 1.
		if m.arrival>.0:gates.footprint(m)
		if m.has("paint"):bestiary.shadow(paper,m,shade)
		if m.has("mantle"):vows.crown.cast(m)
		var air=m.get("clearance",.0)
		pool(m.p,INK,(90. if m.boss else 64.)*(1.+.27*air),.94*shade*(1.-.77*air))
	for s in shots:
		if s.has("falcon") and view.has_point(s.p):firebird.shadow(s)
	lumen.contact(view)
	if threshold.age<.0:pool(hero,INK,67.,.86)
	dispatch.shadow()
	if swing>=0:pool(hero+face*58,swords.tint(stroke()),141.,.28*sin(swing*PI))
	# Project the warning rims last. A shadow cast by another enemy
	# should never punch a hole in the safe/unsafe boundary.
	for m in enemies:
		if m.room!=WRECK and m.hp>0 and m.phase>=.0 and not m.vow and view.has_point(m.p):tells.warn_ground(m)
	storm.warning()
	if vows.active:
		if vows.active.has("wheel"):vows.crown.danger(vows.active)
		else:vows.art.danger(vows.active)
	paper=self

func wind_path(f,chord:Vector2,lift:float,width:float,gain:float,ink:Color,cel:int):
	# A slide along a parapet can turn mid-step. Keep each cross section
	# parallel to the last, so transparent pixels never overlap at a bend.
	var axis=chord.normalized()
	var r=chord.length()
	var across=axis.orthogonal()*(56.*(.44+.56*gain))
	var raise=Vector2(0,lift)
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	var cursor=-INF
	var v=cel/26.
	var base=.5 if f.fire else .0
	for k in range(-1,f.steps.size()+2):
		var pt:Vector2
		if k<0:pt=f.p-axis*(27.5*width)
		elif k==f.steps.size():pt=f.end
		elif k>f.steps.size():pt=f.end+axis*(24.5*width)
		else:pt=f.steps[k]
		var at=(pt-f.p).dot(axis)
		if at<=cursor+.25 or (k<f.steps.size() and at>r-2.):continue
		cursor=at
		var b=points.size()
		points.append(pt-raise-across)
		points.append(pt-raise+across)
		colors.append(ink)
		colors.append(ink)
		var u=base+(28.+at/width)/512.
		uv.append(Vector2(u,v))
		uv.append(Vector2(u,v+1./26.))
		if b:
			indices.append_array(PackedInt32Array([b-2,b-1,b,b,b-1,b+1]))
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,points,colors,uv,
			PackedInt32Array(),PackedFloat32Array(),ZEPHYR.get_rid())

func ground_fx(f):
	var u=f.t/f.len
	var v=1.-u
	match f.type:
		"wake":
			var chord=f.end-f.p
			var reach=chord.length()
			if reach<9.:return
			var gain=smoothstep(9.,71.,reach)
			var width=reach/203.
			var lift=49.-7.*sin(minf(PI,f.t/DASH_TIME*PI))
			var image=clampi(roundi(25.*u),0,25)
			var ink=Color(1.09,1.08,1.08,gain*(.57 if soft_light else .86))
			if f.bent:
				wind_path(f,chord,lift,width,gain,ink,image)
				return
			draw_set_transform(f.p-Vector2(0,lift),chord.angle(),Vector2(width,.44+.56*gain))
			draw_texture_rect_region(ZEPHYR,Rect2(-28.,-56.,256.,112.),
				Rect2(256*int(f.fire),image*112,256,112),ink)
			draw_set_transform(Vector2.ZERO)
		"echo":
			var opacity=v*(.138 if soft_light else .237)
			painter.book.draw(self,f.key,f.p,Color(.89,1.46,2.1,opacity))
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
			var fire=(1.-smoothstep(.04,.40,u))*(.48 if soft_light else 1.)
			pool(f.p,Color("ff742b"),r*1.29,.29*reveal)
			seal("corona",f.p,r,.3+u*.26,1.*reveal)
			edge_wave(f.p,r,Color(IVORY,fire),2.+7.*fire)
			if fire>.02:
				edge_wave(f.p,r-14.,Color(GOLD,fire*.68),2.)
				for j in 12:
					var a=j*PI/6.+.3+u*.26
					var p=f.p+Vector2(cos(a),FLOOR_Y*sin(a))*r
					halo(p,GOLD,62.,.51*fire)
					flare(p,IVORY,68.,a,fire*.94)

func effect(f):
	var light=.41 if soft_light else 1.
	var u=f.t/f.len
	var v=1.-u
	match f.type:
		"shatter":tells.shards(f)
		"fray":silk.loose(f)
		"quills":firebird.scatter(f)
		"ricochet":parry.glint(f)
		"cut":impacts.draw(f)
		"spark":
			var q=f.p-f.v*(.032+f.val*.009)*v
			draw_line(q,f.p,Color(f.c,minf(v*2.,1.)),maxf(1.,f.val*v))
			if f.val>1.91:
				draw_rect(Rect2(f.p-Vector2.ONE,Vector2.ONE*2.),Color(IVORY,v))
				halo(f.p,f.c,13.,.65*v)
		"prism":
			var d=f.dir
			var axis=d.orthogonal()
			var charge=v*v*light
			halo(f.p,MAUVE,55.,charge*.69)
			flare(f.p,IVORY,46.,d.angle()-.16+.26*u,charge)
			# Reflections escape to either side. The centre stays clear
			# as the eye transfers from the point to the five blades.
			for side in [-1,1]:
				var p=f.p+axis*side*lerpf(4.,33.,1.-v*v)+d*u*11.
				draw_line(p,p-d*9.-axis*side*6.,Color(GLASS[0],v*.82),1.37)
				flare(p,GLASS[1],16.+u*13.,d.angle()+u,.84*v)
		"flash":
			var index=FX_COLORS.find(f.c)
			if index<0:index=1
			var size=Vector2.ONE*138.*f.val*(.74+.26*sin(PI*u)-.45*u)
			halo(f.p,f.c,93.*f.val,v*.69*light)
			rune(IMPACTS[index],f.p,size,f.get("angle",.17)+u*.26,Color(1.,1.,1.,minf(1.,v*1.6)*light))
			flare(f.p,IVORY,55.*f.val,.17+u*.67,v*light)
		"nova":
			var rise=smoothstep(.0,.21,u)
			var burn=(1.-smoothstep(.24,.91,u))
			rune("ray",f.p,Vector2(191.-u*49.,123.+rise*241.),0.,Color(1.,1.,1.,burn*.78*light),Vector2(.5,1.))
			flare(f.p,GOLD,196.,.07+u,burn*.83*light)
			threads(f.p,GOLD,u*.46,133.,211.,26,burn)
		"pillar":
			rune("ray",f.p,Vector2(127.-u*33.,183.+u*159.),0.,Color(1.,1.,1.,v*.69*light),Vector2(.5,1.))
			halo(f.p,GOLD,83.,.52*v*light)
