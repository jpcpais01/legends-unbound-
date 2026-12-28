extends Node2D

# The same coverage mask bounds the fish, the moving caustics, the audio
# of a wet step and the ripples. No refraction copy of the framebuffer.
const EDGE=Vector2(-512,-192)
const POOL=preload("res://art/shallows.png")
const LACE=preload("res://art/sunlace.png")
const KOI=preload("res://art/carp.png")
const CASCADE=preload("res://art/overflow.png")
const GLINT=Color("78f5ed")
const RUNS=[
	Vector4(-178,56,36,49), Vector4(-230,123,89,12), Vector4(-104,118,63,33),
	Vector4(13,157,86,32), Vector4(178,88,37,77), Vector4(165,36,23,48),
	Vector4(186,159,70,26),Vector4(316,218,58,25),Vector4(319,209,46,19)]
const LOTUS=[
	Vector3(-384,66,2),Vector3(-344,105,1),Vector3(-184,-8,3),Vector3(-140,-45,1),
	Vector3(-117,153,0),Vector3(-87,158,1),Vector3(-118,196,2),Vector3(76,186,3),
	Vector3(165,-62,0),Vector3(181,-79,1),Vector3(211,-25,2),Vector3(210,119,1),
	Vector3(289,180,3),Vector3(414,204,0),Vector3(428,224,1),Vector3(414,66,2)]
var a
var bed:Image
var banks:Array[Rect2]=[]
const STUDIO=preload("res://studio.gd")
var mirror=Node2D.new()
var looking_glass
var reflects_courier:=false
var reflects_iona:=false
var lace=Sprite2D.new()
var falls=Sprite2D.new()
var drops=[]
var rings=[]
var moving=[]
var afloat=[]
var last_boot=0
var footprint=.0
var next_rest=.0
var area:Rect2
var current=Vector2.ZERO

func plate(sprite,tex,point,program,channel):
	sprite.material=ShaderMaterial.new()
	sprite.material.shader=program
	sprite.material.set_shader_parameter(channel,LACE)
	sprite.texture=tex
	sprite.centered=false
	sprite.position=point
	sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)

func bind(world):
	a=world
	position=a.centers[a.BELLWATER]
	area=Rect2(position+EDGE,POOL.get_size()+Vector2(0,366))
	z_index=-4
	bed=POOL.get_image()
	bed.convert(Image.FORMAT_R8)
	map_banks()
	material=ShaderMaterial.new()
	material.shader=preload("res://projection.gdshader")
	material.set_shader_parameter("field",POOL)
	mirror.material=ShaderMaterial.new()
	mirror.material.shader=preload("res://watermirror.gdshader")
	mirror.material.set_shader_parameter("field",POOL)
	mirror.material.set_shader_parameter("waves",LACE)
	mirror.material.set_shader_parameter("enamels",a.painter.book.stage.palette)
	mirror.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mirror.scale=Vector2(1.,-1.)
	mirror.draw.connect(reflect)
	add_child(mirror)
	plate(lace,POOL,EDGE,preload("res://tidepool.gdshader"),"dapples")
	plate(falls,CASCADE,Vector2(266,240),preload("res://overflow.gdshader"),"flow")
	reset()

func reset():
	drops.clear()
	rings.clear()
	moving.clear()
	afloat.clear()
	next_rest=.0
	footprint=.0
	for i in RUNS.size():
		var route=RUNS[i]
		var at=Vector2(route.x,route.y)
		moving.append({"p":at,"center":at,"size":.59+.079*(i%4),"vel":Vector2.ZERO,
			"phase":i*.173,"dir":Vector2.RIGHT.rotated(i*2.7),"fright":.0,"offset":Vector2.ZERO})

func dry_stone(p:Vector2)->bool:
	for stone in a.music_box.stones:
		var d=p-stone
		if d.x*d.x+4.*d.y*d.y<=5184.:return true
	return false

func water(p:Vector2)->bool:
	var v=p-position-EDGE
	return v.x>=0 and v.x<bed.get_width() and v.y>=0 and v.y<bed.get_height() and bed.get_pixelv(Vector2i(v)).r>.5 and not dry_stone(p)

func ripple(p:Vector2,radius:float,gain:float,hue:Color=GLINT,seconds=.66):
	if rings.size()>=26:rings.pop_front()
	rings.append([p-position,a.time,radius,gain,hue,seconds])

