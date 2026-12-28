extends SceneTree

# Remove each viewing rotation. At the same instant, every pivot, rose
# and glass vane must be identical, including the shattering fall.

const STUDIO=preload("res://studio.gd")
const F=Vector2(1.,.695)
const WATCH=preload("res://watch.gd")
const FORGE=preload("res://forge.gd")
const POSE=preload("res://poses.gd")
const CROWN=preload("res://regalia.gd")
const BEASTS=preload("res://beasts.gd")
var bestiary=BEASTS.new()
var world={"vows":{"active":null},"time":.1}
var crown=CROWN.new(world)
var main=Rect2()
var shadow=Rect2()
var pieces=0
var where=[]
var maxang=.0
var maxerr=.0
var maxtip=.0
var mxz=.0
var props
func _initialize():
	run.call_deferred()

static func transform(rows:PackedVector4Array,index:int)->Transform3D:
	return Transform3D(POSE.rotation(rows,index*3),POSE.position(rows,index*3))

func test(which:int,phase:float,n:int,fall:float,mantle:float,pattern:int,t:float):
	var m={"kind":2,"dir":Vector2.ZERO,"p":Vector2(327.,229.),"seed":.331,
		"hit":.0,"boss":true,"pattern":pattern,"room":4,"phase":phase,"stride":.26,"speed":.0,
		"target":Vector2(37.,27.),"mantle":mantle,"broken":.0}
	if fall>.0:m.fallen=fall
	var canonical={}
	world.time=t
	for i in n:
		var theta=TAU*i/float(n)
		var axis=Vector2.from_angle(theta)
		m.dir=(axis*F).normalized()
		m.wing_yaw=theta
		bestiary.pose(m,t)
		var rig=m.harness
		var kit=crown.enamel(m)
		var sides=crown.hinges(m)
		var S=rig.shape
		var A=rig.shadow
		for j in kit.size():
			var frames=kit[j]
			var h=sides[j]
			S=S.merge(STUDIO.project(frames,props,Vector2.RIGHT,false).grow(2.))
			A=A.merge(STUDIO.project(frames,props,Vector2.RIGHT,true).grow(2.))
			for k in 17:
				var piece=transform(frames,k)
				pieces+=1
				if k<8:
					var q=h.leaves[k]
					var pt=piece*Vector3(132.,0.,0.)
					maxtip=maxf(maxtip,q.point.distance_to(m.p+rig.scale*CROWN.project(pt)))
					mxz=maxf(mxz,absf(pt.y+.695*pt.z))
				var target=Transform3D(Basis(Vector3.BACK,-theta),Vector3.ZERO)*piece
				var key=k*10+h.side
				if i==0:canonical[key]=target
				else:
					maxang=maxf(maxang,canonical[key].basis.x.distance_to(target.basis.x))
					maxang=maxf(maxang,canonical[key].basis.y.distance_to(target.basis.y))
					maxang=maxf(maxang,canonical[key].basis.z.distance_to(target.basis.z))
					maxerr=maxf(maxerr,canonical[key].origin.distance_to(target.origin))
		if S.position.y<main.position.y:where=[theta,which,phase,t]
		main=main.merge(S)
		shadow=shadow.merge(A)

func run():
	props=FORGE.load_models(FORGE.WATCH).bounds[WATCH.PLUMES]
	var count=26
	for i in count:
		var u=float(i)/count
		test(0,u,32,.0,1.,i%4,2.*u)
		test(1,u,32,.0,1.,0,4.7+u*1.72)
		test(2,u,32,.0,u,3,7.92+u*2.7)
		test(3,u,32,u*.62,1.,2,.54+u)
		test(4,.25,32,u*.62,1.,2,.68+u)
		if i%12==10:await process_frame
	var v=WATCH.ROOTS[1]
	var c=WATCH.KING_FOOT
	var stage=Rect2(v+main.position*1.09,main.size*1.09)
	var cast=Rect2(c+shadow.position*.39,shadow.size*.39)
	assert(Rect2(Vector2.ZERO,Vector2(WATCH.VIEWS[1])).grow(-4.).encloses(stage),str([stage,where]))
	assert(Rect2(Vector2.ZERO,Vector2(WATCH.KING_SUN)).grow(-4.).encloses(cast),str(cast))
	assert(mxz<570. and pieces>122000)
	assert(maxang<.00001 and maxerr<.0004)
	assert(maxtip<.0004)
	print(pieces," wing fittings, max translation error %.6f px, glint error %.6f px."%[maxerr,maxtip])
	quit()
