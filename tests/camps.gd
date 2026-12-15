extends SceneTree
# Record the real opening, the undisturbed first pack, then a short approach.
func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(635)
	var home = load("res://Home.tscn").instantiate()
	root.add_child(home)
	while home.view==home.View.LOADING: await process_frame
	if home.view!=home.View.HOME:
		quit(1)
		return
	print("Home at ",Engine.get_process_frames())
	for i in 106: await process_frame
	home.activate(0)
	if home.view==home.View.MAPS: home.activate(home.map_choices().find(0))
	while home.view!=home.View.PLAY or home.fade>0.: await process_frame
	var a = home.arena
	print("Camp at ",Engine.get_process_frames())
	for i in 237: await process_frame
	a.stick = Vector2(.64,0.)
	for i in 36: await process_frame
	a.stick = Vector2.ZERO
	for i in 39: await process_frame
	print("End at ",Engine.get_process_frames())
	a.sound.suspend(true)
	a.sound.music.stop()
	a.sound.outgoing.stop()
	home.queue_free()
	for i in 12: await process_frame
	quit()
