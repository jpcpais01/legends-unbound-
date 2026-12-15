extends SceneTree

const Birds = preload("res://birds.gd")

# Capture the two draw passes without requiring a rendering backend.
class Recorder:
	const MEADOW = 2
	const PROLOGUE = 4
	var world:
		get: return self
	var mobs = []
	var gear = {"reduced_motion":false}
	var strand = {"bird":Vector2.INF}
	var hero = Vector2(158.,439.)
	var area = MEADOW
	var clock = 3.14
	var approach = 0.
	var poses = PackedVector2Array()
	var faces = PackedVector2Array()
	var lines = PackedVector2Array()
	var origin = Vector2.ZERO

	func threshold(_hero): return approach
	func halo(_p,_color,_radius,_opacity): pass
	func draw_circle(_p,_radius,_color): pass
	func draw_set_transform(p,_angle=0.,size=Vector2.ONE):
		origin = p
		if size!=Vector2.ONE or p!=Vector2.ZERO: poses.append(p)
	func draw_line(p,q,_color,_w,_aa=false):
		lines.append(p)
		lines.append(q)
	func draw_polyline(path,_color,_width,_aa=false):
		lines.append_array(path)
	func draw_primitive(vertices,_colors,_uv):
		faces.append_array(vertices)

	func clear():
		poses.clear()
		faces.clear()
		lines.clear()

var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures+=1

func fountain(a,basin,t):
	a.clear()
	a.clock = t
	preload("res://heliostat.gd")._doves(a,basin,t,1.)
	return a.lines.duplicate()

func test_doves():
	var a = Recorder.new()
	var basin = {"p":Vector2.ZERO}
	var resting = fountain(a,basin,1.)
	check(not resting.is_empty() and not basin.alert,"doves drink on the quiet rim")
	a.hero = Vector2(0,156)
	var start = fountain(a,basin,2.)
	var rising = fountain(a,basin,2.4)
	check(basin.departed==2. and not rising.is_empty() and rising!=start,"doves take off once as the hero approaches")
	check(fountain(a,basin,5.).is_empty() and basin.departed==2.,"waiting near the basin cannot restart takeoff")
	a.hero.y = 310.
	check(fountain(a,basin,12.).is_empty(),"fountain stays empty until the square quiets down")
	check(not fountain(a,basin,18.).is_empty(),"doves return to the quiet basin")
	a.mobs = [{"p":Vector2(163.,3.),"awake":true}]
	fountain(a,basin,19.)
	check(basin.departed==19. and fountain(a,basin,22.).is_empty(),"nearby combat empties the rim")

func _initialize():
	test_doves()
	var a = Recorder.new()
	var view = Rect2(-20,-20,1100,570)
	for region in [a.MEADOW,a.PROLOGUE]:
		a.area = region
		a.clock = 3.14 if region==a.MEADOW else 6.62
		a.clear()
		Birds.flight(a,view)
		var count = 5 if region==a.MEADOW else 3
		check(a.poses.size()==count and a.origin==Vector2.ZERO,"visible flock and restored transform in region %d"%region)
		var positions = a.poses.duplicate()
		var surfaces = a.faces.duplicate()
		a.clear()
		Birds.flight(a,Rect2(-80,-30,1290,630))
		check(positions==a.poses and surfaces==a.faces,"camera movement leaves flight coordinates and poses unchanged")
		a.clear()
		Birds.shadows(a,view)
		var paired = positions.size()==a.poses.size() and a.origin==Vector2.ZERO
		for i in mini(positions.size(),a.poses.size()):
			var offset = a.poses[i]-positions[i]
			paired = paired and offset.y>86. and offset.y<177. and absf(offset.cross(Vector2(.38,1.38)))<.001
		check(paired and a.faces.size()>=count*32,"each articulated silhouette follows the ground light projection")
		var shadow = a.faces.duplicate()
		a.clock+=.083
		a.clear()
		Birds.shadows(a,view)
		check(shadow!=a.faces and shadow.size()==a.faces.size(),"shadow shape changes during a wingbeat")
		a.gear.reduced_motion = true
		a.clear()
		Birds.flight(a,view)
		Birds.shadows(a,view)
		check(a.poses.is_empty(),"reduced motion suppresses both passes")
		a.gear.reduced_motion = false
	a.area = a.MEADOW
	a.clock = 3.14
	a.approach = 1.
	Birds.flight(a,view)
	Birds.shadows(a,view)
	check(a.poses.is_empty() and a.lines.is_empty(),"clear flight path through Saffron Pass")
	Birds.distant(a,Vector2.ZERO,Vector2.RIGHT,.1,1,1.,1.)
	var initial = a.lines.duplicate()
	a.clear()
	Birds.distant(a,Vector2.ZERO,Vector2.RIGHT,.2,1,1.,1.)
	check(initial!=a.lines and not a.lines.is_empty(),"title silhouette articulates at distance")
	quit(1 if failures else 0)
