extends RefCounted

# A little wind rises at different times along the roads. Near a tree its
# first stir lifts loose leaves. At night, fireflies shelter at the roots.
const RUSSET = [Color("bb5e30"), Color("efab41"), Color("c32f22"), Color("8f472a")]
const PETALS = [Color("ee735e"), Color("fdb98d"), Color("ac3634"), Color("f1d0ae")]
const BLOSSOM = [Color("ffb0ac"), Color("fff7ec"), Color("ffcce2"), Color("fa8f9e")]
const EMBER = Color("c8ff90")
const INK = Color("2a1c30")

# Resting leaves collect in uneven pockets just beyond the roots. Keep
# the outlines, folds and lit edges together so a whole tree takes three
# strokes per frame. A landing over water belongs to litter.gd instead.
static func settle(world,tree,palette,count):
	var dice = RandomNumberGenerator.new()
	dice.seed = hash(tree.p)
	var shade = PackedVector2Array()
	var blades = PackedVector2Array()
	var folds = PackedVector2Array()
	var tones = PackedColorArray()
	var edges = PackedColorArray()
	var center = tree.p
	for i in count:
		if i%3==0:
			var radial = Vector2.from_angle(dice.randf_range(-.5,3.8))*Vector2(1.,.61)
			center = tree.p+radial*dice.randf_range(92.,149.)*tree.scale
		var p = (center+Vector2(dice.randf_range(-17.,22.),dice.randf_range(-9.,11.))).round()
		if not world.walkable(p) or world.wet(p): continue
		var vein = Vector2.from_angle(dice.randf_range(-1.,1.4))*dice.randf_range(2.,4.)
		vein.y *= .71
		var tone = palette[dice.randi_range(0,3)]
		shade.append(p-vein+Vector2.DOWN)
		shade.append(p+vein+Vector2.DOWN)
		blades.append(p-vein*.76)
		blades.append(p+vein)
		folds.append(p-vein*.36+Vector2.UP)
		folds.append(p+vein*.69)
		tones.append(Color(tone,.85))
		edges.append(Color(tone.lightened(.39),.72))
	tree.leaves = {"shade":shade,"blades":blades,"folds":folds,"tones":tones,"edges":edges}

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
		if not "leaves" in tree: settle(a.world,tree,palette,12 if city or orchard else 6)
		var leaves = tree.leaves
		if not leaves.blades.is_empty():
			a.draw_multiline(leaves.shade,Color(INK,.45),3.)
			a.draw_multiline_colors(leaves.blades,leaves.tones,2.)
			a.draw_multiline_colors(leaves.folds,leaves.edges,1.)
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
