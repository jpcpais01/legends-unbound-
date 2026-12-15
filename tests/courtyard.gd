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
	var first = court.sheet.get_image().get_data()
	for i in [world.PROLOGUE,0,1,world.MEADOW,world.RILL]:
		area = i
		world.begin(i,false)
		actors.clear()
		gear.detail = false
		court.gather(self,actors,city)
		check(actors.is_empty(),"Light omits local trades in "+world.data.names[0])
		gear.detail = true
		court.gather(self,actors,city)
		var art = court.sheet.get_image()
		var grounded = not actors.is_empty() and court.wicks.is_empty()
		for m in actors:
			var cell = art.get_region(Rect2i(m.source)).get_used_rect()
			grounded = grounded and not m.has("mirror") and world.walkable(m.p) and not world.wet(m.p)
			grounded = grounded and cell.has_area() and Rect2i(Vector2i.ZERO,court.CELL).encloses(cell.grow(1))
		check(grounded,"uncropped props placed on dry ground in "+world.data.names[0])
		check(lights(actors,1.).is_empty(),"no stray mirror flames after switching maps")
	area = world.CITY
	world.begin(area,false)
	actors.clear()
	court.gather(self,actors,city)
	check(actors.size()==full and first==court.sheet.get_image().get_data(),"return to Aurelis restores the same offerings and trades")
	quit(1 if failures else 0)
