extends RefCounted

# A bow wave may contain five turns of the same steel and the casts
# underneath them. Pack the two projections together. A single page
# clears once, and one instanced draw per occupied model fills it.
const FORGE=preload("res://forge.gd")
const STUDIO=preload("res://studio.gd")
const INK=preload("res://flights.gdshader")
const SIZE=Vector2i(448,328)
const EDGE=Vector2(3.,3.)
const SUN=Vector2(.48,1.31)
const F=Vector2(1.,.695)
const OFFSET=4
enum {BARB, LOOM, STAR, PANE, VERDICT, SHORT=7, LINK}
enum {VIOLET, TIDE, BLOOD, GOLD}
var plates:Array=[]
var tiles:Array=[]
var used:=0
var pages:Array=[]
var visible:=0
var hot:int=0
var models:Dictionary
var stack:Array=[]

class Tile:
	var page:int
	var shape:int
	var pin:Vector2
	var spot:Vector2
	var size:Vector2
	var zoom:float
	var location:Vector2
	var points:Basis
	var height:float
	var brush:Color
	var light:Color
	var texture:Texture2D
	var form:Rect2
	var area:Rect2
	var mask:bool
	# Adjacent links must share depth where one passes through another.
	# These three fields are only populated on a span of ironwork.
	var strand
	var start:int
	var count:=1
	func draw(layer:Node2D):
		layer.draw_texture_rect_region(texture,area,form,brush)

class Press extends SubViewport:
	var ink:=ShaderMaterial.new()
	var batches:Dictionary={}
	var list:Dictionary={}
	var row:=Vector2.ZERO
	var bottom:=.0
	func _init():
		gui_disable_input=true
		handle_input_locally=false
		own_world_3d=true
		transparent_bg=true
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
		size=SIZE
		var camera:=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=400.
		camera.near=.1
		camera.far=800.
		camera.position.z=400.
		add_child(camera)
		ink.shader=INK
		ink.set_shader_parameter("pixel",Vector2(2.,2.)/Vector2(SIZE))

	func clear():
		row=Vector2.ZERO
		bottom=.0
		for batch in list.values():batch.clear()

	func offer(tile:Tile)->bool:
		var at:=row
		if at.x+tile.size.x>SIZE.x:at=Vector2(.0,bottom)
		if at.y+tile.size.y>SIZE.y:return false
		row=Vector2(at.x+tile.size.x,at.y)
		bottom=maxf(bottom,at.y+tile.size.y)
		tile.spot=at+tile.pin
		tile.area=Rect2(tile.location-tile.pin/tile.zoom,tile.size/tile.zoom)
		tile.form=Rect2(at,tile.size)
		tile.texture=get_texture()
		if not list.has(tile.shape):list[tile.shape]=[]
		list[tile.shape].append(tile)
		return true

	func expose(models:Dictionary):
		for n in list:
			var group:Array=list[n]
			if not batches.has(n):
				var holder:=MultiMeshInstance3D.new()
				holder.multimesh=MultiMesh.new()
				holder.multimesh.transform_format=MultiMesh.TRANSFORM_3D
				holder.multimesh.use_custom_data=true
				holder.multimesh.mesh=models.mesh[n+OFFSET]
				holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.custom_aabb=AABB(Vector3(-224,-224,-224),Vector3(448,448,448))
				holder.material_override=ink
				add_child(holder)
				batches[n]=holder
			var holder:MultiMeshInstance3D=batches[n]
			holder.visible=not group.is_empty()
			if not holder.visible:continue
			var batch=holder.multimesh
			var amount=group.size()
			if n==LINK:
				amount=0
				for s in group:amount+=s.count
			if amount>batch.instance_count:batch.instance_count=maxi(amount*2,8)
			batch.visible_instance_count=amount
			var i:=0
			for tile:Tile in group:
				if n==LINK:
					tile.strand.print_span(tile,batch,i)
					i+=tile.count
				else:
					var pos=Vector3(tile.spot.x,tile.spot.y,tile.height)
					batch.set_instance_transform(i,Transform3D(tile.points,pos))
					batch.set_instance_custom_data(i,tile.light)
					i+=1
		render_target_update_mode=SubViewport.UPDATE_ONCE

