extends "res://game.gd"
const RELIEF=preload("res://art/relief.png")
const PAVING=preload("res://art/paving.png")
const VOID=preload("res://art/sea.png")
const HAZE=preload("res://art/vapor.png")
const SOFT=preload("res://art/bloom.png")
const FLARE=preload("res://art/lightning.png")
const BODY=preload("res://fonts/barlowcondensed.ttf")
const SERIF=preload("res://fonts/cinzel.ttf")
const DISTANT = [preload("res://art/deep0.png"),preload("res://art/deep1.png"),preload("res://art/deep2.png")]
const EDGES = preload("res://art/frame.png")
const WINGS = preload("res://art/wings.png")
const AMBIENT = preload("res://art/lightmap.png")
const SKYLINES = [
	Vector4(-572,-365,.65,.27),Vector4(590,-260,.56,.27),
	Vector4(34,-640,.57,.23),Vector4(29,397,.64,.27),
	Vector4(856,119,.49,.21),Vector4(-982,305,.53,.26),
	Vector4(-901,-7,.42,.18),Vector4(439,84,.34,.15),
	Vector4(-1219,-829,.64,.41),Vector4(927,-936,.56,.34),
	Vector4(-410,793,.58,.35),Vector4(9,-1017,.74,.43)
]
var waygates=preload("res://waygates.gd").new(self)
var crossings=preload("res://bridges.gd").new(self)
var shoal=preload("res://shoal.gd").new(self)
var threshold=preload("res://threshold.gd").new(self)
var scenery=[]
var visible_scenery=[]
var glimmers=[]
var timbers={}
var focus=Vector2.ZERO
var lightmap: Image
var reveal_grids={}
var night_moths=[]
var opening=0.
var free_stair=0.
var free_bridge=0.
var illuminated=[0.,0.,0.,0.,0.,0.,0.,0.]

var paper:Node2D
var bounce_points: Array[Vector2]=[]
var bounce_materials: Array[Color]=[]
var bounce_radii: Array[float]=[]

func bounce(at:Vector2,c:Color,radius:float,gain:float):
	if soft_light:gain*=.46
	if gain<.006:return
	bounce_points.append(at)
	bounce_materials.append(Color(c.r*gain,c.g*gain,c.b*gain,0.))
	bounce_radii.append(1./(radius*radius))

func reflected(p:Vector2,tint:Color)->Color:
	var contribution=Color(0,0,0,0)
	for i in bounce_points.size():
		var s=1.-bounce_points[i].distance_squared_to(p)*bounce_radii[i]
		if s>0.:contribution+=bounce_materials[i]*(s*s)
	# Compress several overlapping hits to retain the contour ink.
	var maximum=maxf(contribution.r,maxf(contribution.b,contribution.g))
	return tint+contribution/(1.+maximum*1.35)


func halo(p,c,r,gain=.45):
	paper.draw_texture_rect(SOFT,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,Color(c,gain))
func pool(p,c,r,gain=.45):
	var size=Vector2(r,r*.43)
	paper.draw_texture_rect(SOFT,Rect2(p-size,size*2.),false,Color(c,gain))
func flare(p,c,r,angle=0.,gain=1.):
	paper.draw_set_transform(p,angle)
	paper.draw_texture_rect(FLARE,Rect2(-r,-r,2*r,2*r),false,Color(c,gain))
	paper.draw_set_transform(Vector2.ZERO)
func txt(p,s,size,c,font=BODY):
	var x=p.x-font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	var at=Vector2(x,p.y).round()
	draw_string_outline(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(Color("090718"),.91*c.a))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func restart():
	super()
	threshold.age=-1.
	shoal.reset()
	opening=float(cleared[4])
	free_stair=float(cleared[0])
	free_bridge=float(cleared[3] and cleared[1] and cleared[2])
	for i in ISLES.size(): illuminated[i]=float(cleared[i])

