extends RefCounted

# A sheet is local to the battlefield, the field guide or practice.
# Put the bodies and their shadows into non-overlapping rectangles.
# The same joint palette drives both instances in a single draw.
const FORGE=preload("res://forge.gd")
const LIGHT=preload("res://faience.gdshader")
const GLASS=preload("res://constellation.gdshader")
const SIZE=Vector2i(768,512)
const EDGE=Vector2(3,3)
var pages:Array=[]
var used:=0
var sheets:=0

class Print:
	var matrices:PackedVector4Array
	var offset:Vector2
	var scale:float
	var texture:Texture2D
	var crop:Rect2
	var draw_rect:Rect2
	var page:int
	var local:=false
	func region()->Rect2:
		return Rect2(Vector2.ZERO,crop.size) if local else crop
	func reach(rect:Rect2,gain:float):
		scale=gain
		var start=(rect.position*gain).floor()-EDGE
		var extent=(rect.end*gain).ceil()+EDGE-start
		offset=-start
		draw_rect=Rect2(start/gain,extent/gain)
		crop=Rect2(Vector2.ZERO,extent)

class Sheet extends SubViewport:
	var actors:Array=[]
	var fins:MultiMeshInstance3D
	var count:=0
	var row:=Vector2.ZERO
	var bottom:=.0
	func _init():
		gui_disable_input=true
		handle_input_locally=false
		own_world_3d=true
		transparent_bg=true
		render_target_update_mode=SubViewport.UPDATE_DISABLED
		render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
		size=SIZE
		var camera:=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=800.
		camera.near=.1
		camera.far=1400.
		camera.position.z=700.
		add_child(camera)

	func open():
		if fins:fins.visible=false
		for k in count:actors[k].visible=false
		count=0
		row=Vector2.ZERO
		bottom=.0

	func offer(body:Print,cast:Print)->bool:
		var at:=row
		var height:=bottom
		for view in [body,cast]:
			if view.crop.size.x>SIZE.x:return false
			if at.x+view.crop.size.x>SIZE.x:at=Vector2(.0,height)
			if at.y+view.crop.size.y>SIZE.y:return false
			view.crop.position=at
			height=maxf(height,at.y+view.crop.size.y)
			at.x+=view.crop.size.x
		row=at
		bottom=height
		return true

	func pair(shader:Shader)->MultiMeshInstance3D:
		var prop:=MultiMeshInstance3D.new()
		prop.multimesh=MultiMesh.new()
		prop.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		prop.multimesh.instance_count=2
		for i in 2:prop.multimesh.set_instance_transform(i,Transform3D.IDENTITY)
		prop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prop.custom_aabb=AABB(Vector3(-400,-400,-400),Vector3(800,800,800))
		var brush:=ShaderMaterial.new()
		brush.shader=shader
		brush.set_shader_parameter("pixel",Vector2(2.,2.)/Vector2(SIZE))
		prop.material_override=brush
		add_child(prop)
		return prop

	func sail(actor)->ShaderMaterial:
		# The membrane folds in the same depth buffer as the bridle.
		# Only positions change, so the two poses (ink and cast) need
		# just one small vertex update with no per-frame mesh creation.
		if not fins:
			fins=pair(GLASS)
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=actor.vertices
			arrays[Mesh.ARRAY_TEX_UV]=actor.texture_uv
			arrays[Mesh.ARRAY_INDEX]=actor.indices
			var moving=ArrayMesh.new()
			moving.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
			fins.multimesh.mesh=moving
			fins.material_override.set_shader_parameter("constellation",actor.SKIN)
		else:
			fins.multimesh.mesh.surface_update_vertex_region(0,0,actor.vertices.to_byte_array())
		fins.visible=true
		return fins.material_override

	func mount(actor,geometry:Array):
		if count==actors.size():actors.append(pair(LIGHT))
		var hold:MultiMeshInstance3D=actors[count]
		hold.visible=true
		count+=1
		if hold.multimesh.mesh!=geometry[actor.style]:
			hold.multimesh.mesh=geometry[actor.style]
			hold.material_override.set_shader_parameter("reflecting",actor.style==actor.IONA)
		var material:ShaderMaterial=hold.material_override
		var body:Print=actor.stage
		var shade:Print=actor.shade
		body.texture=get_texture()
		shade.texture=body.texture
		material.set_shader_parameter("bones",actor.frames)

		var p:=body.crop.position+body.offset-Vector2(SIZE)*.5
		var q:=shade.crop.position+shade.offset-Vector2(SIZE)*.5
		compose(material,actor,body,shade,p,q)
		if actor.style==actor.ORYN:compose(sail(actor),actor,body,shade,p,q)
		render_target_update_mode=SubViewport.UPDATE_ONCE

	func compose(material:ShaderMaterial,actor,body:Print,shade:Print,p:Vector2,q:Vector2):
		material.set_shader_parameter("facing",actor.look)
		material.set_shader_parameter("loom",Vector3(actor.flash,actor.gleam,actor.stature))
		material.set_shader_parameter("visible",Vector3(p.x,p.y,body.scale))
		material.set_shader_parameter("sundial",Vector3(q.x,q.y,shade.scale))

func open():
	for n in sheets:pages[n].open()
	sheets=0
	used=0

func expose(owner:Node,actor,study:bool):
	var body:Print=actor.stage
	var cast:Print=actor.shade
	body.matrices=actor.frames
	cast.matrices=actor.frames
	var gain:float=actor.study_scale if study else maxf(.77,actor.scale)
	body.reach(actor.shape,gain)
	cast.reach(actor.shadow,gain if actor.style==actor.IONA else .435)
	# Large wings can span half the field. Reserve a fresh row for
	# their shadow when a side by side layout would run past the rim.
	var pair:=body.crop.size+cast.crop.size
	var widest=body.crop.size.max(cast.crop.size)
	var side=minf(SIZE.x/pair.x,SIZE.y/widest.y)
	var stacked=minf(SIZE.y/pair.y,SIZE.x/widest.x)
	if maxf(side,stacked)<1.:
		var ratio=maxf(side,stacked)*.984
		body.reach(actor.shape,gain*ratio)
		cast.reach(actor.shadow,cast.scale*ratio)
	for i in sheets+1:
		if i==pages.size():
			var page:=Sheet.new()
			owner.add_child(page)
			pages.append(page)
		var sheet:Sheet=pages[i]
		if not sheet.offer(body,cast):continue
		sheets=maxi(sheets,i+1)
		body.page=i
		cast.page=i
		# Keep the atlas layout shared with the desktop renderer. On
		# mobile a monster samples an isolated image with a local origin.
		body.local=false
		cast.local=false
		if FORGE.mobile() and actor.style<=actor.ORYN:
			if not actor.printed:actor.printed=preload("res://creature_print.gd").new()
			if actor.printed.render(actor,body,cast):
				body.local=true
				cast.local=true
				body.texture=actor.printed.image
				cast.texture=actor.printed.shadow
		if not body.local:sheet.mount(actor,FORGE.load_models(FORGE.FAUNA).mesh)
		used+=1
		return
	push_error("A creature did not fit on an empty plate")
