extends Node2D
# All ground contacts use the same two coordinates as the hand-built masonry.
const WORLD = preload("res://world.gd")
const ISLES = WORLD.ISLES
const ROADS = WORLD.ROADS
const TITLES = ["The Broken Stair","Orchid Vault","The Ember Choir","The Crossing","The Shattered Spire","The Quiet Garden"]
const HUES = [Color("81ffff"),Color("c57cff"),Color("ffbb57"),Color("a7f3ff"),Color("ff7cce"),Color("7bffe2")]
const DUR = [.35,.36,1.65,5.,.85]
const COST = [0.,12.,23.,45.,0.]
# World distances are measured on the paving, with the same vertical
# foreshortening for the damage test, warning and aftershock.
const FLOOR_Y := .695
const SUN_RADIUS := 310.
const SUN_RISE := .197
const RED = Color("ff505d")
const GOLD = Color("ffcc78")
const AQUA = Color("67f9ff")
const MAUVE = Color("d192ff")
const IVORY = Color("fff5d8")
const INK = Color("0d0b1a")
const BOONS = [["Sunsteel","Your sword deals 32% more damage."],["Moonwell","Hits restore 3 health and 4 extra energy."],["Comet Heart","A dash carves a path of falling stars."]]
const TRACK = "user://spire.dat"
var floors=[]
var obstacles=[]
var centers=[]
var aeries=[]
var enemies=[]
var effects=[]
var shots=[]
var items=[]
var remains=[]
var bursts=[]
var portal_time=0.
var active=[false,false,false,false,false,false]
var cleared=[false,false,false,false,false,false]
var seen=[true,false,false,false,false,false]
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
var pending=-1
var buffer=0.
var walk=Vector2.ZERO
var hero=Vector2.ZERO
var face=Vector2.RIGHT
var camera=Vector2.ZERO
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
const TEMPO=[.414,.40,.537]
const CAST_TIME=[0.,0.,.297,.525]
const CAST_RELEASE=[0.,0.,.40,.48]
var linking=false
var echo_cooldown=0.
var carry=0.
var length_sec=.32
var combo=0
var chain=0.
var dash=0.
var counter=0.
var dodged=false
var invul=0.
var hurt=0.
var shake=0.
var stop=0.
var time=0.
var run_time=0.
var kills=0
var hero_hp=480.
var energy=100.
var potions=3
var started=false
var level=1
var xp=0
var region=0
var checkpoint=0
var notice=""
var message_time=0.
var panel=""
var loot_count=0
var ascension=0
var muted=false
var calm=false
var ready_to_save=false
var voices=[]
var sounds={}
var music=AudioStreamPlayer.new()
var click_lock=0.
var hud
var bestiary=preload("res://beasts.gd").new()
var painter=preload("res://hero.gd").new()
var overlay
var center=Vector2(640,360)
var bounds=Vector2(1280,720)

static func plane(p): return Vector2(p.x-p.y,(p.x+p.y)*.5)
static func grid(p): return Vector2(p.x*.5+p.y,p.y-p.x*.5)
func clear_bases(p):
	# A solid footprint follows the pedestal, never the decorative crown.
	for base in obstacles:
		var v=p-base[0]
		if absf(v.x)>=base[1].x or absf(v.y)>=base[1].y: continue
		var local=v/base[1]
		if local.length_squared()<1.:
			p=base[0]+(local.normalized() if local!=Vector2.ZERO else Vector2.DOWN)*base[1]
	return p
func snap_floor(p):
	var cell=grid(p)
	if not cleared[1] or not cleared[2] or not cleared[3]: cell.y=maxf(-1315,cell.y)
	if not cleared[0]:
		cell.x=maxf(-348,cell.x)
		cell.y=clampf(cell.y,-348,348)
	var best=INF
	var closest=cell
	for area in floors:
		var q=cell.clamp(area.position,area.end)
		var d=cell.distance_squared_to(q)
		if d==0: return plane(cell)
		if d<best:
			best=d
			closest=q
	return plane(closest)

func move(p,v):
	var candidate=snap_floor(clear_bases(p+v))
	# Project onto the nearest edge rather than losing speed on a diagonal.
	if v.length_squared()>.01 and (candidate-p).length_squared()<v.length_squared()*.9:
		var other=Vector2(signf(v.x),signf(v.y)*.5)
		if v.y==0: other.y=.5*signf((candidate-p).y)
		if v.x==0: other.x=signf((candidate-p).x)
		var slide=snap_floor(clear_bases(p+other.normalized()*v.length()))
		if (slide-p).dot(v)>(candidate-p).dot(v): candidate=slide
	return candidate

func sound(key,vol=-4.,pitch=1.):
	if muted or not sounds.has(key): return
	for player in voices:
		if player.playing: continue
		player.stream=sounds[key]
		player.pitch_scale=pitch
		player.volume_db=vol
		player.play()
		return

