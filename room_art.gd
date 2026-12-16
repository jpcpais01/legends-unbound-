extends RefCounted

# Room coordinates stay relative to the center 960x540, with 240px of
# additional return walls on each side for a phone's wider field of view.
const INTERIORS = [
	preload("res://art/rooms0.png"), preload("res://art/rooms1.png"),
	preload("res://art/rooms2.png"), preload("res://art/rooms3.png")
]
const WICKS = [
	[Vector2(397,65),Vector2(407,72),Vector2(557,65),Vector2(567,72),Vector2(227,195)],
	[Vector2(283,10),Vector2(685,10),Vector2(475,146),Vector2(738,199),Vector2(750,216)],
	[Vector2(425,164),Vector2(535,164)],
	[Vector2(413,141),Vector2(423,134),Vector2(433,141),Vector2(527,141),
	 Vector2(537,134),Vector2(547,141),Vector2(194,187),Vector2(766,187)]
]

const MOTION = preload("res://art/room_motion.png")
const AMBER = Color("ffc059")
const SKY = Color("9bdfff")

static func stamp(a,src:Rect2,point:Vector2,angle:float,tint:=Color.WHITE,scale:=Vector2.ONE):
	a.draw_at(point,angle,scale)
	a.draw_texture_rect_region(MOTION,Rect2(-src.size*.5,src.size),src,tint)
	a.draw_at(Vector2.ZERO)

static func cloth(a,kind:int,t:float,i:int):
	var x := 93.+774.*i
	var phase := t*1.76+2.7*i
	var top := Vector2(x-42,48)
	var light := .65
	# Both corners of the banner stay on their hooks. The folds travel
	# down the cloth, picking up stronger light on the leading surface.
	for j in 12:
		var u := (j+1.)/12.
		var wave := sin(phase-4.1*u)+.37*sin(phase*1.8-7.*u)
		var lower := Vector2(x-42+u*u*8.*wave,48+u*168-u*u*(1.9+1.6*wave))
		var value := .66+.07*wave
		var up := Color(light,light,light+.045)
		var low := Color(value,value,value+.045)
		var w := Vector2(84,0)
		var uv := Vector2(470+kind*88,14*j)
		var size := Vector2(896,968)
		a.draw_primitive(PackedVector2Array([top,top+w,lower+w,lower]),
				PackedColorArray([up,up,low,low]),PackedVector2Array([uv/size,(uv+w)/size,
				(uv+Vector2(84,14))/size,(uv+Vector2(0,14))/size]),MOTION)
		top = lower
		light = value
	a.draw_texture_rect_region(MOTION,Rect2(x-52,48,104,172),Rect2(i*108,kind*176,104,172))

static func fire(a,t:float):
	var flicker := .063*sin(17.*t)+.048*sin(11.*t)+.066*sin(5.*t)
	var frame := floori(t*24.)%40
	a.halo(Vector2(480,195),Color("ff6822"),101.,.31+flicker)
	a.draw_texture_rect_region(MOTION,Rect2(426,134,108,84),
			Rect2(224+112*(frame%6),348+88*floori(frame/6.),108,84))
	a.halo(Vector2(480,217),Color("ffb94b"),76.,.22+.6*flicker)
	a.draw_texture_rect(a.falloff,Rect2(336,215,288,123),false,Color(1.,.54,.21,.23+flicker*.8))
	if a.gear.reduced_motion: return
	for i in 8:
		var age := fposmod(t*(.67+.1*(i%4))+.37*i,1.)
		var p := Vector2(480+sin(i*8.3)*30+sin(t*3+i)*5,208-age*83).round()
		a.draw_rect(Rect2(p,Vector2(2,3)),Color(1,.82,.39,1.-age))
		a.halo(p,Color("ff7416"),8.,.65*(1.-age))

static func orrery(a,t:float):
	var center := Vector2(480,103)
	var ring := Rect2(674,194,116,116)
	for i in 2:
		var tilt := .41 if i else -.54
		var axis := t*.68+i*1.4
		var width := .065+.93*absf(cos(axis))
		stamp(a,ring,center,tilt,Color.WHITE,Vector2(width,1.))
		var jewel := center+Vector2(0,52.).rotated(tilt+PI*i)
		a.halo(jewel,AMBER,19.,.46)
		a.diamond(jewel,3.,Color("fff1bf"))
	stamp(a,Rect2(552,194,112,112),center,t*.17)
	a.halo(center,Color("ffe5a0"),47.,.39+.11*sin(t*2.))
	# Catch the moving light on the bottles in sequence.
	for i in 7:
		var p := Vector2(516+22*i,167) if i<3 else Vector2(779+(i-3)*24,233)
		var shine := pow(maxf(0.,cos(t*1.7-i*.51)),14.)
		if shine<.03: continue
		a.halo(p,SKY,19.,shine*.49)
		a.draw_line(p-Vector2(0,6),p+Vector2(0,6),Color(1,1,.97,shine))
		a.draw_line(p-Vector2(4,0),p+Vector2(4,0),Color(1,1,.97,shine))

