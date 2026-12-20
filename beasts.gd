extends RefCounted

# A pivot-centered atlas lets the digitigrade legs flex independently,
# with a counter-moving tail, rocking shoulder girdle and crown.
const ART = preload("res://art/beasts.png")
const CELL = 176
# Tight quads keep the empty margins of the shared registration tiles
# off the GPU, especially in a pack of hounds.
const BOUNDS = [
	Rect2(-25,-22,60,41),Rect2(-28,-27,56,46),Rect2(-18,-17,32,40),
	Rect2(-13,-7,33,31),Rect2(-11,-16,26,35),Rect2(-27,-4,34,28),
	Rect2(-4,-22,42,30),Rect2(-25,-35,61,45),Rect2(-20,-6,25,17),
	Rect2(-18,-24,45,50),Rect2(-18,-28,45,47),Rect2(-21,-9,30,29),
	Rect2(-9,-5,28,34),Rect2(-12,-21,35,44),Rect2(-40,-9,46,29),
	Rect2(-5,-9,59,32),Rect2(-11,-21,34,25),Rect2(-23,-19,47,39),
	Rect2(-34,-29,69,82),Rect2(-28,-28,56,56),Rect2(-26,-14,39,41),
	Rect2(-29,-8,51,39),Rect2(-16,-21,52,55),Rect2(-43,-9,77,75),
	Rect2(-49,-59,62,72),Rect2(-17,-68,71,82),Rect2(-37,-20,81,40),
]
var textures: Array[Rect2] = []
var kind: int
var actor: Node2D
var root: Vector2
var mirror: float
var factor: float
var color: Color
var far: Color

func _init():
	for k in 7:
		for i in 9:
			var crop: Rect2 = BOUNDS[k*9+i] if k<3 else Rect2(-57,-73,114,145)
			textures.append(Rect2(Vector2(i*CELL+88,k*CELL+88)+crop.position,crop.size))

func part(index: int, anchor: Vector2, angle: float, shade:=false):
	actor.draw_set_transform(root+Vector2(anchor.x*mirror,anchor.y)*factor,angle*mirror,Vector2(mirror,1.)*factor)
	var slot := kind*9+index
	actor.draw_texture_rect_region(ART,BOUNDS[slot] if kind<3 else Rect2(-57,-73,114,145),textures[slot],far if shade else color)

func glow(point:Vector2, hue:Color, energy:float):
	actor.draw_set_transform(root+Vector2(point.x*mirror,point.y)*factor,0.,Vector2.ONE*factor)
	actor.draw_texture_rect_region(ART,Rect2(-26,-26,52,52),Rect2(8*CELL+62,CELL+62,52,52),Color(hue,color.a*energy))

func knee(anchor: Vector2, upper: float, lower: float, bone: Vector2, shade: bool):
	part(2,anchor,upper,shade)
	part(3,anchor+bone.rotated(upper),lower,shade)

func arm(anchor: Vector2, upper: float, lower: float, bone: Vector2, shade: bool):
	part(4,anchor,upper,shade)
	part(5,anchor+bone.rotated(upper),lower,shade)

