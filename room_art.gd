extends RefCounted

# Room coordinates stay relative to the center 960x540, with 240px of
# additional return walls on each side for a phone's wider field of view.
const INTERIORS = [
	preload("res://art/rooms0.png"), preload("res://art/rooms1.png"),
	preload("res://art/rooms2.png"), preload("res://art/rooms3.png")
]
const PEOPLE = preload("res://art/rooms_people.png")
const FEET = Vector2(582,343)
const COSTUMES = [
	"della", "bryn", "willa", "finn", "sorrel", "noll", "bea", "orin",
	"nell", "pippa", "linn", "fen", "ivo", "ada", "moss", "per", "hester",
	"lark", "tomas", "rosa", "clem", "opal", "sol", "maris", "arden", "abel"
]
const WICKS = [
	[Vector2(397,65),Vector2(407,72),Vector2(557,65),Vector2(567,72),Vector2(227,195)],
	[Vector2(283,10),Vector2(685,10),Vector2(475,146),Vector2(738,199),Vector2(750,216)],
	[Vector2(425,164),Vector2(535,164)],
	[Vector2(413,141),Vector2(423,134),Vector2(433,141),Vector2(527,141),
	 Vector2(537,134),Vector2(547,141),Vector2(194,187),Vector2(766,187)]
]

static func fire(a,t:float):
	var flicker := .065*sin(17.*t)+.045*sin(11.*t)
	a.halo(Vector2(480,195),Color("ff872d"),107.,.32+flicker)
	a.halo(Vector2(480,244),Color("ffe381"),68.,.12+.6*flicker)
	for i in 12:
		var age := fposmod(t*(.67+.1*(i%4))+.37*i,1.)
		var p := Vector2(480+sin(i*8.3)*33+sin(t*3+i)*5,208-age*76).round()
		a.draw_rect(Rect2(p,Vector2(2,3)),Color(1,.82,.39,1.-age))
		a.halo(p,Color("ff7416"),8.,.65*(1.-age))

static func atmosphere(a,kind:int,t:float):
	for wick in WICKS[kind]:
		var f := sin(t*11.+wick.x)*.45+sin(t*6.+wick.y)*.55
		a.halo(wick,Color("ffae38"),43.+7.*f,.32+.1*f)
		a.draw_line(wick+Vector2.DOWN*3,wick+Vector2(f*2.,-5.-f*2.),Color("fffad4"),2.)
	if kind==0: fire(a,t)
	# Drifting grains pick up the light only as they cross a shaft.
	for i in 28:
		var age := fposmod(t*(.09+.018*(i%4))+i*.386,1.)
		var p := Vector2(239+(i%2)*404+age*134+sin(i*4.8)*48+cos(t+i)*7,79+age*239)
		var strength := sin(age*PI)*(.55+.35*sin(t*2.+i))
		a.draw_rect(Rect2(p.round(),Vector2.ONE*(1+i%2)),Color(1.,.96,.79,strength))

static func draw(a,kind:int,t:float,resident:int=0,id:String="") -> void:
	a.draw_texture(INTERIORS[kind],Vector2(-240,0))
	atmosphere(a,kind,t)
	a.draw_texture_rect(a.falloff,Rect2(FEET-Vector2(41,14),Vector2(90,31)),false,Color("0d0716d4"))
	var slot := COSTUMES.find(id)
	if slot<0: slot = resident
	# Hold the open palm briefly and blink once as the sleeve descends.
	var tick := floori(t*10.)%35
	var pose := 0
	if tick<17:
		pose = [0,1,1,2,2,3,3,4,4,4,4,3,5,6,6,7,7][tick]
	var source := Vector2((slot%2*8+pose)*72,floori(slot/2.)*132)
	a.draw_texture_rect_region(PEOPLE,Rect2(FEET-Vector2(40,130),Vector2(72,132)),
			Rect2(source,Vector2(72,132)))