static func mill(a,t:float):
	var wheel := Rect2(226,0,232,232)
	var turn := t*.31+.008*sin(t*1.7)
	stamp(a,wheel,Vector2(486,109),turn,Color(.08,.04,.12,.52))
	stamp(a,wheel,Vector2(480,101),turn,Color(.94,.88,.84))
	# The axle sits behind the nearer table, candles and open grain sack.
	a.draw_texture_rect_region(MOTION,Rect2(361,126,238,96),Rect2(226,240,238,96))
	if a.gear.reduced_motion: return
	for i in 13:
		var u := fposmod(i*.618+t*(.15+.04*(i%3)),1.)
		var p := Vector2(360+u*239,134+31*sin(i*31.7+u*6.)+u*66.)
		a.draw_rect(Rect2(p.round(),Vector2(2,2)),Color(1.,.91,.58,sin(PI*u)*.74))

static func chapel(a,t:float):
	for i in 2:
		var root := Vector2(255+450*i,-6)
		var swing := sin(t*1.98+i*2.2)*.103+.018*sin(t*1.3)
		var bowl := root+Vector2(0,116).rotated(swing)
		stamp(a,Rect2(475,189,58,144),root+Vector2(0,72).rotated(swing),swing)
		a.halo(bowl,AMBER,49.,.32+.08*sin(4.*t+i))
		# Each wisp leaves from where the censer was at emission.
		for j in 12:
			var u := fposmod(t*.47+j/12.,1.)
			var birth := t-u/.47
			var x := root.x-12.*sin(birth*1.98+i*2.2)+u*10.*sin(4.*u+t)
			a.halo(Vector2(x,96-u*87),Color("ebdeec"),9.+u*14.,.16*(1.-u))
	var strength := .22+.12*sin(1.48*t)
	a.halo(Vector2(480,74),SKY,112.,strength)
	for i in 16:
		var angle := TAU*i/16.
		var p := Vector2(480,74)+Vector2.from_angle(angle)*62.
		a.halo(p,Color("d4f7ff"),21.,.55*pow(maxf(0.,cos(angle-t*.84)),8.))

static func window_light(a,kind:int,t:float):
	var tint := SKY if kind==3 else Color("ffdf97")
	var windows := [207,328,625,712] if kind==3 else ([454,500] if kind==1 else [248,673])
	for x in windows:
		var drift: float = t*.62+x*.021
		var beam := .24+.095*sin(drift)+.05*cos(t*1.7-x)
		var at := Vector2(x+69+sin(drift)*9.,199)
		a.draw_at(at,-.51+.02*sin(drift))
		a.draw_texture_rect(a.falloff,Rect2(-42,-204,84,408),false,Color(tint,beam))
		a.draw_texture_rect(a.falloff,Rect2(-27,-190,13,367),false,Color(tint,beam*.65))
		a.draw_at(Vector2.ZERO)
		a.draw_texture_rect(a.falloff,Rect2(at+Vector2(-67,71),Vector2(258,86)),false,Color(tint,beam*.69))
	if a.gear.reduced_motion: return
	for i in 32:
		var age := fposmod(t*(.1+.018*(i%4))+i*.386,1.)
		var p := Vector2(windows[i%windows.size()]+age*134+sin(i*4.8)*43+cos(t+i)*9,79+age*239)
		var strength := sin(age*PI)*(.55+.35*sin(t*2.+i))
		a.draw_rect(Rect2(p.round(),Vector2.ONE*(1+i%2)),Color(1.,.96,.79,strength))

static func flame(a,wick:Vector2,t:float):
	var f := sin(t*11.+wick.x)*.45+sin(t*6.+wick.y)*.55
	var tip := wick+Vector2(f*3.,-6.-f*2.)
	a.halo(wick,Color("ffae38"),43.+7.*f,.32+.1*f)
	a.draw_colored_polygon(PackedVector2Array([wick+Vector2(-3,1),tip,wick+Vector2(3,1),
			wick+Vector2(0,6)]),Color("ff892a"))
	a.draw_line(wick+Vector2.DOWN*4,tip.lerp(wick,.35),Color("fffad4"),3.)

static func draw(a,kind:int,t:float):
	if a.gear.reduced_motion: t *= .42
	a.draw_texture(INTERIORS[kind],Vector2(-240,0))
	for i in 2: cloth(a,kind,t,i)
	match kind:
		0: fire(a,t)
		1: orrery(a,t)
		2: mill(a,t)
		3: chapel(a,t)
	window_light(a,kind,t)
	for wick in WICKS[kind]: flame(a,wick,t)
	if kind!=3:
		for x in [-30,1054]: flame(a,Vector2(x,392),t)
