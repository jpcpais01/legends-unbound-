extends RefCounted

# A single clock for both score stems. Ambience follows the player across
# thresholds, and only the nearest two areas can overlap at any one time.
const PLACES=["clock","orchid","forge","belfry","summit","garden","bellwater","hull"]
const STREAMS=[
	"theme","pulse","wind","slash","hit","burst","dash","bolt","hurt",
	"shard","heal","level","gate","victory","death","boss"]
const BLADE=preload("res://swordplay.gd")
const SHORT=preload("res://silk.gd").CUES+preload("res://hunt.gd").CUES+preload("res://procession.gd").SOUND+BLADE.SOUNDS[1]+BLADE.SOUNDS[2]+BLADE.SPECIAL+preload("res://blessings.gd").CUES+preload("res://aftermath.gd").CUES+preload("res://rites.gd").CHIMES+preload("res://chimes.gd").NOTES+[
	"vellum","signet","flight","ashfall","song","wade","wade2","wade3","panes","spin","splinter",
	"board0","board1","board2","board3","moss0","moss1","moss2","moss3",
	"skycall","unfurl","dive","unfasten","strained","fling","static","strike",
	"boot0","boot1","boot2","boot3","boot4","perish","collapse","spark",
	"first_cut","cross_cut","last_cut","rend","shatter","parry","counter",
	"leather","timber","carapace","steel","bind","roots","hammer","spit","buckler",
	"fan_draw","sun_draw","unfold","leaf","clasp","pin","bottle","diadem","reversal","stir","nuzzle"]
const ALERTS=["jaw","hex","bramble","weaver","warden","keeper","crown","silk","guard"]
const IMPACT=["leather","leather","timber","carapace","steel","carapace","steel","carapace","steel"]
const INTERVAL={"bind":.073,"quartz":.091,"silkwake":.091,"buckler":.086,"splinter":.084,"strike":.115,"spark":.097,"shard":.135,"parry":.119,"perish":.147,
	"starstone":.125,"infall":.18,"migrate":.24,"dew":.171,
	"shards":.139,"cinders":.14,"wings":.09,"shaft":.115,
	"leaf":.057,"pin":.097,"level":.3,"shatter":.24,"heal":.27}
const STRONG=["bind","parry","shatter","counter","level","victory","death","hurt","hammer","burst","gate","unfasten","skycall"]
var a
var sounds={}
var direct=[]
var objects=[]
var stems=AudioStreamSynchronized.new()
var score:AudioStreamPlayer
var wind:AudioStreamPlayer
var valse:AudioStreamPlayer
var dance_gain:=.0
var local=[]
var next={}
var elapsed:=.0
var combat:=.0
var music_gain:=.0
var room_gain:=.0
var pass_at:=-1.
var blade_pitch:=1.
var quiet:=.0
var feet:=0
var pace:=0
var rng=RandomNumberGenerator.new()

func _init(game):
	a=game
	rng.seed=13

func player(bus):
	var p=AudioStreamPlayer.new()
	p.bus=bus
	a.add_child(p)
	return p

static func library()->Dictionary:
	var bank={}
	for data in [[STREAMS+PLACES,".ogg"],[SHORT+ALERTS,".wav"]]:
		for key in data[0]:
			var stream=load("res://sound/"+key+data[1])
			if stream:bank[key]=stream
	return bank

func setup():
	if sounds.is_empty():sounds=library()
	for key in ["theme","pulse","wind"]+PLACES:sounds[key].loop=true
	for i in 12:
		var p=AudioStreamPlayer2D.new()
		p.max_distance=1260.
		p.attenuation=.81
		p.panning_strength=1.07
		p.bus="Effects"
		a.add_child(p)
		objects.append({"p":p,"priority":0,"at":-1.})
		if i<10:direct.append({"p":player("Effects"),"priority":0,"at":-1.})
	stems.stream_count=2
	stems.set_sync_stream(0,sounds.theme)
	stems.set_sync_stream(1,sounds.pulse)
	stems.set_sync_stream_volume(1,-80.)
	score=player("Score")
	score.stream=stems
	score.volume_db=-80.
	wind=player("Effects")
	wind.volume_db=-80.
	wind.stream=sounds.wind
	for i in 2:
		var p=player("Effects")
		p.volume_db=-80.
		local.append({"p":p,"zone":-1,"gain":.0})
	apply()
	score.play()
	wind.play()

func apply():
	# Update the bus to include sounds already playing, even when paused.
	AudioServer.set_bus_mute(0,a.muted)
	for entry in [["Score",a.music_level],["Effects",a.effects_level]]:
		var bus=AudioServer.get_bus_index(entry[0])
		AudioServer.set_bus_mute(bus,entry[1]<=.0)
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,entry[1])))

func clear():
	next.clear()
	pass_at=-1.
	blade_pitch=1.
	for group in [direct,objects]:
		for v in group:
			v.p.stop()
			v.at=-1.
			v.priority=0
	quiet=.0

func room_sound(dt):
	var index:int=a.region
	var location=index
	var into=this_isle(index)
	var slot=local[0] if local[0].gain<local[1].gain else local[1]
	if local[0].zone!=index and local[1].zone!=index:
		# A checkpoint reload can teleport across the map between frames.
		# Discard the quieter voice and fade up from zero on the new island.
		slot.p.stream=sounds[PLACES[location]]
		slot.p.volume_db=-80.
		slot.zone=index
		slot.gain=.0
		slot.p.play(fposmod(elapsed,slot.p.stream.get_length()))
	for layer in local:
		if layer.zone<0:continue
		var dest=into if layer.zone==index else .0
		layer.gain=move_toward(layer.gain,dest,dt*.63)
		if layer.gain<=.0 and layer.zone!=index:
			layer.zone=-1
			layer.p.stop()
		else:layer.p.volume_db=-16.+linear_to_db(maxf(.0001,layer.gain*room_gain))
	wind.volume_db=-19.5+linear_to_db(maxf(.0001,room_gain*(1.46-.61*into)))

