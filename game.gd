extends "res://pen.gd"
# All ground contacts use the same two coordinates as the hand-built masonry.
const CUT=preload("res://swordplay.gd")
const GATE=preload("res://procession.gd")
var gates=GATE.new(self)
const PARRY=preload("res://parry.gd")
var parry=PARRY.new(self)
var posted:=0
var post=preload("res://post.gd").new(self)
var dispatch=preload("res://dispatch.gd").new(self)
var firebird=preload("res://firebird.gd").new(self)
var silk=preload("res://silk.gd").new(self)
const WORLD = preload("res://world.gd")
const ISLES = WORLD.ISLES
const ROADS = WORLD.ROADS
const BELLWATER=6
const WRECK=7
const TITLES = ["The Broken Stair","Orchid Vault","The Ember Choir","The Crossing","The Shattered Spire","The Quiet Garden","Bellwater","The Wreck of Dawn"]
const DUR = [.35,.36,1.65,5.,1.24]
const COST = [0.,12.,23.,45.,0.]
# World distances are measured on the paving, with the same vertical
# foreshortening for the damage test, warning and aftershock.
const SUN_RADIUS := 310.
const SUN_RISE := .197
const MAUVE = Color("d192ff")
const IVORY = Color("fff5d8")
const INK = Color("0d0b1a")
# A wing can point straight up, but is a poor place to aim. Keep the
# gauge clear of it and select the creature at its torso as before.
const BODY_HEIGHT = [93.,103.,176.,115.,151.]
const BAR_HEIGHT = [135.,160.,186.,194.,197.]
const CROWN_HEIGHT = [221.,209.,205.,209.,225.,0.,0.,194.]
var swords=CUT.new(self)
var blessings=preload("res://blessings.gd").new(self)
const TRACK = "user://spire.dat"
var floors=[]
var obstacles=[]
var solid_cells={}
var stroke_cells={}
var reach_cells={}
var deck_cells={}
const NONE=[]
const CELL=128.
var centers=[]
var aeries=[]
var enemies=[]
var effects=[]
var shots=[]
var items=[]
var finds=preload("res://treasure.gd").new(self)
var grove=preload("res://undergrowth.gd").new(self)
var drift
var pond
var lumen=preload("res://lumen.gd").new(self)
var music_box=preload("res://chimes.gd").new(self)
var storm=preload("res://storm.gd").new(self)
var remains=[]
var bursts=[]
var portal_time=0.
var unspent_blessings=0
var blessing_delay=.0
var rites=preload("res://rites.gd").new(self)
var active=[false,false,false,false,false,false,false,false]
var cleared=[false,false,false,false,false,false,false,false]
var seen=[true,false,false,false,false,false,false,false]
var skills=[0,0,0]
var down=[false,false,false,false,false]
var cooldown=[0.,0.,0.,0.,0.]
var touch_ids={}
var stick_id=-1
var swipe_id=-1
var swipe_origin=Vector2.ZERO
var swipe_time=0.
var swipe_direction=Vector2.ZERO
var finger=Vector2.ZERO
var stick=Vector2.ZERO
var touch=false
var active_mouse=false
var pointer=Vector2.ZERO
var vibration:=false
const METER=preload("res://frame_meter.gd")
var meter=METER.new()
var frame_times:=false
var high_refresh:=false
var touch_feedback=preload("res://haptics.gd").new(self)
var controller=preload("res://controller.gd").new(self)
var orders=preload("res://orders.gd").new(self)
var pending:
	get:return orders.last()
var walk=Vector2.ZERO
var hero=Vector2.ZERO
var face=Vector2.RIGHT
var camera=Vector2.ZERO
var headroom=.0
var room_side=.0
var velocity=Vector2.ZERO
var dodge=Vector2.RIGHT
var swing=-1.
var cast=0
var cast_progress=0.
var gait=0.
var locomotion=0
var cut_hits=[]
var empowered=false
var blade_path=[]
var advance=0.
const TEMPO=CUT.BEATS[0]
const CAST_TIME=[0.,0.,.297,.525]
const CAST_RELEASE=[0.,0.,.40,.48]
var linking=false
var settle=0.
var zephyr={}
var next_echo:=.0
var grazed_stone=false
var spell_mark=Vector2.INF
var carry=0.
var pace=.0
var drive_foot=-1
var turn_from:=.0
var turn_start:=.0
var turn_finish:=.0
var length_sec=.32
var combo=0
var chain=0.
const DASH_TIME=.173
const DASH_DISTANCE=183.38
var dash=0.
var through=false
var takeoff=Vector2.INF
var counter=0.
var dodged=false
var invul=0.
var hurt=0.
var recoil=Vector2.ZERO
var shake=0.
var stop=0.
var run_time=0.
var kills=0
var hero_hp=480.
var energy=100.
var potions=3
var started=false
var renown=preload("res://renown.gd").new(self)
var level=1
var xp=0
var region=0
var checkpoint=0
var notice=""
var message_time=0.
var panel=""
var map_parent=""
var loot_count=0
var ascension=0
var rescued=[false,false,false]
var roost=-1
var survivors={}
var elegy=preload("res://elegy.gd").new(self)
var feats={"steps":0,"returns":0,"binds":0,"breaks":0,"flasks":0,"damage":0,"darts":0}
var costume=0
var sword=0
var armory=preload("res://armory.gd").new(self)
var wardrobe=preload("res://wardrobe.gd").new(self)
var records={"wins":0,"ascent":0,"fastest":.0,"rescued":0,"full":0}
var companions=preload("res://guides.gd").new(self)
var navigator=preload("res://navigation.gd").new(self)
var journal=preload("res://journal.gd").new(self)
var muted=false
var music_level=1.
var effects_level=1.
const THUMBS=preload("res://thumbs.gd")
var pad_points=PackedVector2Array(THUMBS.HOME)
var left_hand=false
var pad_scale=1.
var hints=true
const COURIER_SPRITES=25
const STUDIO=preload("res://studio.gd")
var safe_sprites:=false:
	set(value):
		safe_sprites=value
		STUDIO.safe_sprites=value
var soft_light=false
var calm=false
var ready_to_save=false
var under_title=false
var mix=preload("res://audio.gd").new(self)
var click_lock=0.
var hud
var arena=TACTICS.new()
var vows=preload("res://omens.gd").new(self)
var bestiary=preload("res://beasts.gd").new()
var aftermath=preload("res://aftermath.gd").new(self)
var painter
var impacts=preload("res://impacts.gd").new(self)
var overlay
var center=Vector2(640,360)
var bounds=Vector2(1280,720)

# A rehearsal owns its combat state. Only the immutable ink, movement
# tables and sound pool can be borrowed from the paused journey.
func _init(source=null):
	var rig=preload("res://hero.gd")
	if source==null:
		painter=rig.new()
		pond=preload("res://estuary.gd").new()
		drift=preload("res://drift.gd").new(self)
	else:
		var print_run=source.painter.book
		painter=rig.new(rig.BOOK.new(print_run.track))
		painter.weapon=source.painter.weapon
		painter.costume=source.painter.costume
		pond={"bed":false}
		drift=preload("res://drift.gd").new(self,source.drift)
		mix=source.mix

static func plane(p): return Vector2(p.x-p.y,(p.x+p.y)*.5)
static func grid(p): return Vector2(p.x*.5+p.y,p.y-p.x*.5)
static func bucket(p:Vector2)->Vector2i:
	return Vector2i((p/CELL).floor())

static func occupy(index:Dictionary,area:Rect2,value):
	var first=bucket(area.position)
	var last=bucket(area.end)
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var k=Vector2i(x,y)
			if not index.has(k):index[k]=[]
			index[k].append(value)

func build_index():
	deck_cells.clear()
	solid_cells.clear()
	stroke_cells.clear()
	reach_cells.clear()
	for area in floors:occupy(deck_cells,area.grow(34.),area)
	for base in obstacles:
		# A dash travels at most 18 units in one simulation slice.
		var size=base[1]+Vector2(24,24)
		occupy(solid_cells,Rect2(base[0]-size,2.*size),base)
		# Every part of a line is within half its span of its midpoint.
		# Two larger margins keep a sword cut or a long cast local even
		# when the end and the beginning lie in different rooms.
		var footprint=Rect2(base[0]-base[1],2.*base[1])
		occupy(stroke_cells,footprint.grow(129.),base)
		occupy(reach_cells,footprint.grow(385.),base)

func solids(p:Vector2)->Array:
	return solid_cells.get(bucket(p),NONE)

