extends SceneTree

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func carvings(w,grove,items):
	var standards = {}
	var seen = {}
	var varied = true
	var aligned = true
	for item in items:
		if item.name not in ["rock","pillar","watchman"]: continue
		var point = Vector2i((w.inverse*item.p).round())
		if item.name=="pillar" and item.key in ["pillar0_2","pillar1_2"]:
			standards[point] = true
			continue
		if item.name=="watchman":
			aligned = aligned and item.eyes in grove.watch_faces and item.bounds.has_point(item.eyes)
		if not seen.has(item.key): seen[item.key] = []
		for p in seen[item.key]:
			if p.distance_to(item.p)<140.: varied = false
		seen[item.key].append(item.p)
	check(varied and aligned,"nearby stones have distinct silhouettes and guards keep their eye lights in region %d"%w.area)
	if w.area not in [0,1,w.PROLOGUE]: return
	var complete = true
	for span in w.data.bridges:
		var inset = -22 if w.area==w.PROLOGUE else 7
		var row = span[2]-(91 if w.area==w.PROLOGUE else 70)
		for x in [span[0]+inset,span[1]-inset]:
			if Vector2i(x,row) not in standards: complete = false
	check(complete,"bridge standards keep both pennants in region %d"%w.area)

func forest(w,grove):
	var scaled = true
	var planted = true
	var visible = true
	var count = 0
	for entry in w.data.props:
		if entry[0].rstrip("0123456789") not in ["oak","cypress","fir"]: continue
		var m = grove.trees[count]
		count += 1
		var growth = m.crown/entry[3]
		scaled = scaled and growth.x>=1.999 and growth.y>=2. and growth.x<=3. and growth.y<=3.
		planted = planted and m.key==entry[0] and m.p==w.PLANE*Vector2(entry[1],entry[2])
		var top = m.p-Vector2(0,m.height)
		var clip = Rect2(top-Vector2(3,3),Vector2(6,6))
		var sample = []
		grove.gather(w,sample,clip)
		visible = visible and m.height>=-2.*w.atlas[m.key][5]*entry[3] and m in sample
	check(count>0 and count==grove.trees.size() and scaled and planted,"%d enlarged trees retain their anchors in region %d"%[count,w.area])
	check(visible,"crown-only views include the tree mesh in region %d"%w.area)

func _initialize():
	var w = preload("res://exploration.gd").new()
	var grove = preload("res://grove.gd").new()
	for area in w.regions.size():
		w.begin(area,false)
		grove.load_region(w)
		forest(w,grove)
		var stage = grove.depth
		var all = []
		grove.gather(w,all,Rect2(-6000,-6000,12000,12000))
		stage.sort_visible(all)
		carvings(w,grove,all)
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
