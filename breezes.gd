extends RefCounted

# A little wind rises at different times along the roads. Near a tree its
# first stir lifts loose leaves. At night, fireflies shelter at the roots.
const RUSSET = [Color("bb5e30"), Color("efab41"), Color("c32f22"), Color("8f472a")]
const PETALS = [Color("ee735e"), Color("fdb98d"), Color("ac3634"), Color("f1d0ae")]
const BLOSSOM = [Color("ffb0ac"), Color("fff7ec"), Color("ffcce2"), Color("fa8f9e")]
const EMBER = Color("c8ff90")
const INK = Color("2a1c30")

static func clearing(a,view):
	if not a.gear.detail or a.gear.reduced_motion or a.area==a.world.MEADOW: return
	var night = a.area==1
	var city = a.area==a.world.CITY
	var zone = view.grow(276.)
	var frame = view.grow(12.)
	for tree in a.grove.trees:
		if tree.name!="oak" or not zone.has_point(tree.p): continue
		var seed = hash(tree.p)
		var time = a.clock+float(seed%135)*.51
		if night:
			if seed%3!=0: fireflies(a,tree,time,seed)
			continue
		# Short drifts collect against the lee side of the tree surround.
		var orchard = a.area==a.world.RILL and int(tree.key.right(1))<5
		var palette = BLOSSOM if orchard else RUSSET
		var scatter = 12 if city or orchard else 6
		for i in scatter:
			var f = float((seed+i*2473)%101)
			var pos = tree.p+Vector2(1.,.72)*Vector2.from_angle(.94+f*.039)*(77.+f*.68)*tree.scale
			if not frame.has_point(pos): continue
			var axis = Vector2.from_angle(f)*(.57+.004*f)
			var shade = palette[(i+seed)%4]
			a.draw_line(pos-axis*4.+Vector2.DOWN,pos+axis*4.+Vector2.DOWN,Color(INK,.5),2.6)
			a.draw_line(pos-axis*3.,pos+axis*4.,Color(shade,.87),2.)
			a.draw_line(pos,pos+axis*3.,Color(shade.lightened(.46),.75),1.)
		var period = 9.5+float(seed%7)*.81
		var span = fposmod(time,period)
		if span>5.6: continue
		for i in 6:
			var u = (span-.23*i)/4.3
			if u<0. or u>1.: continue
			var phase = i*43.2+tree.p.x*.36
			var curl = u*TAU+phase
			var pos = tree.p+Vector2(49.+u*222.+28.*cos(curl),sin(phase)*65.+u*76.+sin(curl)*21.)
			var lift = sin(u*PI)*(28.+17.*sin(curl*2.7))
			var tip = pos-Vector2(0,lift)
			if not frame.has_point(tip): continue
			var axis = Vector2.from_angle(curl*2.3)*3.9
			var color = PETALS[i%4] if city and i%2 else palette[i%4]
			var alpha = smoothstep(0.,.12,u)*(1.-smoothstep(.76,1.,u))
			a.draw_line(pos-axis+Vector2.ONE*lift*.38,pos+axis+Vector2.ONE*lift*.38,Color(INK,alpha*.29),1.8)
			a.draw_line(tip-axis,tip+axis,Color(color.darkened(.24),alpha),1.5+absf(sin(curl*4.))*2.)
			a.draw_line(tip-axis,tip+axis*.65,Color(color.lightened(.38),alpha),1.35)

static func fireflies(a,tree,time,seed):
	for i in 6:
		var t = time+float(seed%7)+i*1.77
		var pulse = smoothstep(.18,.96,sin(t*1.46+.76*cos(t*1.17)))
		if pulse<.01: continue
		var p = tree.p+Vector2(sin(t*.44)*116.+sin(t*2.4)*7.,sin(t*1.07)*44.-25.+6.*cos(t*3.1))
		var repel = p-a.hero
		var near = 1.-smoothstep(0.,132.,repel.length())
		p += (repel.normalized()*37.+Vector2.UP*29.)*near
		a.halo(p,EMBER,14.+6.*pulse,pulse*.32)
		a.draw_rect(Rect2(p.round(),Vector2(2,2)),Color(EMBER,pulse))
