extends RefCounted

# A chain of short silk battens. Each link has a bearing around the
# traveller and a rise above the ground. The weave is inextensible,
# even in a reversal. Only its projection gets shorter as it folds.
const SILK=[preload("res://art/sky_silk.png"),preload("res://art/ribbon1.png"),
	preload("res://art/ribbon2.png"),preload("res://art/ribbon3.png"),preload("res://art/ribbon4.png"),
	preload("res://art/ribbon5.png")]
const LENGTH=[1.,1.05,1.022,.952,1.06,1.034]
const BREADTH=[1.,1.085,1.19,1.16,1.12,1.18]
const WEIGHT=[1.,1.07,.914,1.18,.864,.959]
const RIBS=24
const FLAT=.695
const RES=1./RIBS
const DRIFT=Vector2(1.,1./FLAT)
const BIAS=[.46,-.57,.79,-.67]
const TWIST=[.68,-.54,-.74,.81]
var yaw=PackedFloat32Array()
var loft=PackedFloat32Array()
var no_bones=PackedInt32Array()
var no_weights=PackedFloat32Array()
const HEFT=[1.,.72,1.18]
var hues=PackedColorArray()
var center=PackedVector3Array()
var hem:=PackedVector4Array()
var box:=Rect2()
var orbit:=false
var edge=PackedVector2Array()
var spans=PackedFloat32Array()
var penumbra=PackedVector2Array()
var shade=PackedColorArray()
var lattice=PackedInt32Array()
var no_texture=PackedVector2Array()
var tint=PackedColorArray()
var coords=PackedVector2Array()
var near_side=PackedInt32Array()
var far_side=PackedInt32Array()
var last:=Vector2.ZERO
var pin:=Vector2.ZERO
var anchor:=Vector2.ZERO
var overturn:=.0
var set_up:=false
var wind:=.0
var beat:=.0
var gust:=.0
var billow:=.0
var lash:=.0
var tension:=.0
var heavy:=.0
var facing:=Vector2.RIGHT
var style:=0
var leeward:=-1.

func _init():
	yaw.resize(RIBS+1)
	loft.resize(RIBS+1)
	center.resize(RIBS+1)
	hem.resize(2*(RIBS+1))
	spans.resize(RIBS+1)
	edge.resize((RIBS+1)*2)
	tint.resize(edge.size())
	hues.resize(edge.size())
	coords.resize(edge.size())
	for i in RIBS+1:
		coords[2*i]=Vector2(i*RES,.0)
		coords[2*i+1]=Vector2(i*RES,1.)

func wave(dt:float,target:float,lift:float,drag:float):
	# A turn reaches the shoulder first. Propagate its angular impulse
	# along the chain with a delay in seconds, independent of render rate.
	var grain:float=WEIGHT[style]
	var parts=maxi(1,ceili(180.*dt))
	var h=dt/parts
	var follow=1.-exp(-h*(22.+4.*wind)*grain)
	var sway=1.-exp(-h*31.)
	var drift=(.188-.039*wind)*RES/grain
	var blend=h/(h+drift)
	var follow_z=h/(h+drift*.72)
	for turn in parts:
		yaw[0]=lerp_angle(yaw[0],target,follow)
		loft[0]=lerpf(loft[0],lift,sway)
		for j in range(1,RIBS+1):
			yaw[j]=lerp_angle(yaw[j],yaw[j-1],blend)
			loft[j]=lerpf(loft[j],loft[j-1],follow_z)
	# Bank into a bend and keep the far edge trailing after the cut.
	var bend=angle_difference(yaw[RIBS],yaw[2])
	tension=lerpf(tension,clampf(bend,-1.,1.),1.-exp(-dt*17.))
	heavy=lerpf(heavy,drag,1.-exp(-dt*21.))