func gate_edge(p:Vector2)->Vector2:
	# The arch backs onto a solid chancel. Bevel the two returns so an
	# approaching runner slides around the jamb instead of jumping to it.
	var foot:Vector2=centers[4]
	var across=absf(p.x-foot.x)
	if p.y>foot.y-192. or across>=400.:return p
	var edge=foot.y-242.-maxf(.0,across-174.)*1.16
	if cleared[4]:
		var passable=smoothstep(.71,1.35,portal_time)*(1.-smoothstep(54.,104.,across))
		edge-=35.*passable
	p.y=maxf(p.y,edge)
	return p

func screened(q:Vector2,end:Vector2)->Array:
	var delta=(end-q).abs()
	var span=maxf(delta.x,delta.y)
	if span<24.:return solids(q)
	if span>768.:return obstacles
	var bin=bucket((q+end)*.5)
	return stroke_cells.get(bin,NONE) if span<=256. else reach_cells.get(bin,NONE)

func prop_distance(q:Vector2,d:Vector2,reach:float)->float:
	# Return the first contact with a column along the whole maneuver.
	# d is a velocity (or a projected unit direction), never renormalized.
	# A per-frame projectile step only needs the starting cell's margin.
	if reach<=.0 or d.length_squared()<.00000001:return .0
	return first_contact(q,d,reach,screened(q,q+d*reach))

func first_contact(q:Vector2,d:Vector2,reach:float,local:Array)->float:
	var end=q+d*reach
	var low=q.min(end)
	var high=q.max(end)
	for base in local:
		var r:Vector2=base[1]
		var c:Vector2=base[0]
		if c.x+r.x<low.x or c.x-r.x>high.x or c.y+r.y<low.y or c.y-r.y>high.y:continue
		var point=(q-c)/r
		var axis=d/r
		var b=-point.dot(axis)
		if b<=.0:continue
		var offset=maxf(.0,point.length_squared()-1.)
		var h=b*b-axis.length_squared()*offset
		if h<=.0:continue
		reach=minf(reach,offset/(b+sqrt(h)))
	# The three faces of the chancel meet behind the crown. Each clips
	# one side of the interval inside the wall, including oblique paths
	# whose two endpoints both lie outside.
	var foot:Vector2=centers[4]
	if low.y<=foot.y-242. and high.x>foot.x-400. and low.x<foot.x+400. and (not cleared[4] or portal_time<.71):
		var here=q-foot
		var enter=.0
		var leave=reach
		for flank in [-1.16,.0,1.16]:
			var slope=d.y+flank*d.x
			var edge=here.y+242.+flank*here.x-absf(flank)*174.
			if absf(slope)<.000001:
				if edge>=.0:return reach
				continue
			if slope<.0:enter=maxf(enter,-edge/slope)
			else:leave=minf(leave,-edge/slope)
		if leave>enter+.00001:reach=enter
	return reach

func visible_line(q:Vector2,p:Vector2)->bool:
	var span=p-q
	return span.length_squared()<.0001 or prop_distance(q,span,1.)>=.99994

func clear_bases(p:Vector2)->Vector2:
	# Projection on the normal of an ellipse. A radial push out of a wide,
	# shallow plinth can turn a northward step into an accidental strafe.
	for base in solids(p):
		var r:Vector2=base[1]
		var v:Vector2=p-base[0]
		if absf(v.x)>=r.x or absf(v.y)>=r.y:continue
		var cell=v/r
		var size=cell.length()
		if size>=1.:continue
		if size<.001:
			p=base[0]+Vector2(0.,r.y)
			continue
		var normal=cell/r
		# Intersect the ray along the normal with the conic. The stable
		# quadratic root avoids cancellation on a grazing contact.
		var dir=normal/r
		var b=cell.dot(dir)
		var c=1.-cell.length_squared()
		p+=normal*(c/(sqrt(b*b+dir.length_squared()*c)+b))
	return gate_edge(p)

static func closest_cell(cell:Vector2,lo:Vector2,hi:Vector2)->Vector2:
	# Isometric coordinates are oblique. Along a fixed u axis the nearest
	# v displacement is .6*du, from minimizing (du-dv)^2 + (du+dv)^2/4.
	var edge=cell.clamp(lo,hi)
	if edge==cell:return cell
	var fixed_x=Vector2(edge.x,clampf(cell.y+.6*(edge.x-cell.x),lo.y,hi.y))
	if edge.y==cell.y:return fixed_x
	var fixed_y=Vector2(clampf(cell.x+.6*(edge.y-cell.y),lo.x,hi.x),edge.y)
	if edge.x==cell.x:return fixed_y
	return fixed_x if plane(fixed_x-cell).length_squared()<plane(fixed_y-cell).length_squared() else fixed_y

func snap_floor(p:Vector2)->Vector2:
	var cell=grid(p)
	if not cleared[0]:
		cell=closest_cell(cell,Vector2(-348.,-348.),Vector2(5000.,348.))
	# Only the royal stair closes at this latitude. The aft deck on
	# the far side of the channel extends behind the same line.
	elif cell.x>=-1450. and (not cleared[1] or not cleared[2] or not cleared[3]):
		cell=closest_cell(cell,Vector2(-5000.,-1315.),Vector2(5000.,5000.))
	var near=deck_cells.get(bucket(cell),NONE)
	for area in near:
		if area.has_point(cell):return plane(cell)
	# If no nearby surface is close enough to rule out the adjacent
	# buckets, exhaustively project. This also handles arbitrary warps.
	var closest=cell
	var best=INF
	for test in 2:
		for area in (near if test==0 else floors):
			var low:Vector2=area.position
			var high:Vector2=area.end
			if not cleared[0]:
				low=low.max(Vector2(-348.,-348.))
				high.y=minf(high.y,348.)
			elif high.x>=-1450. and (not cleared[1] or not cleared[2] or not cleared[3]):
				low.y=maxf(low.y,-1315.)
			if low.x>high.x or low.y>high.y:continue
			if cell.distance_squared_to(cell.clamp(low,high))*.5>=best:continue
			var q=closest_cell(cell,low,high)
			var d=plane(q-cell).length_squared()
			if d<best:
				best=d
				closest=q
		if best<578.:break
	return plane(closest)

func glide(p:Vector2,v:Vector2,near:Array)->Vector2:
	# Solve the earliest time of contact with each elliptical pedestal in
	# unit-circle space. Project the remaining impulse onto the tangent in
	# screen space. A fast dodge mustn't exit on the far side of the foot.
	var earliest=1.
	var normal=Vector2.ZERO
	for base in near:
		var r:Vector2=base[1]
		var delta:Vector2=p-base[0]
		if absf(delta.x)>r.x+absf(v.x) or absf(delta.y)>r.y+absf(v.y):continue
		var point=delta/r
		var dir=v/r
		var b=-point.dot(dir)
		if b<=.0:continue
		var c=maxf(.0,point.length_squared()-1.)
		var d=b*b-dir.length_squared()*c
		if d<=.0:continue
		var t=c/(b+sqrt(d))
		if t>=earliest:continue
		earliest=t
		normal=((point+dir*t)/r).normalized()
	if earliest==1.:return v
	return v-normal*((1.-earliest)*v.dot(normal))

func supported(p:Vector2)->bool:
	return p.distance_squared_to(clear_bases(p))<.000025 and p.distance_squared_to(snap_floor(p))<.000025

func move(p:Vector2,v:Vector2)->Vector2:
	var speed=v.length_squared()
	if speed<.0000001:return p
	var near=solids(p)
	var target=gate_edge(p+glide(p,v,near)) if near else gate_edge(p+v)
	var q=snap_floor(target)
	if not near and target==p+v and q.distance_squared_to(target)<.000001:return q
	var d=q-p
	if d.dot(v)<-.001:return p
	if d.length_squared()>speed+.0001:q=p+d.limit_length(sqrt(speed))
	# Projection on a corner of two intersecting floors can run back
	# into a pillar. Keep the last clear fraction of that remaining step.
	if supported(q):return q
	var lo=.0
	var hi=1.
	for j in 9:
		var t=(lo+hi)*.5
		if supported(p.lerp(q,t)):lo=t
		else:hi=t
	return p.lerp(q,lo)



func sound(key,vol=-4.,pitch=1.,source=Vector2.INF,priority=1):
	mix.play(key,vol,pitch,source,priority)

func apply_audio():
	mix.apply()

func _on_connection(device:int,connected:bool):
	if not connected:controller.unplug(device)