func this_isle(index:int)->float:
	var offset:Vector2=a.grid(a.hero-a.centers[index]).abs()
	return 1.-.84*smoothstep(a.ISLES[index].z*.72,a.ISLES[index].z+168.,maxf(offset.x,offset.y))

# Only load the balcony score when an invitation is accepted. Its first
# beat has its own clock, independent of the two battlefield stems.
func dance():
	if not valse:valse=player("Score")
	valse.stream=load("res://sound/valse.ogg")
	valse.stream.loop=true
	dance_gain=.0
	valse.volume_db=-80.
	valse.play()

func update(delta):
	var dt=minf(.16,delta)
	elapsed+=dt
	var busy=a.panel=="" and a.started and a.active[a.region] and a.region not in [5,a.BELLWATER] and not a.cleared[a.region]
	var energy=1. if busy and a.region==4 else .77 if busy else .0
	quiet=maxf(.0,quiet-dt)
	combat=move_toward(combat,energy,dt*(1.19 if busy else .54))
	# Keep space for the cue that confirms a counter, a gate or a defeat.
	var target=.37 if a.panel in ["victory","death"] else .79 if a.panel!="" else 1.
	if a.panel=="dance":target=.0
	if valse and valse.stream:
		var upstairs=a.panel=="dance"
		dance_gain=move_toward(dance_gain,1. if upstairs else .0,dt*(3.84 if upstairs else 2.77))
		valse.volume_db=-5.4+linear_to_db(maxf(.0001,dance_gain))
		if dance_gain<=.0 and not upstairs:
			valse.stop()
			valse.stream=null
	if quiet>.0:target*=.65
	if a.music_box.nearby and not a.cleared[a.BELLWATER]:target*=.62
	music_gain=move_toward(music_gain,target,dt*(3.25 if target<music_gain else .96))
	room_gain=move_toward(room_gain,.31 if a.panel!="" else 1.-.52*combat,dt*1.71)
	score.volume_db=-7.65+linear_to_db(maxf(.0001,music_gain))
	stems.set_sync_stream_volume(1,linear_to_db(maxf(.0001,combat)))
	room_sound(dt)

func play(key,volume=-4.,pitch=1.,point=Vector2.INF,priority=1):
	if a.muted or a.effects_level<=.0 or not sounds.has(key):return
	var spatial=point!=Vector2.INF
	if spatial and a.hero.distance_squared_to(point)>880.*880.:return
	if next.get(key,-1.)>elapsed:return
	if key in STRONG:priority=3
	var voice=null
	for v in (objects if spatial else direct):
		if not v.p.playing and v.at<elapsed:
			voice=v
			break
		if v.priority>=priority:continue
		if voice==null or v.priority<voice.priority or (v.priority==voice.priority and v.at<voice.at):
			voice=v
	if voice==null:return
	if key in INTERVAL:next[key]=elapsed+INTERVAL[key]
	if key in ["level","gate","counter","shatter","collapse","burst","hurt"]:quiet=.32
	var p=voice.p
	voice.at=elapsed
	voice.priority=priority
	if spatial:p.position=point
	p.stream=sounds[key]
	p.pitch_scale=pitch
	p.volume_db=volume
	p.play()

static func species(m):
	# The Courier is striking the steel yoke on the ray.
	if m.boss and m.room==7:return 8
	return 2+m.room if m.boss else [0,1,2,7,8][m.kind]

func swing(key:String,band:int):
	# A clenched return is drier and a shade quicker. Off the chain,
	# let a single cut breathe. Keep the accents behind actual contact.
	var linked=elapsed-pass_at<.603
	pass_at=elapsed
	var wobble=rng.randf_range(-.034,.034)
	if absf(1.+wobble-blade_pitch)<.01:wobble=clampf(-wobble+.014,-.04,.04)
	blade_pitch=1.+wobble
	var strength=[-10.2,-11.7,-9.6,-7.8][band]
	play(key,strength-(1.4 if linked else .0),blade_pitch,Vector2.INF,2)

func warning(m):
	var note=(.944 if m.enraged else 1.)*rng.randf_range(.956,1.049)
	play(ALERTS[species(m)],-7.5 if m.boss else -10.,note,m.p,2)

func contact(m,combo,heavy):
	var note=(1.03-combo*.036)*rng.randf_range(.94,1.061)
	play(IMPACT[species(m)],-8.6 if heavy else -8.,note,m.p,2)
	if heavy:play("rend",-12.6,note,Vector2.INF,2)

func step_on(rate,soil_type:int=0):
	if rate<51. or a.panel!="":return
	feet=(feet+rng.randi_range(1,4))%5
	var gain=lerpf(-20.9,-16.2,smoothstep(83.,255.,rate))-combat*5.
	var moss=((soil_type>>4)&7)/7.
	pace=(pace+rng.randi_range(1,3))%4
	var pitch=rng.randf_range(.92,1.06)
	if moss>=.43:
		play("moss%d"%pace,gain,pitch-.067*moss,Vector2.INF,0)
	elif (soil_type&128)!=0:
		play("board%d"%pace,gain,pitch,Vector2.INF,0)
	else:
		play("boot%d"%feet,gain-2.85*moss,pitch-.084*moss,Vector2.INF,0)

func menu(name):
	if name in ["boon","victory","death"]:return
	play("clasp" if name=="" else "unfold" if name=="map" else "leaf",-8.9,1.,Vector2.INF,0)
