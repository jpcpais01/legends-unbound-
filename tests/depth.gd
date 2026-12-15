extends SceneTree

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	var w = preload("res://exploration.gd").new()
	var grove = preload("res://grove.gd").new()
	for area in w.regions.size():
		w.begin(area,false)
		grove.load_region(w)
		var stage = grove.depth
		var all = []
		grove.gather(w,all,Rect2(-6000,-6000,12000,12000))
		stage.sort_visible(all)
		check(all.size()==w.data.props.size()+w.data.bridges.size()*2,"all props and both rails in region %d"%area)
		var architectural = all.filter(func(m):return m.has("foot"))
		var valid = true
		var samples = 0
		var ties = 0
		for i in architectural.size():
			var m = architectural[i]
			for j in i:
				var previous = architectural[j]
				var lo = maxf(m.west,previous.west)
				var hi = minf(m.east,previous.east)
				if hi<=lo: continue
				for amount in [.05,.5,.95]:
					var x = lerpf(lo,hi,amount)
					if stage.section(previous,x)>stage.section(m,x)+.01:
						printerr("Overlap ",m.key," ",previous.key)
						valid = false
					ties += 1
			# Check the actual front and rear edges independently of the
			# renderer's depth function, including both ends of diagonal walls.
			for n in range(-9,10):
				var at = m.p+w.EAST*(m.foot.x*n*.1)
				var front = at+w.SOUTH*(m.foot.z+1.)
				var back = at+w.SOUTH*(m.foot.y-1.)
				if stage.point(front)<=m.paint_y or stage.point(back)>=m.paint_y:
					printerr("Incorrect edge ",m.key," at ",n," ",w.inverse*m.p)
					valid = false
				samples += 2
		check(valid,"%d face samples and %d overlaps in region %d"%[samples,ties,area])
		var stable = true
		for bridge in w.data.bridges:
			var width = bridge[1]-bridge[0]
			for i in range(12,int(width)-11,23):
				var foot = w.PLANE*Vector2(bridge[0]+i,bridge[2])
				var at = []
				grove.gather(w,at,Rect2(foot-Vector2(480,270),Vector2(960,540)))
				at.append({"p":foot,"k":-1})
				stage.sort_visible(at)
				var rails = at.filter(func(m): return m.k==-4 and m.name=="rail" and m.anchor.is_equal_approx(w.PLANE*Vector2(bridge[0],bridge[2])))
				if rails.size()!=2 or not rails[0].key.begins_with("far") or stage.point(foot)<=rails[0].paint_y or stage.point(foot)>=rails[1].paint_y: stable=false
		if area==w.MEADOW:
			check(grove.spans.is_empty() and not all.any(func(m): return m.name=="rail"),"no decks or rails left at the meadow fords")
		else:
			check(stable and not grove.spans.is_empty(),"walk between the rails of each bridge in region %d"%area)
		var gate = w.pass_at if area==w.MEADOW else w.data.exit
		var test = []
		for step in [12,6,0]:
			test.append({"k":-1,"p":gate+w.EAST*124+w.SOUTH*step})
		stage.sort_visible(test)
		check(test[0].p.y<test[1].p.y and test[1].p.y<test[2].p.y,"characters keep their order on the same step in region %d"%area)
		var ranks = {}
		for i in all.size(): ranks[all[i].order] = i
		var consistent = true
		for p in w.data.nodes:
			for extent in [Vector2(480,270),Vector2(640,270),Vector2(480,340)]:
				var visible = []
				grove.gather(w,visible,Rect2(p-extent,2.*extent))
				stage.sort_visible(visible)
				var last = -1
				for m in visible:
					if ranks[m.order]<=last: consistent=false
					last=ranks[m.order]
		check(consistent,"camera edges preserve scenery order in region %d"%area)
	quit(1 if failures else 0)
