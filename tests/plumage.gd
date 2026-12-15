extends SceneTree

const Plumage = preload("res://plumage.gd")
var failures = 0

func check(passed,message):
	if not passed:
		printerr("FAIL: ",message)
		failures += 1

func _initialize():
	var birds = Plumage.new()
	var cell = Plumage.CELL
	var foot = Plumage.FOOT
	var poses = {}
	for area in Plumage.PALETTES.size():
		var sheet = birds._atlas(area)
		for pose in Plumage.COUNT:
			var label = "area %d pose %d"%[area,pose]
			var frame = sheet.get_region(Rect2i(pose*cell,0,cell,cell))
			var bounds = frame.get_used_rect()
			check(bounds.has_area() and Rect2i(1,1,cell-2,cell-2).encloses(bounds),
				"clear margin around "+label)
			if pose<=Plumage.OPEN:
				check(bounds.end.y==foot.y,"toes meet the ground in "+label)
			if pose==Plumage.PECK:
				var beak = frame.get_region(Rect2i(foot.x+5,foot.y-1,4,1))
				check(not beak.is_invisible(),"bill touches the ground in "+label)
			poses[hash(frame.get_data())] = true
	check(poses.size()==Plumage.PALETTES.size()*Plumage.COUNT,"distinct regional poses")
	if not failures: print("PASS: %d bird poses, sprite margins and ground contact"%poses.size())
	quit(failures)