func setup_audio():
	for key in ["slash","hit","burst","dash","bolt","hurt","enemy","shard","heal","level","gate","victory","death","boss","theme"]:
		var path="res://sound/"+key+".ogg"
		if ResourceLoader.exists(path): sounds[key]=load(path)
	for i in 16:
		var v=AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	AudioServer.add_bus_effect(0,AudioEffectHardLimiter.new())
	add_child(music)
	if sounds.has("theme"):
		music.stream=sounds.theme
		music.stream.loop=true
		music.volume_db=-7
		music.play()
	AudioServer.set_bus_mute(0,muted)

func prepare():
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
	var cfg=ConfigFile.new()
	if cfg.load(TRACK)==OK:
		muted=cfg.get_value("play","muted",false)
		calm=cfg.get_value("play","calm",false)
		if cfg.has_section("run"):
			cleared=cfg.get_value("run","cleared")
			checkpoint=cfg.get_value("run","checkpoint")
			skills=cfg.get_value("run","skills")
			ascension=cfg.get_value("run","ascension")
			loot_count=cfg.get_value("run","shards")
			kills=cfg.get_value("run","kills")
			run_time=cfg.get_value("run","seconds")
			potions=cfg.get_value("run","potions")
			xp=cfg.get_value("run","xp")
			level=cfg.get_value("run","level")
			remains=cfg.get_value("run","remains",[])
			seen=cleared.duplicate()
			seen[0]=true
	setup_audio()
	restart()
	ready_to_save=true

func save():
	if not ready_to_save: return
	var cfg=ConfigFile.new()
	cfg.set_value("play","muted",muted)
	cfg.set_value("play","calm",calm)
	if panel!="victory" and (cleared[0] or ascension>0):
		var dropped=[]
		for it in items:
			if it.k!=2 and cleared[0]: dropped.append([it.p,it.k])
		for pair in [["remains",dropped],["cleared",cleared],["skills",skills],["checkpoint",checkpoint],["ascension",ascension],["shards",loot_count],["kills",kills],["seconds",run_time],["potions",potions],["xp",xp],["level",level]]:
			cfg.set_value("run",pair[0],pair[1])
	cfg.save(TRACK)

func save_settings():
	var cfg=ConfigFile.new()
	cfg.load(TRACK)
	cfg.set_value("play","muted",muted)
	cfg.set_value("play","calm",calm)
	cfg.save(TRACK)

func spawn(i,kind,delta,chief=false):
	var h=[505,670,1720][kind]*(1.+[0.,.26,.27,.54,.79,0.][i])*(1.+ascension*.55)
	if chief and i==4: h=15500*(1.+ascension*.55)
	if chief and i==3: h=5400*(1.+ascension*.55)
	if chief and i in [1,2]: h=3620*(1.+ascension*.55)
	var p=centers[i]+delta
	enemies.append({"room":i,"kind":kind,"p":p,"home":p,"hp":h,"max":h,"boss":chief,"dir":Vector2.LEFT,"phase":-1.,"target":p,"wait":.66+enemies.size()*.14,"hit":0.,"speed":0.,"seed":enemies.size()*1.732,"push":Vector2.ZERO,"cycle":0,"stun":0.,"pattern":0})

func retry():
	# Roll back rewards from the failed attempt along with its enemies.
	var cfg=ConfigFile.new()
	if cfg.load(TRACK)==OK and cfg.has_section("run"):
		kills=cfg.get_value("run","kills")
		loot_count=cfg.get_value("run","shards")
		potions=cfg.get_value("run","potions")
		xp=cfg.get_value("run","xp")
		level=cfg.get_value("run","level")
		remains=cfg.get_value("run","remains",[])
	else:
		level=1
		xp=0
		potions=3
		kills=0
		loot_count=0
	restart()
func restart():
	reset_input()
	panel=""
	started=false
	swing=-1.
	cast=0
	cast_progress=0.
	painter.initialized=false
	linking=false
	carry=0.
	gait=0.
	locomotion=0
	blade_path.clear()
	cut_hits.clear()
	chain=0.
	hero_hp=maximum()
	potions=maxi(2,potions)
	energy=100.
	dash=0.
	counter=0.
	dodged=false
	invul=0.
	hurt=0.
	stop=0.
	shake=0.
	message_time=0.
	combo=0
	velocity=Vector2.ZERO
	hero=centers[checkpoint]
	camera=hero+Vector2(0,-26)
	region=checkpoint
	face=Vector2.RIGHT
	enemies.clear()
	items.clear()
	shots.clear()
	effects.clear()
	bursts.clear()
	portal_time=2. if cleared[4] else 0.
	active.fill(false)
	cooldown.fill(0.)
	if not cleared[0]:
		active[0]=true
		spawn(0,2,Vector2(165,-24),true)
		spawn(0,0,Vector2(265,41))
		spawn(0,1,Vector2(187,121))
		drop(snap_floor(Vector2(332,116)),0,false)
	for i in [1,2,3,4]:
		if cleared[i]: continue
		spawn(i,2,Vector2(0,-68),true)
		spawn(i,0,Vector2(-193,23))
		spawn(i,1,Vector2(181,39))
		if i<4: spawn(i,i%2,Vector2(-23,143))
		if i==3: spawn(i,1,Vector2(-263,-26))
	for it in remains: drop(it[0],it[1],false)
	remains.clear()
	if not cleared[5]: drop(centers[5],2,false)
	if cleared[0]: note(TITLES[region]+"   ·   Checkpoint")
	if cleared[4]: note("Enter the starlit arch")

