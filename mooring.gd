extends RefCounted

# Step along a physical cable in forward, right, up space. A circle seen
# edge-on still has thickness, and adjacent eyes turn through each other.
const PITCH=12.1
const SAMPLES=22
const SHADE=Vector2(.48,1.31)
const FLAT=Vector2(1.,.695)
const BATCH=6
const COUNT=3
const MAX_LINKS=260
var heights=[.0,.0,.0]
var bounds=[0,0,0,0]
var pivots:=PackedVector2Array()
var high:=PackedFloat32Array()
var axes:Array[Basis]=[]
var tones:=PackedColorArray()
var loops:=0
var ink
var head:=0
var tail:=0

func _init(atlas):
	ink=atlas
	pivots.resize(MAX_LINKS)
	axes.resize(MAX_LINKS)
	high.resize(MAX_LINKS)
	tones.resize(MAX_LINKS)

func layout(raid):
	loops=0
	head=0
	tail=0
	var m=raid.m
	for id in COUNT:
		bounds[id]=loops
		if id>=m.loose:
			build(id,ink.socket,raid.pins[id],ink.floor_at.y-ink.socket.y,m.clock,-1.)
		else:
			for f in raid.dropped:
				if f.id==id:
					build(id,f.end,f.start,f.height,f.time,f.age)
					break
	bounds[COUNT]=loops

static func point(p:Vector2,elevation:float)->Vector3:
	return Vector3(p.x,(p.y+elevation)/FLAT.y,elevation)

static func screen(p:Vector3)->Vector2:
	return Vector2(p.x,p.y*FLAT.y-p.z)

func build(id:int,tip:Vector2,pin:Vector2,lift:float,clock:float,fall:float):
	var winch:float=heights[id]
	var origin:=point(tip,lift)
	var end:=point(pin,winch)
	var separation:=origin.distance_to(end)
	if separation<2.:return
	var spin:=clock*1.36+1.771*id
	# Lift both endpoints to their true height before measuring slack.
	var drop:=minf(minf(winch,lift)-8.,separation*.233)
	drop*=1.-.68*smoothstep(263.,584.,separation)
	var opacity:=1.-smoothstep(.431,.767,fall)
	if opacity<.012:return
	var pending:=PITCH*.39
	var start:=origin
	var link:=0
	var zaxis:=Vector3.BACK
	for k in range(1,SAMPLES+1):
		var v:=float(k)/SAMPLES
		var bow:=4.*v*(1.-v)*(drop+sin(spin-3.*v)*5.)
		var stop:=origin.lerp(end,v)-zaxis*bow
		var chord:=stop-start
		var length:=chord.length()
		while pending<=length and length>.0001 and loops<MAX_LINKS:
			var w:=pending/length
			var u:=(k-1+w)/SAMPLES
			var anchor:=start+chord*w
			var direction:=chord/length
			var flash:=maxf(.0,cos(u*5.7+spin*2.7))
			var crest:=flash*flash*flash
			var glint:=.91+crest*crest*crest*.679
			var gain:=opacity
			var roll:=.34+sin(spin-2.*u)*.275+((link+id)%2)*PI*.5
			if fall>=.0:
				# Release from the yoke outwards. A falling eye pitches
				# in the air and flattens against the deck on the rebound.
				var age:=maxf(.0,fall-.151*u)
				var weight:=1.-smoothstep(.33,1.,u)
				var skip:=sin(17.37*link+id)
				var surge:=(end-origin).normalized()*(139.*weight+34.*skip)
				var stride:=age*(1.-.49*age)*smoothstep(.04,.31,1.-u)
				var kick:=139.*(weight+.342*skip)
				var after:=maxf(.0,age-(kick+sqrt(kick*kick+2208.*anchor.z))/1104.)
				var hop:=maxf(.0,after*(152.+53.*skip-1104.*after))
				var level:=maxf(2.,anchor.z+kick*age-552.*age*age)
				if after>.0:level=2.+hop
				anchor+=surge*stride+Vector3(skip*27.*stride,.0,.0)
				anchor.z=level
				var tumble:=minf(.54,age)*skip*11.3
				var flight:=smoothstep(2.,16.,level)
				direction=direction.rotated(zaxis,tumble)
				direction.z*=flight
				direction=direction.normalized()
				roll=lerp_angle(.0,roll+tumble*1.46,flight)
				gain*=1.-smoothstep(.383,.742,age-.057*skip)
			var side:=Vector3(-direction.y,direction.x,.0).normalized()
			if side==Vector3.ZERO:side=Vector3.RIGHT
			side=side.rotated(direction,roll)
			axes[loops]=Basis(direction,side,direction.cross(side))
			pivots[loops]=screen(anchor)
			high[loops]=anchor.z
			tones[loops]=Color(1.,glint-.74,fposmod(.21*clock+u,1.),gain)
			loops+=1
			link+=1
			pending+=PITCH
		pending-=length
		start=stop

