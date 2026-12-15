extends RefCounted

# A few staggered leaves per crown. Calculate the current fall from the
# simulation clock, even for trees just entering the view. Only a brush
# with the knight's boots changes the path. No gameplay RNG or effects.
const World = preload("res://exploration.gd")
const SUN = preload("res://birds.gd").SUN_CAST
const TONES = [Color("c3b959"),Color("f49e3c"),Color("91ae78"),Color("7fb3be"),Color("e07859")]
const TINT = [Color.WHITE,Color("dfff82"),Color("8cffde"),Color("ff934b"),Color("e3ff80")]
const MIX = [0.,.56,.46,.78,.72]
var trees = []
var area = -1
var dice = RandomNumberGenerator.new()

func reset():
	trees.clear()
	area = -1

func _load(world):
	reset()
	area = world.area
	for entry in world.data.props:
		var key = entry[0]
		var oak = key.begins_with("oak")
		if not oak and key.rstrip("0123456789") not in ["fir","cypress"]: continue
		var p = World.PLANE*Vector2(entry[1],entry[2])
		# Same pivot and crown profiles as actors.gdshader.
		var profile = posmod(roundi(p.x*16.)*3+roundi(p.y*16.)*7,5) if oak else 0
		var color = TONES[int(key.right(1))%5] if oak else Color("98b869")
		var tree = {"root":p,"crown":World.tree_size(key,entry[3]),"width":world.atlas[key][2],
			"height":-world.atlas[key][5],"profile":profile,"oak":oak,
			"blossom":area==World.RILL and oak and int(key.right(1))<5,
			"tone":color.lerp(TINT[profile],MIX[profile]),"slots":[]}
		dice.seed = hash(p)
		for i in (3 if oak else 2):
			tree.slots.append({"period":dice.randf_range(9.,13.),"offset":dice.randf(),
				"id":dice.randi(),"cycle":-1})
		trees.append(tree)

func _release(tree,m,cycle):
	dice.seed = hash(Vector2i(m.id,cycle))
	m.cycle = cycle
	var side = dice.randf_range(-1.,1.)
	var x = tree.width*side*(.35 if tree.oak else .19)
	var h = tree.height*dice.randf_range(.62,.83)-absf(x)*.27
	match tree.profile:
		1:
			x *= .53
			h += 24.
		2: h -= absf(x)*.25+12.
		3:
			x += 17.
			h -= 54.
		4:
			x = x*.71-33.
			h += 18.
	# Pick a bough on the near side so the parent crown doesn't hide
	# the release. The prevailing breeze carries it across the path.
	var depth = dice.randf_range(9.,38.)
	m.start = tree.root+Vector2(x*tree.crown.x,depth)
	m.lift = h*tree.crown.y+depth
	m.phase = dice.randf_range(0.,TAU)
	m.rate = dice.randf_range(2.7,4.2)
	m.fall = clampf(m.lift/dice.randf_range(55.,82.),2.1,6.3)
	m.wind = Vector2(dice.randf_range(19.,34.),dice.randf_range(3.,16.))
	m.size = dice.randf_range(.86,1.14) if tree.oak else .78
	m.tone = tree.tone.lerp(Color("ffb64a"),dice.randf_range(0.,.23))
	m.petal = tree.blossom
	if m.petal:
		m.tone = Color("ffacbf").lerp(Color("fffbeb"),dice.randf())
		m.rate *= 1.24
		m.fall *= 1.31
	m.kick = -1.
	m.drift = -1.
	m.wet = false

