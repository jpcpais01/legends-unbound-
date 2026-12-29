extends "res://magic.gd"
const UI=preload("res://interface.gd")
var frozen_scene=false
var courier_layer:Sprite2D

# Draw a plain sprite after the ground and before the sorted world. This
# is independent of the shared canvas shader, its texture slots, batching
# and even the stack's hero entry. The sorted copy provides normal depth
# order above scenery. Opaque coverage is identical in both passes.
func place_courier():
	var rig=painter.book
	var stage=rig.stage
	if not (stage.direct or safe_sprites) or threshold.age>=.0:
		if courier_layer:courier_layer.hide()
		return
	if not courier_layer:
		courier_layer=Sprite2D.new()
		courier_layer.centered=false
		courier_layer.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(courier_layer)
	var tex=stage.ready_sheet(rig.orientation,posmod(rig.stamp,rig.STRIDE))
	if not tex:
		courier_layer.hide()
		return
	var box=stage.rectangle(tex,hero,1.)
	courier_layer.show_behind_parent=not safe_sprites
	courier_layer.texture=tex
	courier_layer.position=box.position
	courier_layer.scale=box.size/tex.get_size()
	courier_layer.self_modulate=light_at(hero).lerp(Color(1.95,.76,.93),clampf(hurt/.27,.0,1.))
	courier_layer.show()

var filigree=preload("res://filigree.gd").new()
var glaze=preload("res://glaze.gd").new()
var figures=preload("res://readouts.gd").new(self)

func _ready():
	prepare()
	prepare_fx()
	houses=preload("res://house.gd").new()
	houses.bind(self)
	add_child(houses)
	var front=CanvasLayer.new()
	add_child(front)
	overlay=UI.new()
	overlay.a=self
	overlay.book.likeness=painter.gallery
	front.add_child(overlay)
	painter.book.set_ink(self)
	overlay.book.likeness.set_ink(overlay,true)
	hud=overlay.dock
	dress()
	pond.bind(self)
	drift.scatter()
	add_child(pond)
	wardrobe.apply()
	filigree.bind(self)
	add_child(filigree)
	glaze.bind(self)
	add_child(glaze)
	get_viewport().size_changed.connect(resized)
	resized()
func resized():
	frozen_scene=false
	bounds=get_viewport_rect().size
	center=bounds*.5
	position=(center-camera).round()
func win():
	if panel=="victory":return
	super()
	if hero.distance_to(exit_point())<43.:threshold.begin()

