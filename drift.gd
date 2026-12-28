extends RefCounted

# A piece keeps its new resting place when it lands. Steps pick up just
# the nearest pieces. The sword makes a broader tangential wake and a
# Sunburst lifts them in sequence as the rim actually reaches them.
const INK=preload("res://art/drift.png")
const SOIL=preload("res://art/soil.png")
const STONE=Color("dfd0c3")
const DUST=[STONE,Color("d4b8ef"),Color("f7be8b"),Color("a5ccda"),
	Color("ddafb3"),Color("eae2bc"),Color("c7dce5"),Color("ddbb9f")]
const MOIST=Color("89c8d0")
const LIGHT_MOSS=Color("adc690")
const HALFSIZE=Vector2(16,16)
const SQUARE=Vector2(32,32)
const ISOMETRIC=Vector2(1.,.695)
const NO_MASK=0
const POWER=[1.11,1.23,1.6,1.86]
const MAX_MARKS=24
const MAX_FLYING=90
var a
var soil:PackedByteArray
var stride:int
var rows:int
var rng=RandomNumberGenerator.new()
var beds=[]
var marks=[]
var riding=[]
var wet_until:=[-10.,-10.]

class Leaf:
	var kind:int
	var p:Vector2
	var spot:Vector2
	var first:Vector2
	var dest:Vector2
	var seed:float
	var scale:float
	var value:float
	var turn:float
	var start:float
	var end:float
	var spin:float
	var reach:float
	var z:=.0
	var moving:=false
	var loose:=false
	var lost:=false
	var fade:=1.

	func _init(at,pigment,bias,size,light):
		p=at
		spot=at
		kind=pigment
		turn=bias
		seed=bias
		scale=size
		value=light

class Drift:
	var center:Vector2
	var bits:Array[Leaf]=[]
	var box:Rect2

func _init(world,substrate=null):
	a=world
	if substrate!=null:
		soil=substrate.soil
		stride=substrate.stride
		rows=substrate.rows
		return
	var map=SOIL.get_image()
	map.convert(Image.FORMAT_R8)
	soil=map.get_data()
	stride=map.get_width()
	rows=map.get_height()

func material_at(p:Vector2)->int:
	var pos=(p+a.WORLD.ORIGIN)*.25
	if pos.x<0. or pos.x>=stride or pos.y<0. or pos.y>=rows:return NO_MASK
	return soil[int(pos.y)*stride+int(pos.x)]

func water(p:Vector2)->bool:
	return a.pond.bed and a.pond.area.has_point(p) and a.pond.water(p)

func bed(point:Vector2,amount:int,sweep:float,allow_moss:bool):
	var center=point.round()
	var pile=Drift.new()
	pile.center=center
	pile.box=Rect2(center-Vector2(230,151),Vector2(460,302))
	for i in amount:
		var dust=Vector2(clampf(rng.randfn(.0,31.),-76.,76.),rng.randfn(.0,13.))
		var pos=(center+dust.rotated(sweep)*ISOMETRIC).round()
		var value=material_at(pos)
		if value==0 or water(pos):continue
		var kind=(value&15)-1
		if allow_moss and (value&112)>32 and i%3==0:kind=8
		var grain=rng.randf_range(.59,1.02)
		var gain=rng.randf_range(.62,.95)
		pile.bits.append(Leaf.new(pos,kind,rng.randf_range(.0,16.),grain,gain))
	if not pile.bits.is_empty():beds.append(pile)

func scatter():
	rng.seed=160722
	for i in a.centers.size():
		var p=a.centers[i]
		var count=[8,11,6,6,11,11,6,7][i]
		for k in count:
			var theta=TAU*(k+rng.randf_range(-.26,.26))/count
			var radius=a.ISLES[i].z*rng.randf_range(.61,1.41)
			var pos=p+Vector2.from_angle(theta)*Vector2(1.,.5)*radius
			bed(pos,rng.randi_range(4,8),theta+1.41,true)
	for j in a.ROADS.size():
		var span=a.ROADS[j]
		var horizontal=span.size.x>span.size.y
		var theta=.46 if horizontal else -.46
		var pos=a.plane(span.get_center())
		bed(pos+Vector2.from_angle(theta)*rng.randf_range(-62.,62.),rng.randi_range(4,8),theta,true)
	for s in a.scenery:
		if s.key in ["wisteria","sanctuary","coral","herald","stoker"]:
			bed(s.p+Vector2(24,18),13,.42,false)

