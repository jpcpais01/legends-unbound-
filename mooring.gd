extends RefCounted

# A chain feeds out at its winch. Step a fixed pitch along the curve
# measured from the bridle so the links do not crawl during a bank.
const PITCH=12.1
const SAMPLES=22
const SHADE=Vector2(.48,1.31)
const COUNT=3
const MAX_LINKS=260
var heights=[.0,.0,.0]
var bounds=[0,0,0,0]
var pivots:=PackedVector2Array()
var high:=PackedFloat32Array()
var tangents:=PackedVector2Array()
var tones:=PackedColorArray()
var vertices:=PackedVector2Array()
var coords:=PackedVector2Array()
var triangles:=PackedInt32Array()
var cast:=PackedVector2Array()
var shade:=PackedColorArray()
var loops:=0
var ink
var trim:=PackedVector2Array()
var patches:=PackedVector2Array()

func _init(atlas):
	ink=atlas
	for slot in 2:
		var frame:int=ink.entry["chain"]+slot
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var dest:Rect2=ink.dest[frame]
			var src:Rect2=ink.sources[frame]
			trim.append(dest.position+uv*dest.size)
			patches.append((src.position+uv*src.size)/ink.BODY.get_size())
	for j in MAX_LINKS:
		var k=j*4
		for n in [0,1,2,2,3,0]:triangles.append(k+n)
	pivots.resize(MAX_LINKS)
	tangents.resize(MAX_LINKS)
	high.resize(MAX_LINKS)
	vertices.resize(MAX_LINKS*4)
	coords.resize(MAX_LINKS*4)
	tones.resize(MAX_LINKS*4)
	cast.resize(MAX_LINKS*4)
	shade.resize(MAX_LINKS*4)

func layout(raid):
	loops=0
	var m=raid.m
	var eye:Vector2=raid.a.hero-Vector2(0,59)
	for id in COUNT:
		bounds[id]=loops
		if id>=m.loose:
			build(id,ink.socket,raid.pins[id],ink.floor_at.y-ink.socket.y,m.clock,-1.,eye)
		else:
			for f in raid.dropped:
				if f.id==id:
					build(id,f.end,f.start,f.height,f.time,f.age,eye)
					break
	bounds[COUNT]=loops

func build(id:int,tip:Vector2,pin:Vector2,lift:float,clock:float,fall:float,eye:Vector2):
	var winch:float=heights[id]
	var separation:=tip.distance_to(pin)
	if separation<2.:return
	var spin:=clock*1.36+1.771*id
	# The slack reels up at the limit of travel. At no point should
	# the catenary extend through the deck or float free of either end.
	var drop:=minf(minf(winch,lift)-8.,separation*.273)
	drop*=1.-.68*smoothstep(263.,584.,separation)
	var opacity:=1.-smoothstep(.431,.767,fall)
	if opacity<.012:return
	var pending:=PITCH*.39
	var start:=tip
	var previous:=lift
	var link:=0
	for k in range(1,SAMPLES+1):
		var v:=float(k)/SAMPLES
		var bow:=4.*v*(1.-v)*(drop+sin(spin-3.*v)*5.)
		var height:=lerpf(lift,winch,v)-bow
		var stop:=tip.lerp(pin,v)+Vector2(0,bow)
		var chord:=stop-start
		var length:=chord.length()
		while pending<=length and length>.0001:
			var w:=pending/length
			var u:=(k-1+w)/SAMPLES
			var p:=start+chord*w
			var h:=lerpf(previous,height,w)
			var direction:=chord/length
			var projected:=(direction+SHADE*((height-previous)/length)).limit_length(2.6)
			var flash:=maxf(.0,cos(u*5.7+spin*2.7))
			var crest:=flash*flash*flash
			var glint:=.91+crest*crest*crest*.679
			var gain:=opacity
			if fall>=.0:
				# Metal breaks at the collar first. Each link inherits a
				# little of the recoil, then bounces on its own footprint.
				var age:=maxf(.0,fall-.151*u)
				var weight:=1.-smoothstep(.33,1.,u)
				var skip:=sin(17.37*link+id)
				var escape:=(pin-tip).normalized()*(139.*weight+34.*skip)
				var stride:=age*(1.-.49*age)*smoothstep(.04,.31,1.-u)
				var kick:=139.*(weight+.342*skip)
				var after:=maxf(.0,age-(kick+sqrt(kick*kick+2208.*h))/1104.)
				var hop:=maxf(.0,after*(152.+53.*skip-1104.*after))
				var level:=maxf(2.,h+kick*age-552.*age*age)
				if after>.0:level=2.+hop
				p+=escape*stride+Vector2(skip*27.*stride,h-level)
				h=level
				var tumble:=minf(.54,age)*skip*11.3
				direction=direction.rotated(tumble)
				projected=projected.lerp(direction,smoothstep(.03,.38,age))
				gain*=1.-smoothstep(.383,.742,age-.057*skip)
			var fade:=smoothstep(27.,81.,p.distance_to(eye))
			var light:=Color(.91,.87*glint,1.12*glint,gain*(.24+.76*fade))
			place(p,h,direction,projected,(link+id)%2,light,gain)
			link+=1
			pending+=PITCH
		pending-=length
		start=stop
		previous=height

func place(p:Vector2,h:float,axis:Vector2,ground:Vector2,slot:int,light:Color,alpha:float):
	if loops>=MAX_LINKS:return
	var side:=Vector2(-axis.y,axis.x)
	var base:=loops*4
	var stamp:=slot*4
	pivots[loops]=p
	tangents[loops]=axis
	high[loops]=h
	var projected:=p+SHADE*h
	var plane:=Vector2(-ground.y,ground.x).normalized()
	var shadow:=Color(1.,1.,1.,alpha*.226)
	for corner in 4:
		var mark:=trim[stamp+corner]
		var j:=base+corner
		coords[j]=patches[stamp+corner]
		vertices[j]=p+axis*mark.x+side*mark.y
		tones[j]=light
		cast[j]=projected+ground*mark.x+plane*mark.y*.51
		shade[j]=shadow
	loops+=1

func show(dest:Node2D):
	if loops<1:return
	var active:=triangles.slice(0,6*loops)
	RenderingServer.canvas_item_add_triangle_array(dest.get_canvas_item(),active,vertices,tones,coords,
		PackedInt32Array(),PackedFloat32Array(),ink.BODY.get_rid())

func shadow(dest:Node2D):
	if loops<1:return
	# Narrow linked shadows share one projected strip. The deck shader
	# clips the iron at the torn edges of the hull.
	var active:=triangles.slice(0,6*loops)
	RenderingServer.canvas_item_add_triangle_array(dest.get_canvas_item(),active,cast,shade)
