extends RefCounted

# A receipt belongs to a journey. A letter, once entrusted to its reader,
# stays in the archive on later ascents. Only read the ink when opened.
const FIRST=120
const SHOW=123
const SIZE=Vector2(1124,628)
const PAGE=Rect2(0,0,596,564)
const SHELL=Rect2(0,1020,514,268)
const LAMPS=[Vector2(55,74),Vector2(107,98),Vector2(153,105),Vector2(204,98),
	Vector2(245,77),Vector2(276,66),Vector2(302,74),Vector2(330,82),Vector2(354,77)]
const PAPER=Color("f3bb6d")
const NIB=Color("351b29")
const RED=Color("781f28")
const ADDRESS=[
	["Mama,","I walked to the chapel all by myself.","Nine lamps from our door. I counted twice.",
	"I put you in the picture in your green hat.","I know how you hate the red one.",
	"Come at dawn. I saved you the best seat."],
	["Dear Sena,","You were right. The white ribbon looks dreadful.","Bring some of that blue we used to steal",
	"from the dye house when we were little.","Come early, before the wedding bells.",
	"I can’t do the braid without my sister."],
	["Dear Orso,","We’ve had a change of heart about the march.","Will you play the song you taught us",
	"in your kitchen, with the extra verse at the end?","Bring your good shoes. Lio’s promised",
	"you the first dance."]]
const FIND=["Look for her lamp by the old pillar.","Look for the dyer under the wisteria.","Look for his brass goggles by the kiln."]
var ui
var art:Texture2D
var page:=0
var age:=.0
var last:=-1

func _init(canvas):
	ui=canvas

func open(i:int)->bool:
	return bool(ui.a.post.saved()&(1<<i))

func begin(previous:String):
	var post=ui.a.post
	art=load("res://art/letters.png")
	if previous!="map":
		if post.showing>=0 and open(post.showing):page=post.showing
		elif last>=0:page=last
		else:
			page=0
			for i in 3:
				if open(i):
					page=i
					break
	age=.0

func leave():
	art=null
	last=page

func choose(index:int):
	var a=ui.a
	if index==0:a.set_panel("records")
	elif index==SHOW:a.set_panel("map")
	elif index>=FIRST and index<SHOW:
		if page==index-FIRST:return
		page=index-FIRST
		age=.0
		a.sound("vellum",-7.5,1.04-.059*page)

func drop(pos:Vector2,src:Rect2,size:Vector2,alpha:=1.):
	ui.draw_texture_rect_region(art,Rect2(pos.round(),size),src,Color(1.,1.,1.,alpha))

func wax(centroid:Vector2,extent:float):
	var scale=extent/120.
	var src=Rect2(120*page,1288,120,130)
	var p=centroid-Vector2(59,57)*scale
	ui.glow(centroid+Vector2(0,6),extent*1.41,extent,NIB,.8)
	drop(p,src,src.size*scale)
	ui.glow(centroid-Vector2(16,28)*scale,36.*scale,39.*scale,PAPER,.32+.1*sin(ui.clock*2.7))

func tab(p:Vector2,i:int):
	var a=ui.a
	var post=a.post
	var box=Rect2(p-Vector2(213.,59.),Vector2(426.,118.))
	ui.controls.append([box,FIRST+i])
	var hot=ui.active(box,FIRST+i)
	var tint=post.PULSE[i]
	var chosen=page==i
	var color=Color("241a2c") if chosen else Color("100f1f")
	ui.plate(box,color,"gilt" if chosen or hot else "edge")
	ui.glow(p-Vector2(144,8),157.,108.,tint,.21 if chosen else .113)
	post.portrait(ui,i,p+Vector2(-146,43),post.delivered(i))
	var t=p-Vector2(84,0)
	ui.centered(t-Vector2(0,30),post.NAMES[i],25,ui.TEAL if hot else ui.PEARL,-1,ui.TITLE)
	ui.centered(t,post.CRAFT[i]+"   ·   "+a.navigator.SHORT[i],21,ui.PALE,-1)
	var status="Delivered" if post.delivered(i) else "Waiting" if a.cleared[i] else "In your satchel"
	if open(i) and not post.delivered(i):status+="   ·   Copy kept"
	var col=ui.TEAL if post.delivered(i) else ui.GOLD
	ui.centered(t+Vector2(0,29),status,20,col,-1)
	if open(i):
		ui.gem(p+Vector2(175,-26),11,col)
		ui.gem(p+Vector2(175,-26),6,color)
		ui.gem(p+Vector2(175,-26),3,col)
	else:post.seal(ui,p+Vector2(168,-27),88.)
	if chosen:
		ui.gem(p+Vector2(216,0),12,ui.GOLD)
		ui.gem(p+Vector2(216,0),7,color)
	if hot:ui.gem(p-Vector2(212,0),11,ui.TEAL)