func maximum(): return 480.+(level-1)*60.
func note(s):
	notice=s
	message_time=2.1
func ground_distance(a:Vector2,b:Vector2)->float:
	var offset=a-b
	offset.y/=FLOOR_Y
	return offset.length()

func pop(p,c,n):
	# Send new numbers across the shoulder of an older one without
	# moving a message already being read.
	var side=-1. if p.x<hero.x else 1.
	var width=clampf(n.length()*5.,21.,75.)
	for i in 4:
		var collision=false
		for e in effects:
			if e.type!="text" or e.t>e.len-.16:continue
			if absf(e.p.x-p.x)>width+e.width or absf(e.p.y-p.y)>23.:continue
			p+=Vector2(side*(width+6.),-19.)
			collision=true
			break
		if not collision:break
	var data={"type":"text","p":p,"v":Vector2(side*17.,-58.),"t":0.,"len":.74,"c":c,"val":n,"width":width}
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
	var src=origin if origin!=null else p
	items.append({"p":p,"k":k,"t":0. if thrown else 1.,"phase":randf()*TAU,"source":src})

func kill(m):
	kills+=1
	var release=m.p-Vector2(0,51 if m.boss else 33)
	sparks(release,MAUVE,23 if m.boss else 12,1.3 if m.boss else .83)
	# Throw the prizes out of the creature's heart and land them on solid
	# ground, away from the edge and from other rewards.
	var side=1. if m.p.x>=hero.x else -1.
	var where=snap_floor(clear_bases(m.p+Vector2(48.*side,26.)))
	drop(where,0,true,release)
	if m.boss or kills%5==0:
		drop(snap_floor(clear_bases(m.p+Vector2(-53.*side,33.))),1,true,release)
	effects.append({"type":"fall","p":m.p,"t":0.,"len":.78 if m.boss else .50,"m":m})
	xp+=32 if m.boss else 18
	if xp>=75:
		xp-=75
		level+=1
		hero_hp=minf(maximum(),hero_hp+130.)
		pop(hero-Vector2(0,110),GOLD,"LEVEL "+str(level))
		ring_fx(hero,GOLD,155.)
		sound("level")

func strike(m,amount,dir,c,force=1.,crit=false,blade=false):
	if m.hp<=0.:return
	var dmg=roundi(amount*(1.+.11*(level-1)+loot_count*.021)*(1.65 if crit else 1.))
	m.hp-=dmg
	m.hit=.15
	m.push+=dir*force*(57. if m.boss else 185.)
	if m.phase<0. and not m.boss:m.stun=.135
	var p=m.p-Vector2(0,65 if m.boss else 39)
	var impact=p
	var tangent=dir.orthogonal()
	if blade:
		var hand=hero+painter.edge(face,swing,combo)
		var point=hero+painter.tip(face,swing,combo)
		var contact=Geometry2D.get_closest_point_to_segment(p,hand,point)
		impact=p+(contact-p).limit_length(48. if m.boss else 26.)
		var vector=point-hero-painter.tip(face,maxf(.0,swing-.039),combo)
		if vector.length_squared()>4.:tangent=vector.normalized()
	var last=m.get("last_number",null)
	var combine=not blade and last and last.t<.133 and last.c==c and not crit
	if combine:
		last.damage+=dmg
		last.val=str(last.damage)
		if m.hp<=0:kill(m)
		return
	var angle=tangent.angle()
	sparks(impact,GOLD if blade else c,17 if crit else 11,1.22 if crit else 1.,tangent)
	var value=pop(p-Vector2(0,65 if m.boss else 58),GOLD if crit else (IVORY if blade else c),("CRIT " if crit else "")+str(dmg))
	value.damage=dmg
	m.last_number=value
	m.last_impact=impact
	effects.append({"type":"flash","p":impact,"t":0.,"len":.162,"c":c,"val":1.31 if crit else .94,"angle":angle})
	if m.hp<=0:kill(m)

func nearest(reach):
	var target=null
	var score=reach*1.25
	for m in enemies:
		if m.hp<=0. or not active[m.room]: continue
		var d=m.p.distance_to(hero)
		if d>=reach: continue
		var rank=d*(1.-.24*face.dot(hero.direction_to(m.p)))
		if rank<score:
			target=m
			score=rank
	return target
