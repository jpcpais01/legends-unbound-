extends "res://magic.gd"

# A single exchange, bound to the left page of the Field Guide. It uses
# the normal input queue, physical contact checks, releases and recoveries.
# Never enter the scene's preparation, persistence, AI patrol or loot paths.
const SUBJECT=preload("res://specimen.gd").STOCK
const DISTANCE=[139.,276.,137.,171.,183.,182.,177.,205.,197.,189.]
const CUTS=[1,3,5,9]
const PERCH=Vector2(252,314)
const OPEN=.79
var stage:Vector2
var page:=0
var rival
var elapsed:=.0
var effort:=-1.
var finish:=false
var answer:=-1.
var before_hit:=.0
var figures=preload("res://readouts.gd").new(self)
var hue:=Color.WHITE
var disc:=Node2D.new()
var shade:=Node2D.new()
var pace_rate:=.48
var prepared:=false

func _init(source):
	super(source)
	paper=self
	etchings=source.etchings
	stage=source.hero.round()
	sword=painter.weapon
	costume=painter.costume
	bounds=source.bounds
	painter.book.set_ink(self)
	material.set_shader_parameter("costume",costume)
	material.set_shader_parameter("overlap",1.)
	for plate in [shade,disc]:
		plate.show_behind_parent=true
		plate.material=ShaderMaterial.new()
		plate.material.shader=preload("res://plinth.gdshader")
		add_child(plate)
	shade.material.set_shader_parameter("silhouette",true)
	shade.draw.connect(silhouette)
	disc.draw.connect(etch)
	for i in ISLES.size():
		centers.append(stage)
		floors.append(Rect2(grid(stage)-Vector2(533.,533.),Vector2(1066.,1066.)))
	# Both long dives use the rim to limit travel, just as a parapet
	# would on the actual court. Neither can run beyond the shadow disc.
	floors[3]=Rect2(grid(stage)-Vector2(119,533),Vector2(652,652))
	floors[WRECK]=Rect2(grid(stage)-Vector2(109,533),Vector2(642,642))
	build_index()
	active.fill(true)
	cleared.fill(false)
	arena.a=self
	arena.pacing.seed=163
	soft_light=source.soft_light
	touch=true
	started=true

func snap_floor(p:Vector2)->Vector2:
	return p

func gate_edge(p:Vector2)->Vector2:
	return p

func attack_held():
	return false

func draw_up(i:int):
	page=i
	prepared=false
	answer=-1.
	takeoff=Vector2.INF
	var row=SUBJECT[i]
	region=row[0]
	var offset=Vector2(DISTANCE[page]*.5,.0)
	hero=stage-offset
	face=Vector2.RIGHT
	hero_hp=maximum()
	velocity=Vector2.ZERO
	enemies.clear()
	cut_hits.clear()
	blade_path.clear()
	effects.clear()
	shots.clear()
	drift.reset()
	orders.clear()
	swords.clear()
	parry.locked=-1.
	parry.slice=.0
	dash=.0
	swing=-1.
	counter=.0
	combo=0
	chain=.0
	stop=.0
	settle=.0
	drive_foot=-1
	linking=false
	through=false
	invul=.0
	hurt=.0
	empowered=false
	dodged=false
	energy=62.
	recoil=Vector2.ZERO
	cooldown.fill(.0)
	for key in feats:feats[key]=0
	active_mouse=false
	stick_id=0
	stick=Vector2.ZERO
	arena.serial=0
	storm.reset()
	if page==8:
		storm.watch(.0)
		rival=storm.m
		rival.p=stage+offset
		rival.home=rival.p
		rival.loose=1
	else:rival=spawn(region,row[1],offset,row[1]==arena.CHIEF)
	rival.dir=Vector2.LEFT
	rival.buckler=false
	rival.entered=true
	# The exercise ends on a takeaway, even on a lethal counter.
	rival.max=maxf(7500.,rival.max)
	rival.hp=rival.max
	rival.seed=.73
	if page==9:
		rival.enraged=true
		rival.cycle=2
		rival.mantle=1.5
		rival.wing_yaw=PI
	if page==1:rival.falcon=true
	if page==3:rival.skein=false
	time=1.63
	elapsed=-OPEN
	effort=-1.
	finish=false
	painter.fabric.set_up=false

