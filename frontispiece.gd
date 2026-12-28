extends Node2D

const SKY=preload("res://art/night.png")
const CITY=preload("res://art/skyline.png")
const PALACE=preload("res://art/palace.png")
const DRAPE=preload("res://art/drape.png")
const NEAR=preload("res://art/balcony.png")
const PROCESSION=preload("res://art/procession.png")
const INDEX=preload("res://frame_index.gd")
const TERRACE="res://art/terrace.folio"
const EDGE=[Color("6fefff"),Color("79ffdc"),Color("94c5ff")]
const THREAD=[Color("6fefff"),Color("63ffd7"),Color("c4ecff"),Color("ffbb65"),Color("ffdd98"),Color("ff8856")]
const BLOOM=preload("res://art/bloom.tres")
const STAR=preload("res://art/lightning.tres")
const CLOUD=preload("res://art/vapor.png")
const CROWN=preload("res://art/badge.png")
const LINES=preload("res://art/rays.png")
const LOGO=preload("res://art/wordmark.png")
const SUB=preload("res://art/subtitle.png")
const INSCRIPTION=preload("res://fonts/cinzel.ttf")
const INK=Color("090515")
const BLUE=Color("6fefff")
const GOLD=Color("ffc86e")
const PEARL=Color("ffefbf")
const WARM=Color("ff8659")
const ROSE=Color("ff6494")
const ORIGIN=Vector2(-224,-152)
const OPENING=Vector2(231,209)
const TAPS=44
var extent:=Vector2(1280,720)
var mid:=extent*.5
var zoom:=2.
var base:=Vector2.ZERO
var motion:=Vector2.ZERO
var stamp:=0
var age:=.0
var cloud_time:=.0
var target:=.0
var fill:=.0
var symbol:=.0
var turn:=.0
var accepted:=false
var returning:=false
var failed:=false
var mobile:=false
var calm:=false
var dim:=false
var v:=[]
var stream:=PackedVector2Array()
var tex:=PackedVector2Array()
var faces:=PackedInt32Array()
var tones:=PackedColorArray()
var knots:=PackedVector2Array()
var fireflies:=[]
var stars:=[]
var sword:=0
var costume:=0
var silk:ImageTexture
var courier:ImageTexture
var hilt:ImageTexture
var body:Rect2
var hand:Rect2
var period:=3.
const PRINT=preload("res://terrace.gdshader")

static func layer(file:FileAccess,info:Array,sheet:bool=true)->ImageTexture:
	file.seek(int(info[0]))
	var w=int(info[2])
	var h=int(info[3])
	var fmt:=Image.FORMAT_RG8 if sheet else Image.FORMAT_RGBA8
	var available:int=w*h*(2 if sheet else 4)
	var raw:=file.get_buffer(int(info[1])).decompress(available,FileAccess.COMPRESSION_ZSTD)
	return ImageTexture.create_from_image(Image.create_from_data(w,h,false,fmt,raw))

static func bounds(b:Array)->Rect2:
	return Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1])

func _init():
	var stroke:=ShaderMaterial.new()
	stroke.shader=PRINT
	material=stroke
	var source=JSON.parse_string(FileAccess.get_file_as_string("res://art/watch.json"))
	var selected=INDEX.attire()
	dress(source,selected.x,selected.y)
	for entry in source.poses:
		var frame=[]
		for p in entry:frame.append(Vector2(p[0],p[1]))
		v.append(frame)
	stream.resize((TAPS+1)*2)
	tones.resize(stream.size())
	knots.resize(TAPS+1)
	for i in TAPS+1:
		var u=float(i)/TAPS
		tex.append(Vector2(u,.0))
		tex.append(Vector2(u,1.))
		if i<TAPS:
			var k=i*2
			faces.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
	var rng=RandomNumberGenerator.new()
	rng.seed=591329
	for i in 121:
		var x=float(rng.randi_range(-172,811))
		var y=float(rng.randi_range(-90,96))
		if Vector2(231,124).distance_to(Vector2(x,y))<76.:continue
		stars.append(Vector3(x,y,rng.randf_range(.32,1.39)))
	for i in 89:
		var center=[Vector2(0,250),Vector2(618,289),Vector2(226,316),Vector2(82,295),
					Vector2(576,329),Vector2(198,295),Vector2(730,248)][i%7]
		fireflies.append([center+Vector2(rng.randf_range(-32.,35.),rng.randf_range(-12.,15.)),
			rng.randf_range(.136,.37),rng.randf_range(42.,105.),rng.randf_range(.1,6.3),
			[WARM,ROSE,BLUE,GOLD,PEARL,BLUE,ROSE][i%7]])

