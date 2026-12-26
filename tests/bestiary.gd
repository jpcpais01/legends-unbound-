extends SceneTree

# The real pose builder runs here, not a separately authored test pose.
# Every painted surface and every baked shadow must address its own atlas.
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	var size=0
	var pigments=["beasts","omens","guides","iona","oryn","zephyr","fletching","lumen","regrowth","canticle","squall"]
	for key in pigments:
		var page=load("res://art/"+key+".png").get_image()
		assert(page.get_format()==Image.FORMAT_L8, key+" should stay one byte per pixel on import")
		size+=page.get_width()*page.get_height()
	assert(preload("res://art/pigment.png").get_size()==Vector2(256,pigments.size()))
	print("Indexed character pages ",size," bytes before the shared ink table.")
	var anatomy=load("res://beasts.gd").new()
	var shadows=load("res://shadows.gd").new()
	var book=Rect2(Vector2.ZERO,anatomy.ATLAS.get_size())
	var plate=Rect2(Vector2.ZERO,shadows.CASTS.get_size())
	var total=0
	var reach=0.
	var alignment=0.
	var hammer_error=0.
	var count=9*16*shadows.stride+4*16*shadows.clips[2]
	assert(count==shadows.areas.size())
	assert(shadows.clips[3]==2 and shadows.rest_marks.size()==2)
	assert(shadows.spans[3]+shadows.clips[3]==shadows.stride)
	for rect in shadows.areas:assert(plate.encloses(rect))
	for cells in anatomy.table.values():
		assert(cells.size()==16)
		for cel in cells:assert(book.encloses(cel[1]))
	for form in 9:
		var big=form in [2,3,4,5,6]
		for angle in 16:
			var ray=Vector2.from_angle(PI*angle/8.)*Vector2(1.,anatomy.FLOOR_RATIO)
			var end_of_rest=(form*16+angle)*shadows.stride+shadows.spans[3]+shadows.clips[3]
			assert(end_of_rest<=9*16*shadows.stride)
			for pattern in ([0,1,2,3] if big else [4] if form==8 else [0]):
				var symbol=shadows.branch(form,angle,pattern)
				var start=symbol+shadows.spans[2]
				assert(start>=0 and start+shadows.clips[2]<=count)
				var m={"kind":form if form<2 else (2 if big else form-4),"dir":ray.normalized(),
					"p":Vector2.ZERO,"seed":.22,"hit":.0,"boss":big,"pattern":pattern,
					"room":form-2 if big else 0,"phase":-1.,"stride":.26,"speed":.0,"target":ray*108.}
				for u in [-1.,.04,.26,.45,.53,.58,.62,.67,.72,.81,.92]:
					m.phase=u
					anatomy.pose(m,1.3)
					assert(m.top>=44. and m.top<385.)
					assert(m.head_box.has_area())
					assert(-m.head_box.position.y<=m.top+.1)
					if form==6:
						assert(m.head_box.size.y>69.)
						assert(m.head_box.size.x>40.)
					assert(anatomy.frame==angle)
					assert(m.paint.size()>=4 and m.muzzle.is_finite())
					var z=-INF
					for q in m.paint:
						assert(q[0]>=z and book.encloses(q[2][1]))
						z=q[0]
						assert(q[3].is_finite())
					if form==4 and pattern==2 and u==.62:
						hammer_error=maxf(hammer_error,m.target.distance_to(m.mallet))
					if form in [6,8] and u>=.5 and u<=.73:
						var joints=anatomy.royal_probe(m,u,1.3)
						var grip=Vector2(joints[0].x,joints[0].y-joints[0].z)
						var tip=Vector2(joints[1].x,joints[1].y-joints[1].z)
						reach=maxf(reach,grip.distance_to(m.hilt))
						alignment=maxf(alignment,tip.distance_to(m.edge))
					total+=1
	for king in [true,false]:
		for i in 200:
			var step=i*TAU/200.
			for pattern in [0,1,2,3]:
				var data=anatomy.armament(king,pattern,-1.,sin(step),-1.)
				assert(data[1].z>0.)
				data=anatomy.armament(king,pattern,i/200.,0.,-1.)
				assert(data[1].z>=-.001)
	print("Examined ",total," poses, ",count," shadow samples, grip error ",reach,", tip ",alignment,", hammer ",hammer_error)
	assert(reach<.1)
	# A weapon pointed squarely into the camera retains a foreshortened rim.
	assert(alignment<4.1)
	assert(hammer_error<1.)
	shadows.free()
	quit()