func step(p:Vector2,rate:float):
	if not bed or not area.has_point(p):return false
	var boot=16 if a.gait<.5 else 19
	var frame=a.painter.key_at(a.face,a.hero_key())
	var spread=p+Vector2(frame[boot],frame[boot+1])
	if not water(spread):return false
	ripple(spread,40.+rate*.086,.86)
	splash(spread,rate)
	last_boot=(last_boot+1+int(a.gait>.5 and a.face.x<.0))%3
	a.sound(["wade","wade2","wade3"][last_boot],-14.9+minf(.0,(rate-181.)*.044),1.04+.095*sin(a.time*4.8),p,0)
	return true

func splash(origin:Vector2,speed:float):
	if drops.size()>=5:drops.pop_front()
	drops.append([origin,a.time,clampf(speed*.004,.42,1.3)])

# Reflect in the horizontal plane. The reflected eye keeps the same
# bearing but sees the underside of the steel. Invert only the height
# of the projected figure. Both views meet at each planted sole.
func reflect():
	if reflects_iona and (not reflects_courier or a.hero.y>=a.music_box.singer.p.y):
		water_spirit()
	if reflects_courier:
		var actor=looking_glass
		var point=(a.hero-position).round()
		mirror.draw_set_transform(point*Vector2(1,-1))
		var box=Rect2(actor.crop.position-actor.offset,actor.crop.size)
		mirror.draw_texture_rect_region(actor.get_texture(),box,actor.crop,a.light_at(a.hero))
	if reflects_iona and reflects_courier and a.hero.y<a.music_box.singer.p.y:
		water_spirit()
	mirror.draw_set_transform(Vector2.ZERO)

func water_spirit():
	var p=a.music_box.singer.p
	var rig=a.music_box.singer.body
	var shot=rig.shade
	var ink=a.light_at(p).lerp(Color.WHITE,.54)
	ink.r+=16.*(rig.pigment+1)
	mirror.draw_set_transform((p-position).round()*Vector2(1,-1))
	mirror.draw_texture_rect_region(shot.texture,shot.draw_rect,shot.crop,ink,false,false)

# Keep the extra eye asleep along the dry paths and at the waterfall.
# Derive the coverage from the same pool mask as the reflection. Allow
# for a whole tile at either bank plus the soft edge of the current.
func map_banks():
	var reduced:=bed.duplicate() as Image
	for k in 4:reduced.shrink_x2()
	banks.clear()
	for y in reduced.get_height():
		var left:=reduced.get_width()
		var right:=-1
		for x in reduced.get_width():
			if reduced.get_pixel(x,y).r>.0:
				left=mini(x,left)
				right=x
		if right>=left:
			var start:=position+EDGE+Vector2(left,y)*16.
			banks.append(Rect2(start,Vector2(16*(right-left+1),16.)).grow(17.))

func reflected(p:Vector2)->bool:
	var span:=Rect2(p-Vector2(STUDIO.FOOT.x,STUDIO.BATTLE.y-STUDIO.FOOT.y),Vector2(STUDIO.BATTLE))
	for bank in banks:
		if span.intersects(bank):return true
	return false

func reflect_steel():
	if not looking_glass:
		looking_glass=STUDIO.new()
		looking_glass.dress()
		looking_glass.incline(STUDIO.TIDE_LENS)
		add_child(looking_glass)
	var book=a.painter.book
	var actor=book.stage
	looking_glass.select(actor.choice)
	looking_glass.pin=actor.pin
	looking_glass.matrices=actor.matrices
	looking_glass.expose(actor.last_heading,book.power,book.shine)
	looking_glass.hang(a.painter.fabric)

