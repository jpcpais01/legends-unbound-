extends SceneTree

# Compare the mobile image to the same pose rendered through the desktop
# viewport. Check both silhouette and material assignment under the scarf.
const HERO=preload("res://hero.gd")
var checked:=0
var worst:=0.

func _initialize():
	if not ClassDB.class_exists(&"CourierRaster") or DisplayServer.get_name()=="headless" or OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	run.call_deferred()

func run():
	var panel=Node2D.new()
	root.add_child(panel)
	for blade in 3:
		var rig=HERO.BOOK.new(HERO.INDEX.decode(blade))
		rig.setup(panel,false,false)
		var stage=rig.stage
		var hero=HERO.new(rig)
		stage.printed=true
		for coat in 6:
			hero.costume=coat
			for pose in [0,HERO.IDLE+8,HERO.FIGHT+10*HERO.SUB,HERO.EVADE+3]:
				var bearing=Vector2.from_angle(checked*TAU/16.)
				rig.expose(bearing,pose,.3,.2,pose+1,.4)
				hero.stream(.016,Vector2.ZERO,bearing,bearing*68.,.0,.0,0,pose)
				var mobile=stage.portrait()
				if not stage.printed or not stage.color_sheet or stage.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
					print("Unexpected render path ",checked," ",stage.printed," ",stage.render_target_update_mode)
					quit(1)
					return
				stage.render_target_update_mode=SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				var a=mobile.get_image().get_data().to_int32_array()
				var final=stage.color_sheet.get_image()
				if final.get_used_rect().size.y<54:
					quit(1)
					return
				var b=stage.get_texture().get_image().get_data().to_int32_array()
				stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
				var common=0
				var total=0
				var body=0
				for i in a.size():
					if not (a[i] or b[i]):continue
					total+=1
					if not (a[i] and b[i]):continue
					var part=(a[i]>>16)&255
					if part>=104 and part<224:body+=1
					if part>=224 and ((b[i]>>16)&255)>=224 or (a[i]&248)==(b[i]&248):common+=1
				var error=1.-float(common)/maxi(1,total)
				worst=maxf(error,worst)
				if body<840 or error>.025:
					print("Mismatch at ",[blade,coat,pose]," body ",body," agreement ",common,"/",total)
					quit(1)
					return
				checked+=1
		stage.queue_free()
	print(checked," mobile poses with all mantles and blades. Lowest material agreement ",100.*(1.-worst),"%")
	panel.queue_free()
	await create_timer(.14).timeout
	quit()
