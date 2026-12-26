extends "res://magic.gd"
const UI=preload("res://interface.gd")
var frozen_scene=false

func _ready():
	prepare()
	prepare_fx()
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
	frozen_scene=false
	bounds=get_viewport_rect().size
	center=bounds*.5
func _process(dt):
	mix.update(dt)
	click_lock=maxf(0.,click_lock-dt)
	# The illustration and controls still animate when combat is paused.
	# Keep the draw lists for the scene until the viewport or play changes.
	if frozen_scene and panel!="":
		overlay.refresh(dt)
		overlay.queue_redraw()
		return
	var remain=minf(.086,dt)
	while remain>.00001:
		var step=minf(remain,1./60.)
		play_tick(step)
		remain-=step
	overlay.refresh(dt)
	frozen_scene=panel!=""
	if panel=="":
		breathe(dt)
		painter.stream(minf(dt,.086),hero,face,velocity,swing,dash,combo)
	focus=camera
	if not calm and shake>0: focus+=Vector2(sin(time*164.),cos(time*215.))*shake
	position=(center-focus).round()
	lighting_pass()
	var visible_box=Rect2(focus-center,bounds).grow(298)
	for m in enemies:
		if m.hp>0. and visible_box.has_point(m.p):bestiary.pose(m,time)
	for ink in [floor_ink,shadow_layer.material]:
		ink.set_shader_parameter("span",bounds/PAVING.get_size())
		ink.set_shader_parameter("offset",(WORLD.ORIGIN-position)/PAVING.get_size())
	sky_layer.queue_redraw()
	shadow_layer.queue_redraw()
	paint_layer.queue_redraw()
	queue_redraw()
	overlay.queue_redraw()

func departing(f):
	var u=f.t/f.len
	var m=f.m
	var t=1.-u
	var c=HUES[m.room] if m.boss else MAUVE
	var high=smoothstep(.03,1.,u)
	var p=m.p-Vector2(0,27.*high)
	pool(m.p,c,115.*t,.46*t)
	if u<.66:
		if not m.has("paint"):bestiary.pose(m,time)
		bestiary.draw(self,m,light_at(m.p),u)
	threads(p,c,u*.47,53.,138.,18,.78*t)
	halo(p-Vector2(0,46),c,78.+u*17.,.46*t)

func _draw():
	if not overlay: return
	var view=Rect2(focus-center,bounds)
	var stack=[]
	visible_scenery=[hero]
	place_props(stack,view)
	for m in enemies:
		if m.hp<=0 or not view.grow(190).has_point(m.p): continue
		visible_scenery.append(m.p)
		stack.append({"z":m.p.y,"m":m})
	for f in effects:
		if f.type=="echo":ground_fx(f)
		if f.type=="thorn":stack.append({"z":f.p.y-12.,"thorn":f})
		if f.type=="fall":stack.append({"z":f.p.y,"fall":f})
	var hero_pose=painter.pose(face,time,gait,locomotion,swing,combo,dash/.173,cast,cast_progress,linking)
	if counter>0.:
		halo(hero-Vector2(0,65),AQUA,109.,.51)
		for j in 3:
			var u=time*6.+j*TAU/3.
			flare(hero+Vector2(62*cos(u),23*sin(u)-39),AQUA,28.,u,.87)
	stack.append({"z":hero.y})
	stack.sort_custom(func(x,y): return x.z<y.z)
	for s in stack:
		if s.has("key"):
			set_piece(s)
			if s.key.begins_with("perch"):companions.draw_roost(s.room-6)
		elif s.has("chain"): hedge(s)
		elif s.has("fall"):departing(s.fall)
		elif s.has("thorn"):tells.thorn(s.thorn)
		elif s.has("m"):
			var m=s.m
			# A fresh room can be drawn immediately after its scene opens,
			# before the first simulation frame builds the visible poses.
			if not m.has("paint"):bestiary.pose(m,time)
			tells.draw_body(m)
		else:
			painter.draw(self,hero,face,hero_pose,hurt/.27,light_at(hero))
	garden_air(view)
	companions.draw_flock()
	pickup_pass(view)
	for s in shots:shot_view(s)
	energy_view()
	ribbon()
	for m in enemies:
		if m.hp<=0 or m.p.distance_to(hero)>620 or (m.boss and active[m.room]): continue
		var p=m.p-Vector2(29,[97.,112.,186.,127.,162.][m.kind])
		draw_rect(Rect2(p,Vector2(58,9)),Color("110e1b"))
		draw_rect(Rect2(p,Vector2(58,9)),Color("6d5943"),false)
		draw_rect(Rect2(p+Vector2(2,2),Vector2(54*m.hp/m.max,5)),Color("b33339"))
		draw_line(p+Vector2(2,2),p+Vector2(2+54*m.hp/m.max,2),Color("ff7c68"))
	for f in effects:
		if f.type not in ["text","ring","echo","fall","rift","thorn"]:effect(f)
	for f in effects:
		if f.type=="text":effect(f)
	for i in range(126,182):
		var g=glimmers[i]
		var pt=focus-center+Vector2(fposmod(g.x*bounds.x-focus.x*1.2+sin(g.z*43+time*.87)*20,bounds.x),fposmod(g.y*bounds.y-focus.y*1.2-time*18,bounds.y))
		var alpha=.36+.33*sin(time*2.+g.y*31.)
		halo(pt,GOLD,10.,alpha*.6)
		draw_rect(Rect2(pt,Vector2(2,3)),Color(GOLD,alpha))
	draw_texture_rect(EDGES,Rect2(-position,bounds),false)