func _pose(a,m,age):
	var t = minf(age,m.fall)
	var u = t/m.fall
	var beat = m.phase+t*m.rate
	var sway = sin(beat)-sin(m.phase)
	var flutter = sin(beat*2.)-sin(m.phase*2.)
	m.p = m.start+t*m.wind+Vector2(21.*sway+4.*flutter,6.*sway)
	m.h = m.lift*(1.-u)+6.*flutter*sin(PI*u) if age<m.fall else 0.
	var loose = 1.-smoothstep(m.fall-.37,m.fall,t)
	m.angle = m.phase+1.24*t+.77*sway*loose
	m.roll = lerpf(.68,cos(1.38*beat),loose)
	m.alpha = smoothstep(0.,.27,age)*(1.-smoothstep(m.period-1.6,m.period,age))
	if age<m.fall: return

	var rest = age-m.fall
	if m.drift<0.:
		# Only carry along the current while the water remains connected.
		m.drift = 0.
		m.wet = a.world.wet(m.p)
		while m.wet and m.drift<75. and a.world.wet(m.p+World.SOUTH*(m.drift+5.)):
			m.drift += 5.
	if m.wet:
		m.p += World.SOUTH*minf(13.*rest,m.drift)
		m.angle += .33*sin(rest*2.7)
		m.roll += .11*sin(rest*4.)
		return

	var away = m.p-a.hero
	if m.kick<0. and away.length_squared()<34.*34. and a.velocity.length_squared()>35.*35.:
		m.kick = age
		m.push = away.normalized()*29.+a.velocity.limit_length(210.)*.19
	if m.kick>=0.:
		var skip = clampf((age-m.kick)/.58,0.,1.)
		m.p += m.push*skip*(2.-skip)
		m.h = 76.*skip*(1.-skip)
		m.angle += skip*3.8
		m.roll *= cos(skip*TAU)

func gather(a,actors,view):
	if a.gear.reduced_motion: return
	if area!=a.area: _load(a.world)
	# A high leaf can enter from below while its ground shadow already
	# crosses the frame. Include the longest fall and downwind drift.
	var reach = view.grow_individual(830.,460.,460.,920.)
	var frame = view.grow(14.)
	for tree in trees:
		if not reach.has_point(tree.root): continue
		for m in tree.slots:
			var laps = a.clock/m.period+m.offset
			var cycle = floori(laps)
			if m.cycle!=cycle: _release(tree,m,cycle)
			var age = (laps-cycle)*m.period
			_pose(a,m,age)
			var shade = m.p+SUN*m.h
			if frame.has_point(shade):
				var contact = 1.-smoothstep(0.,138.,m.h)
				var ink = Color("180f27",m.alpha*(.10+.32*contact))
				a.draw_line(shade-Vector2(3,0),shade+Vector2(4,1),ink,2.4)
			if not frame.has_point(m.p-Vector2(0,m.h)): continue
			if m.wet and age-m.fall<.62:
				var spread = (age-m.fall)/.62
				a.draw_set_transform(m.p,0.,Vector2(1.,.47))
				a.draw_arc(Vector2.ZERO,3.+spread*12.,0.,TAU,16,Color("bcf4e3",.55*(1.-spread)),1.)
				a.draw_set_transform(Vector2.ZERO)
			m.k = -11
			actors.append(m)

# A folded blade. The narrow edge flashes briefly as it rolls over,
# then the darker reverse comes into view. Keep the stem one pixel.
func paint(a,m):
	var center = m.p-Vector2(0,m.h)
	var alpha = m.alpha*lerpf(.23,1.,smoothstep(18.,53.,center.distance_to(a.hero-Vector2(0,51))))
	var axis = Vector2.from_angle(m.angle)*m.size
	var across = axis.orthogonal()
	if m.petal:
		# Two cupped lobes turn on the same axis. They lie nearly flat
		# after landing, until lifted by the boot or taken by the current.
		var width = 1.+2.4*absf(m.roll)
		var base = center-axis*3.2
		for side in [-1,1]:
			var end = center+axis*2.7+across*(side*width*.55)
			var color = m.tone if side<0 else m.tone.darkened(.13)
			a.draw_line(base,end,Color("973652",alpha*.78),1.+width)
			a.draw_line(base+Vector2.UP,end+Vector2.UP,Color(color,alpha),width)
		return
	var tip = center+axis*5.
	var stem = center-axis*3.4
	var tone = m.tone.darkened(.24 if m.roll<0. else .03)
	var ink = Color(tone.darkened(.63),alpha)
	a.draw_line(stem-axis*2.+across,tip,ink,1.6)
	var edge = across*(.42+2.25*absf(m.roll))
	for s in [-1,1]:
		var color = Color(tone if s<0 else tone.darkened(.35),alpha)
		var bend = edge*s
		a.draw_primitive(PackedVector2Array([stem,center-1.8*axis+bend,center+axis+bend*.84,tip]),
			PackedColorArray([color]),PackedVector2Array())
	a.draw_line(stem,center+axis*2.6,Color(tone.lightened(.52),alpha),1.)
