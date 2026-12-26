extends SceneTree
# Ask the actual animation controller where each joint lies on the ground.
# The build helper then flattens the layers, so crossing feathers and fingers
# never darken each other's cast shadows. This script never runs in the game.
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not OS.get_environment("STARFALL_PAINT")=="1":
		printerr("Run tools/shadows.py.")
		quit(1)
		return
	var f=FileAccess.open(args[0],FileAccess.WRITE)
	var r=load("res://beasts.gd").new()
	r.projecting=true
	var forms=int(args[1])
	# Spend most of the attack samples around the impact and follow-through.
	var marks=[.0,.13,.256,.373,.459,.505,.547,.586,.62,.654,.689,.743,.809,.895,1.]
	var rests=[.236,.417]
	var slots=[4,8,marks.size(),rests.size()]
	var extra=[[2,1],[4,1],[6,1],[6,2]]
	extra=extra.filter(func(k):return k[0]<forms)
	f.store_line(JSON.stringify({"steps":slots,"marks":marks,"rests":rests,"extras":extra}))
	for series in (forms+extra.size()):
		var variant=series>=forms
		var id=extra[series-forms][0] if variant else series
		var pattern=extra[series-forms][1] if variant else (2 if id==4 else 0)
		var big=id in [2,3,4,5,6]
		for angle in 16:
			var a=angle*PI/8.
			var ray=Vector2(cos(a),sin(a)*.695)
			var dir=ray.normalized()
			for track in range(2 if variant else 0,3 if variant else 4):
				for i in slots[track]:
					var u=float(i)/slots[track]
					var m={"kind":id if id<2 else (2 if big else id-4),"dir":dir,"p":Vector2.ZERO,
						"seed":.0,"hit":.0,"boss":big,"pattern":pattern,
						"room":id-2 if big else 0,"phase":marks[i] if track==2 else -1.,
						"stride":u,"speed":float(track==1),"target":ray*108.}
					if track==3:m.fallen=rests[i]
					r.pose(m,u*TAU/2.83)
					# The alpha runs of each referenced part and its affine map
					# are sufficient. Keep this scratch file out of the APK.
					var out=PackedFloat32Array()
					for part in m.paint:
						var x:Transform2D=part[3]
						var box:Rect2=part[2][0]
						var src:Rect2=part[2][1]
						var start=x*box.position
						out.append_array(PackedFloat32Array([src.position.x,src.position.y,src.size.x,src.size.y,
							snappedf(x.x.x,.0001),snappedf(x.y.x,.0001),snappedf(start.x,.1),
							snappedf(x.x.y,.0001),snappedf(x.y.y,.0001),snappedf(start.y,.1)]))
					f.store_line(JSON.stringify(out))
	f.close()
	quit()
