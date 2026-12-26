extends RefCounted

# One hinge on each kerb. Each leaf rotates about world up before
# dissolving. The high corner keeps its own depth in the actor list.
const BOUNDS=[Vector2(-348,0),Vector2(-56,-348),Vector2(0,348),Vector2(-950,-1315)]
const STEPS=[Vector2(-1,-.5),Vector2(1,-.5),Vector2(-1,.5),Vector2(1,-.5)]
const SCALES=[.97,.955,.83,1.08]
const SEALS=["binding","emberseal","dewseal","kingseal"]
const GLASS=[Color("d67cff"),Color("ffb448"),Color("76ffdf"),Color("ff5749")]
const CUTS=[["lunawest","lunaeast"],["emberwest","embereast"],
	["dewwest","deweast"],["kingwest","kingeast"]]

var a
func _init(world):
	a=world

func gather(stack,view):
	var fringe=view.grow(187.)
	for i in 4:
		var age=a.free_stair if i<3 else a.free_bridge
		if age>=1.:continue
		var point=a.plane(BOUNDS[i])
		if not fringe.has_point(point):continue
		var tilt=-.5 if i==0 else .5
		var w=SCALES[i]
		var color=GLASS[i]
		var opacity=1.-smoothstep(.34,.94,age)
		a.pool(point-Vector2(0,5.),Color("05071c"),117.*w,.84*opacity)
		a.pool(point,color,133.*w,.39*opacity)
		for side in [-1,1]:
			var p=point+Vector2(1,tilt)*side*(55.*w)
			a.pool(p,Color("040312"),59.*w,.85*opacity)
			stack.append({"z":p.y+2,"p":point,"chain":i,"side":side,"fade":age})
		# The clasp sits over both leaves, including the near briar.
		stack.append({"z":point.y+27.5*w+3,"p":point,"chain":i,"side":0,"fade":age})

func paint(piece):
	var i=piece.chain
	var side=piece.side
	var age=piece.fade
	var w=SCALES[i]
	var tint=GLASS[i]
	var slope=-.5 if i==0 else .5
	var p=piece.p
	var warm=sin(PI*smoothstep(.0,.68,age))
	var wave=1.+warm*.67
	if side!=0:
		var turn=smoothstep(.11 if side<0 else .156,.82,age)*1.41
		var outward=STEPS[i]*side*sin(turn)
		var xx=cos(turn)-outward.x
		var yx=slope*(cos(turn)-1.)-outward.y
		var peg=p+Vector2(1.,slope)*(97.*side*w)
		var from=a.hero-(p+Vector2(1.,slope)*51.*side*w)
		var fade=(1.-smoothstep(.19,.815,age))*(.32+.68*smoothstep(38.,102.,Vector2(from.x,from.y*1.52).length()))
		if absf(xx)>.02 and fade>.001:
			var face=a.timbers[CUTS[i][0 if side<0 else 1]]
			var mat=Transform2D(Vector2(xx,yx)*w,Vector2(0.,w),peg)
			a.draw_set_transform_matrix(mat)
			a.draw_texture(face,Vector2(-74.,-123.)-Vector2(1.,slope)*side*42.,Color(wave,wave,wave,fade))
			a.draw_set_transform(Vector2.ZERO)
			var pin=peg-Vector2(0.,52.*w)
			a.halo(pin,tint,41.*w,.33*fade)
			a.flare(pin,a.IVORY,17.*w,a.time*.83+side,.64*fade)
		return
	var near=.3+.7*smoothstep(29.,81.,a.hero.distance_to(p))
	var opacity=(1.-smoothstep(.24,.62,age))*near
	var height=(57.+2.9*sin(a.time*2.9+i)+126.*age*age)*w
	var core=p-Vector2(0,height)
	var spin=smoothstep(.07,.55,age)*PI
	if opacity>.01:
		var size=1.+.21*warm
		a.halo(core,tint,77.*size,.33*opacity)
		a.draw_set_transform(core,0.,Vector2(cos(spin),1.)*w*size)
		a.draw_texture(a.timbers[SEALS[i]],Vector2(-54,-56),Color(wave,wave,wave,opacity))
		a.draw_set_transform(Vector2.ZERO)
		a.halo(core,tint,46.*size,.51*opacity)
		a.flare(core,a.IVORY,29.*size,a.time*.4,.65*opacity)
	if age>.0:
		var strength=sin(age*PI)
		a.flare(core,a.IVORY,64.+25.*warm,.041,strength*opacity)
		for j in 23:
			var f=a.glimmers[j+i*23]
			var off=(f.x-.5)*212.*w
			var q=p+Vector2(off,off*slope-22.-117.*age*f.y)
			q+=STEPS[i]*(age*minf(125.-absf(off),110.))
			a.flare(q,tint,(10.+28.*f.z)*strength,j+age*2.,strength)
			if f.y>.51:a.halo(q,tint,36.*f.z,.22*strength)
