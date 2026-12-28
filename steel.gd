extends RefCounted

const ACTOR=preload("res://hero.gd")
const ENGRAVINGS=[preload("res://art/undertow.png"),preload("res://art/thunderhead.png")]
const GLINT=[
	[Color("85fff5"),Color("53f3eb"),Color("ffefb5"),Color("affffd")],
	[Color("b38eff"),Color("7faaff"),Color("ffd1b6"),Color("bbacff")]]
const BLADE_STEPS=32
const CORE=(BLADE_STEPS+1)*2
var ink
var chord_lengths:=PackedFloat32Array()
var path_points=PackedVector2Array()
var path_uv=PackedVector2Array()
var path_colors=PackedColorArray()
var path_behind=PackedInt32Array()
var path_front=PackedInt32Array()
var trail_end=Vector2.ZERO
var trail_alpha:=.0
var trail_color=Color.WHITE

static func tone(a,id:int,band:int)->Color:
	var thread=a.wardrobe.SHEEN[a.costume][band]
	if id==0:return thread
	return GLINT[id-1][band].lerp(thread,.164)

func _init():
	chord_lengths.resize(32)
	path_points.resize(CORE*2)
	path_uv.resize(CORE*2)
	path_colors.resize(CORE*2)

const ELEVATION=.695

var eye:=Vector2(ELEVATION,1.)

func project(p:Vector3)->Vector2:
	return Vector2(p.x,p.y*eye.x-p.z*eye.y)

func depth(p:Vector3)->float:
	return p.y*eye.y+p.z*eye.x