func open():
	stack.clear()
	plates.clear()
	used=0
	visible=0
	hot=0
	if not models:models=FORGE.load_models(FORGE.WATCH)

static func taller(a:Tile,b:Tile)->bool:
	return a.size.y>b.size.y

func close(owner:Node):
	if not plates:return
	plates.sort_custom(taller)
	for stamp:Tile in plates:
		var i=0
		while true:
			if i==visible:
				if i==pages.size():
					var press=Press.new()
					owner.add_child(press)
					pages.append(press)
				pages[i].clear()
				visible+=1
			if pages[i].offer(stamp):
				stamp.page=i
				break
			i+=1
	for i in visible:pages[i].expose(models)

func reserve(index:int,at:Vector2,dye:Color,mask:bool)->Tile:
	if tiles.size()==used:tiles.append(Tile.new())
	var tile:Tile=tiles[used]
	used+=1
	tile.shape=index
	tile.location=at
	tile.mask=mask
	tile.brush=dye
	tile.zoom=.5 if mask else 1.
	tile.strand=null
	tile.count=1
	plates.append(tile)
	return tile

func impression(index:int,matrix:Basis,at:Vector2,height:float,custom:Color,dye:Color,mask:bool)->Tile:
	var tile=reserve(index,at,dye,mask)
	tile.points=matrix
	tile.height=height
	tile.light=custom
	var pose=PackedVector4Array()
	pose.resize(3)
	STUDIO.write(pose,0,matrix,Vector3.ZERO)
	var bounds=STUDIO.project(pose,models.bounds[OFFSET+index],Vector2.RIGHT,mask)
	tile.pin=EDGE-(bounds.position*tile.zoom).floor()
	tile.size=(bounds.end*tile.zoom).ceil()+EDGE+tile.pin
	assert(tile.size.x<=SIZE.x and tile.size.y<=SIZE.y,str([index,tile.size]))
	return tile

func place(index:int,matrix:Basis,at:Vector2,height:float,dye:int,gain:float,heat:float,spin:float,
		back:=256.,shadow:=.28,shine:=1.)->Tile:
	var custom=Color(1.,clampf(heat,.0,1.),fposmod(spin,1.),minf(1.,back/256.))
	var c=Color(dye,shine,lerpf(1.,shine,.46),gain)
	var piece=impression(index,matrix,at,height,custom,c,false)
	if shadow>0.:
		custom.r=.0
		impression(index,matrix,at+SUN*height,height,custom,Color(1.,4.,1.,gain*shadow),true)
	hot+=1
	return piece

func shadows(canvas:Node2D):
	for tile:Tile in plates:
		if tile.mask:tile.draw(canvas)

static func project(p:Vector3)->Vector2:
	return Vector2(p.x,p.y*.695-p.z)

static func axis(direction:Vector3,angle:float)->Basis:
	var end=direction.normalized()
	if end.length_squared()<.5:end=Vector3.RIGHT
	var side=Vector3(-end.y,end.x,.0).normalized()
	if side==Vector3.ZERO:side=Vector3.UP
	var cross=side.rotated(end,angle)
	return Basis(end,cross,end.cross(cross))

static func turn(angle:float)->Basis:
	return Basis(Vector3.BACK,angle)

static func dart_offset(s)->Vector3:
	var d:Vector2=s.get("offset",Vector2.ZERO)
	var high:float=s.get("rise",-d.y)
	return Vector3(d.x,(d.y+high)/.695,high)

static func vector(v:Vector2)->Vector3:
	return Vector3(v.x,v.y/.695,.0)

const SPEAR=77.35

