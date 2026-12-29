extends SceneTree
# Bake independent, full-colour emergency frames from the live animation.
# Run on x86-64 Linux after tools/build_mobile.sh and project import.
const HERO=preload("res://hero.gd")
const PATH="res://art/traveller.folio"

func _initialize():
	run.call_deferred()

func run():
	if not ClassDB.class_exists(&"CourierRaster"):
		quit(1)
		return
	var steps=[0,20,40,45,49,54,59,64,68,73,77,82,87,92]
	for chain in 4:
		for phase in [0,15,19,24,37]:
			steps.append(HERO.FIGHT+HERO.STRIKE*chain+phase)
	for j in [0,4,8]:steps.append(HERO.EVADE+j)
	var f=FileAccess.open(PATH,FileAccess.WRITE)
	f.store_32(steps.size())
	f.store_buffer(PackedInt32Array(steps).to_byte_array())
	var index=f.get_position()
	var offsets=PackedInt32Array()
	offsets.resize(16*3*steps.size()+1)
	f.store_buffer(offsets.to_byte_array())
	var next=0
	for blade in 3:
		var rig=HERO.BOOK.new(HERO.INDEX.decode(blade))
		rig.setup(root,false,false)
		var stage=rig.stage
		stage.printed=true
		var hero=HERO.new(rig)
		hero.costume=blade
		var forge=stage.FORGE.load_models()
		var suit=stage.FORGE.load_models(stage.FORGE.RAIMENT).surfaces
		for heading in 16:
			var face=Vector2.from_angle(heading*PI/8.)
			hero.fabric.set_up=false
			for i in steps.size():
				var step=steps[i]
				rig.expose(face,step)
				var speed=.0 if i<2 or i>=14 else (110. if i<8 else 275.)
				var phase=-1. if i<14 or i>=34 else float((step-HERO.FIGHT)%HERO.STRIKE)/50.
				for tick in 3:hero.stream(.026,Vector2.ZERO,face,face*speed,phase,.0,clampi((step-HERO.FIGHT)/HERO.STRIKE,0,3),step)
				var pose=PackedFloat32Array([stage.size.x,stage.size.y,stage.offset.x,stage.offset.y,1.,stage.last_heading.x,stage.last_heading.y,stage.lens.x,stage.lens.y,.0,-1.,1.,0.,0.,0.,blade,stage.pin.x,stage.pin.y,stage.pin.z]).to_byte_array()
				pose.append_array(stage.matrices.to_byte_array())
				var buf=ClassDB.class_call_static(&"CourierRaster",&"paint",pose,forge.surfaces[blade],suit[0],suit[blade+1],stage.hem,forge.thread)
				assert(buf.size()==(324+328)*352*4)
				var image=Image.create_from_data(328,352,false,Image.FORMAT_RGBA8,buf.slice(324*352*4))
				var rect=image.get_used_rect()
				assert(rect.size.y>40)
				offsets[next]=f.get_position()
				next+=1
				f.store_buffer(PackedInt32Array([rect.position.x,rect.position.y,rect.size.x,rect.size.y]).to_byte_array())
				f.store_buffer(image.get_region(rect).get_data().compress(FileAccess.COMPRESSION_ZSTD))
		print("Baked ",next," poses, ",f.get_position()," bytes")
		stage.queue_free()
	offsets[next]=f.get_position()
	f.seek(index)
	f.store_buffer(offsets.to_byte_array())
	f.close()
	quit()
