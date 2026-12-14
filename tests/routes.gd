extends SceneTree
# Select every landmark from the player-facing map coordinates. A pin is
# temporary. It must not change a checkpoint, a treasure or a campaign save.
var failures = 0

func check(passed,description):
	if passed: print("PASS: ",description)
	else:
		printerr("FAIL: ",description)
		failures += 1

func _initialize():
	var world = preload("res://exploration.gd").new()
	for area in 4:
		world.begin(area,false)
		var here = world.START
		var goal = world.destination
		var marks = world.data.caches+world.data.shrines
		for p in marks:
			var q = world.chart_point(p)
			var selected = world.choose_route(q+Vector2(4,4),here)
			var reachable = world.destination==p and world.route.size()>1 and world.route[-1].distance_to(p)<20.
			var cleared = world.choose_route(q,here) and world.pinned==Vector2.INF and world.destination==goal
			check(selected and reachable and cleared and Rect2(160,59,640,420).has_point(q),"select and release route in %d at %s"%[area,q])
		check(not world.choose_route(Vector2(775,45),here) and world.checkpoint==here and world.opened.is_empty() and world.lit.is_empty(),"close control preserves progress in region %d"%area)
		var treasure = world.data.caches[0]
		world.choose_route(world.chart_point(treasure),here)
		world.opened.append(treasure)
		world.guide(here)
		check(world.pinned==Vector2.INF and world.destination==goal,"opening the chest restores guidance in region %d"%area)
		world.choose_route(world.chart_point(world.data.shrines[0]),here)
		world.begin(area,true)
		check(world.pinned==Vector2.INF and world.opened.has(treasure),"retry clears guidance but preserves loot in region %d"%area)
	quit(failures)