# Linked spans share a depth buffer. One instanced draw per occupied
# sheet carries both the moving iron and the matching cast on the deck.
func prepare(quiver):
	head=quiver.used
	for id in COUNT:
		var j:int=bounds[id]
		var terminal:int=bounds[id+1]
		while j<terminal:
			var limit=mini(j+BATCH,terminal)
			var a=Rect2(pivots[j],Vector2.ZERO)
			var b=Rect2(pivots[j]+SHADE*high[j],Vector2.ZERO)
			var amount=tones[j].a
			var stop:=j+1
			while stop<limit:
				# Separate freely tumbling links after they break away.
				if pivots[stop].distance_squared_to(pivots[stop-1])>289.:break
				if absf(tones[stop].a-amount)>.1:break
				a=a.expand(pivots[stop])
				b=b.expand(pivots[stop]+SHADE*high[stop])
				stop+=1
			if amount>.018:
				stamp(quiver,j,stop-j,false,a.grow(13.),Color(4.,1.,.964,amount))
				stamp(quiver,j,stop-j,true,b.grow(15.),Color(1.,4.,1.,.247*amount))
			j=stop
	tail=quiver.used

func stamp(quiver,j:int,n:int,cast:bool,rect:Rect2,color:Color):
	var origin=rect.position.floor()
	var tile=quiver.reserve(quiver.LINK,origin,color,cast)
	tile.strand=self
	tile.start=j
	tile.count=n
	tile.pin=Vector2.ZERO
	tile.size=((rect.end-origin)*tile.zoom).ceil()

func print_span(tile,batch:MultiMesh,base:int):
	for i in tile.count:
		var k:int=tile.start+i
		var offset:=pivots[k]
		var data:=tones[k]
		if tile.mask:
			offset+=SHADE*high[k]
			data.r=.0
		offset=tile.spot+(offset-tile.location)*tile.zoom
		data.a=1.
		batch.set_instance_transform(base+i,Transform3D(axes[k],Vector3(offset.x,offset.y,high[k])))
		batch.set_instance_custom_data(base+i,data)

func bind_ink(material:ShaderMaterial):
	if head==tail or not ink.stage.texture:return
	# The chain can cross above one wing and disappear behind the
	# opposite one. Read its owner's depth at that very screen pixel.
	var body=ink.stage
	var area=body.region()
	material.set_shader_parameter("yoke_witness",ink.printed.witness if body.local else body.texture)
	material.set_shader_parameter("sail_box",Vector4(area.position.x,area.position.y,area.size.x,area.size.y))
	material.set_shader_parameter("sail_eye",Vector4(ink.floor_at.x,ink.floor_at.y,ink.scale,ink.stature))
	material.set_shader_parameter("sail_pivot",Vector3(body.offset.x,body.offset.y,body.scale))

func show(dest:Node2D):
	for i in range(head,tail,2):dest.quiver.tiles[i].draw(dest)
