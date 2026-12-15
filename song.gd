extends RefCounted

# The loading worker bakes these short mono phrases alongside the Ogg bank.
# The world mixer supplies the stereo image, distance and room reflections.
const RATE = 16000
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
			# D and A, shared by the pastoral score and the cloister.
			# The clapper and partials die away before the bronze hum.
			var hz := 293.66 if variant else 440.
			var count := roundi(RATE*1.17)
			pcm.resize(count*2)
			for i in count:
				var t := float(i)/RATE
				var phase := TAU*hz*t
				var ring := sin(phase)+.35*sin(.5*phase)+.19*sin(phase*1.006)
				var strike := .48*sin(phase*2.39)+.32*sin(phase*3.13)
				var decay := (ring+strike*exp(-9.*t))*exp(-3.7*t)
				var weight := smoothstep(0.,.004,t)*(1.-smoothstep(1.,1.17,t))
				pcm.encode_s16(i*2,roundi(12400.*decay*weight))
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
	clip.mix_rate = RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = pcm
	return clip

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