func dress(source:Dictionary,blade:int,coat:int):
	sword=blade
	costume=coat
	period=source.period
	body=bounds(source.body)
	hand=bounds(source.grip)
	var book:=FileAccess.open(TERRACE,FileAccess.READ)
	courier=layer(book,source.coats[costume])
	hilt=layer(book,source.hilts[sword])
	silk=layer(book,source.trains[costume],false)

func arrange(size:Vector2):
	extent=size
	mid=size*.5
	# Keep all of the central drawing and use the overscan for widescreen.
	zoom=maxf(2.,maxf(size.x/1034.,size.y/614.))
	base=(mid-zoom*Vector2(320,180)).round()
	queue_redraw()

func advance(dt:float,transit:float,entering:bool):
	age+=dt
	cloud_time+=dt*(.24 if calm else 1.)
	turn=transit
	accepted=entering
	stamp=posmod(roundi(age*v.size()/period),v.size())
	motion=Vector2(5.6*sin(.41*cloud_time),3.7*sin(.58*cloud_time+.7))
	if calm:motion*=.31
	if target>=1.:fill=minf(1.,fill+dt*4.8)
	else:fill=lerpf(fill,target,1.-exp(-dt*5.7))
	symbol=minf(1.,symbol+dt*3.1)
	queue_redraw()

func offset(depth:float)->Vector2:
	return (base+motion*depth).round()

func door()->Vector2:
	return (offset(1.)+OPENING*zoom)/extent

func place(texmap,depth:float):
	draw_set_transform(offset(depth),.0,Vector2.ONE*zoom)
	draw_texture(texmap,ORIGIN)

func haze(p:Vector2,w:float,h:float,color:Color,gain:float):
	var half=Vector2(w,h)*.5
	draw_texture_rect(BLOOM,Rect2(p-half,2.*half),false,Color(color,gain*(.57 if dim else 1.)))

func shine(p:Vector2,w:float,c:Color,k:float):
	if k<=.012:return
	var half=Vector2(w,w*.92)*.5
	draw_texture_rect(STAR,Rect2(p-half,2.*half),false,Color(c,k*(.61 if dim else 1.)))

func school():
	# The large fin leads. The other two take different paths and wing
	# beats as they rise into the eclipse, well behind the bell tower.
	var t=fposmod(cloud_time+1.66,19.)
	for j in [2,1,0]:
		var u=(t-[.0,.62,1.31][j])/8.83
		if u<=.0 or u>=1.:continue
		var point=Vector2(95.+253.*u-j*3.,154.-152.*u+float([.0,-11.,17.][j])+5.7*sin(u*TAU*1.72+j))
		var opacity=smoothstep(.03,.32,u)*(1.-smoothstep(.72,.92,u))
		var size=[.97,.65,.51][j]
		var beat=posmod(roundi(40.*(u*(2.94+.49*j)+.31*j)),40)
		@warning_ignore("integer_division")
		var sample=Rect2(1+(beat%8)*78,1+(beat/8)*67,76,65)
		draw_texture_rect_region(PROCESSION,Rect2((point-size*Vector2(46,31)).round(),Vector2(76,65)*size),
			sample,Color(.76,.67,.91,.85*opacity))
		if j==0:haze(point,37.,23.,BLUE,opacity*.20)

func sea():
	place(SKY,.21)
	var i=0
	for s in stars:
		i+=1
		var p=Vector2(s.x,s.y)
		var pulse=.5+.5*sin(age*(1.+s.z)+i*4.7)
		var c=PEARL if i%4==0 else BLUE
		draw_rect(Rect2(p,Vector2.ONE),Color(c,s.z*.65*pulse))
		if i%6==1:shine(p,14.*s.z,c,pulse*pulse)
	var u=fposmod(cloud_time+.74,7.36)/1.31
	if u<1.:
		var head=Vector2(475,-86)+Vector2(-266,174)*u
		var tail=Vector2(91,-59)
		var fade=sin(u*PI)
		draw_line(head,head+tail,Color(BLUE,.11*fade))
		draw_line(head,head+tail*.48,Color(BLUE,.31*fade))
		draw_line(head,head+tail*.19,Color(PEARL,.87*fade))
		shine(head,21.,PEARL,.87*fade)
	var halo=.59+.29*sin(age*1.97)
	shine(Vector2(203,44),27.,PEARL,halo)
	shine(Vector2(327,123),22.,BLUE,1.-halo)
	place(CITY,.54)
	for j in 3:
		var p=Vector2(127.+j*137.+82*sin(cloud_time*.14+3*j),146.+j*56.)
		draw_texture_rect(CLOUD,Rect2(p-Vector2(236,44),Vector2(472,88)),false,
			Color(Color("be8bc3") if j==0 else Color("7067db"),.33))
	school()
	place(PALACE,1.)
	# The steps climb to a door whose light spills onto the nearest fog.
	haze(OPENING,38.,56.,GOLD,.36+halo*.08+turn*.87)
	haze(OPENING+Vector2(0,20),26.,8.,WARM,.42*halo)
	haze(Vector2(231,174),38.,32.,WARM,.27+.17*halo)
	shine(Vector2(231,82),28.,PEARL,.43+.39*sin(age*2.7))
	shine(Vector2(231,174),34.,PEARL,halo*.37)
	for j in 17:
		var p=Vector2(196+(j*13)%70,153+(j*41)%54)
		var phase=age*(.74+.051*j)+j*1.67
		haze(p,8.,13.,WARM,.17+.16*sin(phase))
	for j in 4:
		var x=282.+j*53.+69.*sin(cloud_time*.16+1.5*j)
		var p=Vector2(x,217.+j*29.+7.*sin(age*.36+j*.4))
		draw_texture_rect(CLOUD,Rect2(p-Vector2(244,62),Vector2(488,124)),false,
			Color(Color("a55076") if j==0 else Color("725fc1"),.61))
	if turn>.0:
		shine(OPENING,67.+115.*turn,PEARL,.8*smoothstep(.0,.29,turn) if not calm else .1)
	place(DRAPE,.0)