func dress():
	lightmap=AMBIENT.get_image()
	var ground=PAVING.get_size()
	material.set_shader_parameter("court",Vector4(WORLD.ORIGIN.x,WORLD.ORIGIN.y,1./ground.x,1./ground.y))
	var regions=JSON.parse_string(FileAccess.get_file_as_string("res://art/relief.json"))
	for key in regions:
		var b=regions[key]
		var material_face=AtlasTexture.new()
		material_face.atlas=RELIEF
		material_face.region=Rect2(b[0],b[1],b[2],b[3])
		timbers[key]=material_face
	var scene=JSON.parse_string(FileAccess.get_file_as_string("res://art/scenery.json"))
	for entry in scene.props:
		var key=entry[3]
		var p=Vector2(entry[1],entry[2])
		var z=entry[4]
		var flip=entry[5]
		var n=int(entry[0])
		var tex=timbers[key]
		var size=tex.get_size()*z
		var lights=[]
		var foot=p.y
		if scene.base.has(key):
			var base=scene.base[key]
			foot-=base[2]*z*.45
			obstacles.append([p-Vector2(0,base[2]*z),Vector2(base[0],base[1])*z])
		if key=="crown":
			foot=p.y-52.*z
			for signum in [-1,1]:
				obstacles.append([p+Vector2(signum*126,-64)*z,Vector2(45,28)*z])
		for l in scene.lamps.get(key,[]):
			var source=p+Vector2(-l[0] if flip else l[0],l[1])*z
			lights.append([source,Color(l[2]),l[3]*z,l[4]])
		var rect=Rect2(p-Vector2(.5*size.x,size.y),size)
		scenery.append({"z":foot,"p":p,"s":z,"size":size,"flip":flip,"tex":tex,"key":key,
			"rect":rect,"lamps":lights,"room":n,"phase":fposmod(p.x*.101+p.y*.23,TAU)})
		if key.begins_with("carillon"):music_box.bind(scenery[-1])
		if key=="chapel" and n==4:vows.crown.mount(scenery[-1])
		if n==WRECK:storm.attach(scenery[-1])
		if key.begins_with("perch"):companions.bind_pose(scenery[-1])
		if key in rites.TOTEMS:rites.mount(scenery[-1])
		if key in ["foxglove","shroom","spill","bells","waterlily","rose","sanctuary","wisteria","coral","candle"]:
			var n_moths=3 if key in ["sanctuary","wisteria","coral"] else 1
			for i in n_moths:
				var clock=fposmod(p.x*3.1+i*14.21,TAU)
				var place=p-Vector2(0,minf(175.,size.y*.67))+Vector2(sin(clock)*size.x*.27,0)
				var species=0 if key in ["shroom","spill","rose","candle"] else (1 if n==1 else 2)
				night_moths.append([place,clock,species,1. if n_moths>1 else .67])
	build_index()
	finds.index_scenery()
	var rng=RandomNumberGenerator.new()
	rng.seed=9412
	for i in 182: glimmers.append(Vector3(rng.randf(),rng.randf(),rng.randf()))

func breathe(dt):
	shoal.tick()
	free_stair=move_toward(free_stair,float(cleared[0]),dt*1.38)
	free_bridge=move_toward(free_bridge,float(cleared[3] and cleared[1] and cleared[2]),dt*1.05)
	opening=move_toward(opening,float(cleared[4]),dt*.62)
	for i in ISLES.size():
		illuminated[i]=move_toward(illuminated[i],float(cleared[i]),dt*.71)

var eye_line=Vector2.ZERO

