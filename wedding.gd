extends RefCounted

# A quiet room at the top of the Spire. Use a second Courier for the
# balcony so returning to the victory gallery never changes the run.
const LIGHTS=preload("res://votives.gd")
const CLOTH=preload("res://windcloth.gd")
const FACE=Vector2(.92388,-.382683)
const SHADOW=Color("120c27")
const GOLD=Color("ffb060")
const SUN=Color("ffeeb0")
const LIGHT=Color(1.11,1.05,1.07)
const GUESTS=Color(1.02,.92,1.01)
const SILHOUETTE=Color(.13,.05,.22,.59)
const FACE_AT=Vector2(560,288)
const GUEST=Vector2(454,392)
const SEND=.472
const WAIT=1.044
const LIFE=10.4
const REFRAIN=36.
var ui
var salon:Texture2D
var dancers:Texture2D
var marble:Texture2D
var page:Texture2D
var joints=[]
var fabric
var last_launch:=-1e4
var frame=0
var time:=.0
var clock:=.0
var start:=Vector2.ZERO
var scale:=2.
var lamps:Array[Vector4]=[]
var count=0
var cooldown:=.0

func _init(canvas):
	ui=canvas

func begin():
	salon=load("res://art/salon.png")
	dancers=load("res://art/waltz.png")
	marble=load("res://art/marble.png")
	var a=ui.a
	page=load("res://art/candle.png")
	joints=JSON.parse_string(FileAccess.get_file_as_string("res://art/candle.json"))
	fabric=CLOTH.new()
	fabric.style=a.costume
	fabric.facing=FACE
	last_launch=-1e4
	time=.0
	clock=.0
	count=0
	cooldown=.0
	lamps.clear()
	layout()
	a.mix.dance()
	refresh(.0)

func leave():
	salon=null
	dancers=null
	marble=null
	fabric=null
	page=null
	joints=[]
	lamps.clear()

func layout():
	var bounds:Vector2=ui.a.bounds
	scale=maxf(2.,maxf(bounds.x/1086.,bounds.y/554.))
	start=(ui.a.center-FACE_AT*scale).round()

func at(x:float,y:float)->Vector2:
	return (start+Vector2(x,y)*scale).round()

func release(point:=Vector2.INF):
	if cooldown>.0:return
	cooldown=WAIT
	var k=count%3
	last_launch=time
	var heading=27.+61.*sin(count*3.94)
	if point!=Vector2.INF:heading=clampf(((point.x-start.x)/scale-GUEST.x)*.59,-126.,144.)
	lamps.append(Vector4(heading,0.,time,float(count)))
	ui.a.sound("vellum",-14.,.97+.1*k)
	count+=1

func refresh(dt):
	time+=dt
	clock+=dt
	var mix=ui.a.mix
	# Correct small drift between the output mixer and the screen. A slow
	# device can miss a frame without changing the speed of the music.
	if not ui.a.muted and mix.valse.playing and time>.28:
		var heard=mix.valse.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
		var drift=wrapf(heard-clock,-REFRAIN*.5,REFRAIN*.5)
		clock+=drift if absf(drift)>.19 else clampf(drift,-.15*dt,.15*dt)
	cooldown=maxf(.0,cooldown-dt)
	while not lamps.is_empty() and time-lamps[0].z>=LIFE+SEND:lamps.pop_front()
	var motion=time-last_launch
	if motion>=SEND and motion-dt<SEND:ui.a.sound("signet",-17.,1.+.06*((count-1)%3))
	frame=32+roundi(31.*motion/WAIT) if motion<WAIT else posmod(roundi(16.*clock),32)
	# Out of the wind, each segment hangs from the last. Lift the tip
	# in the updraft of a rising lantern and let it settle behind the feet.
	fabric.beat=time*2.35
	for j in range(1,fabric.RIBS+1):
		var u=(j-.5)*fabric.RES
		var sway=sin(4.5*u-2.2*time)
		var up=.22*sin(PI*clampf((motion-.4*u)/1.56,.0,1.))
		var slope=.71+.33*u+.17*sway-up
		fabric.center[j]=fabric.center[j-1]+Vector3(-cos(slope),.04+.21*u,-sin(slope))*(66.*fabric.RES)
	fabric.pattern()

