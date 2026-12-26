extends RefCounted

# A pose consists of a few non-overlapping, tightly packed runs. The ink
# registration point stays at the feet across every angle and every page.
var pages: Array
var regions: Array = []
var keys: Array = []

func _init(atlases: Array,path: String):
	pages=atlases
	var data=preload("res://frame_index.gd").read(path)
	regions=data[0]
	keys=data[1]

func set_ink(node:Node2D):
	assert(pages.size()<=3 and not pages.is_empty())
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://swatches.gdshader")
	ink.set_shader_parameter("first_page",pages[0].get_size())
	ink.set_shader_parameter("second_page",pages[mini(1,pages.size()-1)].get_size())
	ink.set_shader_parameter("third_page",pages[-1].get_size())
	var creature:=preload("res://art/oryn.png").get_size()
	var fin:=preload("res://art/starfins.png").get_size()
	ink.set_shader_parameter("flight_pages",Vector4(creature.x,creature.y,fin.x,fin.y))
	ink.set_shader_parameter("spell_page",preload("res://art/spells.png").get_size())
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