func surface_light():
	var cel=hero_key()
	eye_line=hero.round()+painter.hood(cel)
	var frame=painter.frames[cel]
	var tip=Vector2(frame[0],frame[1])
	var handle=Vector2(frame[2],frame[3])
	var edge=swords.tint(stroke() if swing>=.0 else 0)
	var charge=.0
	if cast:
		var ratio=cast_progress/CAST_RELEASE[cast]
		charge=smoothstep(.0,.84,ratio)*(1.-smoothstep(1.,1.41,ratio))
		edge=edge.lerp(GOLD if cast==3 else MAUVE,charge)
	if swing>=.0:charge=smoothstep(.12,.28,swing)*(1.-smoothstep(.42,.66,swing))*.71
	var source=hero.round()+handle.lerp(tip,.47+.51*charge)
	var gleam=(.346+.48*charge)*(.46 if soft_light else 1.)
	material.set_shader_parameter("wick",Vector4(source.x,source.y,1./23814.,gleam))
	material.set_shader_parameter("edge_ink",Vector3(edge.r,edge.g,edge.b))
	material.set_shader_parameter("eye_line",eye_line)
	var arm=hero.round()+handle
	material.set_shader_parameter("actor_pins",Vector4(arm.x,arm.y,roundf(hero.x),roundf(hero.y)))
	painter.book.reveal(material,cel)
	if storm.m:
		var flying=storm.m.loose==3 or storm.m.p.y>=hero.y
		material.set_shader_parameter("aerial",float(flying))
	var burst=Vector4.ZERO
	var color=Vector3.ZERO
	var weight=.0
	for i in bounce_points.size():
		var ink=bounce_materials[i]
		var power=maxf(ink.r,maxf(ink.g,ink.b))
		if power<=weight or not Rect2(-position,bounds).grow(149.).has_point(bounce_points[i]):continue
		weight=power
		var point=bounce_points[i]-Vector2(0,30)
		burst=Vector4(point.x,point.y,bounce_radii[i]*.78,power)
		color=Vector3(ink.r,ink.g,ink.b)/power
	var pos=hero-Vector2(0,65)
	material.set_shader_parameter("view_span",Vector4(bounds.x,bounds.y,-position.x,-position.y))
	material.set_shader_parameter("lantern",Vector4(pos.x,pos.y,1./45796.,.52+.08*sin(time*2.7)))
	material.set_shader_parameter("strike",burst)
	material.set_shader_parameter("strike_color",color)
	material.set_shader_parameter("observatory",illuminated[4])


func light_at(p:Vector2)->Color:
	# Two linear steps in each direction keep the radiance smooth even
	# while the courier's sprite stays on the pixel grid.
	var xy=(p+WORLD.ORIGIN)/16.-Vector2(.5,.5)
	xy=xy.clamp(Vector2.ZERO,Vector2(lightmap.get_size())-Vector2(2,2))
	var ij=Vector2i(xy)
	var f=xy-Vector2(ij)
	var a=lightmap.get_pixelv(ij).lerp(lightmap.get_pixelv(ij+Vector2i.RIGHT),f.x)
	var b=lightmap.get_pixelv(ij+Vector2i.DOWN).lerp(lightmap.get_pixelv(ij+Vector2i.ONE),f.x)
	var c=a.lerp(b,f.y)
	return reflected(p,Color(c.r*1.51+.26,c.g*1.51+.26,c.b*1.51+.23))

