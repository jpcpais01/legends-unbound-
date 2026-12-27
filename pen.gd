extends Node2D

# Both the battlefield and the field guide paint the same articulated
# creatures. Their clocks, drawing targets and pose data are independent.
const TACTICS = preload("res://encounters.gd")
const AQUA = Color("67f9ff")
const FLOOR_Y := .695
const SOFT=preload("res://art/bloom.tres")
# White texel on the centre of bloom. Use the same canvas texture for
# the seed and its glimmer so the renderer can batch neighbouring lights.
const SEED=Rect2(128.,128.,1.,1.)
const FLARE=preload("res://art/lightning.tres")
const HEARTH=preload("res://art/hearth.png")
const RUNES = preload("res://art/spells.png")
const RED = Color("ff505d")
const GOLD = Color("ffcc78")
const HUES = [Color("81ffff"),Color("c57cff"),Color("ffbb57"),Color("a7f3ff"),Color("ff7cce"),Color("7bffe2"),Color("ffb29c"),Color("a7baff")]
const ARCS = preload("res://art/arcs.png")
var time=0.
var paper:Node2D
var eye_line=Vector2.ZERO
var etchings={}

func halo(p,c,r,gain=.45):
	paper.draw_texture_rect(SOFT,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,Color(c,gain))
func pool(p,c,r,gain=.45):
	var size=Vector2(r,r*.43)
	paper.draw_texture_rect(SOFT,Rect2(p-size,size*2.),false,Color(c,gain))
func flare(p,c,r,angle=0.,gain=1.):
	paper.draw_set_transform(p,angle)
	paper.draw_texture_rect(FLARE,Rect2(-r,-r,2*r,2*r),false,Color(c,gain))
	paper.draw_set_transform(Vector2.ZERO)

func flame(at:Vector2,size:float,seed_value:float,gain:float,cover:float=1.):
	# A scalar flipbook with two differently fed bowls. The same
	# heat-to-ink ramp also lights the Choir guardian's sweeping flame.
	var q=fposmod(time*(21.34+2.6*cos(seed_value))+seed_value*11.37,32.)
	var side=posmod(floori(seed_value*9.),2)
	var z=Vector2(size*(.966+.03*cos(time*4.+seed_value)),size)
	var rect=Rect2((at-z*Vector2(64,113)).round(),(Vector2(128,128)*z).round())
	var source=Rect2(side*128,floorf(q)*128,128,128)
	var head=eye_line.distance_to(at-Vector2(0,39*size))
	var heat=(.85+.108*clampf(gain,.0,1.))*(.05+.95*smoothstep(23.,71.,head))*cover
	draw_texture_rect_region(HEARTH,rect,source,Color(fposmod(q,1.),1.,1.,heat))
	var flutter=.82+.095*cos(q*PI/8.)+.085*sin(q*PI/4.)
	halo(at-Vector2(0,size*23.),Color("ff8326"),size*105.,gain*heat*flutter*.36)

func rune(key:String,at:Vector2,size:Vector2,angle:float=0.,tint:Color=Color.WHITE,pivot:=Vector2(.5,.5)):
	draw_set_transform(at,angle)
	draw_texture_rect_region(RUNES,Rect2(-pivot*size,size),etchings[key],tint)
	draw_set_transform(Vector2.ZERO)

func seal(key:String,at:Vector2,radius:float,angle:float,gain:float):
	if radius<1. or gain<.012:return
	var x=Vector2.from_angle(angle)
	var y=Vector2(-x.y,x.x)
	var axis=Vector2(1.,FLOOR_Y)*radius/220.
	paper.draw_set_transform_matrix(Transform2D(x*axis,y*axis,at))
	paper.draw_texture_rect_region(RUNES,Rect2(-240,-240,480,480),etchings[key],Color(1.13,1.11,1.12,gain))
	paper.draw_set_transform(Vector2.ZERO)

func edge_wave(at:Vector2,radius:float,hue:Color,width:float):
	if radius<1. or hue.a<.02:return
	paper.draw_set_transform(at,0.,Vector2(1.,FLOOR_Y))
	paper.draw_arc(Vector2.ZERO,radius,0.,TAU,80,hue,width,true)
	paper.draw_set_transform(Vector2.ZERO)

# Narrow, square-ended filaments use the same stamp as the sparks.
# The transform is local to this stroke. Like flare(), call only at the
# default drawing transform so that no following sprite inherits the turn.
func filament(start:Vector2,end:Vector2,hue:Color,width:float):
	var step:=end-start
	var length:=step.length()
	if length<.001:return
	var x:=step/length
	paper.draw_set_transform_matrix(Transform2D(x,Vector2(-x.y,x.x),start))
	paper.draw_texture_rect_region(SOFT,Rect2(0.,-.5*width,length,width),SEED,hue)
	paper.draw_set_transform(Vector2.ZERO)

func threads(at:Vector2,hue:Color,age:float,radius:float,height:float,count:int,gain:float):
	for j in count:
		var u=fposmod(age*1.3+.712*j,1.)
		var t=j*2.39+u*1.7
		var point=at+Vector2(cos(t)*radius*(.54+.45*sin(j*9.67)),sin(t)*radius*.37-u*height)
		var pulse=gain*sin(u*PI)
		if j%4==0:flare(point,hue,14.+6.*sin(j),t,pulse)
		else:
			paper.draw_texture_rect_region(SOFT,Rect2(point-Vector2(.8,0),Vector2(1.6,2.+3.*pulse)),SEED,Color(hue,pulse))
			if j%3==0:halo(point,hue,11.,.4*pulse)

func ground_distance(a:Vector2,b:Vector2)->float:
	var offset=a-b
	offset.y/=FLOOR_Y
	return offset.length()

func warn_ground(p:Vector2,radius:float,u:float,many:=false):
	var light=RED.lerp(Color("ff7a47"),u)
	pool(p,light,radius*1.52,.19+.21*u)
	seal("field" if many else "glyph",p,radius,.16+.49*u,.88)
	edge_wave(p,radius,Color(RED,.87),2.)
	edge_wave(p,radius*(.13+.87*sqrt(u)),Color(GOLD,.96),1.6+u*.85)
	if u>.74:
		var burn=smoothstep(.74,1.,u)
		for j in 4:
			var a=j*PI*.5+u*.49+.16
			flare(p+Vector2(cos(a),FLOOR_Y*sin(a))*radius,GOLD,27.,a,burn)
		threads(p,RED,u,radius,56.,7,burn)