func aim(reach):
	var m=nearest(reach)
	if m and hero.distance_to(m.p)>1: return hero.direction_to(m.p)
	return face
# Choose one stable heading per stroke. Favor groups inside a single cut
# and a continuing duel, but give a deliberate change of direction priority.
func sword_focus(reach):
	var target=null
	var score=-INF
	var facing=walk.normalized() if walk.length()>.24 else face
	if active_mouse and pointer.distance_to(center)>44.:facing=(pointer-center).normalized()
	for m in enemies:
		if m.hp<=0 or not active[m.room]:continue
		var distance=hero.distance_to(m.p)
		if distance>reach:continue
		var dir=hero.direction_to(m.p)
		var value=168.-distance+facing.dot(dir)*46.
		if m.get("focused",false) and distance<187.:value+=27.
		if m.hp<180. and distance<152.:value+=16.
		for b in enemies:
			if is_same(m,b) or b.hp<=0. or not active[b.room]:continue
			if hero.distance_squared_to(b.p)>161.*161.:continue
			if dir.dot(hero.direction_to(b.p))>.30:value+=23.
		if value>score:
			score=value
			target=m
	for m in enemies:
		m.focused=is_same(m,target)
	return target

# The blade and heel positions are projected separately from their elevations.
# Check every crossed pose at low frame rates and the swept tip between them.
func slash(prev,phase,origin=hero):
	var first=cut_hits.is_empty()
	var count=0
	var a0=maxf(.246,prev)
	var a1=minf(.55,phase)
	if a1<a0:return
	var n=maxi(1,ceili((a1-a0)*55.))
	var plane0=painter.ground(face,a0,combo)
	var p0=origin+plane0.end
	for j in range(1,n+1):
		var u=float(j)/n
		var blade=painter.ground(face,lerpf(a0,a1,u),combo)
		var p=origin.lerp(hero,u)
		var hand=p+blade.position
		var point=p+blade.end
		for m in enemies:
			if m.hp<=0. or not active[m.room] or cut_hits.has(m):continue
			var dir=hero.direction_to(m.p)
			var radius=52. if m.boss else 37.+9.5*absf(dir.y)
			if m.p.distance_squared_to(hero)>202.*202.:continue
			var angle=absf(face.angle_to(dir))
			var d=hero.distance_to(m.p)
			if angle>[1.63,1.76,2.38][combo] and d>35.:continue
			var q=Geometry2D.get_closest_point_to_segment(m.p,hand,point)
			var r=Geometry2D.get_closest_point_to_segment(m.p,p0,point)
			var reach=minf(q.distance_squared_to(m.p),r.distance_squared_to(m.p))
			# The shoulder and guard cover the small pocket under the hilt.
			if reach>radius*radius and (d>67. or a1<.35 or prev>.445): continue
			count+=1
			cut_hits.append(m)
			var critical=combo==2 or empowered
			var power=[166.,188.,255.][combo]*(1.75 if empowered else 1.)*(1.+skills[0]*.32)
			strike(m,power,dir,GOLD if critical else AQUA,1.+combo*.34,critical,true)
			hero_hp=minf(maximum(),hero_hp+skills[1]*3.)
			energy=minf(100.,energy+8.+4.*skills[1])
		p0=point
	if count and first:
		counter=0.
		shake=[2.6,3.3,4.7][combo]
		stop=[.024,.019,.038][combo]
		sound("hit",-5.,1.05-.08*combo)

func attack_held():
	return down[0] or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_F)

func trigger(k):
	if panel!="" or k<0 or k>4: return
	started=true
	buffer=.235
	pending=k
	swipe_direction=Vector2.ZERO

func launch_cut():
	var transition=linking and combo<2
	var momentum=carry
	carry=0.
	linking=false
	combo=(combo+1)%3 if chain>0 else 0
	var target=sword_focus(235.)
	if target and hero.distance_to(target.p)>1.:
		face=hero.direction_to(target.p)
	elif active_mouse and pointer.distance_to(center)>10.:
		face=(pointer-center).normalized()
	elif walk.length()>.1:face=walk.normalized()
	swing=.176 if transition else (.15*momentum if combo==0 else .0)
	length_sec=TEMPO[combo]
	cooldown[0]=length_sec*(1.-swing)
	chain=cooldown[0]+.39
	cut_hits.clear()
	blade_path.clear()
	empowered=counter>0
	advance=clampf(hero.distance_to(target.p)-103.,0.,55.) if target else 22.
	if empowered:advance+=16.
	if swing>.1:record_edge(swing,hero)

func record_edge(phase,at):
	var key=painter._hit(phase,combo)
	var sample=[at+painter.tip(face,phase,combo),at+painter.edge(face,phase,combo),phase,key]
	if blade_path and blade_path[-1][3]==key:
		blade_path[-1]=sample
	else:blade_path.append(sample)