func prepare():
	Input.joy_connection_changed.connect(_on_connection)
	touch=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	for v in ISLES:
		var pos=Vector2(v.x,v.y)
		centers.append(plane(pos))
		floors.append(Rect2(pos-Vector2.ONE*v.z,Vector2.ONE*2.*v.z).grow(-32))
	for v in WORLD.NESTS:
		var pos=Vector2(v.x,v.y)
		aeries.append(plane(pos))
		floors.append(Rect2(pos-Vector2.ONE*v.z,Vector2.ONE*2.*v.z).grow(-25))
	for path in ROADS: floors.append(path.grow(-21))
	for area in WORLD.TERRACES: floors.append(area.grow(-26))
	navigator.prepare()
	safe_sprites=false
	var complete=journal.load_file()
	refresh_limit()
	sword=painter.weapon
	mix.setup()
	restart()
	if complete:set_panel("victory")
	ready_to_save=true

func refresh_limit():
	# VSync remains in charge of presentation. A higher ceiling lets
	# 90, 120 and 144 Hz screens present additional simulation samples.
	Engine.max_fps=METER.CAP if high_refresh else 60

func save():
	if ready_to_save:journal.checkpoint()

func save_settings():
	if ready_to_save:journal.write()

func spawn(i,kind,delta,chief=false):
	return arena.create(i,kind,delta,chief)

func retry():
	if not journal.restore():
		fresh(false)
	else:restart()

func restart():
	elegy.clear()
	if overlay:overlay.lessons.reset()
	parry.slice=.0
	parry.locked=-1.
	dispatch.cancel()
	mix.clear()
	reset_input()
	navigator.reset()
	panel=""
	map_parent=""
	started=false
	swing=-1.
	cast=0
	cast_progress=0.
	painter.transition=null
	painter.fabric.set_up=false
	linking=false
	settle=0.
	carry=0.
	pace=.0
	drive_foot=-1
	gait=0.
	locomotion=0
	blade_path.clear()
	cut_hits.clear()
	chain=0.
	hero_hp=maximum()
	potions=maxi(2,potions)
	energy=100.
	dash=0.
	through=false
	counter=0.
	dodged=false
	takeoff=Vector2.INF
	empowered=false
	invul=0.
	hurt=0.
	recoil=Vector2.ZERO
	stop=0.
	shake=0.
	message_time=0.
	renown.reset()
	blessings.clear()
	swords.clear()
	combo=0
	velocity=Vector2.ZERO
	hero=centers[checkpoint] if roost<0 else aeries[roost]+Vector2(0,42)
	region=checkpoint
	headroom=.0
	room_side=.0
	camera=hero+camera_bias()
	face=Vector2.from_angle(PI/8.)
	turn_from=.0
	enemies.clear()
	items.clear()
	finds.reset()
	shots.clear()
	zephyr={}
	grazed_stone=false
	spell_mark=Vector2.INF
	effects.clear()
	bursts.clear()
	portal_time=2. if cleared[4] else 0.
	rites.reset()
	music_box.reset()
	lumen.reset()
	post.reset()
	if pond.a:pond.reset()
	grove.reset()
	drift.reset()
	blessing_delay=.0
	active.fill(false)
	cooldown.fill(0.)
	vows.reset()
	arena.new_run(self)
	arena.populate()
	storm.reset()
	companions.start()
	for it in remains:
		finds.place(it[0],it[1],false,null,int(it[2]) if it.size()>2 else 0)
	remains.clear()
	if not cleared[5]: drop(centers[5],2,false)
	if cleared[0]: note(TITLES[region]+"   ·   Checkpoint")
	if cleared[4] and checkpoint==4: note("The Spire   ·   Checkpoint")
	if unspent_blessings>0:set_panel("boon")

func maximum(): return 480.+(level-1)*renown.HEALTH
func note(s):
	notice=s
	message_time=2.1
func score_position(m,crit):
	# A number above the helm floats away from the face and the fixed
	# life gauge. At the top edge it comes off the exposed shoulder.
	var high=CROWN_HEIGHT[m.room] if m.boss else BAR_HEIGHT[m.kind]+18.
	var dx=1. if m.p.x>=hero.x else -1.
	var anchor=m.p+Vector2(dx*(29. if m.boss else 5.),-high)
	if anchor.y+position.y<139.:
		var w=108. if crit else 79.
		if dx*(m.p.x+position.x-center.x)>center.x-w-98.:dx=-dx
		anchor=m.p+Vector2(dx*(w+float(m.boss)*23.),-high*.59)
		if anchor.y+position.y<118.:anchor.y=118.-position.y
	return anchor

func pop(p,c,n):
	var side=-1. if p.x<hero.x else 1.
	var data={"type":"text","p":p,"v":Vector2(side*17.,-58.),"t":0.,"len":.74,"c":c,"val":n}
	effects.append(data)
	return data

func ring_fx(p,c,size,seconds=.44):
	effects.append({"type":"ring","p":p,"t":0.,"len":seconds,"c":c,"val":size})

func sparks(p,c,count,power=1.,axis=Vector2.ZERO):
	var directed=axis!=Vector2.ZERO
	for i in count:
		var v:Vector2
		if directed and i%3!=0:
			v=axis.rotated(randf_range(-.84,.84))*randf_range(198.,706.)*power
		else:
			v=Vector2.from_angle(randf()*TAU)*randf_range(92.,483.)*power
		v.y-=78.
		effects.append({"type":"spark","p":p,"v":v,"t":0.,"len":randf_range(.19,.51),
			"c":IVORY if i%4==0 else c,"val":randf_range(1.,3.2)})

func drop(p,k,thrown=true,origin=null):
	finds.place(p,k,thrown,origin)

func kill(m):
	if m.room==WRECK:
		storm.free_ray()
		return
	if m.has("fallen"):return
	if m.kind==TACTICS.SPINDLE:silk.abandon(m)
	kills+=1
	aftermath.begin(m)
	finds.scatter(m,m.boss or kills%5==0)
	renown.earn(32 if m.boss else 18)

func can_hit(m)->bool:
	return m.hp>.0 and active[m.room] and m.get("arrival",.0)<=GATE.FORMED

func strike(m,amount,dir,c,force=1.,crit=false,blade=false,stroke_phase=swing,body=hero):
	if m.hp<=0. or m.get("arrival",.0)>GATE.FORMED:return
	var exposed=1.27 if m.get("broken",.0)>.0 else 1.
	var guard=null
	if m.get("buckler",false):
		guard=arena.split_guard(m,body,blade,crit)
		exposed*=guard[1]
	var dmg=roundi(amount*exposed*(1.+renown.POWER*.01*(level-1)+loot_count*.021)*(1.65 if crit else 1.))
	m.previous=m.get("previous",m.hp/m.max)
	m.hp-=dmg
	arena.stagger(m,dmg,crit,blade,blade and empowered)
	m.hit=.15
	m.push+=dir*force*(57. if m.boss else 185.)
	if m.phase<0. and not m.boss:m.stun=.135
	var p=m.p-Vector2(0,65 if m.boss else 39)
	if m.room==WRECK:
		p=storm.lock_point()
		storm.crack()
	var impact=p
	var tangent=dir
	if blade:
		# Use the live sharp edge when the body still lies over it. A fast
		# peripheral cut can also cross *between* renders. In that case the
		# actual swept point stays on the ribbon that follows the weapon.
		var visible=painter.cut_key(face,parry.shown(swing),stroke(),drive_foot)
		var hand=hero.round()+Vector2(visible[2],visible[3])
		var point=hero.round()+Vector2(visible[0],visible[1])
		impact=Geometry2D.get_closest_point_to_segment(p,hand.lerp(point,.16),point)
		var allowance=46. if m.boss else 31.
		if cut_hits.size()>1 and impact.distance_squared_to(p)>allowance*allowance:
			var start=body+painter.edge(face,stroke_phase,stroke())
			var tip=body+painter.tip(face,stroke_phase,stroke())
			var near=Geometry2D.get_closest_point_to_segment(p,start.lerp(tip,.16),tip)
			if near.distance_squared_to(p)<impact.distance_squared_to(p):impact=near
			var across=Geometry2D.get_closest_point_to_segment(p,tip,point)
			if across.distance_squared_to(p)<impact.distance_squared_to(p):impact=across
		var vector=point-hero-painter.tip(face,maxf(.0,swing-.042),stroke())
		if vector.length_squared()>4.:tangent=vector.normalized()
	m.recoil=(dir*.81+tangent*.39)*minf(force,1.52)*(8.3 if m.boss else 13.7)
	# Let a reflected volley land as one legible number. The damage,
	# stagger, recoil and chain breaks still happen for every bolt.
	# Keep a simultaneous sword blow separate, even on the same target.
	var last=m.get("salvo")
	if not blade and last and last.t<.133 and last.source==c and last.crit==crit:
		last.damage+=dmg
		last.val=("CRIT " if crit else "")+str(last.damage)
		if m.hp<=0:kill(m)
		return
	if guard!=null:
		# The glass breaks away from its own joint. Keep a flanking
		# strike's gold contact glint on the actual blade as well.
		var guarded=guard[1]<1.
		if guarded:
			impact=guard[0]
			c=AQUA
		impacts.release(m,guard[0],tangent,AQUA,false,blade,true)
	else:impacts.release(m,impact,tangent,c,crit,blade)
	sparks(impact,GOLD if blade and guard==null else c,13 if crit else 8,1.16 if crit else .94,tangent)
	var value=pop(score_position(m,crit),GOLD if crit else (IVORY if blade else c),("CRIT " if crit else "")+str(dmg))
	value.damage=dmg
	if not blade:
		value.crit=crit
		value.source=c
		m.salvo=value
	m.last_number=value
	m.last_impact=impact
	if m.hp<=0:kill(m)

