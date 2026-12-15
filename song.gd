extends RefCounted

# The loading worker bakes these short mono phrases alongside the Ogg bank.
# The world mixer supplies the stereo image, distance and room reflections.
const RATE = 16000
# The highest bell mode is just under 3 kHz. A lower rate keeps the long
# tails inexpensive to bake and cache.
const BELL_RATE = 8000
const CALLS = ["thrush","raven","finch","dove","plover","swallow"]
var noise = RandomNumberGenerator.new()
var pcm = PackedByteArray()

func prepare() -> Dictionary:
	var songs = {}
	for kind in CALLS+["drum","crickets","wings","bell"]:
		songs["wild/"+kind] = [phrase(kind,0),phrase(kind,1)]
	return songs

func phrase(kind:String,variant:int) -> AudioStreamWAV:
	noise.seed = (kind+str(variant)).hash()
	pcm.clear()
	match kind:
		"thrush":
			note(.135,1610,2360,390,.68)
			note(.1,2440,1440,380,.83,.07)
			if variant: note(.087,2170,1720,-340,.48,.042)
			note(.13,1440,1900,540,.57,.035)
		"raven":
			note(.32,346,260,116,.87,0.,true)
			if variant: note(.233,329,264,82,.61,.154,true)
		"finch":
			for i in 3+variant:
				note(.066-i*.005,2820-i*96,1720+i*113,480,.74-.08*i,.048-i*.009)
			if not variant: note(.103,1530,2410,520,.6,.096)
		"dove":
			note(.113,384,491,24,.49)
			note(.363,497,412,45,.85,.011)
			if variant: note(.206,426,372,31,.54,.092)
		"plover":
			note(.156,1480,2210,264,.81)
			if variant: note(.126,1510,2070,273,.62,.094)
			note(.095,1950,1420,319,.46,.076)
		"swallow":
			# A liquid upstroke, a broken trill, then a soft falling answer.
			note(.096,1520,2650,195,.72)
			note(.064,2490,1760,175,.59,.028)
			for i in 3+variant:
				note(.045,2120-110*i,2490-130*i,-340,.67-.08*i,.016)
			note(.118,2120,1370,412,.52,.057 if variant else .015)
		"bell":
			bell(variant)
		"wings":
			for i in 4+variant: wing(.083+i*.004,.97-i*.18)
		"drum":
			for i in 8+variant*3:
				knock(.072-i*.002,.86-i*.046)
		"crickets":
			for i in 3+variant:
				for j in 4:
					note(.018,3820,3650,76,.58-.04*j,.16 if j==0 and i>0 else .008)
	var clip = AudioStreamWAV.new()
	clip.mix_rate = BELL_RATE if kind=="bell" else RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = pcm
	return clip

# The bells share a fifth with the pastoral score. The smaller A
# has a brighter rim and a shorter hum than the deep D.
func bell(low:int):
	var hz := 293.66 if low else 440.
	var count := roundi(BELL_RATE*(3.92 if low else 3.36))
	var wave := PackedFloat32Array()
	wave.resize(count)
	# Hum, prime, minor third, fifth and nominal. The nearly matched
	# modes of the prime and nominal beat slowly against one another.
	resonate(wave,hz*Vector4(.499,1.,1.0028,1.193 if low else 1.198),
		Vector4(.49 if low else .34,.57,.18,.42),Vector4(1.12,1.34,1.61,2.1))
	resonate(wave,hz*Vector4(1.497,2.,1.992,3.012),
		Vector4(.18,.57 if low else .68,.17,.27),Vector4(2.9,2.45,3.8,5.6))
	# Inharmonic upper rim modes flash briefly on clapper contact.
	resonate(wave,hz*Vector4(2.628,4.084,5.423,6.79),
		Vector4(.12,.18,.13,.084),Vector4(6.,9.,15.,23.))
	# A brief, soft impact underneath the ring. Fade out the last
	# half second of hum so there is no discontinuity at the cut.
	var impact := 0.
	for i in roundi(.046*BELL_RATE):
		var t := float(i)/BELL_RATE
		impact += .5*(noise.randf_range(-1.,1.)-impact)
		wave[i] = (wave[i]+.23*impact*exp(-99.*t))*smoothstep(0.,.0035,t)
	var fade := roundi(.56*BELL_RATE)
	for i in fade:
		wave[count-1-i] *= smoothstep(0.,fade,i)
	pcm.resize(count*2)
	for i in count:
		pcm.encode_s16(i*2,roundi(10400.*wave[i]))