func action(k):
	if cooldown[k]>.001 or dash>0.:return false
	if k!=1 and k!=4:
		if swing>=0. and swing<.66:return false
		if cast and cast_progress<.77:return false
	if k==4 and (potions<=0 or hero_hp>=maximum()):return false
	if energy<COST[k]:return false
	energy-=COST[k]
	cooldown[k]=DUR[k]
	if k==0:
		cast=0
		launch_cut()
	elif k==1:
		dodge=walk.normalized() if walk.length()>.12 else face
		if active_mouse and walk.length()<.12 and pointer.distance_to(center)>5.:dodge=(pointer-center).normalized()
		if swipe_direction!=Vector2.ZERO:dodge=swipe_direction
		swipe_direction=Vector2.ZERO
		dash=.173
		echo_cooldown=0.
		dodged=false
		invul=.272
		swing=-1.
		blade_path.clear()
		linking=false
		carry=0.
		# A dodge can interrupt a windup. A spell which never left the
		# sword must not consume energy or lock the spell on cooldown.
		if cast and cast_progress<CAST_RELEASE[cast]:
			energy=minf(100.,energy+COST[cast])
			cooldown[cast]=0.
		cast=0
		face=dodge
		sound("dash")
		for m in enemies:m["burned"]=false
	elif k in [2,3]:
		face=aim(620. if k==2 else 390.)
		swing=-1.
		cast=k
		cast_progress=0.
		linking=false
		carry=0.
		if k==3:invul=maxf(invul,.54)
		sound("slash",-12.,1.49 if k==2 else .65)
	else:
		potions-=1
		var recovered=minf(maximum()*.51,maximum()-hero_hp)
		hero_hp+=recovered
		pop(hero-Vector2(0,97),AQUA,"+"+str(roundi(recovered)))
		ring_fx(hero,AQUA,80.)
		sound("heal")
	return true

func release_spell():
	var source=hero+painter.cast_tip(face,cast,CAST_RELEASE[cast])
	if cast==2:
		for i in range(-2,3):
			var dir=face.rotated(i*.19)
			shots.append({"p":source+Vector2(0,42),"v":dir*759.,"len":.81,"foe":false,"id":i,
				"from":hero+face*16.,"age":0.,"source":source})
		sparks(source,MAUVE,14,1.03)
		effects.append({"type":"flash","p":source,"t":0.,"len":.18,"c":MAUVE,"val":.92})
		sound("bolt")
	else:
		sound("burst")
		bursts.append({"p":source,"t":0.,"struck":[]})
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
			if m.hp<=0 or not active[m.room] or pulse.struck.has(m):continue
			if ground_distance(pulse.p,m.p)>radius:continue
			pulse.struck.append(m)
			effects.append({"type":"pillar","p":m.p,"t":0.,"len":.47})
			strike(m,495.,pulse.p.direction_to(m.p),GOLD,2.1,true)
		if pulse.t>=SUN_RISE:bursts.remove_at(i)

func damage(amount):
	if hero_hp<=0: return
	if dash>0. and not dodged:
		dodged=true
		counter=1.55
		energy=minf(100.,energy+28.)
		cooldown[1]=0.
		pop(hero-Vector2(0,123),AQUA,"PERFECT STEP")
		sound("shard",-4.,1.16)
		ring_fx(hero,AQUA,98.)
	if invul>0.: return
	invul=.51
	hurt=.27
	shake=5.
	hero_hp=maxf(0.,hero_hp-amount)
	sound("hurt")
	pop(hero-Vector2(0,88),RED,"−"+str(roundi(amount)))
	if hero_hp<=0.:
		sound("death")
		set_panel("death")