func draw(a:Node2D,which:int,p:Vector2,dir:Vector2,t:float,motion:float,phase:float,hurt:float,alpha:float,court:=0):
	kind = which+court if which==2 else which
	factor=1.28 if court==4 and which==2 else 1.
	actor = a
	root = p
	mirror = -1. if dir.x>0. else 1.
	var h := clampf(hurt,0.,1.)
	color = Color(1.+h*1.9,1.+h*.89,1.+h*.81,alpha)
	far = Color(.71+h*1.4,.69+h,.81+h*.78,alpha)
	var anticipation := smoothstep(.0,.32,phase)*(1.-smoothstep(.35,.59,phase))
	var bite := smoothstep(.39,.62,phase)*(1.-smoothstep(.65,.97,phase))
	var reopen := smoothstep(.06,.43,phase)*(1.-smoothstep(.53,.71,phase))
	var move := motion*(1.-smoothstep(.0,.21,phase)*(1.-smoothstep(.77,1.,phase)))
	var rise := sin(t*(2.9-.48*which))
	var gait := t*(13.8 if kind==0 else (12.6 if kind==1 else 8.))
	var step := sin(gait)*move
	var wave := cos(gait)*move
	var lift := absf(wave)
	var shift := anticipation*.93-bite+.87*h
	var tilt := clampf(dir.y,-1.,1.)
	var head: Vector2
	var gleam := .27+.075*rise+.48*reopen
	if kind==0:
		var hip := Vector2(21.+5.*shift,-34.+rise-3.*lift)
		var center := Vector2(0,-37.+rise*1.5-3.8*lift)+Vector2(9.*shift,6.*anticipation-4.*bite-4.*h)
		var pitch := -.14*anticipation+.12*bite+.057*step-.105*tilt+.22*h
		var shoulder := center+Vector2(-17,-1).rotated(pitch)
		head = center+Vector2(-31.-bite*5.,-4.+1.8*rise+tilt*5.).rotated(pitch)
		head.y = minf(-23.,head.y)
		var skull := pitch-.115*tilt+.11*anticipation-.21*bite+.25*h
		var gait_lag := sin(gait-.35)*move
		part(6,hip+Vector2(7,1),-.09+.19*rise+.29*wave+.39*anticipation-.22*bite)
		knee(hip+Vector2(-9,-5),-.53*gait_lag+.17*bite,.35*step+maxf(0.,wave)*.82,Vector2(-8,14),true)
		arm(shoulder+Vector2(-6,-1),.46+.47*step-.36*bite-.31*anticipation,.08+.45*step+.7*maxf(0.,wave)+.41*bite-.19*anticipation,Vector2(6,13),true)
		part(0,center,pitch)
		part(7,center+Vector2(2,-11).rotated(pitch),pitch+.038*wave-.03*rise)
		part(8,head+Vector2(-2,8),skull-.1-.39*reopen-.13*move)
		part(1,head,skull)
		glow(head+Vector2(-8,1).rotated(skull),Color("ff6436"),gleam)
		glow(center+Vector2(-6,-31),Color("df85ff"),.17+.08*sin(t*4.))
		knee(hip+Vector2(2,0),.55*gait_lag+.25*bite-.24*anticipation,-.2-.51*step+maxf(0.,-wave)*.74-.32*bite,Vector2(-8,14),false)
		arm(shoulder+Vector2(-3,2),-.15-.49*step+.36*bite-.52*anticipation,-.20-.61*step+.67*maxf(0.,-wave)+.27*bite+.83*anticipation,Vector2(6,13),false)
	elif kind==1:
		var hip := Vector2(7.+4.*shift,-36.+rise-4.*lift)
		var pitch := -.12+.07*step+.26*anticipation-.39*bite+.28*h-.07*tilt
		var center := hip+Vector2(-7,-16.-1.4*rise).rotated(pitch)
		var swing := sin(gait-.6)*move
		var far_shoulder := center+Vector2(-7,-4).rotated(pitch)
		head = center+Vector2(-12,-15.+3.*tilt+.5*rise).rotated(pitch)
		part(6,hip,.19*rise+.14*step-.25*bite+.18*anticipation)
		knee(hip+Vector2(-5,0),.19+.44*step+.17*bite,.15+.42*step+.53*maxf(0.,-wave)+.28*bite,Vector2(-14,12),true)
		arm(far_shoulder,.97-.56*swing+.27*anticipation-.72*bite,-.22+.42*swing+.34*anticipation-1.42*bite-.065*rise,Vector2(10,16),true)
		part(0,center,pitch)
		part(7,center+Vector2(1,-11).rotated(pitch),pitch+.03*wave)
		part(1,head,pitch-.27*tilt+.061*rise+.15*bite)
		glow(head+Vector2(-8,0),Color("ff5044"),gleam)
		knee(hip+Vector2(6,-1),-.91-.51*step-.22*bite,-.61-.48*step+.38*maxf(0.,wave),Vector2(-14,12),false)
		arm(center+Vector2(7,-4).rotated(pitch),-.36+.5*swing+.06*rise-.64*anticipation+2.17*bite,
				-1.73+.33*swing-.13*rise-.52*anticipation+1.98*bite,Vector2(10,16),false)
	else:
		var hip := Vector2(4.+5.*shift,-44.-3.*lift+2.*anticipation)
		var pitch := .12*step+.21*anticipation-.28*bite+.2*h
		var center := hip+Vector2(-4.,-33.-rise*2.7+6.*anticipation+4.*bite).rotated(pitch)
		head = center+Vector2(-7,-18.+3.*tilt-rise).rotated(pitch)
		var skull := pitch-.15*tilt+.045*rise+.23*h
		var curl := sin(gait-.73)*move
		knee(hip+Vector2(-13,-2),.29*step+.16*bite,.39*step+.5*maxf(0.,-wave),Vector2(-13,18),true)
		knee(hip+Vector2(12,1),-.74-.36*step-.24*bite,-.40-.5*step+.57*maxf(0.,wave),Vector2(-13,18),false)
		arm(center+Vector2(-23,-10).rotated(pitch),.95-.34*curl+.16*rise+1.25*anticipation-.2*bite,
				.51-.22*curl+.13*rise+1.36*anticipation-.06*bite,Vector2(17,26),true)
		part(0,center,pitch)
		part(6,head+Vector2(-9,-9).rotated(skull),skull+.022*rise)
		part(7,head+Vector2(7,-9).rotated(skull),skull-.039*rise)
		part(8,head+Vector2(-3,-14).rotated(skull),skull)
		part(1,head,skull)
		glow(head+Vector2(-10,3).rotated(skull),[Color("df70ff"),Color("df70ff"),Color("ff9428"),Color("55ffe7"),Color("ff5028")][court],gleam+.14)
		glow(center+Vector2(-5,2),Color("ef51ff"),.18+.11*sin(t*4.)+.39*reopen)
		arm(center+Vector2(24,-10).rotated(pitch),-.26+.22*curl-.08*rise-.66*anticipation+1.36*bite,
				-.48+.24*curl+.1*rise-1.27*anticipation+1.59*bite,Vector2(17,26),false)
	a.draw_set_transform(Vector2.ZERO)
	actor = null