func nearest(reach,eye=hero):
	var target=null
	var score=reach*1.25
	for m in enemies:
		if not can_hit(m):continue
		var d=m.p.distance_to(eye)
		if d>=reach or not visible_line(eye,m.p):continue
		var rank=d*(1.-.24*face.dot(eye.direction_to(m.p)))
		if rank<score:
			target=m
			score=rank
	return target
func aim(reach):
	spell_mark=Vector2.INF
	var target=orders.lock(reach)
	var chosen=orders.bearing()
	if target==null:
		if chosen!=Vector2.ZERO and not touch:return chosen
		target=nearest(reach)
	if target and hero.distance_to(target.p)>1.:
		spell_mark=target.p
		return hero.direction_to(spell_mark)
	return chosen if chosen!=Vector2.ZERO else face

# Choose one stable heading per stroke. Favor groups inside a single cut
# and a continuing duel, but give a deliberate change of direction priority.
func sword_focus(reach=.0):
	var band=stroke()
	var assisted=reach<=.0
	if assisted:reach=CUT.RANGE[painter.weapon][band]
	var target=null
	var score=-INF
	var narrow=CUT.SWEEP[painter.weapon][band]<1.1
	var facing=walk.normalized() if walk.length()>.24 else face
	var chosen=orders.bearing()
	var picked=orders.lock(reach)
	if chosen!=Vector2.ZERO:facing=chosen
	for m in enemies:
		if not can_hit(m):continue
		var distance=hero.distance_to(m.p)
		if distance>reach or not visible_line(hero,m.p):continue
		var dir=hero.direction_to(m.p)
		if assisted and distance>122. and distance>swords.limit(m,dir,band):continue
		if is_same(picked,m):
			target=m
			break
		# A free click can make a precise cut without snapping to a
		# distant foe behind the player. Thumb buttons retain auto aim.
		if chosen!=Vector2.ZERO and not touch and facing.dot(dir)<.61:continue
		var value=168.-distance+facing.dot(dir)*(96. if chosen!=Vector2.ZERO else 46.)
		if m.get("focused",false) and distance<187.:value+=27.
		if m.hp<180. and distance<152.:value+=16.
		for b in enemies:
			if is_same(m,b) or not can_hit(b):continue
			var limit=244. if narrow and painter.weapon==CUT.GLASS else 161.
			if hero.distance_squared_to(b.p)>limit*limit:continue
			if dir.dot(hero.direction_to(b.p))>(.967 if narrow else .30) and visible_line(hero,b.p):
				value+=36. if narrow else 23.
		if value>score:
			score=value
			target=m
	for m in enemies:
		m.focused=is_same(m,target)
	return target

# The blade and heel positions are projected separately from their elevations.
# Check every crossed pose at low frame rates and the swept tip between them.
func stroke()->int:
	return painter.REVERSAL if empowered else combo

func slash(prev,phase,origin=hero,span=.0):
	var first=cut_hits.is_empty()
	var id=painter.weapon
	var band=stroke()
	var count=0
	var a0=maxf(.246,prev)
	var a1=minf(.55,phase)
	if a1<a0:return
	var n=maxi(1,ceili((a1-a0)*55.))
	var first_edge=painter.segment(face,a0,band,drive_foot)[1]
	var time_span=maxf(.00001,phase-prev)
	var anchor=origin.lerp(hero,(a0-prev)/time_span)
	var old=PARRY.pin(anchor,.0)+first_edge
	var p0=Vector2(old.x,old.y*PARRY.PLANE.y)
	var greenery=grove.swinging.has(bucket(origin)) or grove.swinging.has(bucket(hero))
	var flying=false
	for shot in shots:
		if shot.foe and shot.p.distance_squared_to(hero)<228.*228.:
			flying=true
			break
	if not flying:
		for m in enemies:
			if m.kind==TACTICS.SPINDLE and silk.ready(m):
				flying=true
				break
	for j in range(1,n+1):
		var instant=lerpf(a0,a1,float(j)/n)
		var blade=painter.segment(face,instant,band,drive_foot)
		var p=origin.lerp(hero,(instant-prev)/time_span)
		var base=PARRY.pin(p,.0)
		var grip=base+blade[0]
		var edge=base+blade[1]
		var hand=Vector2(grip.x,grip.y*PARRY.PLANE.y)
		var point=Vector2(edge.x,edge.y*PARRY.PLANE.y)
		if flying or greenery:
			if greenery:grove.blade(p,grip,edge,old,drift.POWER[band])
			if flying and shots:parry.meet(grip,edge,old,instant,span*(instant-prev)/time_span)
			if flying:
				for m in enemies:
					if m.kind==TACTICS.SPINDLE and silk.ready(m) and can_hit(m):
						silk.sever(m,p,grip,edge,old)
		if not grazed_stone:
			var t=prop_distance(hand,point-hand,1.)
			if t<.999 and t>.0:
				var scuff=PARRY.screen(grip.lerp(edge,t))
				var axis=(point-p0).normalized()
				grazed_stone=true
				sparks(scuff,GOLD,6,.71,axis)
				sound("spark",-14.,.87,scuff)
		for m in enemies:
			if not can_hit(m):continue
			if cut_hits.has(m):continue
			var dir=hero.direction_to(m.p)
			var radius=CUT.width(m,dir)
			if m.p.distance_squared_to(hero)>202.*202.:continue
			var angle=absf(face.angle_to(dir))
			var d=hero.distance_to(m.p)
			if angle>CUT.SWEEP[id][band] and d>35.:continue
			var q=Geometry2D.get_closest_point_to_segment(m.p,hand,point)
			var r=Geometry2D.get_closest_point_to_segment(m.p,p0,point)
			var reach=minf(q.distance_squared_to(m.p),r.distance_squared_to(m.p))
			# The shoulder and guard cover the small pocket under the hilt.
			if reach>radius*radius and (d>67. or a1<.35 or prev>.445): continue
			# The broad body volume is useful for catching an opponent on
			# the flank, but on a direct cut it can register at the feet a
			# pose too soon. Wait for the blade to cross the trunk when
			# the mark is still safely inside the next arc.
			if instant<.359 and angle<.57:
				var center_blade=painter.ground(face,painter.CONTACT,stroke())
				var middle=Geometry2D.get_closest_point_to_segment(m.p-hero,center_blade.position,center_blade.end)
				if middle.distance_to(m.p-hero)<radius-3.5:continue
			if not visible_line(p,m.p):continue
			count+=1
			if m.kind==TACTICS.SPINDLE:silk.disarm(m)
			cut_hits.append(m)
			if first and count==1:parry.hold(instant)
			var critical=combo==2 or empowered
			var power=CUT.POWER[id][band]*(1.+skills[0]*blessings.STEEL*.01)
			strike(m,power,dir,GOLD if critical else swords.tint(band),CUT.FORCE[id][band],critical,true,instant,p)
			hero_hp=minf(maximum(),hero_hp+skills[1]*blessings.SAP)
			energy=minf(100.,energy+8.+blessings.MANA*skills[1])
		p0=point
		old=edge
	if count and first:
		touch_feedback.cue(touch_feedback.BREAK if combo==2 or empowered else touch_feedback.TAP if id==CUT.GLASS else touch_feedback.SLICE)
		if combo==2 or empowered:
			companions.call_to(0,cut_hits[0])
			blessings.finish()
		shake=CUT.SHAKE[id][band]
		stop=CUT.PAUSE[id][band]
		mix.contact(cut_hits[0],combo,combo==2 or empowered)
	if id:swords.contact(phase)

