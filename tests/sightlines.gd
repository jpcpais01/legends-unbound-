extends "res://tests/tree_fade.gd"

# Compare the visible body at full scale, including the live helmet
# and cape. Run with a fresh save and a graphical 960x540 display.
const LANDMARKS = [[6],[],[2,3,5,6,11],[3,7,9],[4,5],[1,4,14]]

func inspect(a,point,caption):
	a.world.guide(point)
	var visible = await sample(a,point,0.,"%d-%s"%[a.area,caption])
	check(visible>900,"%s in region %d shows the hero (%d pixels)"%[caption,a.area,visible])

func run():
	if FileAccess.file_exists("user://relics.cfg") or root.size!=Vector2i(960,540):
		quit(2)
		return
	var a = Probe.new()
	root.add_child(a)
	a.set_process(false)
	a.sound.set_process(false)
	for region in a.world.regions.size():
		a.area = region
		a.reset()
		a.clock = 11.
		a.arrival = 0.
		await inspect(a,a.world.START,"Arrival")
		for index in LANDMARKS[region]:
			await inspect(a,a.world.data.nodes[index],a.world.data.names[index])
		if region==a.world.RILL:
			# Include a known obstruction as well as open landmarks.
			var oak = a.world.PLANE*Vector2(505,1521)
			await inspect(a,oak-Vector2(0,109),"Behind the Rain oak")
	a.queue_free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
