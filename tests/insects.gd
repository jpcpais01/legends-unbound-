extends SceneTree

# Exercise real roots, the same moving crest as the shader and the grass
# draw path without the title, a renderer or a save file.
class Recorder:
	const GROVE = null
	const HARVEST = null
	var world = preload("res://exploration.gd").new()
	var area = 0
	var gear = {"reduced_motion":false,"detail":true}
	var velocity = Vector2.RIGHT*145.
	var hero = Vector2.ZERO
	var clock = 1.
	var magic = {"wave":Vector4.ZERO}
	var facets = {}
	var scenery = {}
	var lines = PackedVector2Array()

	func draw_set_transform(_p): pass
	func draw_set_transform_matrix(_m): pass
	func draw_texture_rect_region(_atlas,_dst,_src,_tint): pass
	func draw_rect(_rect,_color): pass
	func draw_line(p,_q,color,_width):
		if color.a>.01: lines.append(p)

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures+=1

func _initialize():
	var a = Recorder.new()
	var grove = preload("res://grove.gd").new()
	for area in a.world.regions.size():
		a.area = area
		a.world.begin(area,false)
		grove.load_region(a.world)
		check(grove.insects.flights.is_empty(),"no flights carried between regions")
		var hosts = []
		var flowers = []
		var grain = []
		for patch in grove.fuel.values():
			for m in patch:
				if not a.world.clear_line(m.p-Vector2(70,0),m.p+Vector2(110,0)): continue
				if a.world.wet(m.p) or a.world.wet(m.p+Vector2(85,0)): continue
				if "flight" in m: flowers.append(m)
				if "startled" in m:
					if m.chaff: grain.append(m)
					else: hosts.append(m)
		check(hosts.size()>1,"dry grass hosts in area %d"%area)
		if hosts.size()<2: continue
		var m = hosts[0]
		a.hero = m.p-Vector2(60,0)
		a.gear.reduced_motion = true
		grove.paint(a,m)
		check(m.startled==-INF,"reduced motion")
		a.gear.reduced_motion = false
		m.ice = a.clock+1.
		grove.paint(a,m)
		check(m.startled==-INF,"frozen blades stay quiet")
		a.clock+=2.
		a.velocity = Vector2.ZERO
		grove.paint(a,m)
		check(m.startled==-INF,"no jump while idle")
		a.velocity = Vector2.RIGHT*145.
		grove.paint(a,m)
		var first = m.startled
		check(first==a.clock and m.scatter.x>0. and m.squash==0.,"approach before contact sends the insect away")
		a.clock+=.23
		a.lines.clear()
		grove.insects.airborne(a)
		check(not a.lines.is_empty() and a.lines[0].y<m.p.y-30.,"lift above blades")
		a.clock+=9.
		a.lines.clear()
		grove.paint(a,m)
		grove.insects.airborne(a)
		check(grove.insects.flights.is_empty() and m.startled==first and a.lines.is_empty(),"no repeat while standing close")
		a.hero = m.p+Vector2(104,0)
		grove.paint(a,m)
		a.velocity = Vector2.ZERO
		a.magic.wave = Vector4(a.hero.x,a.hero.y,104.,1.)
		grove.paint(a,m)
		check(m.startled==a.clock and m.scatter.x<0.,"distant crest pushes in the other direction")
		a.magic.wave = Vector4.ZERO
		a.velocity = Vector2.RIGHT*145.
		a.hero = hosts[1].p-Vector2(51,0)
		grove.paint(a,hosts[1])
		check(hosts[1].startled==-INF,"neighbour stays quiet during cooldown")
		if area==1:
			a.lines.clear()
			grove.insects.moth(a,grove.braziers[0])
			check(a.lines.size()==7,"one pair of wings at a brazier")
		if area==a.world.MEADOW:
			check(not grain.is_empty() and not flowers.is_empty(),"grain and flowers host distinct reactions")
			if not grain or not flowers: continue
			a.clock+=1.
			a.hero = grain[0].p-Vector2(36,0)
			grove.paint(a,grain[0])
			a.clock+=.35
			a.lines.clear()
			grove.insects.airborne(a)
			check(a.lines.size()==4,"loose grain lifts from a bent stem")
			a.hero = flowers[0].p
			grove.paint(a,flowers[0])
			check(flowers[0].flight>.9,"butterfly takes off")
			a.clock+=6.
			a.hero.x+=180.
			grove.paint(a,flowers[0])
			check(flowers[0].flight<.03,"butterfly returns to the flower")
	quit(1 if failures else 0)
