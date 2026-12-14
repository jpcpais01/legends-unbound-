extends RefCounted

# Private to the loading thread until it returns. No live nodes, rendering
# commands or audio players are touched here. A direct Arena start (tests or
# the editor) can use the same preparation path without a title scene.
var frames
var world
var grove
var sources: Array[Rect2] = []
var offsets: Array[Vector2] = []
var pages = PackedByteArray()
var bank = {}
var landscape = Landscape.new()

# The river shader can refract up to 10 pixels beyond a strip's edge.
# Retain a gutter, but draw each row of ground exactly once.
class Landscape:
	const HEIGHT = 192
	const BORDER = 12
	var images = []
	var textures = []
	var regions = []
	var span: Vector2

	func decode():
		var image = Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/reach.png"))!=OK:
			return false
		span = image.get_size()
		for y in range(0,image.get_height(),HEIGHT):
			var top = maxi(0,y-BORDER)
			var bottom = mini(y+HEIGHT+BORDER,image.get_height())
			images.append(image.get_region(Rect2i(0,top,image.get_width(),bottom-top)))
			regions.append(Rect2(0,y-top,span.x,minf(HEIGHT,span.y-y)))
		return true

	func upload():
		textures.append(ImageTexture.create_from_image(images.pop_front()))

	func finish():
		while images: upload()

	func draw(node):
		for i in textures.size():
			var dest = Rect2(Vector2(0,i*HEIGHT)-span*.5,regions[i].size)
			node.draw_texture_rect_region(textures[i],dest,regions[i])

func prepare():
	frames = JSON.parse_string(FileAccess.get_file_as_string("res://art/frames.json"))
	if not frames or not frames.has("boxes"): return false
	var count = frames.boxes.size()
	sources.resize(count)
	offsets.resize(count)
	pages.resize(count)
	for i in count:
		var b = frames.boxes[i]
		pages[i] = int(b[6])
		sources[i] = Rect2(b[0],b[1],b[2],b[3])
		offsets[i] = Vector2(b[4],b[5])
	world = preload("res://exploration.gd").new()
	world.begin(0,false,true)
	grove = preload("res://grove.gd").new()
	grove.load_region(world)
	if not landscape.decode(): return false
	for file in ResourceLoader.list_directory("res://audio"):
		if not file.ends_with(".ogg"): continue
		var stream = ResourceLoader.load("res://audio/"+file)
		if not stream: return false
		bank[file.get_basename()] = stream
	return true
