extends RefCounted

# Pure data, so the two large frame tables can be unpacked in a worker.
# Consume a warmed table just once. Direct scene loads and previews still
# work without the opening scene.
static var prepared:Dictionary={}

static func decode(path:String) -> Array:
	var sheet:Array=JSON.parse_string(FileAccess.get_file_as_string(path))
	var regions=[]
	var keys=[]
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
	return [regions,keys]

static func read(path:String) -> Array:
	if not prepared.has(path):return decode(path)
	var result=prepared[path]
	prepared.erase(path)
	return result
