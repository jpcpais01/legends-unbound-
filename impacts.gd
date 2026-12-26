extends RefCounted

# A cut throws little pieces of the surface it struck. Ballistic motion
# is evaluated from the contact time, independent of render frequency.
const ACCENT=[Color("f494ff"),Color("ff993c"),Color("ffbc61"),Color("ff90eb"),
	Color("ff913d"),Color("93ffd8"),Color("ffe974"),Color("7cdaff"),Color("ffd086"),Color("53f3ff")]
const CATCH=["catch0","catch1","catch2"]
const GRAVITY=1680.
var a

func _init(world):
	a=world

func release(m,at:Vector2,along:Vector2,hue:Color,heavy:bool,blade:bool,glass:=false):
	var surface:int=9 if glass else a.mix.species(m)
	var hard:=surface in [4,6,8,9]
	var accent:Color=ACCENT[surface]
	var axis:Vector2=along if along.length_squared()>.04 else Vector2.RIGHT
	var count=6 if heavy else 4
	if glass:count=9
	elif not blade:count-=1
	var height=clampf(m.p.y-at.y,18.,144.)
	var origin:=at+Vector2(0,height)
	var seed:float=m.seed+.108*m.hp+at.x*.055
	var veil:=.74 if heavy or glass else .61
	var bits=[]
	for idx in count:
		var step=seed+3.69*idx
		var forward=cos(step*7.4)
		var turn=sin(step*5.7)
		var force=(1.15 if heavy else .87)*(.96+.29*forward)
		var d:=axis.rotated(1.34*turn)
		var cross=1. if idx%2==0 else -1.
		var v=(d*239.+axis.orthogonal()*(193.+31.*forward)*cross)*force
		var lift=(155.+turn*45.-axis.y*67.)*force
		var flight:float=(lift+sqrt(lift*lift+2.*height*GRAVITY))/GRAVITY
		var rebound:float=clampf((GRAVITY*flight-lift)*(.27 if hard else .18),32.,156.)
		var key:="fleck%d_%d"%[surface,idx%3]
		bits.append([key,v,lift,flight,rebound,turn*4.85,turn*15.+forward*8.,
			((.93 if glass else .57)+.14*forward+.085*float(heavy)+.14*float(idx==0))])
	var source:=1 if glass else 2 if heavy else (0 if hard or surface in [1,2] else 1)
	a.effects.append({"type":"cut","p":at,"base":origin,"axis":axis,
		"t":.0,"len":veil,"air":height,"bits":bits,"accent":accent,
		"key":CATCH[source],"c":hue,"blade":blade,"heavy":heavy})

func foot(f,b):
	# A sharp impulse fades as the chips slow. After the first contact
	# their horizontal motion damps rapidly against the stone.
	var t:float=minf(f.t,b[3])
	var extra:float=f.t-t
	return f.base+b[1]*(t*(1.-.61*t)+extra*.21*(1.-extra))

func elevation(f,b):
	var t:float=f.t-b[3]
	if t<0.:return maxf(.0,f.air+f.t*(b[2]-.5*GRAVITY*f.t))
	return maxf(.0,t*(b[4]-.5*GRAVITY*t))

func floor_view(f):
	var fade=1.-smoothstep(.0,.236,f.t)
	if fade>.0:
		a.pool(f.base,f.accent,126. if f.heavy else 88.,fade*.31)
	var life=1.-smoothstep(f.len*.67,f.len,f.t)
	for b in f.bits:
		var z:float=elevation(f,b)
		if z<34.:
			a.pool(foot(f,b),a.INK,17.,life*.91*(1.-z/34.))

func draw(f):
	var elapsed:float=f.t
	var age:=clampf(elapsed/(.199 if f.heavy else .16),.0,1.)
	# The cutting edge makes an asymmetric catch, then sheds a warm
	# streak at a tangent. Give the silhouette back to the target early.
	if age<1.:
		var size=(1.18 if f.heavy else .89)*(1. if f.blade else .73)
		var intensity=(.51 if a.soft_light else 1.)*(1.-smoothstep(.08,.99,age))
		var profile=Vector2(157.+91.*age,111.-71.*age)
		var angle:float=f.axis.angle()
		a.halo(f.p,f.c,105.*size,.51*intensity)
		a.halo(f.p,f.accent,73.*size,.86*intensity)
		a.rune(f.key,f.p,profile*size,angle,Color(1.,1.,1.,intensity))
		a.flare(f.p,a.IVORY,51.*size,angle+.15,intensity)
	var age_s=clampf(elapsed/f.len,.0,1.)
	var alpha=smoothstep(.0,.065,age_s)*(1.-smoothstep(.71,1.,age_s))
	for bit in f.bits:
		var z:float=elevation(f,bit)
		var where:Vector2=foot(f,bit)-Vector2(0,z)
		var spin:float=bit[5]+(minf(elapsed,bit[3])+.25*maxf(.0,elapsed-bit[3]))*bit[6]
		var turn:=.56+.44*absf(cos(spin*1.78))
		var heat:=1.-smoothstep(.14,.74,age_s)
		var ink:=Color(1.+heat*.57,1.+heat*.45,1.+heat*.31,alpha)
		a.rune(bit[0],where,Vector2(22.,18.*turn)*bit[7],spin,ink)
		if heat>.1:a.halo(where,f.accent,15.,heat*.51)