func letter(at:Vector2):
	ui.glow(at+PAGE.size*.5,744.,672.,Color("b75629"),.32)
	ui.draw_rect(Rect2(at+Vector2(0,8),PAGE.size),Color("010113b3"))
	drop(at,PAGE,PAGE.size)
	var head=Rect2(0,564+page*152,516,152)
	var ink=at+Vector2(40,39)
	drop(ink,head,head.size)
	var t=ui.clock
	if page==0:
		for j in LAMPS.size():
			var intensity=.18+.08*sin(t*4.1+j*1.68)+.037*sin(8.*t+j*2.)
			ui.glow(ink+LAMPS[j],71.,73.,PAPER,intensity)
	elif page==1:
		for j in 17:
			var u=fposmod(t*.1+j*.72,1.)
			var pin=ink+Vector2(87.+311.*fposmod(j*.64+.026*sin(t*2.+j),1.),8.+138.*u)
			ui.draw_circle(pin,1.27,Color("ffc9b1",.9*sin(u*PI)))
	else:
		ui.glow(ink+Vector2(258,46),92.,84.,Color("ffd877"),.26+.18*sin(2.4*t))
		for j in 6:
			var lamp=ink+Vector2(120.+48.*j,138.)
			ui.glow(lamp,85.,25.,PAPER,pow(maxf(.0,sin(t*3.-j*1.7)),6.)*.42)
	var words=ADDRESS[page]
	var q=at+Vector2(58,259)
	ui.label(q,words[0],26,RED,-1,ui.TITLE,0)
	for j in 5:
		var y=45+33*j+(15 if j>=3 else 0)
		if page==0:y=43+32*j+12*floori(j/2.)
		ui.label(q+Vector2(0,y),words[j+1],24,NIB,-1,ui.FONT,0)
	# Individual pencil, copperplate and pen strokes from Finn, Lio and Perrin.
	drop(q+Vector2(-5,205),Rect2(186*page,1422,186,64),Vector2(161,55))
	wax(at+Vector2(493,473),91.)

func sealed(center:Vector2):
	var post=ui.a.post
	var pos=center-SHELL.size*.5-Vector2(0,21)
	var pin=pos+Vector2(257,158)
	var tint=post.PULSE[page]
	ui.glow(center-Vector2(0,32),715,500,tint,.24)
	var t=pos+Vector2(257,0)
	ui.centered(t-Vector2(0,68),"Sealed letter",32,ui.PEARL,0,ui.TITLE)
	ui.sprite("ornament",t-Vector2(0,34))
	ui.draw_rect(Rect2(pos+Vector2(0,7),SHELL.size),Color("020113c9"))
	drop(pos,SHELL,SHELL.size)
	ui.label(t+Vector2(0,71),"To "+post.NAMES[page],26,RED,0,ui.TITLE,0)
	wax(pin,117.)
	var hint="Stand still beside "+post.NAMES[page]+"." if post.active(page) else "Clear "+ui.chart.name_of(page).replace("The ","the ")+" to meet "+post.NAMES[page]+"."
	ui.centered(center+Vector2(0,172),hint,25,ui.PEARL)
	ui.centered(center+Vector2(0,209),FIND[page],22,ui.GOLD)

func paint():
	var c=ui.a.center
	var post=ui.a.post
	ui.plate(Rect2(c-SIZE*.5,SIZE),Color("0c0b19fa"))
	var desk=c-Vector2(322,0)
	ui.centered(desk-Vector2(0,260),"The Night Post",31,ui.PEARL,0,ui.TITLE)
	ui.centered(desk-Vector2(0,219),"Delivered this journey    ·    %d / 3"%post.count(),22,ui.GOLD)
	for i in 3:tab(desk+Vector2(0,-125+i*127),i)
	ui.button(desk+Vector2(127,247),161,"Back",0)
	ui.button(desk+Vector2(-86,247),245,"Show on map",SHOW,"primary")
	var lift=.0 if ui.a.calm else (1.-smoothstep(.0,.24,age))*11.
	var leaf=(c+Vector2(234,lift)).round()
	if open(page):letter(leaf-PAGE.size*.5)
	else:sealed(leaf)
