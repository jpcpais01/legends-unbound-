extends RefCounted

# A planted boot extends four pixels behind the ankle and ten in front.
# Mirror the cutaway at the instep and the curved toe on the other boot.
const HEEL = [Vector2(-4,-2),Vector2(-3,-3),Vector2(0,-3),Vector2(0,3),
	Vector2(-3,3),Vector2(-4,2)]
const TOE = [Vector2(2,0),Vector2(4,-3.5),Vector2(8,-3.5),Vector2(10,-2),
	Vector2(10,1),Vector2(8,3),Vector2(5,3.5),Vector2(1,3)]
const LIMIT = 40
var marks = []
var moisture = [0.,0.]

# The generators sample the painted material at navigation cell centres.
# Most ground, including all paving and bridges, holds no impression.
static func surface(world,p):
	if not world.data.has("surface") or not world.walkable(p): return "."
	var id = world.cell(p)
	return world.data.surface[id.y][id.x]

func advance(world,feet,dt):
	if dt<=0. or not world.data.has("surface"): return
	for i in range(marks.size()-1,-1,-1):
		var mark = marks[i]
		mark.age += dt
		if mark.age>=mark.life: marks.remove_at(i)
	for i in 2:
		moisture[i] = maxf(0.,moisture[i]-.16*dt)
		if feet.lift[i]==0. and world.wet(feet.sole[i]): moisture[i] = 1.
	var foot = feet.landed
	if foot<0 or feet.speed<=5.: return
	var p = feet.sole[foot]
	if world.wet(p): return
	var wet = moisture[foot]
	moisture[foot] = maxf(0.,wet-.34)
	var material = surface(world,p)
	if material in [".","p"]: return
	var forward = Vector2.from_angle(feet.heading[foot])
	var sole = Transform2D(forward*feet.FLOOR,forward.orthogonal()*feet.FLOOR*(1. if foot==0 else -1.),p)
	if world.wet(sole*Vector2(9,0)) or world.wet(sole*Vector2(-4,0)): return
	# Pressing into the same spot renews the mark without stacking ink.
	for i in range(marks.size()-1,-1,-1):
		if marks[i].sole.origin.distance_squared_to(p)<16.: marks.remove_at(i)
	if marks.size()>=LIMIT: marks.pop_front()
	var sand = material=="s"
	marks.append({"sole":sole,"sand":sand,"wet":wet,"age":0.,"life":11. if sand else 5.,
		"strength":smoothstep(20.,155.,feet.speed),"grain":fposmod(p.x*.37+p.y*.23,1.),
		"parts":[sole*PackedVector2Array(HEEL),sole*PackedVector2Array(TOE)]})

func draw(canvas,view,reduced):
	var visible = view.grow(26.)
	for mark in marks:
		if not visible.has_point(mark.sole.origin): continue
		var fade = 1.-smoothstep(.24,1.,mark.age/mark.life)
		var water = mark.wet*(1.-smoothstep(.3,3.4,mark.age))
		var pressure = fade*(.81+.13*mark.strength+.12*mark.grain)
		var earth = Color("3c2923") if mark.sand else Color("2d201e")
		var shade = earth.lerp(Color("292734"),water*.8)
		var opacity = pressure*((.46 if mark.sand else .34)+water*.19)
		# A broken sunlit lip below the indentation, a narrow line of
		# shadow inside the high edge. Light stays fixed as boots turn.
		var rim = Color("ffe7a7",pressure*(.27 if mark.sand else .15))
		canvas.draw_set_transform(Vector2(.5,1.))
		for part in mark.parts: canvas.draw_colored_polygon(part,rim)
		canvas.draw_set_transform(Vector2.ZERO)
		for part in mark.parts: canvas.draw_colored_polygon(part,Color(shade,opacity))
		var sole = mark.sole
		canvas.draw_line(sole*Vector2(6,-2.5),sole*Vector2(5,2.5),Color(earth,pressure*.28),1.)
		canvas.draw_line(sole*Vector2(-3,-2),sole*Vector2(-3,2),Color(earth,pressure*.30),1.)
		if not reduced and mark.age<.42: scatter(canvas,mark,water)

func scatter(canvas,mark,water):
	# A few grains fan out from the heel. Damp sand clumps and falls sooner.
	var count = 2+int(mark.strength*3)
	var push = (.55+.45*mark.strength)*(1.-water*.46)
	for i in count:
		var grain = fposmod(mark.grain+.618*i,1.)
		var t = mark.age/((.21+.21*grain)*(1.-.19*water))
		if t>=1.: continue
		var side = 1. if i%2 else -1.
		var p = mark.sole*Vector2(-2.-t*push*(6.+grain*10.),side*(2.+push*t*(13.-grain*9.)))
		p.y -= push*(5.+grain*6.)*4.*t*(1.-t)
		var color = Color("ffdfa0") if i%3 else Color("94643d")
		canvas.draw_rect(Rect2(p.round(),Vector2(2,1+int(grain>.65))),Color(color,.8*(1.-t*t)))
