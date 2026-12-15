extends SceneTree
# Inspect actual depth-tested tiles before any landscape can hide a clipped
# crest or a missing draw. Exercise all six suits and eleven creature designs.
class Studio extends "res://arena.gd":
	var tiles = []
	var bearing = 0.
	var striking = false

	func _draw():
		tiles.clear()
		var start_area = area
		for suit in 6:
			gear.equipped = [0,suit,0,0,0]
			feet.reset(hero,bearing)
			var pose = Arms.pose(self,0,"idle",0.,bearing)
			tiles.append(stage3d.knight(self,pose,Transform2D(0.,hero),bearing))
		for j in 11:
			var species = j-6 if j>=6 else -1
			var kind = mini(j if j<6 else species,3)
			area = [0,1,world.CITY][j-3] if j in [3,4,5] else (world.RILL if species>=0 else 0)
			tiles.append(stage3d.creature(self,kind,bearing,clock,"strike" if striking else "idle",
				.625 if striking else .0,Patrol.SCALE[kind],null,species))
		area = start_area

var failures = 0

func check(passed,message):
	if passed: print("PASS: ",message)
	else:
		printerr("FAIL: ",message)
		failures+=1

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	var a = Studio.new()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	a.ground.hide()
	a.stage3d.resize(5)
	var points = 0
	var indices = 0
	var valid = true
	for model in a.stage3d.models.values():
		var data = model.surface_get_arrays(0)
		var count = data[Mesh.ARRAY_VERTEX].size()
		points+=count
		indices+=data[Mesh.ARRAY_INDEX].size()
		valid = valid and data[Mesh.ARRAY_NORMAL].size()==count and data[Mesh.ARRAY_TEX_UV].size()==count
		for n in data[Mesh.ARRAY_NORMAL]:
			if not n.is_finite() or absf(n.length_squared()-1.)>.005: valid=false
		for i in data[Mesh.ARRAY_INDEX]:
			if i<0 or i>=count: valid=false
	check(valid,"all parts have finite unit normals, palette keys and valid indices")
	check(points*2<indices,"shared vertices across curved surfaces")
	for angle in 16:
		a.bearing = angle*TAU/16.
		for striking in [false,true]:
			a.striking = striking
			a.clock = .32+angle*.051
			a.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var rendered = a.stage3d.get_texture().get_image()
			var records = {}
			var complete = true
			for tile in a.tiles:
				var sample = rendered.get_region(Rect2i(tile))
				var bounds = sample.get_used_rect()
				if bounds.size.y<20 or not Rect2i(1,1,298,298).encloses(bounds):
					printerr("Unexpected silhouette in ",tile," at ",bounds)
					complete=false
				records[hash(sample.get_data())] = true
			check(complete and records.size()==17,"distinct unclipped silhouettes at %d/16, attack %s"%[angle,striking])
	a.sound.music.stop()
	a.sound.outgoing.stop()
	a.queue_free()
	await create_timer(.3).timeout
	quit(1 if failures else 0)
