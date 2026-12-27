extends RefCounted

# A projectile can outlive its caster. Look up the opponent before
# returning to a checkpoint. Only keep the page and the move, never
# the whole creature, particle list, or an extra frame of the game.
const RESPONSES={
	"Briarwake":"Step across the roots before they spread.",
	"Silken Volley":"Slip between the threads or cut them back.",
	"Ring of Cinders":"Dodge through the ring toward the hammer.",
	"Twin Hunt":"Cross the second path as the first fades.",
	"King’s Verdict":"Keep moving until the last circle fades.",
	"Glassfall":"Face the wing blades and cut as they arrive.",
	"Crownwheel":"Follow a beam or dodge across its path.",
	"Glass Harpoons":"Swing into a harpoon to turn it back.",
	"Stormfall":"Wait for the blue circles to close, then dodge.",
	"Volley":"Meet a shot with the middle of your swing.",
	"Overhead strike":"Dodge to the side. Steel cannot stop this blow.",
	"Thorn garden":"Step into a gap between the circles.",
	"Claw sweep":"Cross the sweep as the arm comes down.",
	"Dive":"Step across the path of the dive."
}
const CLOSE=.432
const LEAF=.353
const RISE=.741
const UNDER=Color("090718")
const COAT=Color("1e1634")
const FACE=Color("1c2943")
const SEAM=Color("9d795c")
var age:=-1.
var rising:=false
var a
var page:=-1
var source:=""
var move:=""
var hint:=""

func _init(world):
	a=world

func clear():
	age=-1.
	rising=false
	page=-1
	source=""
	move=""
	hint=""

func record(foe,action):
	clear()
	if not a.overlay or not foe:return
	if action is String and action=="The Unsent":
		source=action
		move=a.armory.NAMES[a.painter.weapon]
		hint="Strike on gold or leave the red inlay."
		return
	var guide=a.overlay.field
	page=guide.index_of(foe)
	if page<0:return
	var info=guide.NOTES[page]
	source=info[0]
	move=info[1]
	hint=info[3]
	if action is Dictionary:
		# Use the actual projectile, not the current move of its owner.
		if action.has("needle"):action="Silken Volley"
		elif action.has("glass"):action="Glassfall"
		elif action.has("harpoon"):action="Glass Harpoons"
		elif not action.has("falcon"):action="Volley"
		else:action=""
	elif action=="" and foe.boss:
		if foe.room==a.WRECK:
			if foe.verb==a.storm.SQUALL:action="Stormfall"
		elif guide.SPECIMEN.STOCK[page][2]!=foe.pattern:
			action=["Claw sweep","Volley","Overhead strike","Thorn garden","","Dive"][foe.pattern]
	if action!="":
		move=action
		hint=RESPONSES.get(action,hint)

func caption(ui,m):
	var title=source+"    ·    "+move
	var size=22 if ui.size_of(title,22)<=413. else 19
	ui.centered(m-Vector2(0,157),title,size,ui.GOLD)
	size=21 if ui.size_of(hint,21)<=412. else 19
	ui.centered(m-Vector2(0,126),hint,size,ui.PALE)

func fold():
	age=.0
	a.click_lock=CLOSE+LEAF*.72

func unfold():
	if a.panel!="":return
	age=.0
	rising=true
	a.sound("vellum",-7.,1.073)
	a.sound("signet",-12.,.81)

func advance(dt:float):
	if age<.0:return
	var before=age
	age+=minf(.086,dt)
	if rising:
		# A movement or attack always wins over a decorative entrance.
		if a.panel!="" or a.started or age>RISE:age=-1.
	else:
		if before<CLOSE and age>=CLOSE:a.sound("vellum",-7.,.74)
		if a.panel!="death" or age>CLOSE+LEAF:age=-1.
		elif age<CLOSE+LEAF*.72:a.click_lock=maxf(a.click_lock,CLOSE+LEAF*.72-age)

func kneel()->float:
	if not rising or age<.0 or a.started:return .0
	return .76*(1.-smoothstep(.172,RISE,age))