func plane(y:int,height:int,top:int,move:Vector2):
	var src=Rect2(0,y,1120,height)
	ui.draw_texture_rect_region(salon,Rect2((at(0,top)+move*scale).round(),src.size*scale),src)

func halo(x:float,y:float,w:float,h:float,col:Color,alpha:float):
	ui.glow(at(x,y),w*scale,h*scale,col,alpha*(.54 if ui.a.soft_light else 1.))

func stroke(segment:PackedVector2Array,fill:Color):
	ui.draw_colored_polygon(segment,fill)

func gilded_ray():
	# Freed from its four chains, Oryn catches the morning wind high
	# above the rooftops. Each rib glides past the point before it.
	var t=fposmod(time*.036+.047,1.)
	if t>.914:return
	var p=at(198.+839.*t,168.+28.*cos(t*6.)+9.*sin(t*16.))
	var c=Color("9e525f")
	var s=scale*(.41+.84*sin(t*PI))
	var tail=PackedVector2Array()
	ui.draw_set_transform(p,-.083+.082*cos(t*16.),Vector2.ONE*s)
	for j in 17:
		tail.append(Vector2(-4.-2.84*j,.52*j+.41*j*sin(time*1.95-.29*j)))
	ui.draw_polyline(tail,c,1.42)
	for side in [-1,1]:
		var brim=PackedVector2Array()
		var back=PackedVector2Array()
		for j in 13:
			var u=j/12.
			var dy=sin(time*2.75-u*1.95)*31.*u
			var x=11.-u*22.-u*u*12.+u*side*15.
			var y=dy+u*10.*side
			brim.append(Vector2(x,y))
			back.append(Vector2(x-23.*(1.-u),y+5.9*(1.-u)))
		# Each pair of ribs remains convex as a wing passes edge-on.
		for j in 12:
			stroke(PackedVector2Array([brim[j],brim[j+1],back[j]]),c)
			if j<11:stroke(PackedVector2Array([back[j],brim[j+1],back[j+1]]),c)
		ui.draw_polyline(brim,Color("d57a6e"),1.)
	stroke(PackedVector2Array([Vector2(-19,3),Vector2(3,-7),Vector2(18,-3),Vector2(23,-5),Vector2(15,4),Vector2(5,7)]),c)
	ui.draw_line(Vector2(15,-3),Vector2(21,-7),c,2.)
	ui.draw_circle(Vector2(12,-2),1.25,SUN)
	ui.draw_set_transform(Vector2.ZERO)

func horizon():
	var side=Vector2.ZERO if ui.a.calm else Vector2(4.*sin(time*.161),1.3*sin(time*.314))
	plane(0,342,0,-side*.5)
	halo(600.-.5*side.x,188.-.5*side.y,282,238,SUN,.23+.06*sin(time*1.1))
	if ui.a.cleared[ui.a.WRECK]:gilded_ray()
	for j in 7:
		var u=fposmod(time*.058+.04*j+.015*sin(j*3.1)+.26,1.)
		var p=at(900.-645.*u,246.-59.*u+16.*sin(u*6.+4.37*j))
		var wing=(3.31+j*.25)*scale
		var up=.14+.74*sin(time*8.46+4.66*j)
		for s in [-1,1]:
			var q=p+Vector2(wing*s,-up*wing)
			ui.draw_polyline(PackedVector2Array([p,p.lerp(q,.49)-Vector2(0,1.3*scale),q]),Color("914653"),scale)
	plane(344,275,65,side*.73)
	# Nine lights from Finn's drawing, climbing on the far side of the rail.
	for j in 9:
		var u=fposmod(.044*time+j*.312,1.)
		var k=j%3
		var x=560.+sin(j*3.745)*196.+sin(time*.77+j)*4.
		var y=288.-163.*u
		var opacity=sin(u*PI)*.92
		halo(x,y,38,38,LIGHTS.FIRE[k],opacity*.48)
		LIGHTS.light(ui,k,at(x,y),scale*(.164-.089*u),opacity,.094*sin(time+j),time+j)
	plane(622,576,0,Vector2.ZERO)
	halo(580.,260.,288.,203.,GOLD,.14+.023*sin(time*1.3))

