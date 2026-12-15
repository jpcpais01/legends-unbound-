extends SceneTree

const Shoal = preload("res://shoal.gd")
class Recorder:
	var world = preload("res://exploration.gd").new()
	var area = world.MEADOW
	var gear = {"reduced_motion":false}
	var hero = world.START
	var clock = 0.
	var moving = false
	var mobs = []
	var lines = PackedVector2Array()

	func draw_line(p,q,_color,_width):
		lines.append(p)
		lines.append(q)

	func capture(shoal,view):
		lines.clear()
		shoal.draw(self,view)
		return lines.duplicate()

var failures = 0
func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func open_water(a,site,terrain):
	for span in a.world.data.bridges:
		if Rect2(span[0],span[2]-91,span[1]-span[0],182).grow(84).has_point(site): return false
	var center = Vector2i(site-a.world.ORIGIN)
	for y in range(-84,85):
		for x in range(-84,85):
			if x*x+y*y<=84*84 and terrain.get_pixel(center.x+x,center.y+y).a>=.99: return false
	return true

func _initialize():
	var shoal = Shoal.new()
	var a = Recorder.new()
	var w = a.world
	for region in [w.MEADOW,w.RILL,w.PROLOGUE]:
		w.begin(region,false)
		a.area = region
		var path = "res://art/%s.png"%{w.MEADOW:"sunmeads",w.RILL:"rillhaven",w.PROLOGUE:"strand"}[region]
		var terrain = load(path).get_image()
		var clear = true
		for site in shoal.pools(a):
			clear = clear and open_water(a,site,terrain)
		check(clear,"entire swimming and escape area clear of banks and bridges in region %d"%region)
	var pool = Shoal.BEACHES[0]
	var view = Rect2(w.PLANE*pool-Vector2(120,120),Vector2(240,240))
	a.hero = w.PLANE*(pool-Vector2(98,0))
	var first = a.capture(shoal,view)
	a.clock += .2
	var calm = a.capture(shoal,view)
	check(not first.is_empty() and first!=calm and calm==a.capture(shoal,view.grow(10.)),"idle swimming independent of the camera")
	for fps in [20,60,120]:
		shoal.reset()
		a.moving = true
		var dt = 1./fps
		shoal.advance(a,dt)
		for i in int(.2*fps): shoal.advance(a,dt)
		var scatter = a.capture(shoal,view)
		var fled = scatter.size()==calm.size()
		for i in scatter.size():
			fled = fled and (w.inverse*scatter[i]).x>(w.inverse*calm[i]).x+4.
		check(fled,"all fish dart away from approaching feet at %d FPS"%fps)
		for i in fps*5: shoal.advance(a,dt)
		check(a.capture(shoal,view).is_empty(),"fish stay submerged near moving feet")
		a.moving = false
		for i in fps*3: shoal.advance(a,dt)
		check(a.capture(shoal,view)==calm,"school returns when the current settles")
	a.gear.reduced_motion = true
	check(a.capture(shoal,view).is_empty(),"reduced motion")
	a.gear.reduced_motion = false
	a.mobs = [{"awake":true}]
	check(a.capture(shoal,view).is_empty(),"combat")
	quit(1 if failures else 0)
