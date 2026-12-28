extends SceneTree
const WATCH=preload("res://watch.gd")

# The engraver asks the same rigs that appear in the Field Guide to sit
# for a portrait. Export transforms only. No GPU or readback required.
func _initialize():
	var stage=preload("res://specimen.gd").new()
	root.add_child(stage)
	for i in 10:
		stage.display(i,Color.WHITE)
		stage.set_phase([.463,.13,.062,.36,.25,.0,.087,.33,.15,.23][i])
		var rig=stage.skate if i==8 else stage.m.harness
		var rows=[]
		for row in rig.frames:rows.append([row.x,row.y,row.z,row.w])
		var watch=rig is WATCH
		var die=["watch" if watch else "fauna",rig.style,(199 if watch else 202)+rig.style,rows]
		print("IMPRESSION",JSON.stringify(die))
	stage.free()
	quit()
