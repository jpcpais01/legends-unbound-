extends RefCounted

# A 300 px square centered on the current hero tile, followed by two
# reductions and a single contour, all on the GPU. The game never reads
# pixels back or asks each individual tree face to reconstruct the pose.
var overlay: SubViewport
var contour: ShaderMaterial
var mask: SubViewport
var blocks: SubViewport
var result: SubViewport
var ink: ShaderMaterial
var count: ShaderMaterial
var canvas: Node2D
var layers = 0
var active = false
var region: Rect2
# The combatant list grows in painter order. Each surface receives
# only the prefix already behind it, even when it lies between fighters.
const LIMIT = 8
var fighters = PackedVector4Array()
var used = 0
var combat_bounds: Rect2

func target(parent,width):
	var view = SubViewport.new()
	view.size = Vector2i(width,width)
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(view)
	return view

func screen(view,shader):
	var rect = ColorRect.new()
	rect.size = view.size
	rect.material = ShaderMaterial.new()
	rect.material.shader = shader
	view.add_child(rect)
	return rect.material

func install(a):
	fighters.resize(LIMIT)
	# Child viewports render first. This also keeps the pose and its
	# coverage in sync during a fast turn or a weapon change.
	overlay = target(a,a.stage3d.TILE)
	result = target(overlay,4)
	blocks = target(result,20)
	mask = target(blocks,a.stage3d.TILE)
	mask.add_child(a.stage3d)
	canvas = Node2D.new()
	ink = ShaderMaterial.new()
	ink.shader = a.material.shader
	ink.set_shader_parameter("measuring",true)
	ink.set_shader_parameter("relief_sheet",a.RELIEF)
	ink.set_shader_parameter("south",a.world.SOUTH)
	canvas.material = ink
	mask.add_child(canvas)
	count = screen(blocks,preload("res://art/coverage_blocks.gdshader"))
	count.set_shader_parameter("hero_pose",a.stage3d.get_texture())
	count.set_shader_parameter("blockers",mask.get_texture())
	var final = screen(result,preload("res://art/coverage_total.gdshader"))
	final.set_shader_parameter("blocks",blocks.get_texture())
	contour = screen(overlay,preload("res://art/contour.gdshader"))
	contour.set_shader_parameter("coverage",result.get_texture())
	contour.set_shader_parameter("hero_pose",a.stage3d.get_texture())
	contour.set_shader_parameter("blockers",mask.get_texture())

func begin(a,eye):
	used = 0
	a.material.set_shader_parameter("combat_view",smoothstep(0.,1.,a.combat_view))
	layers = 0
	active = false
	var offset = a.stage3d.PIVOT-a.hero-Vector2.DOWN*a.wading.depth
	region = Rect2(-offset,Vector2.ONE*a.stage3d.TILE)
	canvas.position = offset
	RenderingServer.canvas_item_clear(canvas.get_canvas_item())
	ink.set_shader_parameter("origin",offset)
	ink.set_shader_parameter("eye",eye)
	ink.set_shader_parameter("time_of_day",a.clock)
	ink.set_shader_parameter("city",a.area==a.world.CITY)
	ink.set_shader_parameter("meadow",a.area==a.world.MEADOW)
	ink.set_shader_parameter("grove_sheet",a.HARVEST if a.area==a.world.MEADOW else a.GROVE)

func mesh(frame,shape,sheet):
	var rid = canvas.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(rid,frame)
	RenderingServer.canvas_item_add_mesh(rid,shape.get_rid(),Transform2D.IDENTITY,Color(1,1,1,.1*layers),sheet.get_rid())
	active = true

func panel(frame,sheet,rect,source,color):
	var rid = canvas.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(rid,frame)
	RenderingServer.canvas_item_add_texture_rect_region(rid,rect,sheet.get_rid(),source,Color(color,.1*layers))
	active = true

func fighter(m):
	if used>=LIMIT or m.hp<=0 or m.exposure<=0.: return
	var center = m.p-Vector2(0.,[42.,54.,54.,70.][m.k])
	var size = [.78,.81,.89,1.14][m.k]
	fighters[used] = Vector4(center.x,center.y,1./size,smoothstep(0.,1.,m.exposure))
	var bounds = Rect2(center-Vector2.ONE*126.*size,Vector2.ONE*252.*size)
	combat_bounds = bounds if used==0 else combat_bounds.merge(bounds)
	used += 1

func tag(bounds,front):
	var count = used if used and bounds.intersects(combat_bounds) else 0
	if not front and count==0: return 1.
	return (1.+count)/32. + (0. if front else .5)

# Separate details (axle hardware, lamp glare, floating dust) use
# ordinary opacity. Never multiply their brightness by a depth tag.
func detail_alpha(a,point,front):
	var fade = 0.
	if front and a.combat_view>0.:
		var delta = point-a.hero+Vector2(0.,42.-a.wading.depth)
		fade = smoothstep(0.,1.,a.combat_view)*(1.-smoothstep(55.,111.,(delta*Vector2(1.1,1.04)).length()))
	for i in used:
		var m = fighters[i]
		var d = (point-Vector2(m.x,m.y))*Vector2(1.05,1.)
		fade = maxf(fade,m.w*(1.-smoothstep(51.,109.,d.length()*m.z)))
	return 1.-.80*fade

func finish(a):
	if used: a.material.set_shader_parameter("fighters",fighters)
	if not active: return
	count.set_shader_parameter("tile",a.knight_tile.position)
	contour.set_shader_parameter("tile",a.knight_tile.position)
	contour.set_shader_parameter("combat_view",smoothstep(0.,1.,a.combat_view))
	for view in [mask,blocks,result,overlay]: view.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Draw once at the same pivot as cast_piece, before FX, labels and HUD.
	a.draw_set_transform(Vector2.ZERO)
	a.draw_texture(overlay.get_texture(),region.position)