func scarf(anchor:Vector2):
	# A crest travels towards the trailing edge. The two sides of the
	# ribbon follow its tangent, so it actually rolls over its own folds.
	var speed=age*(1.71 if calm else 3.13)
	var reach=227.+10.*sin(speed*.21)
	for i in TAPS+1:
		var u=float(i)/TAPS
		var k=smoothstep(.0,.47,u)
		var y=-u*22.-sin(u*4.7)*11.-k*(sin(u*9.3-speed*.91)*15.+sin(u*14.3-speed*.69)*7.5)
		knots[i]=anchor+Vector2(-reach*u,y)
	for i in TAPS+1:
		var u=float(i)/TAPS
		var tangent=(knots[mini(TAPS,i+1)]-knots[maxi(0,i-1)]).normalized()
		var width=6.9+10.2*smoothstep(.0,.44,u)+3.6*sin(u*8.6-speed*.91)*smoothstep(.01,.53,u)
		var normal=tangent.orthogonal()*width
		var light=.85+.22*sin(u*11.-speed*.84+.32)
		stream[2*i]=knots[i]+normal
		stream[2*i+1]=knots[i]-normal
		tones[2*i]=Color(light,light,light)
		tones[2*i+1]=Color(light*.91,light*.87,light)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),faces,stream,tones,tex,PackedInt32Array(),
		PackedFloat32Array(),silk.get_rid())
	for i in 36:
		var u=fposmod(i*.316+speed*(.049+.008*(i%4)),1.)
		var p=knots[roundi(u*TAPS)]+Vector2(-i%7,sin(i*12.23)*12.-u*(21.+17.*cos(i*5.12)))
		draw_rect(Rect2(p,Vector2.ONE),Color(PEARL if i%3==0 else THREAD[costume],u))
		if i%7==0:shine(p,9.,PEARL,u*.71)


# The UVs address a window in the plate. The frame number is a
# vertex attribute so page changes don't touch either image in VRAM.
func pose(sheet:ImageTexture,box:Rect2):
	draw_texture_rect_region(sheet,box,Rect2(Vector2.ZERO,box.size),Color(stamp/255.,1.,.0,1.),false,false)

func figure():
	place(NEAR,1.94)
	for group in fireflies:
		var u=fposmod(cloud_time*group[1]+group[3],1.)
		var p=group[0]+Vector2(12.*sin(u*6.+group[3])-u*31.,-u*group[2])
		var glow=sin(PI*u)
		draw_rect(Rect2(p,Vector2.ONE),Color(group[4],glow*.84))
		if group[3]<3.:haze(p,6.,7.,group[4],glow*.43)
	for p in [Vector2(15,254),Vector2(596,303),Vector2(650,270),Vector2(-9,224)]:
		haze(p,56.,36.,GOLD,.14+.081*sin(age*2.99+p.x))
	var marks=v[stamp]
	var tip=marks[2+sword]
	var edge=marks[1].lerp(tip,.18 if sword==1 else .24)
	var lit=EDGE[sword]
	haze(tip,84.,42.,lit,.17)
	haze(edge,96.,82.,lit,.28+.06*sin(age*2.72))
	scarf(marks[0]+Vector2(5.,1.))
	pose(courier,body)
	pose(hilt,hand)
	var gleam=.5+.4*cos(age*3.1)
	shine(marks[0]+Vector2(1,1),22.,THREAD[costume],gleam)
	shine(edge,16.,lit,gleam+.22)
	shine(Vector2(230,296),28.,BLUE,.86-gleam*.76)
	var sweep=fposmod(age+.34,4.87)/1.31
	if sweep<1.:
		var spark=edge.lerp(tip,sweep)
		shine(spark,49.,Color.WHITE,.91*sin(sweep*PI))
		haze(spark,26.,26.,lit,.48*sin(sweep*PI))