func backdrop(layer:Node2D):
	paper=layer
	var sky=VOID.get_size()
	var span=sky*maxf(1.,maxf((bounds.x+340.)/sky.x,(bounds.y+240.)/sky.y))
	var drift=((focus-Vector2(160,-600))*.074).clamp((bounds-span)*.5,(span-bounds)*.5)
	var dawn=illuminated[4]
	var shade=Color(.95,.90,1.).lerp(Color(1.71,1.26,1.33),dawn)
	paper.draw_texture_rect(VOID,Rect2((focus-drift-span*.5).round(),span.ceil()),false,shade)
	for i in 112:
		var g=glimmers[i]
		var point=focus-center+Vector2(fposmod(g.x*bounds.x-focus.x*.19,bounds.x),fposmod(g.y*bounds.y-focus.y*.19,bounds.y))
		var v=.55+.45*sin(i+time*2.7)
		paper.draw_rect(Rect2(point.round(),Vector2.ONE*1.56),Color(.76,.83,1.,v))
		if i%14==0: flare(point,AQUA,10.,0.,v*.8)
	# Trailing particles are short enough to stay wholly offscreen at wrap.
	for j in 3:
		var u=fposmod(time*.057+j*.371,1.)*7.
		if u>=1.: continue
		var origin=Vector2(center.x+143.,-center.y+j*center.y*.65)
		var d=Vector2(-bounds.x-370, bounds.y*.77)
		var meteor=focus+origin+d*u
		var alpha=sin(PI*u)
		for a in 8:
			paper.draw_line(meteor-d*.007*a,meteor-d*.007*(a+1),Color("8da5ff",alpha*(8-a)*.084),1.6)
		flare(meteor,IVORY,17.,.46,alpha)
	# Silhouettes have fixed world positions on different depth planes.
	# Nothing tiles, and the mist always fades before the edge of its texture.
	var view=Rect2(focus-center,bounds)
	for i in SKYLINES.size():
		var b=SKYLINES[i]
		var at=focus*(1.-b.w)+Vector2(b.x,b.y+sin(time*.26+i)*5.)
		var size=DISTANT[i%3].get_size()*b.z
		var area=Rect2((at-.5*size).round(),size.round())
		if not view.intersects(area): continue
		halo(at-Vector2(0,91),Color("9480ef"),size.x*.52,.14)
		paper.draw_texture_rect(DISTANT[i%3],area,false,Color(.86,.95,1.,.55+b.w*.73))
	shoal.drift(layer,view)
	var mist=Color(.54,.56,.83).lerp(Color(.97,.64,.76),illuminated[2]*.43+dawn*.53)
	for i in 11:
		var u=fposmod(i*.6673+time*.008,1.)
		var corner=focus+Vector2(u*bounds.x*1.62-center.x*1.62,(fposmod(i*.381,1.)-.5)*bounds.y*1.4+sin(time*.36+i)*78)
		paper.draw_texture_rect(HAZE,Rect2(corner-Vector2(321,161),Vector2(642,322)),false,Color(mist,.31*sin(u*PI)))

	var exposure=Color(.953,.971,.993).lerp(Color(.761,.79,.959),vows.crown.dusk)
	paper.draw_texture(PAVING,-WORLD.ORIGIN,exposure)
	crossings.draw(layer,view)
	paper=self

func place_props(stack,view):
	var fringe=view.grow(108.)
	for s in scenery:
		if fringe.intersects(s.rect): stack.append(s)
	waygates.gather(stack,view)
	for i in range(1,ISLES.size()):
		if illuminated[i]<=0 or not view.grow(322.).has_point(centers[i]): continue
		var power=illuminated[i]
		var r=[0.,173.,174.,180.,301.,107.,125.,165.][i]
		var col=HUES[i]
		pool(centers[i],col,r*1.49,power*(.19+.04*sin(time*1.6)))
		var n=[0,7,12,8,16,5,6,7][i]
		for j in n:
			var a=j*TAU/n-PI/2.
			var peg=centers[i]+Vector2(r*cos(a),r*.5*sin(a))
			var intensity=power*(.57+.43*sin(time*2.1-a))
			halo(peg,col,31.,intensity*.36)
			flare(peg,col,18.,time*.24,intensity)

# Grid geometry is shared. Only pieces which actually cover a combatant need
# vertex alpha. The rest draw with one regular sprite command.
func reveal_grid(columns:int,rows:int):
	var id=columns*1024+rows
	if reveal_grids.has(id):return reveal_grids[id]
	var faces=PackedInt32Array()
	var uv=PackedVector2Array()
	for j in range(rows+1):
		for i in range(columns+1):
			uv.append(Vector2(float(i)/columns,float(j)/rows))
			if i==columns or j==rows: continue
			var k=i+j*(columns+1)
			faces.append_array(PackedInt32Array([k,k+1,k+columns+1,k+columns+1,k+1,k+columns+2]))
	reveal_grids[id]=[faces,uv]
	return reveal_grids[id]