func attack_held():
	return down[0] or (controller.active and controller.attack()) or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_F)

func trigger(k):
	if panel!="" or k<0 or k>4: return
	if k==4 and not started and (hero_hp>=maximum() or potions<=0):return
	# The courier turns to receive the letter. Keep that scripted look
	# out of aim assist. A tap on an enemy or a stick still wins below.
	if dispatch.age>=.0:face=Vector2.from_angle(dispatch.HOME)
	dispatch.cancel(true)
	started=true
	orders.queue(k)

func greeting()->float:
	if dispatch.kneel>.0:return dispatch.kneel
	if elegy.age>=.0 and elegy.kneel()>.0:return elegy.kneel()
	if dash<=.0 and swing<.0 and not cast and hurt<=.0:
		return maxf(maxf(post.courtesy,post.offer),lumen.offer)
	return .0

# When a hold ends during a transfer there is still momentum in the
# weapon. Fold out of the next windup while returning control immediately.
func hero_key():
	var hand=greeting()
	if hand>.0:
		if post.courtesy==post.LOWER and post.offer<=post.LOWER and hand==post.courtesy:
			return painter.resting(face,post.breath)
		return painter.kindle(face,hand)
	if hurt>.062 and swing<0. and not cast and dash<=0. and not locomotion and settle<=0.:
		return painter.recoil(face,(.27-hurt)/.208)
	if settle>0. and combo<2 and swing<0. and not cast and dash<=0.:
		return painter.pose(face,time,gait,0,settle,combo+1,.0)
	if dash>.0:return painter.leap(face,dash/DASH_TIME,drive_foot,through)
	return painter.pose(face,time,gait,locomotion,parry.shown(swing),stroke(),.0,cast,cast_progress,linking,drive_foot)

# Commit to the target immediately but let the hips lead the turn into
# the windup. This finishes before the first active sword interval.
func pivot(from:Vector2,start:float,until:float):
	turn_from=painter.BOOK.bearing(face).angle_to(painter.BOOK.bearing(from))
	turn_start=start
	turn_finish=until

func presented(phase:=-1.)->Vector2:
	if absf(turn_from)<.00001:return face
	if phase<.0:
		if dash>.0:phase=1.-dash/DASH_TIME
		elif cast:phase=cast_progress
		elif swing>=.0:phase=parry.shown(swing)
	if phase<.0 or phase>=turn_finish:return face
	# Ramp into a steady turn. A full reversal on a short windup used
	# to accelerate all the way to its midpoint and whip the wrist.
	var t:=clampf(inverse_lerp(turn_start,turn_finish,phase),.0,1.)
	const RAMP=.202
	var u=(t-.5*RAMP)/(1.-RAMP)
	if t<RAMP:u=t*t/(2.*RAMP*(1.-RAMP))
	elif t>1.-RAMP:u=1.-(1.-t)*(1.-t)/(2.*RAMP*(1.-RAMP))
	var dir=painter.BOOK.bearing(face).rotated(turn_from*(1.-u))
	return (dir*CUT.FLAT).normalized()

func cast_turn(view:Vector2):
	# Reach the target direction before the fan leaves the blade.
	pivot(view,.0,.359)

func dodge_turn(view:Vector2):
	# On an about-face, pivot over the empty shoulder. The
	# sword is already circling back around the other hip.
	pivot(view,.0,.426)
	if turn_from< -2.35:turn_from+=TAU
	turn_finish+=.17*smoothstep(1.81,3.98,absf(turn_from))

func launch_cut():
	var view=presented()
	parry.locked=-1.
	var transition=painter.LINK_END if linking and combo<2 else settle
	settle=0.
	var momentum=carry
	carry=0.
	linking=false
	combo=(combo+1)%3 if chain>0 else 0
	empowered=counter>0.
	var id=painter.weapon
	var band=stroke()
	var target=vows.unsent.focus() if not empowered else null
	var meeting=target!=null
	if meeting:
		# Meet the letter with the open guard. Reset a half-drawn chain
		# only when the sword is actually free to answer it.
		transition=.0
		momentum=.0
		combo=0
		band=0
	else:target=sword_focus()
	if target and hero.distance_to(target.p)>1.:
		face=hero.direction_to(target.p)
	elif orders.bearing()!=Vector2.ZERO:
		face=orders.bearing()
	elif walk.length()>.1:face=walk.normalized()
	# Use the matching windup when already partway through the draw.
	# In a full sprint the first two frames are replaced by the running entry.
	# A half-run has no authored sprint entry. Leave a full wrist
	# transition before the cutting interval on that supporting foot.
	swing=.076*smoothstep(.0,.73,momentum) if combo==0 else transition
	if drive_foot>=0:swing=.076 if combo==0 and drive_foot!=painter.ROOTED else .0
	length_sec=CUT.BEATS[id][band]
	swords.spent=false
	if empowered:swing=.0
	pivot(view,swing,.245)
	cooldown[0]=length_sec-CUT.seconds(id,length_sec,swing)
	swords.draw_rate=1.
	if meeting:cooldown[0]+=swords.brace(vows.unsent.timing())
	else:
		var turn=.135*smoothstep(.46,2.65,absf(turn_from))
		if momentum>.0 and band==0:turn=maxf(turn,.101)
		if momentum>.08 and band in [1,3]:turn=maxf(turn,.119)
		if drive_foot in [0,1] and band in [1,3]:turn=maxf(turn,.154)
		cooldown[0]+=swords.gather(turn)
	chain=cooldown[0]+.39
	grazed_stone=false
	grove.stroke_id+=1
	cut_hits.clear()
	blade_path.clear()
	advance=swords.step(target,band)
	if empowered:
		# Fold the return dash into the rising blade, then open a fresh
		# chain. Commit to one mark, including for a moving enemy.
		chain=.0
		next_echo=12.
		invul=maxf(.228,invul)
		counter=.0
	painter.connect_motion(self,0)
	if swing>.1:record_edge(swing,hero)
	if swing>=.19:swords.draw_blade()

func record_edge(phase,at):
	phase=parry.shown(phase)
	var sample=painter.impression(at,presented(phase),phase,stroke(),drive_foot,linking,painter.transition)
	if blade_path and absf(blade_path[-1][2]-phase)<.008:
		blade_path[-1]=sample
	else:blade_path.append(sample)

func action(k):
	if cooldown[k]>.001 or dash>0.:return false
	if k!=1 and k!=4:
		if swing>=0. and swing<.66:return false
		if cast and cast_progress<.77:return false
	if k==4 and (potions<=0 or hero_hp>=maximum()):return false
	var refund=COST[cast] if k==1 and cast and cast_progress<CAST_RELEASE[cast] else .0
	if energy+refund<COST[k]:return false
	energy=minf(100.,energy+refund)-COST[k]
	cooldown[k]=DUR[k]
	if k>=2 and overlay:overlay.lessons.learned(k)
	if k!=4:
		if post.courtesy>=.18 and chain<=.0 and counter<=.0 and settle<=.0 and swing<.0 and not cast:
			drive_foot=painter.ROOTED
		else:
			drive_foot=posmod(roundi(2.*(gait-.071)),2) if carry>=.73 and settle<=.0 else -1
		pace=.0
		locomotion=0
		gait=.0
	var view=presented()
	if k==0:
		cast=0
		launch_cut()
	elif k==1:
		dodge=walk.normalized() if walk.length()>.12 else face
		if active_mouse and walk.length()<.12 and orders.bearing()!=Vector2.ZERO:dodge=orders.bearing()
		if swipe_direction!=Vector2.ZERO:dodge=swipe_direction
		swipe_direction=Vector2.ZERO
		settle=0.
		recoil=Vector2.ZERO
		dash=DASH_TIME
		through=false
		next_echo=12.
		takeoff=hero
		empowered=false
		zephyr={"type":"wake","p":hero,"end":hero,"t":.0,"len":.374,"travel":true,
			"fire":skills[2]>0,"bent":false,"steps":PackedVector2Array([hero])}
		effects.append(zephyr)
		dodged=false
		invul=.272
		swing=-1.
		blade_path.clear()
		linking=false
		carry=0.
		# A dodge can interrupt a windup. A spell which never left the
		# sword must not consume energy or lock the spell on cooldown.
		if refund>0.:cooldown[cast]=.0
		cast=0
		face=dodge
		dodge_turn(view)
		painter.connect_motion(self,1)
		drift.skid(takeoff,dodge,1.48)
		sound("dash")
		if skills[2]:blessings.step()
	elif k in [2,3]:
		settle=0.
		face=aim(620. if k==2 else 390.)
		cast_turn(view)
		swing=-1.
		cast=k
		cast_progress=0.
		linking=false
		carry=0.
		painter.connect_motion(self,k)
		if k==3:invul=maxf(invul,.54)
		sound("fan_draw" if k==2 else "sun_draw",-9.)
	else:
		potions-=1
		feats.flasks+=1
		var recovered=roundf(minf(maximum()*.48,maximum()-hero_hp))
		hero_hp+=recovered
		pop(hero-Vector2(0,97),AQUA,"+"+str(roundi(recovered)))
		ring_fx(hero,AQUA,80.)
		sound("heal")
	return true