# Recurrence for four damped sines. Bake only the audible part of each mode.
func resonate(wave:PackedFloat32Array,hz:Vector4,gain:Vector4,decay:Vector4):
	var phase := TAU*hz/BELL_RATE
	var a := Vector4()
	var b := Vector4()
	var previous := Vector4()
	var current := Vector4()
	for i in 4:
		var loss := exp(-decay[i]/BELL_RATE)
		a[i] = 2.*loss*cos(phase[i])
		b[i] = loss*loss
		current[i] = gain[i]*sin(phase[i])
	var slowest := decay[decay.min_axis_index()]
	for i in range(1,mini(wave.size(),ceili(7.*BELL_RATE/slowest))):
		wave[i] += current.dot(Vector4.ONE)
		var next := a*current-b*previous
		previous = current
		current = next

# Glide between pitches, bending above or below the line. The air column
# wavers a little even on sustained coos. Ravens have a second rough pulse.
func note(span:float,start:float,end:float,bend:float,gain:float,gap:=0.,rasp:=false):
	var silence := pcm.size()
	var first := silence+roundi(RATE*gap)*2
	var count := roundi(RATE*span)
	pcm.resize(first+count*2)
	for i in range(silence,first,2): pcm.encode_s16(i,0)
	var phase := 0.
	var breath := 0.
	for i in count:
		var t := float(i)/count
		var arch := sin(PI*t)
		var trill := sin(53.*span*t+3.*arch)
		breath = .7*breath+.3*noise.randf_range(-1.,1.)
		var hz := lerpf(start,end,t)+bend*arch
		var pulse := sin(phase*.24) if rasp else 0.
		if rasp: hz *= 1.+.14*pulse+.26*breath
		phase += TAU/RATE*hz*(1.+.014*trill+.013*breath)
		var voice := sin(phase)+.1*sin(phase*2.)+.07*breath
		if rasp:
			voice = (.47*voice+.42*sin(phase*2.)+.28*sin(phase*3.)+.35*breath)*(.72+.28*pulse)
		var envelope := arch*(1.12-.32*t+.074*trill)
		pcm.encode_s16(first+i*2,roundi(18400.*voice*envelope*gain))

# Each downstroke sweeps filtered air, followed by a lighter upstroke.
func wing(span:float,gain:float):
	var count := roundi(RATE*span)
	var first := pcm.size()
	pcm.resize(first+count*2)
	var air := 0.
	var low := 0.
	for i in count:
		var t := float(i)/count
		var sweep := sin(PI*t)
		air += (.15+.34*sweep)*(noise.randf_range(-1.,1.)-air)
		low += .06*(air-low)
		var weight := sin(TAU*t)
		weight *= weight*(1.-t)
		pcm.encode_s16(first+i*2,roundi(31000.*gain*weight*(air-low)))

# Short, hollow resonances with a noisy attack, accelerating down the trunk.
func knock(span:float,gain:float):
	var first := pcm.size()
	pcm.resize(first+roundi(RATE*span)*2)
	var hz := noise.randf_range(595.,663.)
	for i in roundi(RATE*span):
		var t := float(i)/RATE
		var phase := TAU*hz*t
		var wood := sin(phase)+.46*sin(2.39*phase)+.42*noise.randf_range(-1.,1.)
		pcm.encode_s16(first+i*2,roundi(17500.*gain*wood*exp(-168.*t)))
