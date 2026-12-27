extends SceneTree

# The real pose builder runs here, not a separately authored test pose.
# Match the ink and the floor projection across live motion and contact.
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	var size=0
	var pigments=["beasts","omens","guides","iona","oryn","zephyr","fletching","lumen","regrowth","canticle","squall","dispatch","visitors","waltz","firebird"]
	for key in pigments:
		var page=load("res://art/"+key+".png").get_image()
		var index=preload("res://frame_index.gd")
		if key in index.CAST:
			var source=index.cast_page(key)
			assert(source==index.cast_page(key))
			assert(source.get_image().get_data()==page.get_data())
		assert(page.get_format()==Image.FORMAT_L8, key+" should stay one byte per pixel on import")
		size+=page.get_width()*page.get_height()
	assert(preload("res://art/pigment.png").get_size()==Vector2(256,pigments.size()))
	print("Indexed character pages ",size," bytes before the shared ink table.")
	var anatomy=load("res://beasts.gd").new()
	var shadows=load("res://shadows.gd").new()
	var book=Rect2(Vector2.ZERO,anatomy.ATLAS.get_size())
	var plate=Rect2(Vector2.ZERO,Vector2(shadows.SIZE))
	var total=0
	var reach=0.
	var alignment=0.
	var hammer_error=0.
	var steel=0
	var count=0
	var samples=[]
	for cells in anatomy.table.values():
		assert(cells.size()==16)
		for cel in cells:assert(book.encloses(cel[1]))
	for form in 9:
		var big=form in [2,3,4,5,6]
		for angle in 16:
			var ray=Vector2.from_angle(PI*angle/8.)*Vector2(1.,anatomy.FLOOR_RATIO)
			for pattern in ([0,1,2,3] if big else [4] if form==8 else [0]):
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
						assert(q[3].is_finite() and q[5].is_finite())
						assert(m.cast_box.grow(.002).encloses(q[5]*q[2][0]))
						count+=1
					if angle==5 and u==.26 and pattern in [0,4]:samples.append(m.duplicate(false))
					if form==6:assert(m.socket_height>74. and m.socket_height<181.)
					if form==4 and pattern==2 and u==.62:
						hammer_error=maxf(hammer_error,m.target.distance_to(m.mallet))
					if form in [6,8] and u>=.5 and u<=.73:
						var joints=anatomy.royal_probe(m,u,1.3)
						var grip=Vector2(joints[0].x,joints[0].y-joints[0].z)
						var tip=Vector2(joints[1].x,joints[1].y-joints[1].z)
						reach=maxf(reach,grip.distance_to(m.hilt))
						alignment=maxf(alignment,tip.distance_to(m.edge))
						var anchor=grip+(anatomy.SUN+Vector2.DOWN)*joints[0].z
						var end=tip+(anatomy.SUN+Vector2.DOWN)*joints[1].z
						var key="sword" if form==6 else "spear"
						var present=false
						for cell in m.paint:
							if cell[2] not in anatomy.table[key]:continue
							var line:Transform2D=cell[5]
							var length=136. if form==6 else 126.
							assert(line.origin.distance_to(anchor)<.001)
							assert((line*Vector2(0,-length)).distance_to(end)<2.2)
							steel+=1
							present=true
						assert(present)
					total+=1
	# Worst case for the actual map is smaller than this mixed party.
	# Slots are isolated even when the population changes every frame.
	assert(samples.size()==9)
	for party in [9,1,7,3,4,0,9]:
		shadows.count=0
		shadows.figures.clear()
		for i in party:shadows.mark(samples[i],1.)
		shadows.pack()
		assert(shadows.density>=.49,str(shadows.density))
		for i in party:
			var actor=samples[i]
			assert(plate.encloses(actor.stamp))
			for j in i:assert(not actor.stamp.intersects(samples[j].stamp))
			var world=actor.shade
			world.position-=actor.p.round()
			assert(world.encloses(actor.cast_box))
	for king in [true,false]:
		for i in 200:
			var step=i*TAU/200.
			for pattern in [0,1,2,3]:
				var data=anatomy.armament(king,pattern,-1.,sin(step),-1.)
				assert(data[1].z>0.)
				data=anatomy.armament(king,pattern,i/200.,0.,-1.)
				assert(data[1].z>=-.001)
	print("Examined ",total," poses, ",count," live projected joints, grip error ",reach,", tip ",alignment,", hammer ",hammer_error)
	assert(steel>120 and reach<.1)
	# A weapon pointed squarely into the camera retains a foreshortened rim.
	assert(alignment<4.1)
	assert(hammer_error<1.)
	shadows.free()
	quit()