func commit():
	if page==8:storm.prepare_attack(storm.SWOOP)
	else:arena.commit(rival)

func respond():
	if effort>=.0 or finish:return
	if elapsed<.0:
		# Tapping through the lead-in starts the tell without using the cut.
		elapsed=.0
		commit()
		return
	effort=elapsed
	if page in CUTS:
		trigger(0)
	else:
		trigger(1)
		swipe_direction=Vector2.from_angle(deg_to_rad(86.) if page in [7,8] else PI/6.)

func achieved()->bool:
	if feats.damage:return false
	if page==1:return feats.returns>0
	if page==3:return feats.breaks>0
	if page in CUTS:return feats.binds>0
	return feats.steps>0

func can_answer()->bool:
	return finish and achieved() and counter>.0 and answer<.0

func reply():
	if not can_answer():return
	answer=elapsed
	before_hit=rival.hp
	finish=false
	trigger(0)

func connected()->bool:
	return answer>=.0 and rival.hp<before_hit and rival in cut_hits

func beat(dt:float):
	if finish:return
	time+=dt
	fx_tick(dt)
	if elapsed<.0:
		elapsed+=dt
		if elapsed<-.000001:return
		commit()
		dt=maxf(elapsed,.0)
		elapsed=.0
	if stop>.0:
		var wait=minf(stop,dt)
		stop-=wait
		dt-=wait
	if dt<=.000001:return
	elapsed+=dt
	if page not in CUTS and effort>=.0 and dash<=.0 and takeoff.is_finite():
		active_mouse=true
		pointer=position+rival.p-Vector2(0,51)
	update_hero(dt)
	swords.tick(dt)
	rival.hit=maxf(.0,rival.hit-dt)
	rival.broken=maxf(.0,rival.broken-dt)
	if rival.phase>=.0:
		if page==8:storm.attack_tick(dt)
		else:arena.attack(rival,dt)
	elif page==8:
		# Rise into the next wingbeat after the dive, as in open flight.
		rival.altitude=move_toward(rival.altitude,56.+7.*sin(time*2.71),dt*121.)
	arena.missiles(dt)
	if answer>=.0:finish=elapsed>answer+CUT.BEATS[sword][3]+.042
	elif elapsed>rival.duration+(.51 if page==1 else .166):finish=true


# The indicated bands are examples within the successful window on
# this patch of deck. A press outside a band can still succeed. Only
# swept contact, a carried counter or a live timed evasion earns the seal.
const LEAD=[
	Vector2(.411,.526),Vector2(1.015,1.103),Vector2(.703,.807),
	Vector2(.143,.301),Vector2(.78,.89),Vector2(.265,.376),
	Vector2(.805,.922),Vector2(.52,.632),Vector2(.866,.985)]
const SWEEP_CUE=[Vector2(.482,.54),Vector2(.542,.595),Vector2(.485,.521)]
const HORIZON=[.83,1.49,1.15,.84,1.24,.81,1.26,.975,1.348,.99]
const ZOOM=[1.009,.954,1.014,1.067,.956,1.112,.831,.667,.581,.652]
const BIAS=[-15,16,-14,31,-13,-10,0,39,-20,-32]

func band()->Vector2:
	if page==9:return SWEEP_CUE[sword]
	if page==1 and sword==1:return LEAD[page]+Vector2.ONE*.042
	return LEAD[page]

func in_time()->bool:
	var span=band()
	return elapsed>=span.x and elapsed<=span.y