# Build the four flaps from the outside corners to the moving aperture.
# Shared points on each axis have identical ink. The only seams visible
# are the four gilt creases running from the corners to the impression.
func sheet(ui,side:Vector2,reach:float,shine:float):
	if reach<.002:return
	var corner=side*a.bounds*.5
	var w=2.*(1.-reach)
	var outside=maxf(.0,w-1.)
	var inside=minf(1.,w)
	var origin=a.center+corner
	var mid=a.center+corner*(1.-reach)
	var pen=SEAM.lerp(ui.GOLD,shine)
	var weight=smoothstep(.0,.13,reach)
	var ends=PackedVector2Array()
	for x in [true,false]:
		var color=COAT if x else FACE
		var point=a.center+corner*(Vector2(1.,outside) if x else Vector2(outside,1.))
		var inset=a.center+corner*(Vector2(inside,outside) if x else Vector2(outside,inside))
		ends.append(inset)
		var flap=PackedVector2Array([origin,point])
		var ink=PackedColorArray([UNDER,color.lerp(UNDER,.54+outside*.46)])
		if w>.001 and w<.999:
			flap.append(inset)
			ink.append(color.lerp(UNDER,.54*w))
		flap.append(mid)
		ink.append(color.lerp(UNDER,1.-reach))
		ui.draw_polygon(flap,ink)
	var axis=origin.direction_to(mid)
	var normal=axis.orthogonal()
	var length=origin.distance_to(mid)
	ui.draw_line(origin,mid,Color(UNDER,.84*weight),8.,true)
	ui.draw_line(origin,mid,Color(pen,.59*weight),1.83,true)
	for axis_side in [-1,1]:
		var shift=axis_side*normal*6.
		ui.draw_line(origin+shift,mid+shift,Color(pen,.23*weight),.95,true)
		var travel=length-22.
		if travel>1.:
			var tip=mid-axis*20.
			var wing=tip+shift*1.52-axis*14.
			ui.draw_line(tip,wing,Color(pen,weight),1.2,true)
			ui.draw_line(wing,wing-axis*19.-shift*1.52,Color(pen,weight*.71),1.,true)
	if length>61.:
		var dot=mid-axis*34.
		ui.gem(dot,4.7,Color(ui.GOLD,weight))
		ui.gem(dot,2.1,Color(ui.PEARL,weight))
	var first=ends[0]
	var last=ends[1]
	var trim=first.distance_to(last)
	if trim<.9:return
	var d=first.direction_to(last)
	normal=Vector2(side.x*absf(d.y),side.y*absf(d.x))
	weight*=smoothstep(.0,49.,trim)
	for n in [2.,6.]:
		var inset=minf(trim*.49,4.*n)
		var offset=normal*n
		ui.draw_line(first+d*inset+offset,last-d*inset+offset,Color(pen,.92*weight if n==2. else .37*weight),1.6 if n==2. else .95,true)
	for i in ceili(trim/53.):
		var step=26.+53.*i
		if step>trim-20.:break
		var point=first+d*step+normal*12.
		ui.gem(point,3.8,Color(pen,weight*.83))
		ui.gem(point,2.,Color(UNDER,weight))

func wax(ui,p:Vector2,strength:float):
	if strength<.001:return
	var color=ui.TEAL if rising else Color("da7759")
	ui.glow(p,477.,347.,color,.28*strength)
	ui.glow(p,297.,188.,ui.GOLD,.24*strength)
	var size=116.+28.*strength
	var tint=Color(ui.GOLD,strength*.83)
	for s in [-1,1]:
		var start=p+Vector2(size*.44*s,0)
		var end=p+Vector2((76.+strength*85.)*s,0)
		ui.draw_line(start,end,tint,1.25)
		ui.gem(start+Vector2(20*s,0),6.,tint)
		ui.gem(end,3.5,tint)
	ui.sprite("signet",p,size,Color(Color.WHITE,strength))


func paint(ui):
	if age<.0:return
	var q=smoothstep(.096,CLOSE-.043,age) if age<=CLOSE else 1.-smoothstep(CLOSE+.043,CLOSE+LEAF,age)
	if rising:q=1.-smoothstep(.0,.451,age)
	var eye=a.hero+a.position-Vector2(0,51)
	if rising or age<=CLOSE:
		var fade=(1.-smoothstep(.134,.634,age)) if rising else smoothstep(.0,.25,age)
		var wash=Color("0d0a26") if rising else Color("2a0819")
		ui.draw_rect(Rect2(Vector2.ZERO,a.bounds),Color(wash,fade*.56))
		var warmth=ui.TEAL if rising else Color("fb5153")
		var t=1.-clampf(age/RISE,.0,1.) if rising else clampf(age/CLOSE,.0,1.)
		var gain=sin(t*PI)*(.34 if a.soft_light else .86)
		ui.glow(eye,412.,284.,warmth,gain*.73)
		for i in 12:
			var g=Vector2.from_angle(2.4*i+1.67*t)
			var p=eye+g*Vector2(62,34)*(1.12-.47*t+.2*sin(i))-Vector2(.0,(32.+11.*i)*t-31.)
			ui.gem(p,2.4+gain*2.7,Color(ui.PEARL,gain))
			if i%2==0:ui.glow(p,27.,27.,warmth,gain)
	if q>.0001:
		for side in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]:
			sheet(ui,side,q,smoothstep(.23,.94,q))
		wax(ui,a.center,smoothstep(.56,.96,q))
