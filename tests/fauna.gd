extends SceneTree

const Fauna = preload("res://fauna.gd")
const World = preload("res://exploration.gd")
var failures = 0

func check(passed,message):
	if passed: print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures += 1

func _initialize():
	var w = World.new()
	var f = Fauna.new()
	var a = {"hero":w.START,"gear":{"reduced_motion":false},"area":0,"exploring":true,
		"velocity":Vector2.ZERO,"swing":0.,"mobs":[]}
	for region in Fauna.RUNS:
		w.begin(region,false)
		a.area = region
		var camps = w.data.packs
		if region==w.RILL:
			camps = w.CiderRoad.PACKS.keys().map(func(i): return w.data.nodes[w.CiderRoad.STOPS[i]])
		for run in Fauna.RUNS[region]:
			var center = w.PLANE*Vector2(run.x,run.y)
			var lane = w.PLANE.basis_xform(Vector2(run.z,run.w))
			var safe = true
			for i in range(-150,151):
				var p = center+lane*(i/150.)
				if not w.walkable(p) or w.wet(p): safe = false
				if region==w.PROLOGUE and preload("res://tracks.gd").surface(w,p)!="s": safe = false
				for point in camps:
					if p.distance_to(point)<200.: safe = false
			check(safe,"clear of water and camps on both sides of %s"%center)
		f.reset()
		a.hero = w.START
		for i in 27: f.advance(a,1./60.)
		if not f.animal.is_empty():
			var before = f.animal.p
			check(f.animal.state==f.EMERGE and before.distance_to(f.animal.home)>35.,"enters from cover")
			a.hero = before.direction_to(f.animal.home)*60.+before
			f.advance(a,1./60.)
			check(f.animal.state==f.BOLT and before.distance_to(f.animal.p)<5. and
					f.animal.p.distance_to(a.hero)>60.,"turns mid-stride without jumping across the path")
		else: check(false,"expected an entrance")
		for fps in [20,60,120]:
			f.reset()
			a.hero = w.START
			var dt = 1./fps
			for i in fps: f.advance(a,dt)
			check(not f.animal.is_empty(),"first sighting in area %d at %d Hz"%[region,fps])
			if f.animal.is_empty(): continue
			var start = f.animal.p
			var approach = f.animal.lane.normalized()*(-1 if fps==60 else 1)
			a.hero = start+approach*150.
			f.advance(a,dt)
			check(f.animal.state==f.LISTEN,"pauses to listen")
			a.hero = start+approach*90.
			for i in int(.5*fps): f.advance(a,dt)
			check(f.animal.state==f.BOLT and f.animal.p.distance_to(a.hero)>145.,"runs away from the approaching knight")
			for i in fps*5: f.advance(a,dt)
			check(f.animal.is_empty() and f.rest>0.,"stays under cover after escape")
	f.reset()
	a.hero = w.START
	a.mobs = [{"awake":true,"p":a.hero}]
	f.advance(a,.05)
	check(f.animal.is_empty(),"no visits in combat")
	a.mobs.clear()
	seed(71)
	var expected = randf()
	seed(71)
	for i in 30: f.advance(a,.05)
	check(not f.animal.is_empty() and randf()==expected,"visits leave combat randomness alone")
	a.gear.reduced_motion = true
	f.advance(a,.05)
	check(f.animal.is_empty(),"reduced motion clears a visit")
	quit(failures)
