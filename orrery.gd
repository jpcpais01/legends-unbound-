extends RefCounted

# A planispheric inlay on a rotating copper band. The base is bolted
# to the balcony. Both cylinders are unrolled on the same small page.
const DETAIL=preload("res://art/orrery.png")
const SEAMS=64
const COLUMNS=SEAMS+1
const SAMPLES=[20,32,46,68]
const LENS=Vector2(.695,1.)
const RADIUS=172.
const TURN=1080.
const EDGE=32.
var course:=PackedVector2Array()
var shade:=PackedColorArray()
var nodes:=PackedVector2Array()
var uv:=PackedVector2Array()
var seams:=PackedInt32Array()
var vacant:=PackedInt32Array()
var empty:=PackedFloat32Array()

func _init():
	nodes.resize(COLUMNS*5)
	uv.resize(nodes.size())
	shade.resize(nodes.size())
	for i in COLUMNS:
		var t:=PI*i/SEAMS
		course.append(Vector2(-cos(t),sin(t)))
	# Finish the pedestal before the lip. A column from the far side
	# must never draw over the near ring at the curve of the steps.
	for band in [0,1,3]:
		for i in SEAMS:
			var j:int=band*COLUMNS+i
			seams.append_array(PackedInt32Array([j,j+1,j+COLUMNS,j+1,j+1+COLUMNS,j+COLUMNS]))

func pin(k:int,point:Vector2,t:Vector2,hue:Color,span:float,source:float,start:float,depth:float):
	nodes[k]=point+Vector2(t.x*span,t.y*depth)
	uv[k]=Vector2(start/1620.,source/256.)
	shade[k]=hue

func display(ui,at:Vector2,level:float,tilt:float,spin:float,study:bool):
	var lens:=LENS.rotated(-tilt)
	var roll:=fposmod(spin/16.,1.)*TURN
	var depth:=48.*lens.x/LENS.x
	var z:=EDGE*lens.y
	var center:=(at+Vector2(.0,level-3.)).round()
	var base:=maxf(z*.95,209.-depth-level)
	var width:=RADIUS-1.
	var lit:float=.93+.031*sin(ui.clock*6.44)+.023*sin(ui.clock*9.85)
	var low:float=197. if study else 205.
	ui.glow(at+Vector2(.0,188.),394.,75.,Color("090718"),.91)
	for i in COLUMNS:
		var p:=course[i]
		var bright:=.49+.33*p.y+.411*pow(absf(p.x),3.)
		var silver:=.05+.28*maxf(.0,p.x)
		var gold:=.07+.28*maxf(.0,-p.x)
		var u:=float(i)*.5*TURN/SEAMS
		var point:=center+Vector2(0,z*.74)
		var v:=p.y*depth+level-3.
		var top:=1.-.895*smoothstep(low-22.,low+9.,v)
		var bottom:=1.-.919*smoothstep(low-21.,low+9.,v+z)
		var color:=Color(bright+lit*gold,bright,bright+silver)
		# The arch recesses stay in the shadow of the travelling ring.
		var small:=depth*.894
		var dark:=Color(.32,.33,.41)*color
		var reflection:=Color(.79,.77,.94)*color
		var fade:=Color(.35,.34,.49)*color
		pin(i,point,p,dark,154.,179.,u,small)
		pin(i+COLUMNS,point.lerp(center+Vector2(0,base),.33),p,reflection,154.,207.,u,small)
		pin(i+2*COLUMNS,center+Vector2(0,base),p,fade,158.,255.,u,small)
		pin(i+3*COLUMNS,center-Vector2(0,1.),p,color*Color(top,top,top),width,146.5,u+roll,depth)
		pin(i+4*COLUMNS,center+Vector2(0,z),p,color*Color(bottom,bottom,bottom),width,177.5,u+roll,depth)
	RenderingServer.canvas_item_add_triangle_array(ui.get_canvas_item(),seams,nodes,shade,uv,vacant,empty,DETAIL.get_rid())
	# Four area-sampled engravings keep the oblique spokes legible at
	# very shallow elevations, where a square texture would shimmer.
	var bank:=3 if depth>56. else 2 if depth>39. else 1 if depth>26. else 0
	var bounds:=Rect2(center-Vector2(RADIUS,depth),Vector2(2.*RADIUS,2.*depth))
	var sample:=Rect2(344.*bank,.0,344.,2.*SAMPLES[bank])
	ui.draw_texture_rect_region(DETAIL,bounds,sample)
	for i in 4:
		var tick:=Vector2.from_angle(spin*PI/8.+i*PI*.5)
		var pin_at:=center+Vector2(145.*tick.x,.843*depth*tick.y)
		var hue=ui.TEAL if i==0 else ui.GOLD
		if i==0:ui.glow(pin_at,36.,19.,hue,.49)
		ui.gem(pin_at,3.8 if i==0 else 2.45,Color(hue,.78 if i==0 else .52))