func release_spell():
	companions.call_to(1)
	var spell=[]
	var source=hero+painter.cast_tip(face,cast,CAST_RELEASE[cast])
	if cast==2:
		var release=painter.key_at(face,painter.cast_pose(face,2,CAST_RELEASE[2]))
		var origin=hero+Vector2(release[8],release[9])
		var offset=source-(origin-Vector2(0,42))
		var forward=face
		var wall=prop_distance(hero,origin-hero,1.)
		var blocked=wall<.99999
		# Use the precise aim point captured on press. Compensate for
		# the hand sitting a little to one side of the foot line.
		if spell_mark.is_finite() and (spell_mark-origin).dot(face)>36.:
			forward=face.rotated(clampf(face.angle_to(spell_mark-origin),-.24,.24))
		drift.sweep(hero+face*48.,face,153.,1.24)
		for i in range(-2,3):
			var dir=forward.rotated(i*.19)
			# The spearhead parts the centre. The two shorter pairs
			# trail it in time as well as angle, preserving their range.
			var speed=852.-71.*absi(i)
			shots.append({"p":origin,"offset":offset,"v":dir*speed,"len":614.79/speed,"foe":false,"id":i,"fan":true,"spell":spell,
				"from":hero,"age":0.,"source":source})
			if blocked:shots[-1].halt=hero.lerp(origin,wall)
		if blocked:
			# One impact along the steel. Still let the five blades
			# strike anything in the space before the obstruction.
			var mark=(hero-Vector2(0,51)).lerp(source,wall)
			sparks(mark,GOLD,14,.91,-face)
			effects.append({"type":"flash","p":mark,"t":.0,"len":.117,"val":.58,"c":GOLD})
			sound("spark",-8.,.71,mark)
		else:
			sparks(source,MAUVE,9,.72,face)
			effects.append({"type":"prism","p":source,"t":.0,"len":.152,"dir":face})
			touch_feedback.cue(touch_feedback.FAN)
			sound("bolt")
	else:
		drift.sweep(source,Vector2.ZERO,SUN_RADIUS,2.,.0,true)
		touch_feedback.cue(touch_feedback.BURST)
		sound("burst")
		bursts.append({"p":source,"t":0.,"struck":[],"spell":spell})
		effects.append({"type":"nova","p":source,"t":0.,"len":.79})
		sparks(source-Vector2(0,8),GOLD,33,1.68)
		shake=4.8

func sun_radius(age:float)->float:
	return SUN_RADIUS*(1.-pow(1.-clampf(age/SUN_RISE,0.,1.),2.))

func update_bursts(dt):
	for i in range(bursts.size()-1,-1,-1):
		var pulse=bursts[i]
		pulse.t+=dt
		var radius=sun_radius(pulse.t)
		for m in enemies:
			if not can_hit(m) or pulse.struck.has(m):continue
			if ground_distance(pulse.p,m.p)>radius:continue
			pulse.struck.append(m)
			if skills[1]:blessings.sip(m,pulse.get("spell",[]))
			effects.append({"type":"pillar","p":m.p,"t":0.,"len":.47})
			strike(m,495.,pulse.p.direction_to(m.p),GOLD,2.1,true)
		if pulse.t>=SUN_RISE:bursts.remove_at(i)

func perfect_step(at:Vector2):
	if dash<=.0 or dodged:return
	dodged=true
	touch_feedback.cue(touch_feedback.STEP)
	feats.steps+=1
	counter=CUT.VIGIL
	cooldown[0]=0.
	energy=minf(100.,energy+28.)
	cooldown[1]=0.
	pop(hero-Vector2(0,123),AQUA,"PERFECT STEP")
	sound("counter",-4.)
	ring_fx(at,AQUA,98.)
	sparks(at-Vector2(0,37),AQUA,8,.68,-dodge)

func damage(amount,direction=Vector2.ZERO,foe=null,action=""):
	if hero_hp<=0: return
	if dash>0.:perfect_step(hero)
	if invul>0.: return
	invul=.51
	hurt=.27
	var push=direction.normalized() if direction!=Vector2.ZERO else -face
	recoil=push*minf(158.,47.+amount*.72)
	touch_feedback.cue(touch_feedback.HURT)
	shake=4.2
	var contact=hero-Vector2(0,57)-push*16.
	effects.append({"type":"flash","p":contact,"t":.0,"len":.139,"c":RED,
		"angle":push.angle(),"val":.59})
	feats.damage+=roundi(minf(hero_hp,amount))
	hero_hp=maxf(0.,hero_hp-amount)
	sound("hurt",-6.8)
	# The red loss rides the recoiling shoulder, away from the
	# attacker and the gold numbers above its head.
	var side=signf(push.x) if absf(push.x)>.16 else (1. if face.x<=.0 else -1.)
	pop(hero+Vector2(76.*side,-38.),RED,"−"+str(roundi(amount)))
	if hero_hp<=0.:
		elegy.record(foe,action)
		sound("death")
		set_panel("death")
		elegy.fold()

# Photograph the courier at fixed distances, including between simulation
# ticks. A fast display must not spawn extra figures in the same footprint.
func trace_step(from:Vector2,start:float,finish:float,dt:float,leap:bool):
	var path=hero.distance_to(from)
	if path<.001:return
	while next_echo<=path:
		var u=next_echo/path
		var when=lerpf(start,finish,u)
		if when<(.87 if leap else .44):
			effects.append({"type":"echo","dir":presented(when),"p":from.lerp(hero,u),
				"t":dt*(1.-u),"len":.119 if leap else .123,"leap":leap,"phase":when,
				"foot":drive_foot,"run":through,"track":painter.book.track,"join":painter.transition})
		next_echo+=42.
	next_echo-=path

static func dash_progress(phase:float)->float:
	# A positive first derivative preserves immediate control. Peak speed
	# coincides with the flying knee, then the heel comes underneath us.
	return phase*(.53+phase*(1.63-1.16*phase))