func boots(index):
	if not visible or not area.has_point(a.hero):return
	var frame=a.painter.visible_key(a.face,index)
	for k in [16,19]:
		if frame[k+2]>=6:continue
		var point=a.hero+Vector2(frame[k],frame[k+1])
		if not water(point):continue
		var alpha=(1.-frame[k+2]*.16)
		var osc=sin(a.time*3.1+k*.8)
		var line=point.round()-Vector2(0,1)
		var tilt=.086*osc
		a.draw_set_transform(line,tilt,Vector2(1.,.43))
		var scale=9.6+1.4*osc
		a.draw_circle(Vector2.ZERO,scale,Color("177387",alpha*.49))
		# Two short eddies where the water leaves the leather, with
		# varying phase and width from one side to the other.
		a.draw_arc(Vector2.ZERO,scale,.17,1.32+.41*osc,7,Color(GLINT,alpha*.67),1.7,true)
		a.draw_arc(Vector2.ZERO,scale+1.7,1.91-.33*osc,2.77,6,Color(GLINT,alpha*.34),1.4,true)
		a.draw_line(Vector2(-4,1),Vector2(.5+2.*osc,1),Color(a.IVORY,alpha*.63),1.6,true)
		a.draw_set_transform(Vector2.ZERO)
	for drop in drops:
		var age=a.time-drop[1]
		for k in 6:
			var u=clampf(age/(.182+.024*k),.0,1.)
			if u>=1.:continue
			var t=k*3.71+drop[1]*4.
			var drift=u*Vector2(cos(t),sin(t)*.5)*(25.+k*3.)*drop[2]
			var p=drop[0]+drift-Vector2(0,4*u*(1-u)*(19.-1.4*k)*drop[2])
			a.draw_rect(Rect2(p.round(),Vector2(2,2 if k%2 else 3)),Color(GLINT if k%2 else a.IVORY,(1.-u*u)*.85))

func tick(dt:float):
	if not a:return
	if not area.intersects(Rect2(-a.position,a.bounds).grow(52.)):
		if visible:
			visible=false
			drops.clear()
			rings.clear()
			afloat.clear()
		return
	visible=true
	while drops and a.time-drops[0][1]>.33:drops.pop_front()
	for j in range(rings.size()-1,-1,-1):
		if a.time-rings[j][1]>=rings[j][5]:rings.remove_at(j)
	if water(a.hero):
		if a.dash>0.:
			if a.time>footprint:
				a.drift.wet_until.fill(a.time+2.1)
				footprint=a.time+.038
				ripple(a.hero,92.,.92)
				splash(a.hero,363.)
		elif a.velocity.length_squared()<90. and a.time>next_rest:
			next_rest=a.time+1.6
			ripple(a.hero,46.,.36,GLINT,1.22)
	var actor=a.hero-position
	current=actor
	petals(dt)
	for i in moving.size():
		var fish=moving[i]
		var r=RUNS[i]
		var near=fish.p-actor
		near.y*=1.56
		var distance=near.length_squared()
		if distance<9300. and fish.fright<.18:
			fish.fright=1.
			fish.offset=near.normalized()*Vector2(53,32)
			if distance<5476.:ripple(fish.p+position,23.,.29,GLINT,.48)
		fish.fright=maxf(.0,fish.fright-dt*.956)
		var stress=fish.fright*fish.fright
		var phase=a.time*(.52+i*.018)+i*1.7
		var orbit=Vector2(r.z*cos(phase),r.w*sin(phase))
		var goal=fish.center+orbit+fish.offset*stress
		if not water(position+goal):goal=fish.center+orbit*.74
		var velocity=(goal-fish.p)*(2.91+stress*6.)
		fish.vel=fish.vel.move_toward(velocity,dt*(202.+stress*1481.))
		var p=fish.p+fish.vel.limit_length(195.)*dt
		if water(position+p):
			fish.p=p
		else:
			# Slip along the stone instead of nosing through a lip
			# when a dash catches a fish between two lily shelves.
			var retreat=fish.p.move_toward(fish.center,dt*38.)
			if water(position+retreat):fish.p=retreat
			fish.vel=(fish.center-fish.p).limit_length(36.)
			fish.offset=Vector2.ZERO
		var d=fish.vel*Vector2(1.,1.64)
		if d.length_squared()>4.:
			fish.dir=fish.dir.rotated(clampf(fish.dir.angle_to(d),-dt*5.7,dt*5.7))
		fish.phase=fposmod(fish.phase+dt*(1.12+fish.vel.length()*.011+stress*2.1),1.)

