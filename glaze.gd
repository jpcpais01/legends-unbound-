extends Node2D
# A few small pools, drawn from the actual luminous surfaces. This layer
# never reads the screen and uses one texture for the entire landscape.
const AURA = preload("res://art/lit.png")
var a
var lamps=[]

func bind(world):
	a=world
	z_index=1
	var add=CanvasItemMaterial.new()
	add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material=add
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var boxes=JSON.parse_string(FileAccess.get_file_as_string("res://art/lit.json"))
	for s in a.scenery:
		if not boxes.has(s.key):continue
		var b=boxes[s.key]
		var area=Rect2(b[0],b[1],b[2],b[3])
		var offset=Vector2(b[4],b[5])
		var size=area.size*s.s*5.
		if s.flip:
			offset.x=-offset.x-area.size.x*5.
			size.x=-size.x
		var frame=Rect2(s.p+offset*s.s,size)
		# A negative draw width flips within the same destination.
		var bounds=Rect2(frame.position,size.abs())
		lamps.append([s,frame,area,bounds])

func _draw():
	if not a:return
	var view=Rect2(-a.position,a.bounds)
	var soft=(.72 if a.soft_light else 1.)*(1.-.383*a.emphasis)
	for data in lamps:
		if not view.intersects(data[3]):continue
		var s=data[0]
		var frame:Rect2=data[1]
		var stem=s.get("growth")
		if stem:
			# Carry the soft halo along with the actual light-bearing cap.
			frame.position+=stem.bend((s.p.y-stem.peak.y)/s.size.y)
		var gain=.77+.082*sin(s.phase+a.time*2.35)
		if s.room<a.ISLES.size():gain+=a.illuminated[s.room]*.125
		# When looking through a large painting its buried source must
		# not flood the visible character in front of it with light.
		var c=1.-a.vows.crown.dusk*.71 if s.room==4 else 1.
		for lamp in s.lamps:
			var d=lamp[0].distance_to(a.hero-Vector2(0,55))
			c=minf(c,.24+.76*smoothstep(29.,92.,d))
		draw_texture_rect_region(AURA,frame,data[2],Color(1.,1.,1.,soft*c*gain))