func advance(dt:float,p:Vector2,knot:Vector2,dir:Vector2,velocity:Vector2,swing:float,dash:float,stroke:int,blade:int,costume:int):
	var reset:=not set_up or last.distance_squared_to(p)>240.*240.
	style=costume
	var weight:float=WEIGHT[style]
	var drive=smoothstep(.15,.43,swing)*(1.-smoothstep(.59,.93,swing))
	var pullback=smoothstep(.01,.17,swing)*(1.-smoothstep(.18,.32,swing))
	var heft:float=HEFT[blade]
	var intensity=drive*heft-.36*pullback
	var air=maxf(drive*.83,clampf(velocity.length()/265.,.0,1.))
	if dash>.0:air=1.28
	wind=air if reset else lerpf(wind,air,1.-exp(-dt*8.6))
	beat=fposmod(beat+dt*(3.46+3.99*wind)*weight,TAU*4.)
	gust=fposmod(gust+dt*1.72,TAU)
	var look:Vector2=(dir*DRIFT).normalized()
	# Moving the gallery camera does not apply a fictitious gust to
	# the garment. Rotate the whole current simulation about its pin.
	if orbit and not reset:
		var turn=facing.angle_to(look)
		for j in RIBS+1:yaw[j]+=turn
		if absf(turn)>.0001:anchor=knot
	facing=look
	var back=-facing
	if velocity.length_squared()>107.*107. and swing<.0:
		back=-(velocity*DRIFT).normalized()
	# Crosswind lifts the hem off the back on a northward run.
	if absf(back.x)>.183:leeward=signf(back.x)
	elif reset:leeward=-1.
	# Bias the wake towards the free shoulder. The wind never swaps
	# from one side of the neck to the other at a compass boundary.
	back=back.rotated(-.486+.213*wind)
	var breeze=.075*sin(gust)+.057*sin(gust*2.)
	var sideways=.0
	var lift=.0
	if reset:
		anchor=knot
		overturn=intensity
	elif dt>.0:
		# Filter the displacement of the knot before limiting its effect.
		# An animation key may be held across several refresh intervals.
		var hang=1.-exp(-dt*21.)
		var draw=(knot-anchor)*19.5
		anchor=anchor.lerp(knot,hang)
		lift=clampf(draw.y*.00189,-.427,.427)
		sideways=clampf(draw.x*back.y*.00178,-.21,.21)
	var force=lerpf(overturn,intensity,.5)
	overturn=intensity
	var target=back.angle()+breeze+.78*BIAS[stroke]*force+sideways
	var weight_shift=clampf((p-last).dot(back)*-.00067/maxf(.001,dt),-.31,.41)
	var up=.195+.137*wind+.11*force+lift
	if reset:
		set_up=true
		heavy=.0
		lash=.0
		billow=.0
		tension=.0
		yaw.fill(target)
		loft.fill(up)
	else:wave(dt,target,up,weight_shift)
	billow=lerpf(billow,force,1.-exp(-dt*13.))
	lash=lerpf(lash,TWIST[stroke]*force,1.-exp(-dt*19.))
	last=p
	pin=knot

func project(q:Vector3)->Vector2:
	return Vector2(q.x,q.y*FLAT-q.z)

func shape():
	var length:float=111.*LENGTH[style]*RES
	for j in range(1,RIBS+1):
		var u=(j-.5)*RES
		var wavelet=7.65*u-beat
		var curving=.161*sin(wavelet+1.6)+.174*sin(gust+u*5.2)
		# The free silk arcs around the shoulders, then flicks back.
		# A shallow S in plan keeps its profile curved on a receding turn.
		var hook=.901*sin(6.21*u-.56-.283*cos(beat))+.121*sin(wavelet+gust)
		var heading=Vector2.from_angle(yaw[j]+curving*u+lash*.63*u+hook*(1.-.52*wind))
		# The knot clears the collar even when the actor turns sharply.
		# Once the fold has cleared the nape, the rest can whip around.
		if j<=2:
			var rear=-facing
			# Slipping over one shoulder avoids the pi discontinuity of
			# clamping an angle on a complete reversal.
			var sweep=.92*rear.cross(heading)+.69*(1.+facing.dot(heading))
			heading=rear.rotated(clampf(sweep,-1.47,1.47))
		var slope=loft[j]-(.22-.10*wind)*u+.28*billow*sin(u*3.1)
		slope+=(.39+.32*u-.118*wind)*sin(wavelet+.66)+.24*sin(4.5*u-beat*.75)
		slope+=.192*sin(gust*2.-u*4.55)-.142+heavy*.42
		center[j]=center[j-1]+Vector3(heading.x,heading.y,slope).normalized()*length
	tailor()

func tailor():
	box=Rect2()
	for i in RIBS+1:
		var u=i*RES
		var axis=(center[mini(i+1,RIBS)]-center[maxi(0,i-1)]).normalized()
		# Two perpendicular axes in the plane of this batten. Bank the
		# width around the tangent in model space, before projection.
		var cross:=Vector3(-axis.y,axis.x,.0).normalized()
		var up:Vector3=axis.cross(cross)
		var wavelet=8.71*u-beat
		var bank=.287*sin(wavelet)+.211*sin(4.*u-beat*.5)+.119*wind-.282+.058*cos(gust)
		bank+=u*(.65*tension+.77*lash)
		var width:float=(5.4+6.6*sin(u*2.52))*BREADTH[style]
		width*=1.-(.39 if style==1 else .79)*smoothstep(.792,1.,u)
		var rib:Vector3=(up*cos(bank)+cross*sin(bank))*width
		spans[i]=width
		var fold=.45*sin(wavelet+1.7)+.39*sin(bank)+.16*axis.z
		var light=.948+.214*fold+.093*wind+.095*billow
		var glint=.149*cos(wavelet+bank)
		var a=center[i]+rib
		var b=center[i]-rib
		hem[i*2]=Vector4(a.x,a.y,a.z,light-.72*glint)
		hem[i*2+1]=Vector4(b.x,b.y,b.z,light+glint)
		box=box.expand(project(a)).expand(project(b))