func cutaway(s,tint,actors,wind):
	var moving=not actors.is_empty()
	var w=s.size.x
	var h=s.size.y
	var key=Vector2i(ceili(w/25),ceili(h/26)) if moving else Vector2i(6,10)
	var sail=s.key=="mainsail"
	var banner=s.key=="foredeck"
	if sail:key=Vector2i(maxi(key.x,12),maxi(key.y,16))
	if banner:key=Vector2i(maxi(key.x,9),maxi(key.y,14))
	var atlas=reveal_grid(key.x,key.y)
	# Points in a cutaway use the same material texels as an uncut
	# painting. The wind moves the positions, never the texture lookup.
	if not s.has("uvs"):s.uvs={}
	if not s.uvs.has(key):
		var uv_map=PackedVector2Array()
		var rect=s.tex.region
		for xy in atlas[1]:
			uv_map.append((rect.position+xy*rect.size)/RELIEF.get_size())
		s.uvs[key]=uv_map
	var vs=PackedVector2Array()
	var cs=PackedColorArray()
	vs.resize(atlas[1].size())
	cs.resize(atlas[1].size())
	var sway=s.key=="standard"
	var tree=s.key in ["wisteria","sanctuary","coral"]
	var center_p=s.p-Vector2(w*.5,h)
	var i=0
	for uv in atlas[1]:
		var x=1.-uv.x if s.flip else uv.x
		var pt=center_p+Vector2(x*w,uv.y*h)
		if sway:
			var fabric=smoothstep(.35,.68,uv.y)*(1.-smoothstep(.76,.91,uv.y))
			pt.x+=6.*fabric*sin(time*3.1-uv.y*8.+s.phase)
			pt.y+=2.*fabric*cos(time*3.1-uv.x*6.+s.phase)
		elif sail or banner:
			# The top of the spar is fixed. The split pennant flows in
			# the opposite direction to the loose foot of the sail.
			var pole=.681 if sail else .501
			var flag=maxf(0.,pole-x)*smoothstep(.0,.14,.159-uv.y)
			var wave=time*3.1+x*13.+uv.y*4.+s.phase
			pt.y+=16.*flag*sin(wave)
			pt.x+=6.*flag*cos(wave)
			if sail:
				var fabric=smoothstep(.02,.38,uv.y-.18-.22*x)*(1.-smoothstep(.63,.78,uv.y))
				pt.x+=fabric*(3.12*sin(wave)+5.*sin(time*2.7-uv.y*9.+x*3.3))
				pt.y+=fabric*(2.92*cos(wave)+1.4*wind)
		elif tree:
			var crown=1.-smoothstep(.26,.65,uv.y)
			pt.x+=crown*(wind*2.4+1.6*sin(s.phase+time*1.91+uv.x*6.-uv.y*7.))
			pt.y+=crown*1.5*sin(uv.x*5.+uv.y*4.+time*1.55)
		var opacity=1.
		for point in actors:
			var d=(point-pt)*Vector2(1.,.73)
			opacity=minf(opacity,.16+.84*smoothstep(41.,98.,d.length()))
		vs[i]=pt
		cs[i]=Color(tint,opacity*tint.a)
		i+=1
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),atlas[0],vs,cs,s.uvs[key],PackedInt32Array(),PackedFloat32Array(),RELIEF.get_rid())


func escapement(s,actors):
	var z=s.s
	var hub=s.p-Vector2(39.5,133.)*z
	var gain=.97
	for pt in actors:
		gain*=.15+.85*smoothstep(42.,116.,hub.distance_to(pt))
	var power=illuminated[0]
	var u=time*1.52
	var theta=(floorf(u)+smoothstep(.0,.44,fposmod(u,1.)))*TAU/18.
	theta+=.051*sin(time*3.1)
	# The hands follow the foreshortened brass inset, including its slant.
	draw_set_transform_matrix(Transform2D(Vector2(.84,-.17)*z,Vector2.DOWN*z,hub))
	var light=Color("f7c374").lerp(AQUA,power)
	for j in 3:
		var t=theta+TAU*j/3.
		var v=Vector2.from_angle(t)
		var k=v.orthogonal()
		var out=v*29.
		draw_line(v*8.,out,Color(Color("25171c"),gain),4.)
		draw_line(v*10.,out,Color(light,gain*.89),1.6)
		draw_line(out-v*4.,out+k*5.,Color(Color("432a1f"),gain),4.)
		draw_line(out-v*5.,out+k*4.,Color(light,gain),2.)
	draw_set_transform(Vector2.ZERO)
	halo(hub,light,z*37.,gain*(.23+power*.54))
	flare(hub,IVORY,z*25.,-theta*.36,gain*.82)
	for j in 2:
		var start=s.p+Vector2(-89.+182*j,-137.+j*6)*z
		var sil=.0
		for pt in actors:sil=maxf(sil,1.-smoothstep(41.,98.,start.distance_to(pt)))
		var breath=sin(time*2.7+j*PI)*.5+.5
		halo(start,light,z*30.,(.11+.26*breath)*(1.-sil))
		if power>.0:flare(start,AQUA,z*20.,time*.65+j,power*(1.-sil)*.73)