func practice(dt:float,viewport:Vector2,corner:Vector2):
	if finish and prepared and bounds==viewport:return
	var slice=minf(dt,.1)*pace_rate
	while slice>.000001:
		var step=minf(slice,1./60.)
		slice-=step
		beat(step)
		painter.stream(step,hero,presented(),velocity,swing,dash,stroke(),hero_key(),slice<=.000001 or finish)
		if finish:break
	if not painter.fabric.set_up:
		painter.stream(.016,hero,presented(),velocity,swing,dash,stroke(),hero_key())
	bounds=viewport
	scale=Vector2.ONE*ZOOM[page]
	var compass=PERCH+Vector2(BIAS[page],5 if page in CUTS else -41.*scale.x)
	if page in [0,2]:compass.y-=16.
	# Follow the dive with a step across the line. Leave room below the wing
	# so both fighters are readable on opposite sides of the counter.
	if page==7:compass.y=255.
	elif page==8:compass.y=272.
	position=compass-stage*scale.x
	var at=corner+position
	material.set_shader_parameter("view_span",Vector4(bounds.x,bounds.y,-at.x,-at.y)/scale.x)
	for tile in [disc,shade]:tile.material.set_shader_parameter("dial",corner+Vector2(252,319))
	if page==8:
		rival.clock=time
		rival.stroke=time*3.86+1.
		rival.stroke_power=.86+.35*rival.charge
		storm.ink.pose(rival)
		bestiary.open()
		bestiary.flock.expose(self,storm.ink,true)
	else:
		bestiary.open()
		bestiary.pose(rival,time)
		bestiary.expose(self,rival)
		firebird.flight(bestiary.flock,Rect2(stage-Vector2(760,760),Vector2(1520,1520)))
	quiver.mobilize(self,Rect2(stage-Vector2(760,760),Vector2(1520,1520)))
	edge_light()
	figures.clear_sky(eye_line)
	figures.reserve(rival)
	var point=hero-Vector2(0,63)
	material.set_shader_parameter("lantern",Vector4(point.x,point.y,1./45796.,.56))
	material.set_shader_parameter("draught",time)
	var strength=.0
	var color=Color.WHITE
	for f in effects:
		if f.type not in ["ricochet","cut","flash"]:continue
		var amount=1.-smoothstep(.0,.204,f.t)
		if amount<=strength:continue
		strength=amount
		point=f.p
		color=f.c
	material.set_shader_parameter("strike",Vector4(point.x,point.y,1./24025.,strength*(.37 if soft_light else .86)))
	material.set_shader_parameter("strike_color",Vector3(color.r,color.g,color.b))
	prepared=true
	for n in [disc,shade,self]:n.queue_redraw()

func light_at(_p:Vector2)->Color:
	return Color(1.14,1.13,1.075).lerp(hue,.088)

func silhouette():
	if not prepared:return
	preload("res://shadows.gd").courier(self,shade)
	quiver.shadows(shade)
	for s in shots:
		if s.has("falcon"):firebird.cast_on(shade,s)
	if page==8:storm.ink.cast_sail(shade)
	else:preload("res://specimen.gd").project(shade,rival)

func etch():
	if not prepared:return
	paper=disc
	if page==8:storm.warning()
	else:tells.warn_ground(rival)
	if page==9:vows.crown.cast(rival)
	for f in effects:
		if f.type in ["thorn","rift"]:tells.floor_impact(f)
		if f.type=="ring":ground_fx(f)
	for s in shots:
		if s.has("falcon") and not s.get("spent",false):firebird.shadow(s)
	paper=self

func opponent():
	if page==8:
		storm.body()
		return
	if page==9:vows.crown.wings(rival)
	tells.draw_body(rival)
	if page==9:vows.crown.wings(rival,true)

func near_disc(p:Vector2)->bool:
	return (((position+p*scale)-Vector2(252,319))/Vector2(198,84)).length_squared()<1.

func _draw():
	if not prepared:return
	pool(hero,INK,104.,.79)
	if page!=8:
		pool(rival.p,INK,127.,.88)
		bestiary.shadow(self,rival)
	threads(stage,hue,time*.29,174./scale.x,241./scale.x,13,.44)
	for f in effects:
		if f.type in ["echo","wake"]:ground_fx(f)
		if f.type=="thorn" and f.p.y<hero.y and near_disc(f.p):tells.thorn(f)
	if rival.p.y<=hero.y:opponent()
	ribbon()
	painter.draw(self,hero,hurt/.27,light_at(hero))
	inner_ribbon()
	if counter>.0:swords.counter_glint(painter.visible_key(face,hero_key()))
	if rival.p.y>hero.y:opponent()
	for s in shots:
		if not s.get("spent",false):shot_view(s)
	for f in effects:
		if f.type=="thorn" and f.p.y>=hero.y and near_disc(f.p):tells.thorn(f)
		else:effect(f)
	finish_ribbon()