# Build a taper in the swept plane of the sword. The wide face follows
# the physical blade, with a round, luminous core along the tip's path.
# An edge-on view sees the core. A broadside view sees both flanks.
func layout(a,blade_path:Array,weapon:int,band:int,swing:float,height:float,eye_line:Vector2,preview=false,opacity=1.,echo=false):
	path_behind.clear()
	path_front.clear()
	trail_alpha=.0
	if swing<.223 or swing>.675 or blade_path.size()<2:return
	var fade=opacity*(1.-smoothstep(.479,.675,swing))*smoothstep(.217,.336,swing)
	var n=blade_path.size()
	if n>chord_lengths.size():chord_lengths.resize(n)
	# Discard the reversal at the backswing. Use the actual leading-edge
	# distance for the taper, so compressed frames cannot fold the ribbon.
	# Use time, not an exact cell number. A short thrust can cross
	# two or more sleeve poses between samples on a slower display.
	var first=n-2
	var launch=ACTOR.LINK_END if band==0 else lerpf(ACTOR.LINK_END,ACTOR.CONTACT,.2)
	var cutoff=maxf(launch,swing-.259)
	while first>0 and blade_path[first][2]>cutoff:first-=1
	if cutoff-blade_path[first][2]>blade_path[first+1][2]-cutoff:first+=1
	if first>=n-1:return
	chord_lengths[first]=0.
	for i in range(first+1,n):
		chord_lengths[i]=chord_lengths[i-1]+blade_path[i][4].distance_to(blade_path[i-1][4])
	var total=chord_lengths[n-1]
	if total<8.:return
	var needle=weapon==1 and (band==0 or band==3)
	var fall=weapon==2 and band==2
	if needle:
		fade*=smoothstep(8.,52.,total)*(1.-smoothstep(.405,.528,swing))
	else:fade*=smoothstep(8.,78. if fall else 103.,total)
	if fade<.001:return
	var trail=minf(total,415. if band==2 else 357.)
	var hue=tone(a,weapon,band)
	ink=a.BLADES[a.costume] if not weapon else ENGRAVINGS[weapon-1]
	var variant=band*96.
	var i=first
	var previous_y=.0
	var kind=.75 if echo else .5 if preview else .25
	var side=1. if band%2 else -1.
	var breadth=[1.,.89,1.08][weapon]
	var normal=Vector2.RIGHT
	var facing=Vector3(.0,eye.y,eye.x).normalized()
	var tip_gain=smoothstep(.0,162.,trail)
	if needle:
		# Keep the wake on the original course as the point comes
		# back to guard. The two endpoints can coincide on the return.
		var end=n-1
		while end>first+1 and blade_path[end][2]>ACTOR.CONTACT:end-=1
		var lead=project(blade_path[end][4])-project(blade_path[first][4])
		if lead.length_squared()<.01:lead=project(blade_path[end][4]-blade_path[end][5])
		normal=lead.normalized().orthogonal()
	for j in BLADE_STEPS+1:
		var u=float(j)/BLADE_STEPS
		var distance=total-trail*(1.-u)
		while i<n-2 and chord_lengths[i+1]<distance:i+=1
		var f=i+clampf((distance-chord_lengths[i])/maxf(.001,chord_lengths[i+1]-chord_lengths[i]),0.,1.)
		var p=blade_path[i]
		var q=blade_path[i+1]
		var prev=blade_path[maxi(i-1,first)]
		var next=blade_path[mini(i+2,n-1)]
		var t:float=f-i
		var point:Vector3=p[4].cubic_interpolate(q[4],prev[4],next[4],t)
		var hand:Vector3=p[5].cubic_interpolate(q[5],prev[5],next[5],t)
		var tip=project(point)
		var blade=point-hand
		var width=pow(maxf(.0,sin(u*2.98)),.62)*[.88,.75,1.02,1.12][band]
		width*=1.+.097*sin(u*8.14+swing*5.2+band)
		var travel:Vector3=(q[4]-prev[4]).lerp(next[4]-p[4],t)
		var screen=project(travel)
		var focus=smoothstep(.037,.537,screen.length()/maxf(.001,travel.length()))
		var light=fade*(.22+.78*focus)
		var outward=Vector2(screen.y,-screen.x).normalized()*side
		var across:Vector2
		var extent=.0
		var rim=.302
		var shine=.0
		var aura=Vector2.ZERO
		var range_gain=.34+.66*tip_gain
		if needle:
			across=normal*width*43.
			rim=.5
		else:
			# The broad wake spans the actual sword, including its
			# changing depth. As the plane of the cut turns edge-on
			# a separate thin ionised thread still marks the point.
			var axis:Vector3=blade.cross(travel).normalized()
			var incidence:=absf(axis.dot(facing))
			var opening:=smoothstep(.02,.85,incidence)
			var factor:float=width*breadth*range_gain
			if fall:
				factor*=.872
				rim=.5
			across=project(blade)*factor
			extent=depth(blade)*factor
			shine=light*(.9-.83*opening)
			light*=.44+.56*opening
			var wake:float=lerpf(42. if fall else 26.,12.,opening)
			aura=outward*(width*range_gain*wake*(.35+.65*focus))
		path_points[2*j]=tip+across*rim
		path_points[2*j+1]=tip-across*(1.-rim)
		path_uv[2*j]=Vector2(u,(variant+1.)/384.)
		path_uv[2*j+1]=Vector2(u,(variant+95.)/384.)
		# The ink pass compares per-pixel optical depth against the
		# same miniature that rendered the arm, guard and projecting tip.
		var z=depth(point)-height/ELEVATION
		path_colors[2*j]=Color(.0,.5+(z+extent*rim)/640.,kind,light)
		path_colors[2*j+1]=Color(.0,.5+(z-extent*(1.-rim))/640.,kind+.03125,light*.9)
		if not needle:
			var trace=CORE+2*j
			path_points[trace]=tip+aura*rim
			path_points[trace+1]=tip-aura*(1.-rim)
			path_uv[trace]=path_uv[2*j]
			path_uv[trace+1]=path_uv[2*j+1]
			path_colors[trace]=Color(.0,.5+z/640.,kind,shine)
			path_colors[trace+1]=Color(.0,.5+z/640.,kind+.03125,shine)
		var y=lerpf(hand.y,point.y,.86)*ELEVATION
		if j>0:
			var lane=path_front if .5*(previous_y+y)>height+10. else path_behind
			var b=(j-1)*2
			lane.append(b)
			lane.append(b+1)
			lane.append(b+2)
			lane.append(b+2)
			lane.append(b+1)
			lane.append(b+3)
			if not needle:
				b+=CORE
				lane.append(b)
				lane.append(b+1)
				lane.append(b+2)
				lane.append(b+2)
				lane.append(b+1)
				lane.append(b+3)
		previous_y=y
		if j%4==2 and not preview:
			var clear=.2+.8*smoothstep(12.,44.,eye_line.distance_to(tip))
			a.halo(tip-across*.13,hue,40.,.28*fade*u*clear)
			if j%8==2:
				var mote=tip+across*(.38+.17*sin(j))
				a.flare(mote,[a.GOLD,hue,a.IVORY][(j/4)%3],11.+u*9.,f,fade*clear)
	trail_end=project(blade_path[-1][4])
	trail_alpha=fade*(.2+.8*smoothstep(14.,42.,eye_line.distance_to(trail_end)))
	trail_color=hue

func draw(canvas:CanvasItem,indices:PackedInt32Array):
	if indices.is_empty():return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,path_points,path_colors,path_uv,
		PackedInt32Array(),PackedFloat32Array(),ink.get_rid())