func smoke(source:Vector2,seed_value:float,z:float,strength:float):
	for j in 4:
		var u=fposmod(time*.421+j*.25+seed_value,1.)
		var rise=Vector2(36.*u*u+9.*sin(u*6.+seed_value),-166.*u)
		var size=Vector2(159.*(.43+u),125.*(.73+u))*z
		var c=Color("f49e5c").lerp(Color("877d90"),smoothstep(.0,.32,u))
		paper.draw_texture_rect(HAZE,Rect2(source+rise*z-size*.5,size),false,Color(c,sin(PI*u)*.27*strength))
	for j in 6:
		var u=fposmod(time*(.28+.07*(j%3))+j*.169+seed_value,1.)
		var rise=Vector2(33.*u*u+16.*cos(u*3.65+seed_value+j),-137.*u)
		var q=(source+rise*z).round()
		draw_line(q,q+Vector2(-1,4),Color(GOLD,sin(PI*u)*strength),1.74)
		halo(q,RED,13.,.6*strength*sin(u*PI))



func set_piece(s):
	var actors=[]
	var wind=sin(time*1.35+s.phase)
	var p=s.p
	for actor in visible_scenery:
		if actor.y>=s.z: continue
		var point=actor-Vector2(0,55)
		if s.rect.grow(47.).has_point(point):actors.append(point)
	var tint=Color(.86,.87,.94)
	if s.key=="roots": tint=Color(.77,.8,.69)
	elif s.key in ["shroom","spill","kopje","fan","carpet","bells","mint","waterlily","cap"]:tint=Color(.92,.9,.98)
	elif s.key=="crown":
		gateway(s)
		tint=Color(.87,.86,.97)
	tint=reflected(p-Vector2(0,minf(64.,s.size.y*.23)),tint)
	if s.room==4 and vows.crown.dusk>.0:
		tint*=Color.WHITE.lerp(Color(.59,.66,.89),vows.crown.dusk)
	var leaves=s.key in ["wisteria","sanctuary","coral"]
	var large=leaves or s.key in ["standard","mainsail","foredeck"]
	if large or not actors.is_empty():
		cutaway(s,tint,actors,wind)
	else:
		var tilt=.017*wind if s.key in ["shroom","cap","rose","candle","waterlily","foxglove","fan","bells","spill","carpet","kopje"] else 0.
		draw_set_transform(p.round(),tilt,Vector2(-s.s if s.flip else s.s,s.s))
		draw_texture(s.tex,Vector2(-s.tex.get_width()*.5,-s.tex.get_height()),tint)
		draw_set_transform(Vector2.ZERO)
	if leaves: petals(s)
	if s.key.begins_with("carillon"):music_box.shell(s,actors)
	if s.key=="reactor":escapement(s,actors)
	if s.key in rites.TOTEMS:rites.landmark(s,actors)
	if s.lamps.is_empty():return
	var intensity=1. if s.room>=ISLES.size() else .87+.2*illuminated[s.room]
	if s.room==4:intensity*=1.-vows.crown.dusk*.61
	for lamp in s.lamps:
		var source=lamp[0]
		var c=lamp[1]
		var strength=lamp[3]*intensity*(.85+.11*sin(s.phase+time*2.35)+.04*wind)
		for point in actors: strength*=.19+.81*smoothstep(29.,95.,point.distance_to(source))
		var radius=lamp[2]
		halo(source,c,radius*.92,strength*.119)
		if s.key in ["lamp","reactor","mint","moon","choir","orrery","crown","sanctuary"]:
			flare(source,c,radius*.29,time*.28,strength*.83)
		if s.key=="meridian":
			# One point of phosphor runs along the inclined brass equator.
			var theta=time*.68+s.phase
			var track=Vector2(37.*cos(theta),14.43*sin(theta)).rotated(.27)
			if s.flip:track.x=-track.x
			var bead=source+track*s.s
			var power=strength*(.69+.51*sin(theta-.17))
			halo(bead,AQUA,33.*s.s,power)
			flare(bead,IVORY,24.*s.s,theta,power)
		elif s.key=="herald":
			var ember=(.5+.5*sin(time*1.82+s.phase))
			if illuminated[4]>.0:c=c.lerp(GOLD,illuminated[4])
			var brow=source-Vector2(0,36*s.s)
			for i in [-1,1]:
				halo(brow+Vector2(8*i*s.s,0),c,14.*s.s,strength*ember*1.67)
			flare(source,c,radius*.46,time*.34,strength)
		elif s.key=="stoker" and lamp==s.lamps[-1]:
			for i in [-1,1]:
				var vent=s.p+Vector2(23*i,-207+7*i)*s.s
				var pulse=.76+.65*sin(time*3.1+i*2.7)
				smoke(vent,s.phase+i*2.1,s.s*.71,strength*pulse)
				halo(vent,Color("ff682e"),s.s*29.,strength*pulse)
		elif s.key=="glasshouse":
			var turn=time*1.34+s.phase
			var lit=source+Vector2(5.*sin(turn),32.*cos(turn))*s.s
			halo(lit,MAUVE,radius*.45,strength*1.34)
			flare(lit,IVORY,22.,turn,strength)
		if s.key=="kiln":
			if lamp!=s.lamps[0]:
				var side=lamp==s.lamps[1]
				var heat=strength*(.82+.17*sin(time*7.7+s.phase))
				smoke(source,s.phase if side else s.phase+4.13,s.s,strength*1.45)
				flame(source,s.s*(.73 if side else .54),s.phase+(0. if side else 1.94),heat)
			else:
				var heat=strength*(.86+.13*sin(time*9.51+s.phase))
				halo(source,Color("ff682e"),s.s*72.,heat*.91)
				flare(source,GOLD,s.s*51.,time*.54,heat*.47)
		if s.key=="brazier":
			flame(p-Vector2(0,111*s.s),s.s,s.phase,strength)
		if s.key=="moon":
			for j in 6:
				var a=j*PI/3.+time*.36
				var q=source+Vector2(cos(a),sin(a)+.16*cos(a))*56.*s.s
				flare(q,MAUVE,28.,a,strength)
				draw_circle(q,1.8,Color(IVORY,strength))
		if s.key=="orrery" and lamp==s.lamps[0]:
			for j in 3:
				var a=time*(.73+.17*j)+j*2.1
				var q=source+Vector2(97*cos(a),31*sin(a)+45*cos(a))*s.s
				halo(q,AQUA,23.,strength)
				flare(q,IVORY,24.,.15,strength)
		if s.key in ["shroom","purple","mint","choir","crown","cap","brazier","reactor","spill","bells","bud","geode","spinel","kiln"]:
			var n=6 if radius>94. else 4
			for i in n:
				var u=fposmod(i*.618+s.phase+time*(.21+.047*(i%3)),1.)
				var q=source+Vector2(sin(4.7*i+p.x)+.16*cos(u*6.+i),.32-u)*radius*.48
				var v=sin(u*PI)*strength
				halo(q,c,10.,v*.58)
				draw_rect(Rect2(q.round(),Vector2(2,3)),Color(c,v))

