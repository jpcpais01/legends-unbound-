extends Node
# Short precomputed mono voices. No per-frame sample generation.
var voices = []
var sounds = []
var cursor = 0
var variation = RandomNumberGenerator.new()
var muted = false
var boots = AudioStreamPlayer.new()
var foot = AudioStreamWAV.new()
var splash = AudioStreamWAV.new()

func _ready():
	variation.seed = 8704
	# A quiet heel transient followed by the shorter scrape of a sole.
	add_child(boots)
	var bytes = PackedByteArray()
	bytes.resize(5600)
	var rng = RandomNumberGenerator.new()
	rng.seed = 561
	var grit = 0.
	for i in 2800:
		var t = i/22050.
		grit = lerpf(grit,rng.randf_range(-1.,1.),.38)
		var heel = sin(TAU*(131.-t*430.)*t)*exp(-53.*t)
		var scuff = grit*(exp(-31.*t)+.67*exp(-absf(t-.047)*58.))
		bytes.encode_s16(i*2,int(5300.*(heel+scuff)))
	foot.format = AudioStreamWAV.FORMAT_16_BITS
	foot.mix_rate = 22050
	foot.data = bytes
	splash.format = AudioStreamWAV.FORMAT_16_BITS
	splash.mix_rate = 22050
	var foam = PackedByteArray()
	foam.resize(9800)
	for i in 4900:
		var t = i/22050.
		grit = lerpf(grit,rng.randf_range(-1.,1.),.78)
		var spray = grit*.73*exp(-absf(t-.033)*27.)
		var plop = sin(TAU*t*(276.+t*1297.))*exp(-34.*t)
		foam.encode_s16(i*2,int(7900.*(plop+spray)))
	splash.data = foam
	for k in 8:
		var v = AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for a in [[380,95,.19,.4],[162,54,.24,.16],[250,850,.33,.15],[450,48,.67,.24],[940,1880,.32,0],[180,60,.27,.25],[550,1100,.6,.01],[370,240,.21,.03],[740,1200,.29,.02]]:
		var clip = AudioStreamWAV.new()
		var data = PackedByteArray()
		var n = int(a[2]*22050)
		data.resize(n*2)
		var phase = 0.
		var air = 0.
		for i in n:
			var u = float(i)/n
			phase += TAU*lerpf(a[0],a[1],sqrt(u))/22050.
			var noise = rng.randf_range(-1,1)
			var value = (sin(phase)+sin(phase*1.5)*.33+noise*a[3])*pow(1-u,2)*minf(u*90,1)
			match sounds.size():
				0:
					# Filtered rush peaks just before the blade connects.
					air = lerpf(air,noise,.36-.28*u)
					value = (air*1.7+.17*sin(phase))*pow(sin(PI*u),2)
				1:
					var crack = noise*exp(-28*u)
					var steel = sin(1911.*u)+.53*sin(3053.*u)+.3*sin(4127.*u)
					value = crack+sin(phase)*1.25*exp(-7*u)+.36*steel*exp(-4*u)
				7:
					value = (sin(phase)+sin(phase*2.03)*.61+noise*.42)*exp(-6*u)
				8:
					value = (sin(phase)+sin(phase*1.51)*.41)*sin(PI*u)*(1.-u)
			data.encode_s16(i*2,int(value*7700))
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		clip.data = data
		sounds.append(clip)

	# A fast attack transient, material resonance and a slower low thump.
	# Keep the sound random stream independent of gameplay and loot rolls.
	for k in range(9,16):
		var clip = AudioStreamWAV.new()
		var data = PackedByteArray()
		var count = int(22050*[.28,.19,.24,.31,.52,.39,.47][k-9])
		data.resize(count*2)
		var low = 0.
		var crackle = 0.
		for i in count:
			var t = i/22050.
			var noise = rng.randf_range(-1.,1.)
			low = lerpf(low,noise,.22)
			var body = sin(TAU*(79.+68.*exp(-t*40.))*t)*exp(-23.*t)
			var snap = (noise-low)*exp(-116.*t)
			var wave = 0.
			match k:
				9: # ringing plate
					wave = .69*body+snap+.29*exp(-14.*t)*(sin(7311*t)+.64*sin(14527*t)+.36*sin(21491*t))
				10: # brittle bone and chips
					wave = .64*body+snap+noise*.62*exp(-60.*absf(t-.032))+sin(2357*t)*.4*exp(-43.*t)
				11: # cloth and leather
					wave = body+1.35*low*exp(-22.*t)+.48*snap
				12: # wing rush
					wave = low*1.6*pow(sin(PI*i/count),2)+.18*body
				13: # fire
					if rng.randf()<.002: crackle = 1.
					crackle *= .96
					wave = (low*1.19+noise*crackle+.25*body)*sin(PI*i/count)
				14: # shattering ice
					wave = .65*snap+.54*body+.28*exp(-10*t)*(sin(t*10434)+sin(t*13871)+sin(t*17580))
				15: # thunder
					wave = snap+body+low*1.7*exp(-6*t)+.43*sin(t*303)*exp(-7*t)
			data.encode_s16(i*2,clampi(roundi(wave*12100),-32767,32767))
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		clip.data = data
		sounds.append(clip)

func contact(kind,heavy,thrust):
	var pitch = .77 if heavy else (1.16 if thrust else 1.)
	play([10,11,11,9][kind],pitch)
	if heavy: play(1,.75,-5.)

func enemy_swing(kind):
	play([0,12,8,15][kind],[.78,1.21,.66,.82][kind],-4.)

func step(side,speed,wet=false):
	if muted: return
	boots.stream = splash if wet else foot
	boots.pitch_scale = .92+.06*side+minf(speed,200.)*.0006
	boots.volume_db = -16.+minf(speed,200.)*.041
	boots.play()

func play(k,pitch=1.,volume=0.):
	if muted: return
	cursor = (cursor+1)%voices.size()
	var v = voices[cursor]
	v.stream = sounds[k]
	v.volume_db = volume-3.
	v.pitch_scale = pitch*variation.randf_range(.94,1.06)
	v.play()

const MUSIC = [preload("res://art/sunspire.ogg"),preload("res://art/nightfall.ogg")]
var music = AudioStreamPlayer.new()

func score(area):
	if not music.is_inside_tree():
		add_child(music)
		music.volume_db = -10
	if music.stream != MUSIC[area]:
		music.stream = MUSIC[area]
		music.play()
	music.stream_paused = muted
