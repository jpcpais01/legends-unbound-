extends SceneTree

const Tracks = preload("res://tracks.gd")
const Feet = preload("res://footwork.gd")
var failures = 0

class Recorder:
	var parts = []
	var grains = []
	var offset = Vector2.ZERO
	func draw_set_transform(p): offset = p
	func draw_colored_polygon(points,col): parts.append([points,col,offset])
	func draw_line(_p,_q,_col,_size): pass
	func draw_rect(rect,col): grains.append([rect,col])

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func stride(world,fps):
	var tracks = Tracks.new()
	var feet = Feet.new()
	var p = world.PLANE*Vector2(480,120)
	var dt = 1./fps
	var delta = world.SOUTH.normalized()*dt*137.
	feet.reset(p,delta.angle())
	var valid = world.wet(p)
	var stepped = 0
	for tick in 2*fps:
		p += delta
		feet.advance(p,delta,delta.angle(),dt,false)
		var count = tracks.marks.size()
		tracks.advance(world,feet,dt)
		if tracks.marks.size()==count: continue
		var m = tracks.marks.back()
		var i = feet.landed
		valid = valid and i>=0 and m.sole.origin==feet.sole[i] and not world.wet(m.sole.origin)
		valid = valid and m.sole.x==Vector2.from_angle(feet.heading[i])*feet.FLOOR
		valid = valid and (m.sole.determinant()<0.)==(i==0)
		stepped += 1
	check(valid and stepped>=5,"prints follow each boot out of the surf at %d FPS"%fps)
	check(stepped>2 and tracks.marks.front().wet>.7 and tracks.marks.back().wet<.1,
		"moisture wears off over successive contacts at %d FPS"%fps)
	var view = Rect2(p-Vector2(500,500),Vector2(1000,1000))
	var full = Recorder.new()
	var still = Recorder.new()
	tracks.draw(full,view,false)
	tracks.draw(still,view.grow(100),true)
	check(not full.grains.is_empty() and still.grains.is_empty() and full.parts==still.parts
		and full.offset==Vector2.ZERO,"reduced motion keeps the same impressions but skips grit")
	feet.reset(p,0.)
	tracks.advance(world,feet,12.)
	check(tracks.marks.is_empty(),"idle time clears old tracks")

func _initialize():
	var world = preload("res://exploration.gd").new()
	for area in world.regions.size():
		world.begin(area,false)
		for bridge in world.data.bridges:
			var center = world.PLANE*Vector2((bridge[0]+bridge[1])*.5,bridge[2])
			check(Tracks.surface(world,center) in [".","p"],"no imprint on bridge at %s"%center)
		if area==world.PROLOGUE:
			check(Tracks.surface(world,world.START)=="s" and Tracks.surface(world,world.data.boss)==".",
				"sand at Pilgrim’s Beach, stone in the High Court")
			for fps in [20,30,60,120]: stride(world,fps)
		elif area==world.MEADOW:
			check(Tracks.surface(world,world.START)=="d" and Tracks.surface(world,world.PLANE*Vector2(1120,656))==".",
				"packed earth on the cart track but clear water in the ford")
		elif area==world.RILL:
			var shoes = Feet.new()
			var steps = Tracks.new()
			shoes.reset(world.START,0.)
			shoes.speed = 125.
			shoes.landed = 0
			steps.advance(world,shoes,.05)
			check(steps.marks.is_empty() and Tracks.surface(world,world.START)=="p","no prints on Cider Green paving")
			shoes.sole[0] = world.PLANE*Vector2(425,480)
			steps.advance(world,shoes,.05)
			check(steps.marks.size()==1,"prints along the cider road")
		else: check(Tracks.surface(world,world.START)==".","no indentations on stone")
	world.begin(world.PROLOGUE,false)
	var tracks = Tracks.new()
	var feet = Feet.new()
	feet.reset(world.START,0.)
	feet.speed = 125.
	feet.landed = 0
	for i in 100:
		feet.sole[0] = world.PLANE*Vector2(315+(i%10)*12,225+floori(i/10.)*9)
		tracks.advance(world,feet,.05)
	check(tracks.marks.size()==tracks.LIMIT,"trail stays bounded on a busy stretch of sand")
	quit(1 if failures else 0)