# A few petals from the low branch drift with the outflow. A splash
# pushes nearby petals aside and their drag settles them back into the rill.
func petals(dt):
	var spring=Vector2(385,151)
	if not afloat or a.time-afloat[-1].start>2.91:
		var phase=a.time*2.9
		var start=spring+Vector2(16.*sin(phase),25.*cos(phase))
		if water(position+start):
			afloat.append({"p":start,"start":a.time,"twirl":phase,"push":Vector2.ZERO})
			ripple(start+position,18.,.44,Color("ffc3a0"),.69)
	for j in range(afloat.size()-1,-1,-1):
		var leaf=afloat[j]
		var flow=Vector2(5.2*sin(leaf.twirl)-3.,10.4+1.6*cos(a.time))
		var away=(leaf.p-current)*Vector2(1.,1.62)
		if away.length_squared()<2500.:
			leaf.push+=away.normalized()*(230.*dt)
		leaf.push*=exp(-dt*3.1)
		leaf.twirl+=dt*(1.72+leaf.push.length()*.091)
		leaf.p+=(flow+leaf.push*Vector2(1.,.68))*dt
		if a.time-leaf.start>11.1 or not water(position+leaf.p):afloat.remove_at(j)

func display(view:Rect2):
	if not visible:return
	var extent=POOL.get_size()
	material.set_shader_parameter("span",a.bounds/extent)
	material.set_shader_parameter("offset",(-a.position-position-EDGE)/extent)
	reflects_courier=view.has_point(a.hero) and reflected(a.hero)
	reflects_iona=view.has_point(a.music_box.singer.p)
	mirror.visible=reflects_courier or reflects_iona
	if mirror.visible:
		if reflects_courier:reflect_steel()
		mirror.material.set_shader_parameter("span",a.bounds/extent)
		mirror.material.set_shader_parameter("offset",(-a.position-position-EDGE)/extent)
		mirror.material.set_shader_parameter("phase",fposmod(a.time*3.6,TAU*4.))
		mirror.queue_redraw()
	var power=.69 if a.soft_light else 1.
	lace.material.set_shader_parameter("tide",Vector2(fposmod(a.time*.026,1.),fposmod(a.time*.069,1.)))
	lace.material.set_shader_parameter("intensity",power)
	falls.material.set_shader_parameter("tide",Vector2(fposmod(a.time*.535,1.),fposmod(a.time*.808,1.)))
	falls.material.set_shader_parameter("intensity",power)
	queue_redraw()

func _draw():
	if not a:return
	for i in moving.size():
		var fish=moving[i]
		var v=fish.dir
		var scale=fish.size*Vector2(1.,.61)
		var box=Rect2(-44,-24,80,48)
		var src=Rect2(80*floori(fish.phase*20),48*(i%4),80,48)
		draw_set_transform_matrix(Transform2D(v*scale,v.orthogonal()*scale,fish.p.round()))
		draw_texture_rect_region(KOI,box,src,Color(.94,.99,1.,.79))
	draw_set_transform(Vector2.ZERO)
	for r in rings:
		var p=r[0]
		var t=clampf((a.time-r[1])/r[5],.0,1.)
		var fade=(1.-t)**1.39*r[3]
		var size=8.+r[2]*(1.-(1.-t)**1.48)
		draw_set_transform(p,0.,Vector2(1.,.52))
		draw_arc(Vector2.ZERO,size,.0,TAU,33,Color(r[4],fade*.42),2.,true)
		for j in 3:
			var angle=j*2.1+p.y*.037+t*.59
			draw_arc(Vector2.ZERO,size+2.,angle,angle+.77,10,Color(a.IVORY,fade*.79),1.4,true)
			if size>26.:draw_arc(Vector2.ZERO,size*.68,-angle,-angle+1.51,13,Color(r[4],fade*.61),1.6,true)
	draw_set_transform(Vector2.ZERO)
	for leaf in afloat:
		var gain=1.-smoothstep(8.81,11.1,a.time-leaf.start)
		var d=(Vector2.from_angle(leaf.twirl)*Vector2(4.,2.)).round()
		var point=leaf.p.round()
		draw_line(point-d+Vector2(1,2),point+d+Vector2(1,2),Color("25132b",.48*gain),3.)
		draw_line(point-d,point+d,Color("f36761",gain),3.)
		draw_line(point-d-Vector2(0,1),point,Color("ffb584",gain),2.)
	for leaf in LOTUS:
		var oscillation=sin(a.time*1.77+leaf.x)*1.58
		var pt=Vector2(leaf.x,leaf.y+oscillation)
		var pad=Vector2(80.,64.)*(.82+.15*sin(leaf.x))
		var v=pt-current
		var push=1.-smoothstep(8.,56.,v.length())
		pt+=v.normalized()*push*15.
		draw_texture_rect_region(KOI,Rect2((pt-pad*Vector2(.5,.6)).round(),pad.round()),Rect2(80*leaf.z,192,80,64))
