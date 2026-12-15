extends SceneTree

var world = preload("res://exploration.gd").new()
var court = preload("res://courtyard.gd").new()
var area = 0
var gear = {"detail":true,"reduced_motion":false}
var hero = Vector2.ZERO
var clock = 0.
var flames = []
var failures = 0

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures += 1

func shadow(_p,_r): pass
func draw_texture_rect_region(_sheet,_rect,_source,_tint): pass
func halo(_p,_color,_r,_strength): pass
func draw_line(_p,q,_color,_width): flames.append(q)

func lights(items,time):
	clock = time
	flames = []
	for m in items: court.paint(self,m)
	return flames

func _initialize():
	var actors = []
	var city = Rect2(-5000.,-5000.,10000.,10000.)
	court.gather(self,actors,city)
	check(actors.is_empty(),"no offerings outside Aurelis")
	area = world.CITY
	world.begin(area,false)
	court.gather(self,actors,Rect2(-1000,-1000,30,30))
	check(actors.is_empty(),"distant details culled")
	court.gather(self,actors,city)
	var full = actors.size()
	var grove = preload("res://grove.gd").new()
	grove.load_region(world)
	grove.gather(world,actors,city)
	grove.depth.sort_visible(actors)
	var seen = []
	var ordered = true
	for m in actors:
		if m.get("name","")=="mirror": seen.append(m.p)
		if m.k==-13 and m.has("mirror"): ordered = ordered and m.mirror in seen
	check(ordered and seen.size()==3,"each offering sorts in front of its mirror")
	actors.clear()
	gear.detail = false
	court.gather(self,actors,city)
	check(actors.size()==6 and full>6,"Light keeps offerings and omits planters")
	check(lights(actors,0.)==lights(actors,1.),"Light holds flames still")
	gear.detail = true
	gear.reduced_motion = true
	check(lights(actors,0.)==lights(actors,1.),"Reduced holds flames still")
	gear.reduced_motion = false
	check(lights(actors,0.)!=lights(actors,1.),"flames move on simulation time")
	for mirror in world.data.shrines:
		var local = actors.filter(func(m): return m.mirror==mirror)
		var before = lights(local,1.)
		world.lit.append(mirror)
		check(local.size()==2 and before.size()>0 and lights(local,1.).size()>before.size(),"mirror lights remaining candles")
	quit(1 if failures else 0)