func update_hero(dt):
	walk=Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).normalized()
	if stick_id>=0: walk=stick
	if walk.length()>.08:
		started=true
	if not started: return
	for k in 5: cooldown[k]=maxf(0.,cooldown[k]-dt)
	energy=minf(100.,energy+dt*13.)
	chain-=dt
	counter=maxf(0.,counter-dt)
	hurt=maxf(0.,hurt-dt)
	invul=maxf(0.,invul-dt)
	if swing>=1.:swing=-1.
	if cast_progress>=1.:cast=0
	if swing<0 and dash<=0 and not cast:
		var desired_dir=face
		if walk.length()>.08:desired_dir=walk.normalized()
		elif active_mouse and (pointer-center).length()>12:desired_dir=(pointer-center).normalized()
		var turn=clampf(face.angle_to(desired_dir),-dt*32.,dt*32.)
		face=face.rotated(turn).normalized()
	var issued=false
	if buffer>0. and pending>=0:
		issued=action(pending)
		if issued:pending=-1
		buffer-=dt
	if not issued and attack_held() and (pending<0 or buffer<=0 or cooldown[pending]>buffer):
		action(0)
	if dash>0.:
		var step=minf(dt,dash)
		dash-=step
		hero=move(hero,dodge*step*1060.)
		velocity=dodge*245.
		if skills[2]:
			for m in enemies:
				if active[m.room] and m.hp>0 and not m.get("burned",false) and hero.distance_to(m.p)<100:
					m.burned=true
					strike(m,288.*skills[2],dodge,MAUVE)
		echo_cooldown-=dt
		if echo_cooldown<=0.:
			effects.append({"type":"echo","p":hero,"dir":face,"t":0.,"len":.17,"c":AQUA,
				"key":painter.pose(face,time,gait,locomotion,-1.,combo,maxf(.001,dash/.173))})
			echo_cooldown+=.033
		return
	var speed=134. if Input.is_key_pressed(KEY_SHIFT) else 262.
	var desired=walk*speed if walk.length()>.08 else Vector2.ZERO
	velocity=velocity.move_toward(desired,dt*(2010. if desired!=Vector2.ZERO else 2540.))
	var before=hero
	if cast:
		var prev=cast_progress
		cast_progress=minf(1.,cast_progress+dt/CAST_TIME[cast])
		var anchor=.37 if cast==2 else .26
		var glide=smoothstep(.19,.42,cast_progress)-smoothstep(.19,.42,prev)
		hero=move(hero,velocity*anchor*dt+face*glide*(11. if cast==2 else 6.))
		if prev<CAST_RELEASE[cast] and cast_progress>=CAST_RELEASE[cast]:release_spell()
	elif swing>=0.:
		var prev=swing
		swing=minf(1.,swing+dt/length_sec)
		var thrust=smoothstep(.15,.385,swing)-smoothstep(.15,.385,prev)
		if walk.dot(face)<-.3:thrust=0.
		var speed_scale=.73-.54*smoothstep(.21,.36,swing)*(1.-smoothstep(.46,.79,swing))
		hero=move(hero,velocity*speed_scale*dt+face*advance*thrust)
		if prev<.19 and swing>=.19:sound("slash",-7.,[1.13,1.,.86][combo])
		if prev<.68 and swing>.1:
			var steps=maxi(1,ceili((swing-prev)*26.))
			for j in range(1,steps+1):
				var u=float(j)/steps
				record_edge(lerpf(prev,swing,u),before.lerp(hero,u))
		if swing>.245 and prev<.55:slash(prev,swing,before)
		if combo<2 and prev<.57 and swing>=.57:
			linking=attack_held() or (pending==0 and buffer>0.)
		if linking and not attack_held() and (pending!=0 or buffer<=0.):linking=false
	else:
		hero=move(hero,velocity*dt)
		var dist=hero.distance_to(before)
		var rate=dist/maxf(dt,.00001)
		carry=move_toward(carry,smoothstep(144.,219.,rate),dt*8.15)
		var stride=roundi(carry*5.)
		if rate<9. and stride==0:locomotion=0
		elif stride==5:locomotion=2
		elif stride==0:locomotion=1
		else:locomotion=2+stride
		if locomotion and dist>.0001:
			var d=(hero-before)/dist
			var ground_factor=lerpf(1.,.83,d.y*d.y)
			var cycle=lerpf(64.69,121.47,carry)*ground_factor
			gait=fposmod(gait+dist/cycle,1.)


func begin_hit(m):
	m.cycle+=1
	m.phase=0.
	m.dir=m.p.direction_to(hero)
	m.pattern=0
	if m.boss and m.room in [1,3,4] and m.cycle%3==1: m.pattern=3
	elif m.boss and (m.cycle%3==0 or (m.room==2 and m.cycle%2==1)): m.pattern=2
	elif m.kind==1 or (m.boss and m.cycle%2==0): m.pattern=1
	m.target=m.p+(hero-m.p).limit_length(133.)
	if m.pattern==2: m.target=m.p
	if m.pattern==3:
		m.target=hero+velocity.limit_length(180.)*.17
		m.thorns=[m.target]
		for n in (6 if m.room==4 else 3):
			var q=m.target+Vector2.from_angle(m.seed+n*TAU/(6. if m.room==4 else 3.))*155.
			if floors[m.room].has_point(grid(q)): m.thorns.append(q)
	sound("boss" if m.boss and m.pattern==2 else "enemy",-7.,.84 if m.boss else 1.18)

const THORN_RADIUS:=75.
func monster_contact(m):
	var damage_points=(41+m.room*6+18*int(m.boss))*(1.+ascension*.2)
	if m.pattern==3:
		for q in m.thorns:
			if ground_distance(hero,q)<THORN_RADIUS:damage(damage_points)
			effects.append({"type":"thorn","p":q,"t":0.,"len":.67,"val":m.room,"c":HUES[m.room]})
			ring_fx(q,RED,THORN_RADIUS,.33)
			sparks(q-Vector2(0,30),HUES[m.room],7)
		sound("burst",-8.,.76)
	elif m.pattern==1:
		var n=2 if m.boss else 0
		for i in range(-n,n+1):
			shots.append({"p":m.p,"v":m.dir.rotated(i*.235)*(310 if m.boss else 342),"len":1.68,"foe":true,"id":m.room})
		sound("bolt",-10.,.68)
	else:
		var size=blast_radius(m)
		if ground_distance(hero,m.target)<size:
			damage(damage_points)
		ring_fx(m.target,RED,size,.3)
		sparks(m.target,RED,13)
		if m.pattern==2:
			for i in 12:
				shots.append({"p":m.p,"v":Vector2.from_angle(i*TAU/12.+m.seed+m.cycle)*228.,"len":2.4,"foe":true,"id":m.room})
		sound("hit",-9.,.76)