func lantern(i:int,span:float,heading:float):
	var u=clampf((span-SEND)/LIFE,.0,1.)
	var k=i%3
	var alpha=smoothstep(.0,.11,span)*(1.-smoothstep(.73,1.,u))
	var palm=joints[frame if span<SEND else 46]
	var size=.345-.27*u
	var x=GUEST.x+palm[2]*.94+6.+24.*sin(u*6.66+i)*u+u*heading
	var y=GUEST.y+palm[3]*.94-6.1-u*265.
	if span<SEND:size*=lerpf(.72,1.,smoothstep(.0,SEND,span))
	halo(x,y,186.*size,186.*size,LIGHTS.FIRE[k],alpha*.83)
	LIGHTS.light(ui,k,at(x,y),scale*size,alpha,.17*sin(8.7*u+i),span*1.9)

func courier():
	var pt=at(GUEST.x,GUEST.y)
	var s=.94*scale
	polished(pt,s)
	var joint=joints[frame]
	var collar=pt+Vector2(joint[0],joint[1])*s
	var area=Rect2(frame%16*88,frame/16*128,88,128)
	var head=Vector2(37,112)
	var tint=GUESTS
	var ready=time-last_launch
	if ready<1.38:
		var shine=.31*(1.-smoothstep(.35,1.38,ready))
		tint+=Color(shine,.66*shine,.275*shine,0.)
		halo(GUEST.x+13.,GUEST.y-54.,97.,118.,GOLD,shine*.57)
	cast(pt,s)
	ui.draw_texture_rect_region(page,Rect2(-head,area.size),area,SILHOUETTE)
	ui.draw_set_transform(Vector2.ZERO)
	fabric.show(ui,collar,tint,false,s)
	ui.draw_texture_rect_region(page,Rect2(pt-(head*s).round(),area.size*s),area,tint)
	fabric.show(ui,collar,tint,true,s)
	for lamp in lamps:
		lantern(int(lamp.w),time-lamp.z,lamp.x)


func polished(p:Vector2,s:float):
	ui.glow(p,97.*s,33.*s,SHADOW,.93)
	ui.glow(p,50.*s,15.*s,SHADOW,.82)

func cast(p:Vector2,s:float):
	# A long sun shadow, foreshortened towards the camera from the shoes.
	var side=(p.x-at(600,188).x)/scale
	ui.draw_set_transform_matrix(Transform2D(Vector2(s,0),Vector2(-s*side*.00162,-s*.289),p))

func keep(i:int,pt:Vector2):
	var post=ui.a.post
	var pose=post.key(i,int(clock*post.BREATH[i]*20.)%20,2 if i==0 else 6)
	var s=scale*.796
	polished(pt,s)
	cast(pt,s)
	post.paint_cel(ui,pose,Vector2.ZERO,SILHOUETTE)
	ui.draw_set_transform(Vector2.ZERO)
	post.paint_cel(ui,pose,pt,GUESTS,s)
	var hand=pt+Vector2(post.data[pose+2],post.data[pose+3])*s
	if i==0:ui.glow(hand,79.*s,79.*s,Color("ff743b"),.46+.08*sin(time*5.7))

