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

func draw(a:Node2D,index:int,at:Vector2,color:Color):
	a.draw_set_transform(at.round())
	for strip in regions[index]:
		a.draw_texture_rect_region(pages[strip[0]],strip[1],strip[2],color)
	a.draw_set_transform(Vector2.ZERO)

func shadow(a:Node2D,index:int,at:Vector2,strength:float):
	var col:=Color(.03,.022,.087,strength)
	a.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-.48,-.31),at.round()))
	for strip in regions[index]:
		a.draw_texture_rect_region(pages[strip[0]],strip[1],strip[2],col)
	a.draw_set_transform(Vector2.ZERO)