func blast_radius(m):
	return 198. if m.pattern==2 else (115. if m.boss else 75.)
func foe_floor(m,q):
	var r=floors[m.room]
	return plane(grid(clear_bases(q)).clamp(r.position,r.end))
func update_enemies(dt):
	var preparing=0
	for m in enemies:
		if m.phase>=0 and m.phase<.62: preparing+=1
	for m in enemies:
		if m.hp<=0.: continue
		var distance=m.p.distance_to(hero)
		if not active[m.room]:
			m.dir=m.p.direction_to(hero)
			continue
		m.hit=maxf(0,m.hit-dt)
		m.stun-=dt
		m.wait-=dt
		var old=m.p
		m.p+=m.push*dt
		m.push*=exp(-dt*12.)
		if m.phase>=0:
			var before=m.phase
			m.phase+=dt/((1.12 if m.get("enraged",false) else 1.36) if m.boss else (.93 if m.kind==0 else 1.14))
			if m.phase<.46 and m.pattern==1: m.dir=m.p.direction_to(hero)
			if m.pattern==0 and m.phase>.36 and before<.62:
				m.p+=(m.target-m.p).limit_length(334.*dt)
			if before<.62 and m.phase>=.62: monster_contact(m)
			if m.phase>=1.:
				m.phase=-1.
				m.wait=(.43 if m.boss else .69)+randf()*.36
		else:
			if distance>4.: m.dir=m.p.direction_to(hero)
			var radius=307. if m.kind==1 else (139. if m.boss else 101.)
			if m.boss and m.room in [1,3,4] and m.cycle%3==0: radius=390.
			if m.boss and m.room==2: radius=181.
			if m.stun<=0 and distance<radius and m.wait<=0 and preparing<2:
				begin_hit(m)
				preparing+=1
			elif m.stun<=0:
				var flow=m.dir if distance>radius*.74 else m.dir.orthogonal()*.43*sin(time*2.+m.seed)
				if m.kind==1 and distance<124: flow=-m.dir*.47
				m.p+=flow*dt*[134.,82.,74.][m.kind]
		for b in enemies:
			if b.room!=m.room or is_same(b,m): continue
			var shift=m.p-b.p
			var dist=shift.length()
			var space=58.+22.*int(m.boss or b.boss)
			if dist<space: m.p+=shift.normalized()*(space-dist)*dt*6.
		if m.p.distance_to(hero)<49:
			m.p+=hero.direction_to(m.p)*dt*146.
		m.p=foe_floor(m,m.p)
		var travel=m.p.distance_to(old)
		m.speed=clampf(travel/maxf(.004,dt)/96.,0.,1.)
		m.motion=move_toward(m.get("motion",0.),m.speed,dt*7.)
		m.stride=fposmod(m.get("stride",m.seed)+travel/(83. if m.boss else 61.),1.)
		if m.room==4 and m.boss and not m.get("enraged",false) and m.hp<m.max*.48:
			m.enraged=true
			note("The hollow king calls his pack")
			for side in [-1,1]: spawn(4,0,Vector2(220*side,-22))
			ring_fx(m.p,RED,245.,.6)
			sound("boss",-5.,.85)
	for n in range(enemies.size()-1,-1,-1):
		if enemies[n].hp<=0: enemies.remove_at(n)
func update_shots(dt):
	for i in range(shots.size()-1,-1,-1):
		var s=shots[i]
		var before=s.get("from",s.p)
		s.erase("from")
		s.age=s.get("age",0.)+dt
		s.p+=s.v*dt
		s.len-=dt
		if s.foe:
			if hero.distance_to(Geometry2D.get_closest_point_to_segment(hero,before,s.p))<27.:
				damage((47.+s.id*6.)*(1.+ascension*.2))
				s.len=0.
		else:
			for m in enemies:
				if m.hp<=0 or not active[m.room]: continue
				if m.p.distance_to(Geometry2D.get_closest_point_to_segment(m.p,before,s.p))<38.+12*int(m.boss):
					strike(m,144.,s.v.normalized(),MAUVE,.46)
					s.len=0.
					break
		if s.len<=0: shots.remove_at(i)