func reset():
	marks.clear()
	riding.clear()
	wet_until=[-10.,-10.]
	for pile in beds:
		for leaf in pile.bits:
			leaf.p=leaf.spot
			leaf.turn=leaf.seed
			leaf.z=.0
			leaf.fade=1.
			leaf.moving=false
			leaf.lost=false
	rng.seed=94984

func lift(bit:Leaf,direction:Vector2,power:float,wait:float):
	if bit.moving or bit.lost or riding.size()>=MAX_FLYING:return
	bit.start=a.time+wait
	bit.first=bit.p
	bit.moving=true
	var heavy=bit.kind in [2,7,9]
	var seconds=.19 if heavy else .363
	var rise=10.4 if heavy else 21.3
	bit.end=bit.start+seconds*sqrt(power)*rng.randf_range(.72,1.27)
	bit.spin=rng.randf_range(8.,23.)*(-1 if bit.seed<8. else 1)
	bit.reach=rise*power*rng.randf_range(.65,1.18)
	var leap=direction.rotated(rng.randf_range(-.61,.61))*ISOMETRIC*power*rng.randf_range(21.,46.)
	# If the wind has carried the leaf far from the original bed,
	# the next gust can take it into the void or the shallows.
	bit.dest=bit.first+leap
	bit.lost=material_at(bit.dest)==0 or water(bit.dest) or bit.spot.distance_squared_to(bit.dest)>15900.
	riding.append(bit)

func sweep(origin:Vector2,forward:Vector2,radius:float,power:float,spin:float=.0,travel:=false):
	# The blade samples stems in 3D while its wake lifts loose litter.
	if spin==.0:a.grove.sweep(origin,forward,radius,power,travel)
	for pile in beds:
		if not pile.box.grow(radius).has_point(origin):continue
		for bit in pile.bits:
			if bit.moving or bit.lost:continue
			var scale=Vector2(1.,a.FLOOR_Y) if travel else ISOMETRIC
			var d=(bit.p-origin)/scale
			if d.length_squared()>=radius*radius:continue
			var u=d.length()/radius
			var dir=d.normalized()
			if spin!=.0:
				if dir.dot(forward)<-.34:continue
				dir=dir.rotated(spin)
			elif forward!=Vector2.ZERO:dir=(dir*.47+forward*.79).normalized()
			var delay=(1.-sqrt(1.-u))*a.SUN_RISE if travel else .0
			lift(bit,dir,power*(1.-.53*u),delay)

func print_boot(p:Vector2,heading:Vector2,strength:float,clean:float,moisture:float):
	var field=material_at(p)
	if field==0 or water(p):return
	var room=(field&15)-1
	var moss=((field>>4)&7)/7.
	var key=posmod(roundi(heading.angle()*8./PI),16)
	var dust=DUST[room].lerp(LIGHT_MOSS,moss).lerp(MOIST,moisture)
	var stain=maxf(.125+moss*.38,moisture*.79)
	var life=.29+.89*moss+1.79*moisture
	var dirt=(.46-.23*moss)*(1.-moisture)*strength
	if marks.size()>=MAX_MARKS:marks.pop_front()
	marks.append({"p":p,"time":a.time,"angle":key,"length":life,"back":-heading,
		"value":stain*strength,"mist":dirt,"hue":dust,"moisture":moisture,"variant":rng.randi_range(11,14)})
	var grain=1 if clean<.5 else 0
	if moss>.35:grain+=1
	if strength>1.3:grain+=2
	if moisture>.1:grain=0
	for k in grain:
		var mote=9
		if moss>.28:mote=8 if k%2==0 else room
		elif room==2 or (field&128)!=0:mote=room
		var bit=Leaf.new(p,mote,rng.randf_range(.0,16.),rng.randf_range(.39,.73),.94)
		bit.loose=true
		lift(bit,-heading,strength*rng.randf_range(.36,.79),.0)