func petals(s):
	var pal=Color("f6ac78") if s.key=="sanctuary" else Color("de85ff")
	if s.key=="coral":pal=Color("ff8368")
	for j in range(18):
		var g=glimmers[23+j]
		var u=fposmod(time*(.13+.16*g.z)+g.y,1.)
		var point=s.p+Vector2((g.x-.5)*s.size.x*.85+38*sin(u*6.+j)+u*34.,s.size.y*(-.58+u*.58))
		var c=Color(pal,sin(u*PI)*.92)
		var angle=time*(4.+g.y)+g.x*TAU
		draw_line(point,point+Vector2(5*cos(angle),1.+3*sin(angle)),c,1.87)

const HEARTH=preload("res://art/hearth.png")

func flame(at:Vector2,size:float,seed_value:float,gain:float):
	# A scalar flipbook with two differently fed bowls. The same
	# heat-to-ink ramp also lights the Choir guardian's sweeping flame.
	var q=fposmod(time*(21.34+2.6*cos(seed_value))+seed_value*11.37,32.)
	var side=posmod(floori(seed_value*9.),2)
	var z=Vector2(size*(.966+.03*cos(time*4.+seed_value)),size)
	var rect=Rect2((at-z*Vector2(64,113)).round(),(Vector2(128,128)*z).round())
	var source=Rect2(side*128,floorf(q)*128,128,128)
	var head=eye_line.distance_to(at-Vector2(0,39*size))
	var heat=(.85+.108*clampf(gain,.0,1.))*(.05+.95*smoothstep(23.,71.,head))
	draw_texture_rect_region(HEARTH,rect,source,Color(fposmod(q,1.),1.,1.,heat))
	var flutter=.82+.095*cos(q*PI/8.)+.085*sin(q*PI/4.)
	halo(at-Vector2(0,size*23.),Color("ff8326"),size*105.,gain*heat*flutter*.36)

