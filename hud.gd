extends RefCounted

# Every painted surface and cap is on the same atlas. Positions are
# relative to the center of the bottom edge of the logical viewport.
const ATLAS = preload("res://art/hud.png")
const WIDTH := 860
const HEIGHT := 136
const ORBS := [113,747]
const BARS := [177,478]
const ACTIONS := [210,279,541,620,348]
const OFFSET := Vector2(430,136)
const INK := Color("0d0a17")
const GOLD := Color("efbf74")
const STAR := Color("f6ebff")
const SEAL := Color("8cfcde")

func contains(p:Vector2,center:Vector2) -> bool:
	var q:=p-center+OFFSET
	if q.y<0. or q.y>HEIGHT: return false
	if q.x<172. or q.x>688.: return minf(absf(q.x-113.),absf(q.x-747.))<=94.
	if absf(q.x-430.)<=36.: return q.y>=9.
	return q.y>=30.

func pick(p:Vector2,center:Vector2) -> int:
	var q:=p-center+OFFSET
	if q.y<54. or q.y>HEIGHT: return -1
	for i in ACTIONS.size():
		if absf(q.x-ACTIONS[i])<=(39. if i==2 or i==3 else 34.):
			return i
	return -1

func paint(a:Node2D,x:float,y:float,sx:float,sy:float,w:float,h:float,tint:=Color.WHITE):
	if w<=0. or h<=0.: return
	a.draw_texture_rect_region(ATLAS,Rect2(x,y,w,h),Rect2(sx,sy,w,h),tint)

func orb(a:Node2D,i:int,t:float,fraction:float):
	var x:float=ORBS[i]
	var y:=roundf(94.*(1.-fraction))
	paint(a,x-47,23+y,94*i,276+y,94,94-y)
	# Clip the meniscus and the luminous grains to the spherical glass.
	var level:=y-47.
	if level>-45. and level<46.:
		var rim:=sqrt(46.*46.-level*level)
		var sheen:=Color("ff906d") if i==0 else Color("ddb7ff")
		a.draw_line(Vector2(x-rim,70+level),Vector2(x+rim,70+level),Color(sheen,.65),1.)
		var d:=.5+.23*sin(t*3.)
		a.draw_line(Vector2(x-rim*d,71+level),Vector2(x+rim*.49,71+level),Color(sheen,.3),1.)
	if fraction==0.: return
	for j in (10 if i==0 else 21):
		var life:=fposmod(t*(.21+.047*(j%4))+j*.618,1.)
		var p:=Vector2(29.*sin(j*3.1+1.4)+3.6*sin(j*9.+t*1.72),39.-life*77.)
		if i==1:
			p=Vector2(37*sin(j*18.36),39*cos(12.99*j)).rotated(t*.103)
		if p.y<level+2. or p.length_squared()>42.*42.: continue
		var strength:=sin(life*PI)
		p=(p+Vector2(x,70)).round()
		if i==0:
			a.draw_circle(p,1.+float(j%2)*.7,Color(1.,.51,.39,.45*strength),false,1.)
		else:
			a.draw_rect(Rect2(p,Vector2.ONE*2),Color(STAR,strength))
			if j%4==0 and strength>.74:
				a.draw_line(p-Vector2(0,4),p+Vector2(0,4),Color(STAR,strength*.49),1.)
				a.draw_line(p-Vector2(3,0),p+Vector2(3,0),Color(STAR,strength*.49),1.)

func action(a:Node2D,i:int,cooldown:float,potions:int,touch:bool):
	var x:float=ACTIONS[i]
	var empty:=i==4 and potions<=0
	if not i and a.a.painter.weapon>0:
		paint(a,x-25,64,202+50*a.a.painter.weapon,332,50,50)
	else:paint(a,x-25,64,202+50*i,276,50,50,Color(.37,.32,.4) if empty else Color.WHITE)
	var amount:=roundf(50.*clampf(cooldown,0.,1.))
	if amount>0.:
		a.draw_rect(Rect2(x-25,64,50,amount),Color("080515cb"))
		a.draw_line(Vector2(x-25,64+amount),Vector2(x+25,64+amount),Color(GOLD,.92),1.)
	if not touch:
		paint(a,x-25,103,450+52*i,276,50,20)
	if i==4:
		var text:=str(clampi(potions,0,999))
		var start:=x+24-10*text.length()
		var rect:=Rect2(start-2,62,10*text.length()+4,17)
		a.draw_rect(rect,INK)
		a.draw_rect(rect,GOLD,false,1.)
		for j in text.length():
			paint(a,start+j*10-4,61,450+(text.unicode_at(j)-48)*18,304,18,18)

func draw(a:Node2D,center:Vector2,t:float,hp:float,energy:float,xp:float,cooldowns:Array,potions:int,touch:bool):
	a.draw_set_transform((center-OFFSET).round())
	paint(a,0,0,0,0,WIDTH,HEIGHT)
	for i in 2:
		var f:=clampf(energy if i else hp,0.,1.)
		var w:=roundf(205.*f)
		orb(a,i,t,f)
		paint(a,BARS[i],43,0,374+18*i,w,14)
		if w>0. and w<205.:
			a.draw_rect(Rect2(BARS[i]+w-1.,44,1,12),Color(STAR,.73))
	var extent:=roundf(520.*clampf(xp,0.,1.))
	paint(a,170,122,0,410,extent,6)
	if extent>0.:
		a.draw_rect(Rect2(169+extent,122,1,6),Color("ffebbf"))
	paint(a,0,0,0,HEIGHT,WIDTH,HEIGHT)
	for i in ACTIONS.size():
		action(a,i,cooldowns[i],potions,touch)
	a.draw_circle(Vector2(430,22),1.85,Color(SEAL,.63+.31*sin(t*2.7)))
	a.draw_set_transform(Vector2.ZERO)