# The illustrated wedding has one fixed view. Its small, unarmed
# cameo uses separate cuts of the same weave around the painted hood.
func pattern():
	far_side.clear()
	near_side.clear()
	var span:float=222.*RES*LENGTH[style]
	var prev=Vector2.ZERO
	for i in RIBS+1:
		var u=i*RES
		var axis=center[mini(i+1,RIBS)]-center[maxi(0,i-1)]
		var tangent=project(axis)
		var normal=tangent.orthogonal().normalized()
		if normal.dot(prev)<.0:normal=-normal
		prev=normal
		var wavelet=8.71*u-beat
		var bank=.48*sin(wavelet)+.33*sin(4.*u-beat*.5)+.19*wind
		bank+=u*(.65*tension+.77*lash)
		var width:float=(5.4+6.6*sin(u*2.52))*BREADTH[style]
		width*=1.-(.39 if style==1 else .79)*smoothstep(.792,1.,u)
		width*=.35+.65*absf(cos(bank))
		spans[i]=width
		var fan=tangent.normalized()*sin(bank)*3.3
		var pos=project(center[i])
		var hem=normal*width+fan
		var k=i*2
		edge[k]=(pos+hem).round()
		edge[k+1]=(pos-hem).round()
		var fold=.45*sin(wavelet+1.7)+.39*sin(bank)+.16*axis.z/span
		var light=.948+.214*fold+.093*wind+.095*billow
		var glint=.149*cos(wavelet+bank)
		tint[k]=Color(light-glint*.72,light-glint*.61,light+.03)
		tint[k+1]=Color(light+glint,light+glint*.92,light+glint*.41)

	# Resolve front and back runs only once every screen vertex is known.
	# In a fast turn the outer edge can reach the visor before the middle.
	var hood=Vector2(9.*facing.x,-8.+5.*facing.y)
	var mask=Vector2(7.7,4.6) if facing.y<-.42 else Vector2(13.,10.)
	for i in RIBS:
		var k=i*2
		var q=center[i].lerp(center[i+1],.5)
		var front=q.y-facing.y*9.>4.
		if front and absf(q.x-hood.x)<34.:
			var top=edge[k].min(edge[k+1]).min(edge[k+2]).min(edge[k+3])
			var end=edge[k].max(edge[k+1]).max(edge[k+2]).max(edge[k+3])
			if top.x<hood.x+mask.x and end.x>hood.x-mask.x and top.y<hood.y+mask.y and end.y>hood.y-mask.y:
				front=false
		if front:link(near_side,k)
		else:link(far_side,k)

func link(list:PackedInt32Array,k:int):
	list.append(k)
	list.append(k+1)
	list.append(k+2)
	list.append(k+2)
	list.append(k+1)
	list.append(k+3)

func show(a:Node2D,knot:Vector2,light:Color,front:bool,zoom:float=1.):
	var batch=near_side if front else far_side
	if batch.is_empty():return
	a.draw_set_transform(knot.round(),.0,Vector2.ONE*zoom)
	for k in tint.size():hues[k]=tint[k]*light
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),batch,edge,hues,coords,no_bones,no_weights,SILK[style].get_rid())
	a.draw_set_transform(Vector2.ZERO)

func press():
	# One feathered strip. The deck shader clips it at steps and edges.
	penumbra.resize(3*(RIBS+1))
	shade.resize(penumbra.size())
	shade.fill(Color(1.,1.,1.,.0))
	for i in RIBS+1:
		var u=i*RES
		var strength=.42*smoothstep(.031,.229,u)*(1.-.78*smoothstep(.82,1.,u))
		shade[3*i+1]=Color(1.,1.,1.,strength)
		if i<RIBS:
			var k=i*3
			lattice.append_array(PackedInt32Array([k,k+1,k+3,k+3,k+1,k+4,k+1,k+2,k+4,k+4,k+2,k+5]))

func cast_on(sheet:Node2D,base:Vector2):
	if not set_up:return
	if penumbra.is_empty():press()
	var previous=Vector2.ZERO
	for i in RIBS+1:
		var q=center[i]
		var at=base+Vector2(q.x+.48*q.z,q.y*FLAT+.31*q.z)
		var d=center[mini(i+1,RIBS)]-center[maxi(0,i-1)]
		var normal=Vector2(d.y*FLAT+.31*d.z,-d.x-.48*d.z).normalized()
		if previous.dot(normal)<.0:normal=-normal
		previous=normal
		var fold=normal*(spans[i]*.68+2.)
		penumbra[3*i]=at-fold
		penumbra[3*i+1]=at
		penumbra[3*i+2]=at+fold
	RenderingServer.canvas_item_add_triangle_array(sheet.get_canvas_item(),lattice,penumbra,shade,no_texture,no_bones,no_weights)
