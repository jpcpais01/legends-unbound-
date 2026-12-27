extends Node2D

# Use the second projection of each live drawing for its cast shadow.
# Gather all visible creatures in a single small surface. This avoids
# rendering the scene twice, and needs no copy or readback of the screen.
const ACTORS=preload("res://art/beasts.png")
const SIZE=Vector2i(512,384)
const PAD=Vector2(3.,3.)
var game
var crop:=Rect2()
var slate:SubViewport
var silhouettes:Node2D
var figures:Array=[]
var pixels:=PackedVector2Array()
var texels:=PackedVector2Array()
var triangles:=PackedInt32Array()
var density:=.5
var count:=0
var units=PackedColorArray([Color.WHITE])

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	slate=SubViewport.new()
	slate.disable_3d=true
	slate.size=SIZE
	slate.transparent_bg=true
	slate.gui_disable_input=true
	slate.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(slate)
	silhouettes=Node2D.new()
	silhouettes.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	silhouettes.material=ShaderMaterial.new()
	silhouettes.material.shader=preload("res://umbra.gdshader")
	silhouettes.draw.connect(impressions)
	slate.add_child(silhouettes)

static func taller(a,b):
	return a.cast_box.size.y>b.cast_box.size.y

func fit(zoom:float)->bool:
	var spot=Vector2.ZERO
	var next=.0
	for m in figures:
		var start=(m.cast_box.position*zoom).floor()-PAD
		var extent=(m.cast_box.end*zoom).ceil()+PAD-start
		if extent.x>SIZE.x:return false
		if spot.x+extent.x>SIZE.x:spot=Vector2(.0,next)
		next=maxf(next,spot.y+extent.y)
		if next>SIZE.y:return false
		m.stamp=Rect2(spot,extent)
		m.shift=spot-start
		m.shade=Rect2(m.p.round()+start/zoom,extent/zoom)
		spot.x+=extent.x
	density=zoom
	return true

func pack():
	figures.sort_custom(taller)
	# Half a sample per world pixel keeps thin points continuous. Layout
	# is stable in actor space, independent of scrolling and camera shake.
	var zoom=.5
	while not fit(zoom):zoom*=.86

func mark(m,opacity:float):
	if opacity<.018 or not m.has("paint"):return
	if crop.has_area() and not crop.intersects(Rect2(m.p+m.cast_box.position,m.cast_box.size)):return
	m.shadow_alpha=opacity
	figures.append(m)
	count+=m.paint.size()

func stage(view:Rect2):
	figures.clear()
	crop=Rect2(game.focus-game.center,game.bounds).grow(6.)
	count=0
	for m in game.enemies:
		if m.room!=game.WRECK and m.hp>.0 and view.has_point(m.p):
			mark(m,1. if m.arrival<=.0 else game.GATE.solid(m))
	for f in game.effects:
		if f.type=="fall" and view.has_point(f.p):mark(f.m,game.aftermath.opacity(f))
	if count==0:return
	pack()
	slate.render_target_update_mode=SubViewport.UPDATE_ONCE
	silhouettes.queue_redraw()

func impressions():
	if count==0:return
	if count*4!=pixels.size():
		var old=triangles.size()/6
		pixels.resize(count*4)
		texels.resize(count*4)
		triangles.resize(count*6)
		for j in range(old,count):
			var k=j*6
			var i=j*4
			triangles[k]=i
			triangles[k+1]=i+1
			triangles[k+2]=i+2
			triangles[k+3]=i+2
			triangles[k+4]=i+1
			triangles[k+5]=i+3
	var cursor=0
	var uv_scale=Vector2.ONE/ACTORS.get_size()
	for m in figures:
		var delta:Vector2=m.shift
		for cell in m.paint:
			var source:Rect2=cell[2][1]
			var box:Rect2=cell[2][0]
			var basis:Transform2D=cell[5]
			var q:Vector2=(basis*box.position)*density+delta
			var x=basis.x*(box.size.x*density)
			var y=basis.y*(box.size.y*density)
			pixels[cursor]=q
			pixels[cursor+1]=q+x
			pixels[cursor+2]=q+y
			pixels[cursor+3]=q+x+y
			var a=source.position*uv_scale
			var b=source.end*uv_scale
			texels[cursor]=a
			texels[cursor+1]=Vector2(b.x,a.y)
			texels[cursor+2]=Vector2(a.x,b.y)
			texels[cursor+3]=b
			cursor+=4
	RenderingServer.canvas_item_add_triangle_array(silhouettes.get_canvas_item(),triangles,
		pixels,units,texels,PackedInt32Array(),PackedFloat32Array(),ACTORS.get_rid())


static func courier(game,layer:Node2D):
	# One unified body and sword mask. Feet use their projected position
	# on the paving, including the heel roll on the return cut.
	var key:int=game.hero_key()
	var frame:PackedInt32Array=game.painter.frames[key]
	var size:=Vector2(frame[12],frame[13])
	var source:=Rect2(Vector2(frame[10],frame[11]),size)
	var target:=Rect2(game.hero.round()+Vector2(frame[14],frame[15]),size*3.)
	layer.draw_texture_rect_region(game.painter.shadow[key/game.painter.STRIDE],target,source,Color(1.,1.,1.,.55))
	game.painter.fabric.cast_on(layer,game.hero.round()+game.painter.clasp(key))

func _draw():
	if game==null:return
	if game.threshold.age<.0:courier(game,self)
	var view=Rect2(game.focus-game.center,game.bounds).grow(246.)
	game.storm.shadow(self,view)
	for s in game.shots:
		if s.get("harpoon",false) and not s.get("spent",false) and view.has_point(s.p):
			var at=game.shot_tip(s)
			game.storm.harpoon(self,s,at,game.storm.spine(s),.31*smoothstep(.0,.107,s.len),true)
	if game.vows.active.has("mirror"):game.vows.unsent.shadow(game.vows.active,self)
	game.lumen.shadow(self,view)
	game.post.shadow(self,view)
	for m in figures:
		var alpha=.535*m.shadow_alpha
		draw_texture_rect_region(slate.get_texture(),m.shade,m.stamp,Color(1.,4.,1.,alpha))