func painted(pt:Vector2,size:float,source:Rect2,off:Vector2,tint:Color):
	var s=size*scale
	polished(pt,s)
	cast(pt,s)
	ui.draw_texture_rect_region(dancers,Rect2(-off,source.size),source,SILHOUETTE)
	ui.draw_set_transform(Vector2.ZERO)
	ui.draw_texture_rect_region(dancers,Rect2(pt-(off*s).round(),source.size*s),source,tint)

func company():
	keep(0,at(353,342))
	keep(1,at(765,342))
	var index=posmod(roundi(clock*16.),24)*82
	painted(at(716,346),.874,Rect2(index,1752,82,146),Vector2(41,122),GUESTS)
	painted(at(393,350),.565,Rect2(index,1898,82,146),Vector2(41,122),GUESTS)
	for i in 3:
		if not ui.a.rescued[i]:continue
		var p=at([425.,691.,497.][i]+22.*sin(time*.91+i*3.),[242.,228.,205.][i]+12.*cos(time*2.25+i))
		ui.glow(p,71.*scale,71.*scale,ui.a.companions.HUES[i],.44)
		ui.a.companions.portrait(ui,i,p,.42*scale,-PI*.5-.79*cos(time*.91+i*3.),clock*1.26+.2*i)
	var j=posmod(roundi(clock*24.),144)
	var foot=at(560.,357.)
	ui.glow(foot,182.*scale,34.*scale,SHADOW,.87)
	var shade=Rect2(j%12*138,j/12*62,138,62)
	ui.draw_texture_rect_region(marble,Rect2(foot-Vector2(69,13)*scale,shade.size*scale),shade,Color(1.,1.,1.,.51))
	var pair=Rect2(j%12*168,j/12*146,168,146)
	ui.draw_texture_rect_region(dancers,Rect2(foot-Vector2(84,122)*scale,pair.size*scale),pair,LIGHT)
	courier()
	ui.a.lumen.portrait(ui,at(682.,385.)+Vector2(139,-25),clock)

func confetti():
	for j in 43:
		var t=fposmod(j*.24177+time*(.063+.007*(j%6)),1.)
		var x=560.+443.*cos(j*337.)+48.*t+14.*sin(j*4.77+t*8.)
		var y=77.+411.*t+13.*cos(t*9.67+j)
		var tilt=sin(t*17.+j)
		var hue=Color("ffd78f") if j%4 else Color("ea7f6d")
		hue.a=sin(t*PI)*(.34+.51*absf(tilt))
		if absf(x-560.)<60. and y>244. and y<367.:hue.a*=.18
		var r=scale*(.89+.83*(j%3))
		if not j%4:ui.gem(at(x,y),r*1.6,hue)
		else:ui.draw_line(at(x,y),at(x,y)+Vector2(2.33*tilt,1.)*r,hue,scale)

func paint():
	layout()
	horizon()
	company()
	confetti()
	plane(1200,576,0,Vector2(-1.5*sin(time*.161) if not ui.a.calm else .0,0))
	for side in [-1,1]:
		for i in [0,1]:
			var p=at(560.+side*(177.+131.*i),407.-42.*i)
			var flicker=.54+.073*sin(time*7.7+side*2.7+i)+.061*sin(time*12.-i)
			ui.glow(p,137.*scale,134.*scale,GOLD,flicker*(.6 if ui.a.soft_light else 1.))
			if not ui.a.soft_light:ui.glow(p,57.*scale,45.*scale,SUN,flicker)
	var y=ui.a.bounds.y-maxf(56.,ui.a.bounds.y*.06)
	var p=Vector2(ui.a.center.x,y)
	ui.glow(p,663,187,SHADOW,.99)
	ui.button(p+Vector2(-73,0),235,"Release a lantern",1,"primary",22)
	ui.button(p+Vector2(123,0),136,"Return",0,"button",22)
	if time<.61:ui.draw_rect(Rect2(Vector2.ZERO,ui.a.bounds),Color(SHADOW,1.-smoothstep(.0,.61,time)))