# Measure along the trajectory in three dimensions. During ejection
# the tail stays at the ballista. After it clears the collar, the
# straight-line distance back from the tip is always one shaft length.
static func axle(s)->Vector3:
	var v=vector(s.v)
	var age:float=s.age
	var length=SPEAR/maxf(v.length(),1.)
	if age<=.000001:return v.normalized()*.0001
	var duration:float=s.get("glide",.206)
	if age>=duration+length:return v*length
	var offset=dart_offset(s)
	var u=smoothstep(.0,duration,age)
	var line=v*age-offset*u
	if line.length_squared()<=SPEAR*SPEAR:return line
	var low=.0
	var high=age
	# A secant of the drop gives the exact tilt, even looking down the
	# shaft. No projection-dependent clamping of its apparent length.
	for _i in 14:
		var step=(low+high)*.5
		line=v*step-offset*(u-smoothstep(.0,duration,age-step))
		if line.length_squared()>SPEAR*SPEAR:high=step
		else:low=step
	return line.normalized()*SPEAR

static func glass(velocity:Vector2,hand:float,age:float)->Basis:
	var roll=hand*(.38+age*7.7)
	return axis(vector(velocity),roll).scaled_local(Vector3(.418,.684,.731))

static func loom(velocity:Vector2,rank:int,age:float)->Basis:
	return axis(vector(velocity),.42*rank+age*(4.32 if rank>=0 else -4.32))

func flying(a,s):
	var point:Vector2=a.shot_tip(s)
	var age:float=s.age
	var opacity=smoothstep(.0,.107,s.len)
	var aim=vector(s.v)
	var duration:float=s.get("glide",.206)
	var at=dart_offset(s)
	var f=smoothstep(.0,duration,age)
	var elevation=42.+at.z*(1.-f)
	var returning=s.get("returned",false)
	# Tilt a rising or descending blade along the release arc.
	var u=clampf(age/duration,.0,1.)
	var tangent=aim-at*(6.*u*(1.-u)/duration)
	var tile:Tile
	if s.get("harpoon",false):
		var length=axle(s)
		var pin=axis(length,age*8.15+.12)
		var row=BLOOD if s.foe else TIDE
		tile=place(BARB,pin,point,elevation,row,opacity,.52,age*2.7,length.length(),.37,1.09)
		s.fillet=project(length)
	elif s.has("glass"):
		var hand:float=s.get("side",1)
		var shape=glass(s.v,hand,age)
		if returning:shape=axis(tangent,-hand*(.37+age*7.7)).scaled_local(Vector3(.418,.684,.731))
		var index=SHORT if s.get("leaf",2)==5 else PANE
		tile=place(index,shape,point,elevation,BLOOD if s.foe else TIDE,opacity,.52,age*3.1,256.,.29,1.16)
	elif s.get("needle",false):
		var place_in_row:int=s.get("rank",0)
		var shape=loom(s.v,place_in_row,age)
		if returning:shape=axis(tangent,.42*place_in_row+age*5.7)
		tile=place(LOOM,shape,point,elevation,VIOLET if s.foe else TIDE,opacity,.54,age*3.,256.,.285,1.13)
	elif s.get("fan",false):
		var lane:int=s.id
		var heat=smoothstep(.0,.064,age)
		var size=(1.-.086*absf(lane))*(.21+.79*heat)
		var flip=-1. if lane<0 else 1.
		var pose=axis(tangent,.28*lane+age*flip*(6.98+absf(lane)))
		tile=place(STAR,pose.scaled_local(Vector3.ONE*size),point,elevation,VIOLET if lane!=0 else TIDE,
			opacity*(.34+.66*heat),.71,lane*.14+age*2.76,256.,.235,1.17)
	if tile:s.model=tile

func mobilize(a,box:Rect2,tether=null):
	open()
	if tether:tether.prepare(self)
	for s in a.shots:
		s.erase("model")
		if s.get("spent",false) or not box.has_point(s.p):continue
		if s.has("fan") or s.has("harpoon") or s.has("needle") or s.has("glass"):flying(a,s)
	for m in a.enemies:
		if m.get("skein",false) and box.has_point(m.p) and m.hp>.0:a.silk.set_needle(m)
		if m.get("mantle",1.)>=.894 or not box.has_point(m.p) or not m.has("socket_back"):continue
		a.vows.crown.lozenges(m)
	var action=a.vows.active
	if action and not action.has("mirror"):
		if action.has("wheel"):a.vows.crown.queue(action,stack)
		else:a.vows.art.queue(action,stack)
	close(a)