func pickup(dt):
	for i in range(items.size()-1,-1,-1):
		var item=items[i]
		item.t+=dt
		if item.t>=.51 and item.t-dt<.51:
			ring_fx(item.p,[MAUVE,RED,AQUA][item.k],43.,.32)
			sparks(item.p-Vector2(0,7),[MAUVE,RED,AQUA][item.k],6,.48,Vector2.UP)
		if item.t<.59 or not started:continue
		if item.p.distance_to(hero)>148: continue
		if item.k==1 and potions>=6: continue
		item.p=item.p.move_toward(hero,dt*450.)
		if item.p.distance_to(hero)>27.: continue
		match item.k:
			0:
				loot_count+=1
				energy=minf(100.,energy+13)
				sound("shard",-6.,.94+(loot_count%4)*.08)
			1:
				potions+=1
				pop(hero-Vector2(0,93),RED,"+1 Flask")
				sound("heal")
			2:
				cleared[5]=true
				checkpoint=5
				hero_hp=maximum()
				potions=6
				sound("level")
				set_panel("boon")
		sparks(hero-Vector2(0,54),MAUVE if item.k==0 else GOLD,10)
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
				if m.room==i: m.wait=.32+fposmod(m.seed,.65)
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
		hero_hp=minf(maximum(),hero_hp+110.)
		sound("gate")
		shots.clear()
		ring_fx(centers[i],HUES[i],337.,.85)
		note(["The paths awaken","Moon seal restored","Sun seal restored","The stair stands open" if cleared[1] and cleared[2] else "Crossing secured","Enter the starlit arch"][i])
		if i in [1,2]: set_panel("boon")
		else: save()
	if cleared[4] and portal_time>=1.37 and hero.distance_to(exit_point())<43:win()
func exit_point(): return centers[4]+Vector2(0,-273)
func quest():
	if not cleared[0]: return "Defeat the Bramble-Terror"
	if not cleared[1] or not cleared[2]: return "Restore the seals   %d / 2"%(int(cleared[1])+int(cleared[2]))
	if not cleared[3]: return "Clear the Crossing"
	if not cleared[4]: return "Slay the Hollow King"
	return "Enter the starlit arch"
func goal():
	if not cleared[0]: return 0
	if region==5: return 0
	if region==4: return 4
	if region in [1,2]: return 3 if cleared[region] else region
	if not cleared[1] and not cleared[2]: return 2 if hero.x>0 else 1
	if not cleared[1]: return 1
	if not cleared[2]: return 2
	if region==0: return 1 if hero.x<0 else 2
	return 3 if not cleared[3] else 4
func win():
	if panel=="victory": return
	set_panel("victory")
	sound("victory")
	save()
func fx_tick(dt):
	for i in range(effects.size()-1,-1,-1):
		var f=effects[i]
		f.t+=dt
		if f.t>=f.len:
			effects.remove_at(i)
			continue
		if f.has("v"):
			f.p+=f.v*dt
			if f.type=="spark":
				f.v*=exp(-dt*4.83)
				f.v.y+=dt*384.
func play_tick(dt):
	if panel!="": return
	time+=dt
	message_time=maxf(0.,message_time-dt)
	shake=maxf(0.,shake-dt*42.)
	fx_tick(dt)
	if stop>0:
		stop-=dt
		return
	update_hero(dt)
	if started:
		run_time+=dt
		if cleared[4]:portal_time+=dt
		update_bursts(dt)
		check_rooms()
		if panel!="": return
		update_enemies(dt)
		update_shots(dt)
		if hero_hp>0: pickup(dt)
	camera=camera.lerp(hero+velocity.limit_length(255.)*.075+Vector2(0,-26),1.-exp(-dt*12.))

func reset_input():
	touch_ids.clear()
	down.fill(false)
	stick_id=-1
	swipe_id=-1
	swipe_direction=Vector2.ZERO
	stick=Vector2.ZERO
	pending=-1
	active_mouse=false
func set_panel(name):
	reset_input()
	panel=name
	click_lock=.11
func toggle():
	if panel=="": set_panel("pause")
	elif panel in ["pause","help","map"]: set_panel("")
func choose(index):
	match panel:
		"pause":
			match index:
				0: set_panel("")
				1: set_panel("help")
				2:
					muted=not muted
					AudioServer.set_bus_mute(0,muted)
				3: calm=not calm
				4: set_panel("reset")
			if index in [2,3]: save_settings()
		"reset":
			if index==0: set_panel("pause")
			else: fresh(false)
		"help","map": set_panel("")
		"death": retry()
		"victory": fresh(index==0)
		"boon":
			if index>2: return
			skills[index]+=1
			set_panel("")
			sound("level")
			note(BOONS[index][0]+"   ·   "+str(skills[index]))
			save()
func fresh(harder):
	ascension=ascension+1 if harder else 0
	cleared.fill(false)
	seen.fill(false)
	checkpoint=0
	if not harder: skills.fill(0)
	loot_count=0
	kills=0
	run_time=0.
	level=1
	xp=0
	potions=3
	restart()
	save()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if started and panel=="" and ready_to_save: set_panel("pause")
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and ready_to_save: toggle()
