extends RefCounted

const ACTOR=preload("res://hero.gd")
const ENGRAVINGS=[preload("res://art/undertow.png"),preload("res://art/thunderhead.png")]
const GLINT=[
	[Color("85fff5"),Color("53f3eb"),Color("ffefb5"),Color("affffd")],
	[Color("b38eff"),Color("7faaff"),Color("ffd1b6"),Color("bbacff")]]
const BLADE_STEPS=32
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
	path_points.resize((BLADE_STEPS+1)*2)
	path_uv.resize((BLADE_STEPS+1)*2)
	path_colors.resize((BLADE_STEPS+1)*2)

# The flat coordinates used for hit testing are distinct from the drawn
# edge. Build one continuous piece of silk around the last few real poses.
func layout(a,blade_path:Array,weapon:int,band:int,swing:float,height:float,eye_line:Vector2,preview=false,opacity=1.):
	path_behind.clear()
	path_front.clear()
	trail_alpha=.0
	if swing<.223 or swing>.675 or blade_path.size()<2:return
	var fade=opacity*(1.-smoothstep(.479,.675,swing))*smoothstep(.217,.336,swing)
	var n=blade_path.size()
	if n>chord_lengths.size():chord_lengths.resize(n)
	# Discard the reversal at the backswing. Use the actual leading-edge
	# distance for the taper, so compressed frames cannot fold the ribbon.
	var first=n-2
	var base=ACTOR.FIGHT+band*ACTOR.STRIKE+(5 if band==0 else 6)
	var cutoff=maxf(.0,swing-.259)
	while first>0 and blade_path[first][3]>base and blade_path[first][2]>cutoff:first-=1
	if blade_path[first][3]<base:return
	chord_lengths[first]=0.
	for i in range(first+1,n):
		chord_lengths[i]=chord_lengths[i-1]+blade_path[i][0].distance_to(blade_path[i-1][0])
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
	var side=1. if band%2 else -1.
	var breadth=[1.,.89,1.08][weapon]
	var normal=Vector2.RIGHT
	if needle:
		# Keep the wake on the original course as the point comes
		# back to guard. The two endpoints can coincide on the return.
		var end=n-1
		while end>first+1 and blade_path[end][3]>base+(5 if band==0 else 4):end-=1
		normal=(blade_path[end][0]-blade_path[first][0]).normalized().orthogonal()
	for j in BLADE_STEPS+1:
		var u=float(j)/BLADE_STEPS
		var distance=total-trail*(1.-u)
		while i<n-2 and chord_lengths[i+1]<distance:i+=1
		var f=i+clampf((distance-chord_lengths[i])/maxf(.001,chord_lengths[i+1]-chord_lengths[i]),0.,1.)
		var p=blade_path[i]
		var q=blade_path[i+1]
		var prev=blade_path[maxi(i-1,first)]
		var next=blade_path[mini(i+2,n-1)]
		var tip:Vector2=p[0].cubic_interpolate(q[0],prev[0],next[0],f-i)
		var grip:Vector2=p[1].cubic_interpolate(q[1],prev[1],next[1],f-i)
		var blade=tip-grip
		var width=pow(maxf(.0,sin(u*2.98)),.62)*[.88,.75,1.02,1.12][band]
		width*=1.+.097*sin(u*8.14+swing*5.2+band)
		# In profile the point can travel directly down the visible
		# spine. Keep the luminous core across the path of the tip,
		# and let the bevels turn progressively towards the blade.
		# The handedness belongs to the swing, independent of facing.
		var across:Vector2
		var rim=.302
		if needle or fall:
			across=normal*width*(43. if needle else 85.)
			rim=.5
		else:
			var travel:Vector2=(q[0]-prev[0]).lerp(next[0]-p[0],f-i)
			var outward=Vector2(travel.y,-travel.x).normalized()*side
			var reach=maxf(52.,blade.length())
			var flint=blade.normalized()
			var opening=smoothstep(.19,.81,flint.dot(outward))
			var section=outward*(39.+.23*reach)
			across=section.lerp(flint*reach,opening)*width*breadth
			rim=lerpf(.398,.302,opening)
		path_points[2*j]=tip+across*rim
		path_points[2*j+1]=tip-across*(1.-rim)
		path_uv[2*j]=Vector2(u,(variant+1.)/384.)
		path_uv[2*j+1]=Vector2(u,(variant+95.)/384.)
		path_colors[2*j]=Color(1.28,1.29,1.25,fade)
		path_colors[2*j+1]=Color(1.14,1.18,1.19,fade*.9)
		# Compare the depth of the moving steel with the standing
		# player, independently of how high the point is raised.
		var y=lerpf(p[4],q[4],f-i)
		if j>0:
			var lane=path_front if .5*(previous_y+y)>height+10. else path_behind
			var b=(j-1)*2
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
	trail_end=blade_path[-1][0]
	trail_alpha=fade*(.2+.8*smoothstep(14.,42.,eye_line.distance_to(trail_end)))
	trail_color=hue

func draw(canvas:CanvasItem,indices:PackedInt32Array):
	if indices.is_empty():return
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),indices,path_points,path_colors,path_uv,
		PackedInt32Array(),PackedFloat32Array(),ink.get_rid())
