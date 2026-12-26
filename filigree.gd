extends Node2D
const INLAYS=preload("res://art/filigree.png")
var a
var frames:Array[Rect2]=[]
var dest:Array[Rect2]=[]

func bind(world):
	a=world
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/filigree.json"))
	z_index=-3
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for g in info:
		var size=Vector2(g[2],g[3])
		frames.append(Rect2(Vector2(g[0],g[1]),size))
		dest.append(Rect2(Vector2(g[4],g[5]),size))
		assert(dest[-1].get_center()==(a.centers+a.aeries)[dest.size()-1])
	material=ShaderMaterial.new()
	material.shader=preload("res://filigree.gdshader")

func _draw():
	if not a:return
	var view=Rect2(-a.position,a.bounds)
	var live=false
	for i in dest.size():
		if not view.intersects(dest[i]):continue
		var awake=a.cleared[i] if i<a.WORLD.FIRST_AERIE else a.rescued[i-a.WORLD.FIRST_AERIE]
		if not awake:continue
		if not live:
			live=true
			material.set_shader_parameter("tide",Vector2(fposmod(a.time*.27,1.),sin(a.time*2.9)))
			material.set_shader_parameter("gain",.55 if a.soft_light else .86)
		var hue=a.HUES[i] if i<a.WORLD.FIRST_AERIE else a.companions.HUES[i-a.WORLD.FIRST_AERIE]
		var u=clampf((a.rites.since(i)-.12)/1.69,.0,1.)
		draw_texture_rect_region(INLAYS,dest[i],frames[i],Color(hue,u))
