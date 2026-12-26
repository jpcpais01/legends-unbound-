extends RefCounted

# A pose consists of a few non-overlapping, tightly packed runs. The ink
# registration point stays at the feet across every angle and every page.
var pages: Array
var regions: Array = []
var keys: Array = []

func _init(atlases: Array,path: String):
	pages=atlases
	var sheet: Array=JSON.parse_string(FileAccess.get_file_as_string(path))
	for entry in sheet:
		var strips: Array=entry.pop_back()
		var group=[]
		for i in range(0,strips.size(),7):
			var size=Vector2(strips[i+2],strips[i+3])
			var dst=Rect2(Vector2(strips[i+4],strips[i+5]),size)
			var src=Rect2(Vector2(strips[i],strips[i+1]),size)
			group.append([int(strips[i+6]),dst,src])
		regions.append(group)
		keys.append(PackedInt32Array(entry))

func set_ink(node:Node2D):
	assert(pages.size()<=3 and not pages.is_empty())
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://swatches.gdshader")
	ink.set_shader_parameter("first_page",pages[0].get_size())
	ink.set_shader_parameter("second_page",pages[mini(1,pages.size()-1)].get_size())
	ink.set_shader_parameter("third_page",pages[-1].get_size())
	ink.set_shader_parameter("relief_page",preload("res://art/relief.png").get_size())
	ink.set_shader_parameter("fire_page",preload("res://art/embers.png").get_size())
	ink.set_shader_parameter("fire_ink",preload("res://art/fire_ink.png"))
	ink.set_shader_parameter("swatches",preload("res://art/swatches.png"))
	node.material=ink

func draw(a:Node2D,index:int,at:Vector2,color:Color,scale:float=1.):
	a.draw_set_transform(at.round(),.0,Vector2.ONE*scale)
	for strip in regions[index]:
		a.draw_texture_rect_region(pages[strip[0]],strip[1],strip[2],color)
	a.draw_set_transform(Vector2.ZERO)