func gateway(s):
	var z=s.s
	var base=s.p-Vector2(0,50*z)
	# Behind the doors, the portal exactly follows the arch silhouette.
	draw_texture_rect(timbers.veil,Rect2(base-Vector2(96,275)*z,Vector2(192,275)*z),false)
	var u=smoothstep(.04,1.,opening)
	if u>.01:threshold.portal(base,z,u)
	var span=1.-u*.98
	for j in [-1,1]:
		var origin=base+Vector2(96*j,-275)*z
		var axis=Vector2(-j*span,-.23*u)*z
		var tm=Transform2D(axis,Vector2.DOWN*z,origin)
		draw_set_transform_matrix(tm)
		draw_texture(timbers.door,Vector2.ZERO,Color(.91,.91,.95,1.-smoothstep(.76,1.,u)))
	draw_set_transform(Vector2.ZERO)
	if u<.94:
		halo(base-Vector2(0,139*z),RED,70*z,(1.-u)*(.46+.09*sin(time*3.3)))
	if u<=0:return
	var warm=MAUVE.lerp(Color("ffb260"),u)
	pool(exit_point(),warm,177.,.56*u)

func garden_air(view,figures):
	for n in night_moths:
		if not view.grow(118).has_point(n[0]):continue
		var phase=n[1]
		var speed=.64+.17*sin(phase)
		var a=time*speed+phase*7.
		var at=n[0]+Vector2(59.*cos(a)+23.*sin(a*2.7),19.*sin(a*2.)+11.*cos(a*3.1))
		var flee=hero-Vector2(0,42)
		var d=at.distance_to(flee)
		if d<116.: at+=flee.direction_to(at)*(116.-d)*.65+Vector2.UP*(116.-d)*.36
		var visible_wing=figures.flutter(at)
		if visible_wing<.01:continue
		var z=n[3]*(.41+.09*sin(a+.79))
		var key=posmod(floori(time*31+phase*8),6)
		var angle=.35*cos(a*3.1)+.57*sin(a)
		var col=[AQUA,MAUVE,GOLD][n[2]]
		halo(at,col,36*z,.37*visible_wing)
		draw_set_transform(at,angle,Vector2(z,z))
		draw_texture_rect_region(WINGS,Rect2(-36,-36,72,72),Rect2(key*72,n[2]*72,72,72),Color(1.,1.,1.,visible_wing))
		draw_set_transform(Vector2.ZERO)
