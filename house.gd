extends Node2D
# A different bank of lancets for every court and aerie. Each frame
# on the atlas is an unobstructed mask, measured on the finished wall.
const STONE=preload("res://art/casements.png")
const EMBERS=Color("f99951")
const CREAM=Color("ffd998")
const TEMPER=[.36,.1,.79,.69,.19,.91,.31,.72,.24,.89,.53]
var a
var rows=[]
var open=[]
var view:=Rect2()

func bind(world):
	a=world
	z_index=-4
	material=ShaderMaterial.new()
	material.shader=preload("res://house.gdshader")
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/casements.json"))
	var places=a.centers+a.aeries
	for i in places.size():rows.append({"bounds":Rect2(),"panes":[]})
	for g in info:
		var frame=Rect2(g[0],g[1],g[2],g[3])
		var at=Rect2(g[4],g[5],g[2],g[3])
		var id=int(g[6])
		var row=rows[id]
		row.bounds=row.bounds.merge(at) if row.panes else at
		var seed=g[9]/255.
		var warmth=clampf(TEMPER[id]+(seed-.5)*.49,.0,1.)
		var p=at.get_center()
		var delay=.21+p.distance_to(places[id])*.0013+.41*seed
		var halo=CREAM.lerp(EMBERS,1.-warmth)
		var pin=Color(seed,1.,warmth,1.)
		row.panes.append({"frame":frame,"at":at,"pin":pin,"halo":halo,"c":pin,
			"p":p,"weight":g[7]*.01,"offset":delay,"width":maxf(at.size.x,at.size.y*.336)})

func gather():
	open.clear()
	view=Rect2(-a.position,a.bounds).grow(44.)
	var gain=(1.-.39*a.emphasis)*(.83 if a.soft_light else 1.)
	for i in rows.size():
		var restored=a.cleared[i] if i<a.WORLD.FIRST_AERIE else a.rescued[i-a.WORLD.FIRST_AERIE]
		if not restored or not view.intersects(rows[i].bounds):continue
		var age=a.rites.since(i)
		var warm=1. if i<3 and a.posted & (1<<i) else .83
		for pane in rows[i].panes:
			if not view.intersects(pane.at):continue
			var glow=smoothstep(.0,.81,age-pane.offset)
			if glow<.001:continue
			pane.c=Color(pane.pin.r,glow,pane.pin.b,glow*gain*warm*pane.weight)
			open.append(pane)

func bounce():
	for window in open:
		var power=window.c.a
		a.halo(window.p,window.halo,window.width*2.17,.264*power)

func _draw():
	if not open:return
	material.set_shader_parameter("evening",a.time)
	for pane in open:
		draw_texture_rect_region(STONE,pane.at,pane.frame,pane.c)