func starlet(at:Vector2,w:float,c:Color):
	var p=at.round()
	draw_colored_polygon(PackedVector2Array([p+Vector2(-w,0),p+Vector2(0,-w*1.35),
		p+Vector2(w,0),p+Vector2(0,w*1.35)]),c)

func writing(at:Vector2,strg:String,size:int,color:Color):
	var font=INSCRIPTION
	var start=at-Vector2(font.get_string_size(strg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5,-size*.33)
	draw_string_outline(font,start.round(),strg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(INK,color.a))
	draw_string(font,start.round(),strg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func inscription():
	draw_set_transform(Vector2.ZERO)
	var aim=mid+Vector2(279.,-8.)
	var y=(1.-smoothstep(.0,.68,age))*11.
	var strength=smoothstep(.04,.44,age)*(1.-smoothstep(.0,.45,turn))
	var fade=Color(Color.WHITE,strength)
	var gold=Color(GOLD,strength*.83)
	var c=Vector2(0,-138.-y*.41)
	var shared=1.09-.09*smoothstep(.0,.81,age)
	var pulse=.61+.34*sin(age*2.78)
	draw_set_transform(aim.round(),.0,Vector2.ONE)
	haze(c,260.,211.,Color("6244ae"),(.49+pulse*.13)*strength)
	draw_texture_rect(LINES,Rect2(c-Vector2(267,116),Vector2(534,224)),false,fade)
	draw_texture_rect(CROWN,Rect2(c-Vector2.ONE*76.*shared,Vector2.ONE*152.*shared),false,fade)
	shine(c,76.,BLUE,(.62+.31*pulse)*strength)
	shine(c+Vector2(0,-65),38.,PEARL,strength*pulse)
	var top=Vector2(-309,-67+y)
	draw_texture(LOGO,top.round(),fade)
	draw_texture(SUB,Vector2(-302,78.+y*1.3).round(),fade)
	var twinkle=age*.36
	for j in 3:
		var life=fposmod(twinkle*.45+j*.39,1.)
		var pt=[Vector2(-188,-42),Vector2(-1,59),Vector2(202,-38)][j]
		if life<.154:shine(pt,51.,PEARL,strength*sin(PI*life/.154))
	var foot=Vector2(0,193.+y*2.)
	if failed:
		writing(foot,"Retry",31,fade)
		return
	if fill<1.:
		var low=Color(GOLD,.48*(1.-turn))
		for s in [-1,1]:
			draw_line(foot,foot+Vector2(158*s,0),low,1.)
			draw_line(foot,foot+Vector2(158*fill*s,0),gold,2.)
			starlet(foot+Vector2(161*s,0),3.,low)
		starlet(foot,6.,gold)
		shine(foot,49.,PEARL,pulse)
		for s in [-1,1]:
			var u=fposmod(age*.77,1.)
			var p=foot+Vector2(154.*u*s,0)
			shine(p,24.,PEARL,sin(u*PI)*.87)
			if fill>.0:
				starlet(foot+Vector2(158.*fill*s,0),2.1,fade)
		if accepted:
			writing(foot+Vector2(0,39),"Opening the Spire",19,Color(PEARL,strength))
	else:
		var action="Continue" if returning else ("Tap to Begin" if mobile else "Begin")
		var w=maxf(91.,INSCRIPTION.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,35).x*.5+23.)
		haze(foot,282.,69.,Color("976052"),(.16+pulse*.11)*strength)
		var hue=Color(PEARL,strength)
		writing(foot,action,35,hue)
		for s in [-1,1]:
			var p=foot+Vector2(w*s,0)
			starlet(p,5.,gold)
			starlet(p,2.,hue)
			shine(p,24.,PEARL,pulse*strength)
			draw_line(p+Vector2(8*s,0),p+Vector2(47*s,0),gold)
			draw_line(p+Vector2(13*s,4),p+Vector2(33*s,4),Color(GOLD,.52*strength))
			draw_line(p+Vector2(9*s+4*s*pulse,-6),p+Vector2(3*s+4*s*pulse,0),gold,2.)
			draw_line(p+Vector2(9*s+4*s*pulse,6),p+Vector2(3*s+4*s*pulse,0),gold,2.)
	if accepted:shine(foot,109.,GOLD,strength*.87)

func _draw():
	sea()
	figure()
	inscription()
	if symbol<1.:
		draw_set_transform(Vector2.ZERO)
		var fade=1.-smoothstep(.04,1.,symbol)
		draw_rect(Rect2(Vector2.ZERO,extent),Color("05040e",fade))
		draw_texture(CROWN,mid-Vector2(76,76),Color(Color.WHITE,fade))