func _process(dt):
	var stamp:=0
	if frame_times and panel=="" and not under_title:
		if not meter.running:meter.start(get_viewport())
		stamp=meter.begin()
	elif meter.running:meter.stop()
	mix.update(dt)
	click_lock=maxf(0.,click_lock-dt)
	# The illustration and controls still animate when combat is paused.
	# Keep the draw lists for the scene until the viewport or play changes.
	if frozen_scene and panel!="" and not threshold.crossing():
		overlay.refresh(dt)
		overlay.queue_redraw()
		return
	var remain=minf(.086,dt)
	while remain>.00001:
		var step=minf(remain,1./60.)
		var live=panel==""
		play_tick(step)
		remain-=step
		if live:
			# Sample the collar with each motion update. Only assemble
			# the mesh for the final visible pose of a rendered frame.
			painter.stream(step,hero,presented(),velocity,swing,dash,stroke(),hero_key(),remain<=.00001 or panel!="")
	if meter.running:stamp=meter.mark(METER.PLAY,stamp)
	touch_feedback.flush(dt)
	# The concealed first draw runs with no elapsed time. Prime both
	# cloth passes here as well, without advancing combat or the breeze.
	if not painter.fabric.set_up:
		painter.stream(.0,hero,presented(),velocity,swing,dash,stroke(),hero_key())
	overlay.refresh(dt)
	frozen_scene=panel!=""
	if threshold.crossing():threshold.advance(minf(.086,dt))
	if panel=="":
		breathe(dt)
		pond.tick(minf(.086,dt))
		music_box.singer.tick(minf(.086,dt))
	focus=camera
	if not calm and shake>0: focus+=Vector2(sin(time*164.),cos(time*215.))*shake
	position=(center-focus).round()
	lighting_pass()
	surface_light()
	place_courier()
	var visible_box=Rect2(focus-center,bounds).grow(298)
	bestiary.open()
	for m in enemies:
		if m.room!=WRECK and m.hp>0. and visible_box.has_point(m.p):
			bestiary.pose(m,time,dispatch.sleepy(m))
			bestiary.expose(self,m)
	for f in effects:
		if f.type=="fall" and visible_box.has_point(f.p):
			aftermath.pose(f)
			if f.id in [3,7]:aftermath.release_wings(f)
			if f.ash<1.:bestiary.expose(self,f.m)
	var anchor=null
	if storm.m and visible_box.grow(208.).has_point(storm.m.p):
		storm.ink.pose(storm.m)
		bestiary.flock.expose(self,storm.ink,false)
		storm.rig.layout(storm)
		anchor=storm.rig
	var exposure=Color(.953,.971,.993).lerp(Color(.761,.79,.959),vows.crown.dusk)
	exposure*=Color.WHITE.lerp(Color(.921,.922,.982),emphasis)
	paving.stage(bounds,WORLD.ORIGIN-position,exposure)
	for ink in [floor_ink,shadow_layer.material,mirror_layer.material]:
		ink.set_shader_parameter("span",bounds/paving.size)
		ink.set_shader_parameter("offset",(WORLD.ORIGIN-position)/paving.size)
	lumen.expose(visible_box)
	companions.expose(visible_box)
	post.expose(visible_box)
	music_box.singer.expose(visible_box)
	pond.display(visible_box)
	firebird.flight(bestiary.flock,visible_box)
	quiver.mobilize(self,visible_box,anchor)
	if anchor:anchor.bind_ink(material)
	shadow_layer.stage(visible_box)
	houses.gather()
	if meter.running:meter.mark(METER.STAGE,stamp)
	houses.queue_redraw()
	sky_layer.queue_redraw()
	road_layer.queue_redraw()
	shadow_layer.queue_redraw()
	mirror_layer.queue_redraw()
	paint_layer.queue_redraw()
	filigree.queue_redraw()
	glaze.queue_redraw()
	queue_redraw()
	overlay.queue_redraw()

static func depth_before(x,y):
	if x.z!=y.z:return x.z<y.z
	var left=x.has("m") and x.m.boss
	var right=y.has("m") and y.m.boss
	return left and not right

func foe_bars():
	# Feet are stable anchors. Raised spears, unfurling wings and tall
	# antennas should never make a gauge bounce up and down mid-swing.
	for m in enemies:
		if m.boss or not can_hit(m):continue
		var distance=m.p.distance_to(hero)
		if distance>=587.:continue
		var center_pt=m.p-Vector2(0,BAR_HEIGHT[m.kind])
		var near=absf(center_pt.x-hero.x)
		var room=1.-smoothstep(451.,587.,distance)
		if m.arrival>.0:room*=GATE.reveal(m)
		room*=.12+.88*figures.space(center_pt,Vector2(33.,7.))
		# Ease away from the helm and the strike warnings at the feet.
		# A leaping hound can cross both boundaries in a few frames.
		var dy=center_pt.y-hero.y
		var across_hero=(1.-smoothstep(36.,76.,near))*smoothstep(-162.,-122.,dy)
		room*=1.-across_hero*(1.-smoothstep(26.,59.,dy))
		if dispatch.age>=.0:room*=smoothstep(2.825,3.49,dispatch.age)
		if room<=.02:continue
		for other in enemies:
			if is_same(other,m) or other.room!=m.room or not can_hit(other):continue
			var across=absf(center_pt.x-other.p.x)
			var head:Rect2=other.get("head_box",Rect2())
			if head.has_area():
				var q=center_pt-other.p
				var gap=q-q.clamp(head.position,head.end)
				room*=.14+.86*smoothstep(.0,23.,(gap.abs()-Vector2(33.,6.)).max(Vector2.ZERO).length())
			if across>70.:continue
			var y=other.p.y-center_pt.y
			if y<19. or y>(143. if other.boss else 105.):continue
			room*=.3+.7*smoothstep(22.,69.,across)
		var variant="foe_watch" if m.get("buckler",false) else "foe_split" if m.broken>.0 else "foe_life"
		var pos=center_pt.round()
		var tint=Color(1.,1.,1.,room)
		draw_texture_rect_region(overlay.PANELS,Rect2(pos-Vector2(34,8),Vector2(68,16)),overlay.frames[variant],tint)
		var hp=clampf(m.hp/m.max,.0,1.)
		var w=maxi(1,roundi(52.*hp))
		var tail=roundi(52.*m.get("previous",hp))
		var bed=pos-Vector2(26.,3.)
		if tail>w:draw_rect(Rect2(bed+Vector2(w,0),Vector2(tail-w,6)),Color("f7ae6d",room*.83))
		var span=Vector2(w,6)
		draw_texture_rect_region(overlay.PANELS,Rect2(bed,span),Rect2(overlay.frames.foe_blood.position,span),tint)


