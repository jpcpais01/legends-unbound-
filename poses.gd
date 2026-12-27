extends RefCounted

# A pose consists of a few non-overlapping, tightly packed runs. The ink
# registration point stays at the feet across every angle and every page.
var pages: Array
var regions: Array = []
var keys: Array = []
# An angular attack may span eleven 21px bands. Each band has at most
# one rectangle in the folio, even when it shares pixels with a neighbour.
const BAND=21
const ROWS=12
var clip:=PackedVector4Array()
var sheet:=PackedVector2Array()
var stamp:=-1
var orientation:=-1

func _init(atlases:Array,rects:Array,index:Array):
	pages=atlases
	regions=rects
	keys=index

func set_ink(node:Node2D):
	assert(pages.size()==16)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://swatches.gdshader")
	var beasts:=preload("res://art/beasts.png").get_size()
	var omens:=preload("res://art/omens.png").get_size()
	var guides:=preload("res://art/guides.png").get_size()
	var cantor:=preload("res://art/iona.png").get_size()
	ink.set_shader_parameter("fracture",preload("res://art/fracture.png"))
	ink.set_shader_parameter("facets",preload("res://art/facets.png"))
	ink.set_shader_parameter("incidence",preload("res://art/incidence.png"))
	ink.set_shader_parameter("ensemble_a",Vector4(beasts.x,beasts.y,omens.x,omens.y))
	ink.set_shader_parameter("ensemble_b",Vector4(guides.x,guides.y,cantor.x,cantor.y))
	ink.set_shader_parameter("pigment",preload("res://art/pigment.png"))
	var creature:=preload("res://art/oryn.png").get_size()
	var fin:=preload("res://art/starfins.png").get_size()
	ink.set_shader_parameter("fox_page",preload("res://frame_index.gd").cast_page("lumen").get_size())
	ink.set_shader_parameter("visitor_page",preload("res://frame_index.gd").cast_page("visitors").get_size())
	ink.set_shader_parameter("flight_pages",Vector4(creature.x,creature.y,fin.x,fin.y))
	ink.set_shader_parameter("spell_page",preload("res://art/spells.png").get_size())
	ink.set_shader_parameter("relief_page",preload("res://art/relief.png").get_size())
	ink.set_shader_parameter("fire_page",preload("res://art/embers.png").get_size())
	ink.set_shader_parameter("fire_ink",preload("res://art/fire_ink.png"))
	ink.set_shader_parameter("swatches",preload("res://art/swatches.png"))
	node.material=ink

# Point the foreground shader at the same live texels as the hand and
# helm. No copy of the framebuffer and no CPU readback from a texture.
func reveal(ink:ShaderMaterial,index:int):
	if stamp==index:return
	stamp=index
	var parts=regions[index]
	var top:float=parts[0][1].position.y
	if orientation!=parts[0][0]:
		orientation=parts[0][0]
		ink.set_shader_parameter("witness",pages[orientation])
	if clip.is_empty():
		clip.resize(ROWS)
		sheet.resize(ROWS)
	clip.fill(Vector4.ZERO)
	for part in parts:
		var b:Rect2=part[1]
		var first=floori((b.position.y-top)/BAND)
		var last=ceili((b.end.y-top)/BAND)
		for j in range(first,last):
			clip[j]=Vector4(b.position.x,b.position.y,b.end.x,b.end.y)
			sheet[j]=part[2].position-b.position
	ink.set_shader_parameter("first_band",top)
	ink.set_shader_parameter("clips",clip)
	ink.set_shader_parameter("origin",sheet)

func draw(a:Node2D,index:int,at:Vector2,color:Color,scale:float=1.):
	a.draw_set_transform(at.round(),.0,Vector2.ONE*scale)
	for strip in regions[index]:
		a.draw_texture_rect_region(pages[strip[0]],strip[1],strip[2],color)
	a.draw_set_transform(Vector2.ZERO)
