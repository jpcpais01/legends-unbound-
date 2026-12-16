extends RefCounted

# The art shares one registration point per resident. Transform each
# joint about its parent so an apple, book or lamp travels with the hand.
const PEOPLE = preload("res://art/rooms_people.png")
const FEET = Vector2(582,343)
const COSTUMES = [
	"della", "bryn", "willa", "finn", "sorrel", "noll", "bea", "orin",
	"nell", "pippa", "linn", "fen", "ivo", "ada", "moss", "per", "hester",
	"lark", "tomas", "rosa", "clem", "opal", "sol", "maris", "arden", "abel"
]
enum { LISTEN, SPEAK, SHOW, ACCEPT, DECLINE, BROWSE }
var slot := 0
var action := LISTEN
var age := 0.
var phrase := 0.
var gesture := Vector3.ZERO # open palm, presenting hand, nod
var attention := 0.

func enter(person):
	slot = COSTUMES.find(person.id)
	if slot<0: slot = person.look
	gesture = Vector3.ZERO
	attention = 0.
	respond(LISTEN)

func respond(next:int,seconds:=0.):
	action = next
	age = 0.
	phrase = seconds

func advance(dt:float,shopping:bool):
	age += dt
	attention = lerpf(attention,float(shopping),1.-exp(-dt*5.5))
	var target := Vector3.ZERO
	var beat := sin(age*6.4)
	match action:
		SPEAK:
			var hold := 1.-smoothstep(phrase*.58,phrase,age)
			target = Vector3(.69+.19*beat,.32-.19*beat,.35*sin(age*6.-.6))*hold
		SHOW: target = Vector3(.94,.93,.52)*(1.-smoothstep(.57,1.4,age))
		ACCEPT: target = Vector3(.54,1.,1.15)*(1.-smoothstep(.19,.62,age))
		DECLINE: target = Vector3(-.25,-.2,.65)*(1.-smoothstep(.12,.52,age))
		BROWSE: target = Vector3(.3,.4,.45)*(1.-smoothstep(.16,.66,age))
	gesture = gesture.lerp(target,1.-exp(-dt*10.))

static func pivot(point:Vector2,angle:float) -> Transform2D:
	return Transform2D(angle,point-point.rotated(angle))

func piece(a,part:int,xform:Transform2D,light:Color):
	var src := Rect2(part*88,slot*136,88,136)
	a.draw_set_transform_matrix(Transform2D(0.,a.ui_offset)*xform)
	a.draw_texture_rect_region(PEOPLE,Rect2(-44,0,88,136),src,light)

func draw(a,kind:int,time:float):
	var phase := slot*2.39996
	var t := time*(.93+.025*(slot%7))
	var breath := sin(t*2.54+phase)
	var shift := sin(t*1.41+phase*.6)
	var glance := smoothstep(.62,.99,sin(t*.94+phase))
	var offer := minf(.78,gesture.y+.17*attention+.37*glance)
	var nod := gesture.z+.46*glance+.19*attention
	var flicker := .5 if a.gear.reduced_motion else .5+.5*sin(time*11.+.55*sin(time*7.))
	var light := Color(1.+.07*flicker,.98+.04*flicker,.96) if kind==0 else Color.WHITE
	var feet := Transform2D(0.,FEET-Vector2(0,130))
	a.draw_at(FEET+Vector2(14,3),.15,Vector2(1.,.32))
	a.halo(Vector2.ZERO,Color("130c1e"),61.,.53)
	a.draw_at(Vector2.ZERO)
	a.draw_texture_rect(a.falloff,Rect2(FEET-Vector2(36,9),Vector2(70,21)),false,Color("0d0716d4"))
	piece(a,0,feet,light)
	var torso := feet*pivot(Vector2(0,58),.054*shift-.082*gesture.x-.042*nod)
	torso.origin.y -= 1.15*breath
	# Far sleeve turns outward. The forearm opens a little later.
	var arm := torso*pivot(Vector2(-12,35),.29*gesture.x+.078*shift)
	var palm := arm*pivot(Vector2(-17,55),.91*gesture.x+.14*sin(2.42*t+phase-.6)+.13*attention)
	piece(a,1,arm,light)
	piece(a,2,palm,light)
	piece(a,3,torso,light)
	var head := torso*pivot(Vector2(-3,28),-.21*nod-.046*sin(2.54*t+phase-.55))
	var blink := fposmod(t+phase,4.7)
	var frame := 6
	if blink>4.56 or (slot%3==0 and blink>4.3 and blink<4.39): frame = 7
	elif action==SPEAK and age<phrase and time>0.:
		var mouth := sin(age*25.+.7*sin(age*13.))+.4*sin(age*7.)
		if mouth>-.28: frame = 9 if mouth>.65 else 8
	piece(a,frame,head,light)
	var sleeve := torso*pivot(Vector2(12,36),.29*offer+.043*cos(2.54*t+phase))
	var hand := sleeve*pivot(Vector2(15,53),.12*offer+.053*sin(2.54*t+phase-.94))
	piece(a,4,sleeve,light)
	piece(a,5,hand,light)
	a.draw_at(Vector2.ZERO)
	if slot in [5,18,20,21,24]:
		var candle := slot==18 or slot==24
		var point := hand*Vector2(-13,38 if candle else 50)
		a.halo(point,Color("ffb64f"),28.,.27+.11*flicker)
		if candle: a.draw_line(point,point+Vector2(sin(time*8.),-5.-flicker*3.),Color("fff3bc"),2.)