func update_hero(dt):
	parry.slice=.0
	walk=Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
	if controller.active:walk=controller.moving()
	if stick_id>=0: walk=stick
	if walk.length()>.08:
		if dispatch.age>=.0:dispatch.cancel(true)
		started=true
	if not started: return
	for k in 5: cooldown[k]=maxf(0.,cooldown[k]-dt)
	energy=minf(100.,energy+dt*13.)
	chain-=dt
	counter=maxf(0.,counter-dt)
	hurt=maxf(0.,hurt-dt)
	if recoil!=Vector2.ZERO:
		var fade=exp(-19.*dt)
		hero=move(hero,recoil*((1.-fade)/19.))
		recoil*=fade
		if recoil.length_squared()<1.:recoil=Vector2.ZERO
	invul=maxf(0.,invul-dt)
	if swing>=1.:
		if linking:settle=painter.LINK_END
		linking=false
		swing=-1.
	if cast_progress>=1.:cast=0
	if not armory.ready.is_empty():armory.activate()
	if swing<0 and dash<=0 and not cast:
		var desired_dir=face
		if walk.length()>.08:
			desired_dir=walk.normalized()
			if velocity.length_squared()>4900. and desired_dir.dot(velocity)>0.:
				desired_dir=velocity.normalized().lerp(desired_dir,.79).normalized()
		elif active_mouse and orders.bearing()!=Vector2.ZERO:desired_dir=orders.bearing()
		elif controller.active and controller.pointing()!=Vector2.ZERO:desired_dir=controller.pointing()
		var turn=clampf(face.angle_to(desired_dir),-dt*20.8,dt*20.8)
		face=face.rotated(turn).normalized()
	orders.tick(dt)
	if dash>0.:
		var step=minf(dt,dash)
		var from=hero
		var before_dash=1.-dash/DASH_TIME
		dash-=step
		var phase=1.-dash/DASH_TIME
		var length=DASH_DISTANCE*(dash_progress(phase)-dash_progress(before_dash))
		var n=maxi(1,ceili(length/16.))
		for j in n:
			var prior_step=hero
			var travel=dodge*(length/n)
			if post.active(region):travel=post.avoid(hero,travel)
			hero=move(hero,travel)
			if skills[2]:blessings.dash(prior_step)
			if not zephyr.is_empty() and hero.distance_squared_to(zephyr.steps[-1])>25.:
				zephyr.steps.append(hero)
				if absf((hero-takeoff).cross(dodge))>1.3:zephyr.bent=true
		if before_dash<.568 and phase>=.568:
			through=walk.dot(dodge)>.67 and hero.distance_squared_to(takeoff)>4900.
		velocity=dodge*245.
		if dash<=0.:
			var clear=hero.distance_squared_to(takeoff)>324.
			if through and clear:
				gait=4./painter.RUN
				carry=1.
				pace=1.
				locomotion=2
				velocity=dodge*262.
			else:velocity=dodge*99. if walk.length()>.12 else Vector2.ZERO
			if clear:drift.skid(hero,dodge,1.31)
		if not zephyr.is_empty():
			zephyr.t=DASH_TIME-dash
			zephyr.end=hero
			trace_step(from,before_dash,phase,step,true)
			if dash<=0.:
				zephyr.travel=false
				zephyr={}
		return
	var speed=134. if Input.is_key_pressed(KEY_SHIFT) else 262.
	var desired=walk*speed if walk.length()>.08 else Vector2.ZERO
	var traction=2010. if desired!=Vector2.ZERO else 2540.
	if desired.dot(velocity)<0.:traction=3870.
	velocity=velocity.move_toward(desired,dt*traction)
	var before=hero
	if cast:
		var prev=cast_progress
		cast_progress=minf(1.,cast_progress+dt/CAST_TIME[cast])
		var anchor=.37 if cast==2 else .26
		# The point holds the same paving stone while the weight settles.
		if cast==3:anchor*=1.-smoothstep(.405,.481,cast_progress)*(1.-smoothstep(.621,.742,cast_progress))
		var glide=smoothstep(.19,.42,cast_progress)-smoothstep(.19,.42,prev)
		hero=move(hero,arena.approach(hero,velocity*anchor*dt+face*glide*(11. if cast==2 else 6.)))
		if prev<CAST_RELEASE[cast] and cast_progress>=CAST_RELEASE[cast]:release_spell()
	elif swing>=0.:
		var prev=swing
		swing=swords.progress(swing,dt)
		var thrust=swords.travel(prev,swing,stroke())
		if walk.dot(face)<-.3 and not empowered:thrust=Vector2.ZERO
		var speed_scale=.73-.54*smoothstep(.21,.36,swing)*(1.-smoothstep(.46,.79,swing))
		var offset=velocity*speed_scale*dt+thrust
		if empowered:
			# Retain the same collision resolution as a ground dash.
			var count=maxi(1,ceili(offset.length()/16.))
			for j in count:hero=move(hero,arena.approach(hero,offset/count))
			if prev<.16 and swing>=.16:swords.draw_blade()
			if thrust!=Vector2.ZERO and prev<.44:trace_step(before,prev,swing,dt,false)
		else:
			hero=move(hero,arena.approach(hero,offset))
			if prev<.19 and swing>=.19:swords.draw_blade()
		if prev<.68 and swing>.1:
			var steps=maxi(1,ceili((swing-prev)*26.))
			for j in range(1,steps+1):
				var u=float(j)/steps
				record_edge(lerpf(prev,swing,u),before.lerp(hero,u))
		if prev<.338 and swing>=.338:drift.cut(stroke())
		if swing>.245 and prev<.55:
			parry.track(prev,before,dt)
			slash(prev,swing,before,dt)
		if not empowered and combo<2 and prev<painter.LINK_START and swing>=painter.LINK_START:
			linking=attack_held() or orders.left[0]>0.
	else:
		settle=maxf(.0,settle-dt*1.81)
		hero=move(hero,arena.approach(hero,velocity*dt))
		var dist=hero.distance_to(before)
		var rate=dist/maxf(dt,.00001)
		drive_foot=-1
		# Control is immediate. The shoulder comes back to guard more
		# slowly than the feet brake. Keep the same cycle while changing
		# speeds and carry the free boot through the final transfer.
		if settle>0.:
			carry=.0
			return
		var speed_mix=smoothstep(144.,219.,rate) if pace>.835 else .0
		carry=move_toward(carry,speed_mix,dt*6.86)
		var stride=roundi(carry*painter.SPEEDS)
		var moving=rate>9. or stride>0
		pace=move_toward(pace,1. if moving else .0,dt*(11.7 if moving else 9.3))
		if stride==painter.SPEEDS:locomotion=2
		elif stride>0:locomotion=2+stride
		elif pace>.835:locomotion=1
		elif pace>.166:locomotion=-clampi(roundi(pace*3.),1,2)
		else:
			locomotion=0
			if not moving and pace<=.0:gait=.0
		if locomotion and dist>.0001:
			var d=(hero-before)/dist
			var ground_factor=lerpf(1.,.83,d.y*d.y)
			var cycle=lerpf(64.69,121.47,carry)*ground_factor
			var old=gait
			gait=fposmod(gait+dist/cycle,1.)
			if (old<.5 and gait>=.5) or old>gait:
				drift.step(rate)


func offer(i):
	# Write the completed court and its unspent blessing together. A pause,
	# quit or phone suspension during the ceremony keeps this exact choice.
	unspent_blessings+=1
	blessing_delay=.84 if i==5 else 1.13
	save()

func pickup(dt):
	for i in range(items.size()-1,-1,-1):
		var item=items[i]
		if not finds.step(item,dt):continue
		match item.k:
			0:
				loot_count+=item.value
				if rescued[2]:hero_hp=minf(maximum(),hero_hp+9.)
				energy=minf(100.,energy+13*item.value)
				finds.collect(0,item.value)
				sound("shard",-6.,.94+(loot_count%4)*.08)
			1:
				potions+=1
				finds.collect(1,1)
				sound("heal")
			2:
				cleared[5]=true
				checkpoint=5
				roost=-1
				hero_hp=maximum()
				potions=6
				rites.light(5)
				note("The lantern tree blooms")
				offer(5)
		sparks(hero-Vector2(0,54),item.hue,10)
		items.remove_at(i)
func check_rooms():
	var here=grid(hero)
	for i in centers.size():
		if not floors[i].grow(21.).has_point(here): continue
		if region!=i:
			region=i
			note(TITLES[i])
		seen[i]=true
		if not cleared[i] and not active[i] and started:
			active[i]=true
			for m in enemies:
				if m.room==i:arena.enter(m)
			if i==4: sound("boss")
		break
	for i in 5:
		if not active[i] or cleared[i]: continue
		var living=false
		for m in enemies:
			if m.room==i and m.hp>0: living=true
		if living: continue
		cleared[i]=true
		checkpoint=i
		roost=-1
		hero_hp=minf(maximum(),hero_hp+86.)
		sound("gate")
		shots.clear()
		ring_fx(centers[i],HUES[i],337.,.85)
		note(["The paths awaken","Moon seal restored","Sun seal restored","The stair stands open" if cleared[1] and cleared[2] else "Crossing secured","The Hollow King has fallen"][i])
		rites.light(i)
		if i in [1,2]:offer(i)
		else: save()
	if unspent_blessings==0 and cleared[4] and portal_time>=1.37 and hero.distance_to(exit_point())<43:win()
func exit_point(): return centers[4]+Vector2(0,-273)
func quest():
	if not cleared[0]: return "Defeat the Bramble-Terror"
	if not cleared[1] or not cleared[2]: return "Restore the seals   %d / 2"%(int(cleared[1])+int(cleared[2]))
	if not cleared[3]: return "Clear the Crossing"
	if not cleared[4]: return "Slay the Hollow King"
	return "Enter the starlit arch"
func goal():return navigator.step()
func win():
	if panel=="victory": return
	set_panel("victory")
	journal.finish()
	sound("victory")
	save()
func fx_tick(dt):
	for i in range(effects.size()-1,-1,-1):
		var f=effects[i]
		if f.type=="wake" and f.travel:continue
		f.t+=dt
		if f.t>=f.len:
			effects.remove_at(i)
			continue
		if f.type=="fall":aftermath.advance(f)
		if f.has("v"):
			f.p+=f.v*dt
			if f.type=="spark":
				f.v*=exp(-dt*4.83)
				f.v.y+=dt*384.
