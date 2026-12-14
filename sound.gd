extends Node
# Short precomputed mono voices. No per-frame sample generation.
var voices = []
var sounds = []
var cursor = 0
var muted = false

func _ready():
	for k in 8:
		var v = AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for a in [[450,70,.15,.4],[135,42,.14,.16],[250,850,.33,.15],[450,48,.67,.24],[940,1880,.32,0],[180,60,.27,.25],[550,1100,.6,.01]]:
		var clip = AudioStreamWAV.new()
		var data = PackedByteArray()
		var n = int(a[2]*22050)
		data.resize(n*2)
		var phase = 0.
		for i in n:
			var u = float(i)/n
			phase += TAU*lerpf(a[0],a[1],sqrt(u))/22050.
			var value = (sin(phase)+sin(phase*1.5)*.33+randf_range(-1,1)*a[3])*pow(1-u,2)*minf(u*90,1)
			data.encode_s16(i*2,int(value*7700))
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		clip.data = data
		sounds.append(clip)

func play(k):
	if muted: return
	cursor = (cursor+1)%voices.size()
	var v = voices[cursor]
	v.stream = sounds[k]
	v.pitch_scale = randf_range(.92,1.08)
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