func _draw():
	if not overlay: return
	var stamp:=Time.get_ticks_usec() if meter.running else 0
	var view=Rect2(focus-center,bounds)
	var stack=[]
	visible_scenery=[hero]
	music_box.inlay(view)
	music_box.singer.queue(stack,view)
	lumen.queue(stack,view)
	post.queue(stack,view)
	place_props(stack,view)
	crossings.queue(stack,view)
	finds.queue(view,stack)
	if vows.active:
		if vows.active.has("mirror"):vows.unsent.queue(vows.active,stack)
		else:stack.append_array(quiver.stack)
	var draw_moorings=storm.gather(stack,view)
	blessings.queue(stack)
	swords.queue(stack)
	var hero_pose=hero_key()
	figures.clear_sky(hero+painter.hood(hero_pose,face))
	var pressure=.0
	var master=null
	for m in enemies:
		if m.hp<=0 or not view.grow(506 if m.room==WRECK else 190).has_point(m.p): continue
		visible_scenery.append(m.p)
		figures.reserve(m)
		if m.boss and m.room==region and m.room!=WRECK:master=m
		var d=m.p-hero
		# A broad wing can cross over the hood long before its joint.
		d.y=clampf(d.y,-444.,.0)+maxf(.0,d.y-m.get("top",105.)+45.)
		var reach=267. if m.has("mantle") or m.room==WRECK else 168. if m.boss else 114.
		pressure=maxf(pressure,1.-smoothstep(reach*.49,reach,d.length()))
		stack.append({"z":m.p.y,"m":m})
	for f in effects:
		# The rising light is behind the caster. An enemy silhouette
		# stays legible even when several pillars hit at once.
		if f.type=="echo" or f.type=="wake":ground_fx(f)
		if f.type=="nova" or f.type=="pillar":effect(f)
		if f.type=="thorn":stack.append({"z":f.p.y-12.,"thorn":f})
		if f.type=="regrowth" and f.t>.0 and view.grow(140.).has_point(f.p):stack.append({"z":f.p.y-8.,"bud":f})
		if f.type=="fall" and view.grow(275.).has_point(f.p):stack.append({"z":f.p.y,"fall":f})
	tells.sightlines(master)
	material.set_shader_parameter("overlap",pressure)
	if threshold.age<.0:stack.append({"z":hero.y})
	# On a shared foot line, keep the smaller actor on the nearer
	# side. Do not rely on the sort implementation preserving spawn order.
	stack.sort_custom(depth_before)
	var skin=light_at(hero)
	# Each foreground limb now yields locally to the live pose. Draw the
	# Courier once in foot order, leaving the feet on their own ground.
	for s in stack:
		if s.has("key"):
			set_piece(s)
			if s.key.begins_with("perch"):companions.draw_roost(s.room-WORLD.FIRST_AERIE)
		elif s.has("rail"):
			draw_texture_rect_region(crossings.SCREENS,s.at,s.rail,crossings.STONE)
		elif s.has("singer"):music_box.singer.paint()
		elif s.has("fox"):lumen.paint()
		elif s.has("keeper"):post.paint(s.keeper)
		elif s.has("jewel"):finds.paint(s.jewel)
		elif s.has("omen"):vows.art.paint(s)
		elif s.has("pane"):vows.crown.paint(s)
		elif s.has("author"):vows.unsent.paint(s.author)
		elif s.has("epistle"):vows.unsent.letter(s.epistle)
		elif s.has("chain"): waygates.paint(s)
		elif s.has("rescue"):storm.body()
		elif s.has("m") and s.m.room==WRECK:storm.body()
		elif s.has("bud"):aftermath.blossom(s.bud)
		elif s.has("fall"):
			if s.fall.m.has("mantle"):vows.crown.wings(s.fall.m)
			aftermath.draw(s.fall)
			if s.fall.m.has("mantle"):vows.crown.wings(s.fall.m,true)
		elif s.has("sunsteel"):blessings.sunlight(s.sunsteel)
		elif s.has("stone"):blessings.star(s.stone)
		elif s.has("tide"):swords.tide(s.tide)
		elif s.has("thorn"):tells.thorn(s.thorn)
		elif s.has("m"):
			var m=s.m
			# A fresh room can be drawn immediately after its scene opens,
			# before the first simulation frame builds the visible poses.
			if not m.has("harness"):bestiary.pose(m,time)
			if m.has("mantle"):vows.crown.wings(m)
			tells.draw_body(m)
			if m.has("mantle"):vows.crown.wings(m,true)
		else:
			ribbon()
			if not safe_sprites or not courier_layer or not courier_layer.visible:
				painter.draw(self,hero,hurt/.27,skin)
			inner_ribbon()
			if counter>0.:swords.counter_glint(painter.visible_key(face,hero_pose))
			pond.boots(hero_pose)
	# A bridle can cross three different sorts of the deck while its
	# far end stays threaded through the light on the front of a winch.
	# Let the individual eyes test their height against both duelists.
	if draw_moorings:storm.rig.show(self)
	if meter.running:stamp=meter.mark(METER.PAINT,stamp)
	storm.stormlight()
	swords.flash()
	music_box.singer.trace()
	rites.traces(view)
	garden_air(view,figures)
	if dispatch.age>=.0:dispatch.paint()
	post.flight()
	if threshold.age<.0:companions.draw_flock()
	else:threshold.walk()
	for s in shots:
		if not s.get("spent",false):shot_view(s)
	blessings.flock()
	renown.orbit()
	energy_view(hero_pose)
	if threshold.age<.0:finish_ribbon()
	for f in effects:
		if f.type not in ["text","ring","echo","wake","fall","regrowth","scorch","rift","thorn","pillar","nova"]:effect(f)
	foe_bars()
	var ready=false
	for f in effects:
		if f.type!="text":continue
		if not ready:
			figures.prepare()
			ready=true
		figures.paint(f)
	finds.captions(ready)
	for i in range(126,182):
		var g=glimmers[i]
		var pt=focus-center+Vector2(fposmod(g.x*bounds.x-focus.x*1.2+sin(g.z*43+time*.87)*20,bounds.x),fposmod(g.y*bounds.y-focus.y*1.2-time*18,bounds.y))
		var alpha=.36+.33*sin(time*2.+g.y*31.)
		halo(pt,GOLD,10.,alpha*.6)
		draw_texture_rect_region(SOFT,Rect2(pt,Vector2(2,3)),SEED,Color(GOLD,alpha))
	draw_texture_rect(EDGES,Rect2(-position,bounds),false)
	if meter.running:meter.mark(METER.FX,stamp)