func step(rate:float):
	var leg=0 if a.gait<.5 else 1
	var boot=16+leg*3
	var frame=a.painter.key_at(a.face,a.hero_key())
	var spot=a.hero+Vector2(frame[boot],frame[boot+1])
	if a.pond.step(a.hero,rate):
		wet_until[leg]=a.time+2.1
		return
	var soil_type=material_at(spot)
	a.mix.step_on(rate,soil_type)
	if rate<51. or soil_type==0:return
	var speed=smoothstep(64.,264.,rate)
	var pressure=.32+.68*speed
	var wet=clampf((wet_until[leg]-a.time)/1.82,.0,1.)
	print_boot(spot,a.face,pressure,rng.randf(),wet)
	sweep(spot,a.face,37.+speed*26.,pressure)

func skid(p:Vector2,direction:Vector2,force:float):
	if water(p):
		wet_until.fill(a.time+2.1)
		a.pond.ripple(p,46.+27.*force,.86)
		a.pond.splash(p,255.*force)
	else:
		print_boot(p,direction,force,.0,clampf((maxf(wet_until[0],wet_until[1])-a.time)/1.82,.0,1.))
	sweep(p,direction,75.*force,force)

func cut(k:int):
	var strength=POWER[k]
	var angle=[.78,-.89,.23,-.76][k]
	var direction=(a.face/ISOMETRIC).normalized()
	sweep(a.hero,direction,164.,strength,angle)
	var origin=a.hero+a.face*73.
	if water(origin):a.pond.ripple(origin,93.,strength*.43,a.AQUA,.47)

func fly(dt:float):
	var t=a.time
	while marks and t-marks.front().time>3.1:marks.pop_front()
	for i in range(riding.size()-1,-1,-1):
		var bit:Leaf=riding[i]
		if t<bit.start:continue
		var u=minf(1.,(t-bit.start)/(bit.end-bit.start))
		var h=u*(2.-u)
		bit.p=bit.first.lerp(bit.dest,h)
		bit.z=4.*bit.reach*u*(1.-u)
		bit.turn+=dt*bit.spin*(1.15-.54*u)
		if bit.lost or bit.loose:bit.fade=1.-smoothstep(.59,1.,u)
		if u>=1.:
			bit.p=bit.dest.round()
			bit.z=.0
			bit.turn=roundf(bit.turn)
			bit.moving=false
			riding.remove_at(i)

func paint_leaf(layer:Node2D,bit:Leaf):
	var box=Rect2(32*posmod(roundi(bit.turn),16),32*bit.kind,32,32)
	var size=(SQUARE*bit.scale).round()
	var light=bit.value
	var fade=bit.fade
	var base=(bit.p-.5*size).round()
	if bit.z>.0:
		light+=.31*sin(bit.turn*.43)
		fade*=.84+.16*cos(bit.turn*.48)
		layer.draw_texture_rect_region(INK,Rect2(base+Vector2(1.,1.),size),box,Color(.067,.041,.09,.43*fade))
		base.y-=roundf(bit.z)
	layer.draw_texture_rect_region(INK,Rect2(base,size),box,Color(light,light,light,fade))

func paint(layer:Node2D,view:Rect2):
	var area=view.grow(29.)
	for stepper in marks:
		var d=a.time-stepper.time
		if d>=stepper.length or not area.has_point(stepper.p):continue
		var t=d/stepper.length
		var src=Rect2(stepper.angle*32,320,32,32)
		var at=Rect2(stepper.p.round()-HALFSIZE,SQUARE)
		var ink=Color.WHITE.lerp(MOIST,stepper.moisture)
		var pigment=Color(ink,stepper.value*(1.-t*t))
		layer.draw_texture_rect_region(INK,at,src,pigment)
		if d>.267 or stepper.mist<.012:continue
		var progress=d/.267
		var dry=Rect2(mini(15,int(progress*16.))*32,stepper.variant*32,32,32)
		var puff=(at.position+stepper.back*progress*18.-Vector2(0,6.*progress)).round()
		layer.draw_texture_rect_region(INK,Rect2(puff,SQUARE),dry,Color(stepper.hue,stepper.mist))
	for pile in beds:
		if not area.intersects(pile.box):continue
		for bit in pile.bits:
			if not bit.lost and not bit.moving and area.has_point(bit.p):paint_leaf(layer,bit)
	for bit in riding:
		if area.has_point(bit.p):paint_leaf(layer,bit)