func play_tick(dt):
	if panel!="": return
	time+=dt
	renown.tick(dt)
	message_time=maxf(0.,message_time-dt)
	shake=maxf(0.,shake-dt*42.)
	fx_tick(dt)
	drift.fly(dt)
	rites.tick()
	if unspent_blessings>0 and blessing_delay>0.:
		blessing_delay=maxf(.0,blessing_delay-dt)
		if blessing_delay<=.0:
			set_panel("boon")
			return
	companions.tick(dt)
	if dispatch.age>=.0 or dispatch.rest>.0:dispatch.advance(dt)
	if under_title:
		if dispatch.age>=.0:camera=hero+camera_bias()+dispatch.backing
		return
	# Keep the time left in this slice. An impact must not cost an
	# extra frame on a slower display or an extra turn of input latency.
	if stop>0.:
		var pause=minf(stop,dt)
		stop-=pause
		dt-=pause
		if dt<=.000001:return
	update_hero(dt)
	if started:
		run_time+=dt
		if cleared[4]:portal_time+=dt
		update_bursts(dt)
		blessings.tick(dt)
		swords.tick(dt)
		storm.watch(dt)
		check_rooms()
		music_box.tick(dt)
		if panel!="": return
		arena.tick(dt)
		if panel!="":return
		arena.missiles(dt)
		if hero_hp>0: pickup(dt)
		navigator.check()
	lumen.tick(dt)
	post.tick(dt)
	var extra=.0
	var side_near=.0
	if not cleared[region] and (region<5 or region==WRECK):
		for m in enemies:
			if not m.boss or m.hp<=0. or m.room!=region:continue
			# Preserve upper-body space under the fixed boss gauge. This
			# uses the standing height, never the moving tips of the wings.
			var span=CROWN_HEIGHT[region]
			if m.has("mantle"):
				var f=smoothstep(.0,.54,m.mantle)
				span+=79.*f
				# Ease a little toward the remote side of the fight. Keep
				# both hands away from a phone’s upper corner controls.
				var x=m.p.x-hero.x
				var safe=maxf(52.,center.x-(472. if touch else 432.))
				side_near=signf(x)*clampf(absf(x)-safe,.0,94.)*f
			var ceiling=m.p.y-hero.y-span+center.y+(47. if touch else 24.)
			var near=1.-smoothstep(258.,471.,absf(m.p.x-hero.x))
			extra=clampf(121.-ceiling,.0,116. if m.has("mantle") else 78.)*near
			break
	if cleared[4] and region==4:
		# Ease the rose window into frame when approaching the open stair.
		var distance=hero-exit_point()
		var approach=1.-smoothstep(149.,324.,distance.length())
		var reveal=distance.y+439.-center.y-(47. if touch else 24.)
		extra=approach*clampf(reveal,.0,116. if touch else 103.)
	room_side=move_toward(room_side,side_near,dt*134.)
	headroom=move_toward(headroom,extra,dt*(219. if extra>headroom else 101.))
	camera=camera.lerp(hero+velocity.limit_length(255.)*.057+camera_bias()+dispatch.backing,1.-exp(-dt*11.4))

func camera_bias():
	# Favor the tall skyline and reserve space for the thumb cluster.
	# Hold this bias steady across a turn, including diagonal dodges.
	return Vector2((42. if touch else 21.) if region==0 else room_side,(-47. if touch else -24.)-headroom)

func reset_input():
	controller.release()
	walk=Vector2.ZERO
	touch_ids.clear()
	down.fill(false)
	stick_id=-1
	swipe_id=-1
	swipe_direction=Vector2.ZERO
	stick=Vector2.ZERO
	orders.clear()
	active_mouse=false
func set_panel(name):
	if name!="":
		touch_feedback.stop()
		if meter.running:meter.stop()
	if panel!=name:mix.menu(name)
	reset_input()
	if panel=="field" and name!="field":overlay.field.leave()
	if name=="field" and panel!="field":overlay.field.begin(panel)
	if panel=="armory" and name!="armory":armory.leave()
	if name=="armory":armory.begin()
	if panel=="layout":overlay.layout.cancel()
	if name=="layout":overlay.layout.open()
	if name=="dance" and panel!="dance":overlay.wedding.begin()
	if panel=="dance" and name!="dance":overlay.wedding.leave()
	if name=="letters":overlay.letters.begin(panel)
	if panel=="letters" and name!="letters":overlay.letters.leave()
	if name=="map":map_parent=panel if panel in ["pause","letters"] else ""
	var fitting=(panel=="wardrobe" or name=="wardrobe")
	panel=name
	if fitting:
		wardrobe.preview=costume
		wardrobe.present()
	if overlay:overlay.panel_changed()
	if name=="map":
		navigator.selected=navigator.pin if navigator.pin!=-1 else navigator.start()
		if map_parent=="letters":navigator.selected=overlay.letters.page
	click_lock=.11
func toggle():
	match panel:
		"":set_panel("pause")
		"pause":set_panel("")
		"layout":set_panel("settings")
		"settings","records","help","reset","wardrobe","armory":set_panel("pause")
		"map":set_panel(map_parent)
		"dance":set_panel("victory")
		"letters":set_panel("records")
		"field":set_panel(overlay.field.parent)

func choose(index):
	match panel:
		"pause","settings":
			match index:
				0: toggle()
				1: set_panel("help")
				2: muted=not muted
				3: calm=not calm
				4: set_panel("reset")
				5: set_panel("map")
				6: set_panel("records")
				7: set_panel("settings")
				8: soft_light=not soft_light
				9: hints=not hints
				THUMBS.CHANGE:set_panel("layout")
				METER.REFRESH:high_refresh=not high_refresh
				METER.TIMINGS:frame_times=not frame_times
				COURIER_SPRITES:safe_sprites=not safe_sprites
				18:
					vibration=not vibration
					if vibration:touch_feedback.play(touch_feedback.SLICE)
					else:touch_feedback.stop()
				13: set_panel("wardrobe")
				14: set_panel("armory")
				11:
					muted=false
					calm=false
					hints=true
					soft_light=false
					safe_sprites=false
					vibration=false
					high_refresh=false
					frame_times=false
					touch_feedback.stop()
					music_level=1.
					effects_level=1.
					pad_scale=1.
					left_hand=false
					pad_points=PackedVector2Array(THUMBS.HOME)
			if index in [11,METER.REFRESH]:refresh_limit()
			if index in [2,3,8,9,11,18,METER.REFRESH,METER.TIMINGS,COURIER_SPRITES]:
				apply_audio()
				sound("leaf",-9.)
				save_settings()
		"layout":overlay.layout.choose(index)
		"reset":
			if index==0:set_panel("pause")
			else:
				fresh(false)
				elegy.unfold()
		"wardrobe":wardrobe.choose(index)
		"armory":armory.choose(index)
		"field":overlay.field.choose(index)
		"help","records":
			if index==16:set_panel("letters")
			else:set_panel("field" if index==15 else "pause")
		"letters":overlay.letters.choose(index)
		"map":
			if index>=40 and index<40+WORLD.SITE_COUNT:
				navigator.selected=index-40
				sound("pin",-9.,.95+(index-40)*.019)
			elif index==10:
				var chosen=navigator.selected
				var can_visit=chosen!=navigator.nearest() or navigator.waiting(chosen)
				navigator.track(chosen if chosen!=navigator.pin and can_visit else -1)
				set_panel("")
			else:toggle()
		"death":
			if index==15:set_panel("field")
			else:
				retry()
				elegy.unfold()
		"victory":
			if index==17 and posted==7:set_panel("dance")
			elif index in [0,1]:
				fresh(index==0)
				elegy.unfold()
		"dance":
			if index==0:toggle()
			elif index==1:overlay.wedding.release()
		"boon":
			if index<0 or index>2: return
			skills[index]+=1
			unspent_blessings=maxi(0,unspent_blessings-1)
			set_panel("boon" if unspent_blessings>0 else "")
			sound("level")
			note(blessings.NAMES[index]+"   ·   "+str(skills[index]))
			save()
func fresh(harder):
	ascension=ascension+1 if harder else 0
	cleared.fill(false)
	seen.fill(false)
	seen[0]=true
	rescued.fill(false)
	posted=0
	for key in feats:feats[key]=0
	remains.clear()
	survivors.clear()
	roost=-1
	checkpoint=0
	unspent_blessings=0
	if not harder:skills.fill(0)
	loot_count=0
	kills=0
	run_time=0.
	level=1
	xp=0
	potions=3
	restart()
	save()

func _exit_tree():
	meter.stop()
	touch_feedback.stop()
	armory.finish()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if meter.running:meter.stop()
		touch_feedback.stop()
		if overlay:overlay.cancel_gestures()
		if started and panel=="" and ready_to_save: set_panel("pause")
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and ready_to_save and not under_title:toggle()
