extends SceneTree
const KIN=preload("res://kin.gd")
const POSE=preload("res://poses.gd")

# The real pose builder runs here, not a separately authored test pose.
# Match the ink and the floor projection across live motion and contact.
func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1":
		quit(1)
		return
	var size=0
	var pigments=["omens","zephyr","fletching","regrowth","canticle","squall","dispatch","waltz"]
	for key in pigments:
		var page=load("res://art/"+key+".png").get_image()
		assert(page.get_format()==Image.FORMAT_L8, key+" should stay one byte per pixel on import")
		size+=page.get_width()*page.get_height()
	assert(preload("res://art/pigment.png").get_size()==Vector2(256,pigments.size()))
	print("Indexed character pages ",size," bytes before the shared ink table.")
	var anatomy=load("res://beasts.gd").new()
	var shadows=load("res://shadows.gd").new()
	var owner=Node2D.new()
	root.add_child(owner)
	var plate=Rect2(Vector2.ZERO,Vector2(anatomy.flock.SIZE))
	var total=0
	var reach=0.
	var alignment=0.
	var hammer_error=0.
	var steel=0
	var count=0
	var samples=[]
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
					assert(m.harness.look.distance_to(Vector2.from_angle(PI*angle/8.))<.00001)
					assert(m.muzzle.is_finite())
					assert(m.harness.frames.size()==(144 if form in [0,1,2,3,5,7] else 69))
					for row in m.harness.frames:assert(row.is_finite())
					var box=m.harness.shadow
					assert(m.cast_box.grow(.003).encloses(Rect2(box.position*m.harness.scale,box.size*m.harness.scale)))
					var source=m.harness.FORGE.FAUNA if m.harness is KIN else m.harness.FORGE.WATCH
					var volumes=m.harness.FORGE.load_models(source).bounds[m.harness.style]
					var b=-1
					for q in range(0,volumes.size(),2):
						var region=volumes[q]
						var joint=int(volumes[q+1].w)
						if joint!=b:count+=1
						b=joint
						var f=m.harness.frames
						var local=Vector3(region.dot(f[b]),region.dot(f[b+1]),region.dot(f[b+2]))
						var xy=m.harness.xy(local)
						var exact=xy+Vector2(.48,1.31)*local.z*m.harness.scale
						assert(m.cast_box.grow(.003).has_point(exact))
						assert(m.harness.shape.grow(.003).has_point(xy/m.harness.scale))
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
						var rig=m.harness
						var handle=POSE.position(rig.frames,0)
						var forward=POSE.rotation(rig.frames,0)
						assert(POSE.rotation(rig.frames,30).is_equal_approx(forward))
						assert(POSE.position(rig.frames,30).distance_to(handle)<.001)
						var point=handle+forward.x*(136. if form==6 else 126.)
						assert((rig.xy(handle)+anatomy.SUN*handle.z*rig.scale+Vector2.DOWN*handle.z*rig.scale).distance_to(anchor)<.001)
						assert((rig.xy(point)+anatomy.SUN*point.z*rig.scale+Vector2.DOWN*point.z*rig.scale).distance_to(end)<.001)
						assert(rig.xy(point).distance_to(tip)<.001)
						steel+=1
					total+=1
	# Worst case for the actual map is smaller than this mixed party.
	# Slots are isolated even when the population changes every frame.
	assert(samples.size()==9)
	for party in [9,1,7,3,4,0,9]:
		shadows.armor.clear()
		anatomy.open()
		var occupied={}
		for i in party:
			var actor=samples[i]
			shadows.mark(actor,1.)
			anatomy.expose(owner,actor)
			var rig=actor.harness
			for view in [rig.stage,rig.shade]:
				assert(view.matrices==rig.frames)
				if rig is KIN:
					assert(plate.encloses(view.crop))
					if not view.page in occupied:occupied[view.page]=[]
					var neighbors=occupied[view.page]
					for region in neighbors:assert(not region.intersects(view.crop))
					neighbors.append(view.crop)
					var box=rig.shape if view==rig.stage else rig.shadow
					assert(view.draw_rect.encloses(box))
				else:assert(Rect2(Vector2.ZERO,Vector2(view.size)).encloses(view.crop))
		assert(shadows.armor.size()==party)
		assert(anatomy.flock.used+anatomy.sitting==party)
		assert(occupied.size()==anatomy.flock.sheets)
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
	assert(alignment<.001)
	assert(hammer_error<1.)
	owner.free()
	shadows.free()
	quit()
