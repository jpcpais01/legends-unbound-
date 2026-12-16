extends RefCounted

# Local lights share a foot point and height with their drawn source.
# Leave spell slots free even in the middle of a procession.
const LIMIT = 12
const FIRE = Color("ff7326")
const HONEY = Color("ffb456")
const SKY = Color("68ddff")
enum { FIXED, BRAZIER, ALTAR, MIRROR, VOTIVE, GLASS, BEACON }
var lamps := PackedVector4Array()
var hues := PackedVector4Array()
var count:int = 0
var fixtures:Array[Dictionary] = []
var nearby:Array[Dictionary] = []
var candidates:Array[Dictionary] = []
var window = Rect2()
var last_view = Rect2()
var cutoff = 0.
var beacon_on = false
var weights := PackedFloat32Array()

func _init():
	lamps.resize(LIMIT)
	hues.resize(LIMIT)
	weights.resize(LIMIT)

func add(p:Vector2,radius:float,height:float,hue:Color,power:float,kind=FIXED,shrine=Vector2.ZERO):
	var reach = sqrt(radius*radius+height*height)
	# Conservative projected bounds include the emitter and the foot.
	var bounds = Rect2(p-Vector2(0.,height),Vector2(0.,height)).grow(reach+1.)
	fixtures.append({"p":p,"reach":reach,"lamp":Vector4(p.x,p.y,1./radius,height),
		"hue":hue,"power":power,"kind":kind,"shrine":shrine,"score":0.,"bounds":bounds})
	window = Rect2()

func build(a):
	count = 0
	fixtures.clear()
	candidates.clear()
	window = Rect2()
	nearby.clear()
	var w = a.world
	for prop in w.data.props:
		if prop[0].begins_with("grass"): continue
		var s = prop[3]
		var p = w.PLANE*Vector2(prop[1],prop[2])
		match prop[0]:
			"fire0","fire1":
				# Warmth at these feet is already in the terrain light map.
				add(p,140.*s,49.*s,FIRE,.19,BRAZIER)
			"lamp":
				add(p,154.*s,99.*s,HONEY,.28)
			"altar0","altar1":
				add(p+w.SOUTH*13.*s-Vector2(5,0),172.*s,112.*s,HONEY,.29,ALTAR,p)
			"mirror":
				add(p,178.*s,105.*s,SKY,.31,MIRROR,p)
				var side = -1 if p==w.data.shrines[1] else 1
				add(p+Vector2(49*side,30),70.,20.,FIRE,.25,VOTIVE,p)
			"cider0","cider1","cider2":
				# Light falls from the transom onto the step. The cottages
				# turn their entrances toward different sides of the lane.
				var jamb = -w.EAST if prop[0]=="cider0" else w.SOUTH
				add(p+jamb*(76.*s),113.*s,80.*s,HONEY,.28)
			"mill":
				# West-facing pair in tools/hamlet.py.
				for x in [-42,42]:
					add(p+(w.SOUTH*x-w.EAST*94.)*s,128.*s,86.*s,HONEY,.30)
			"minster","chapel":
				var large = prop[0]=="minster"
				for x in [-1,1]:
					add(p+w.EAST*x*(82. if large else 47.)*s,116.*s,(103. if large else 79.)*s,HONEY,.31)
			"lantern1":
				add(p+w.SOUTH*(-49.*s)+w.EAST*(-50.*s),104.*s,264.*s,SKY,.24)
			"lantern":
				add(p,142.*s,185.*s,SKY,.32)
			"priory":
				add(p,171.*s,178.*s,SKY,.3,GLASS)
				for x in [-50,50]:
					add(p+w.EAST*x*s,117.*s,85.*s,HONEY,.32)
			"beacon":
				# Fire bowl set one hundred plan units behind the facade.
				add(p-w.SOUTH*100.*s,213.*s,422.*s,FIRE,.56,BEACON)

static func brighter(left,right):
	return left.score>right.score

func select_fixtures(view:Rect2,beacon:bool):
	# A padded view keeps the candidate list stable through small pans.
	# Priority still uses the exact view, including subpixel movement.
	if view.size!=last_view.size or not window.encloses(view):
		window = view.grow(144.)
		candidates.clear()
		for f in fixtures:
			if window.intersects(f.bounds): candidates.append(f)
	elif view==last_view and beacon==beacon_on:
		return
	last_view = view
	beacon_on = beacon
	nearby.clear()
	var center := view.get_center()
	var half := view.size*.5
	for f in candidates:
		if f.kind==BEACON and not beacon: continue
		# Include both the projected emitter and its pool on the ground.
		var delta:Vector2 = f.p-center
		var h:float = f.lamp.w
		var gap := maxf(absf(delta.x)-half.x,maxf(-delta.y,delta.y-h)-half.y)
		var reach:float = f.reach
		if gap>=reach: continue
		# Continuous priority through the screen edges. The first light
		# outside the budget determines a soft cutoff for the last slots.
		f.score = (reach-gap)/reach
		nearby.append(f)
	cutoff = 0.
	if nearby.size()>LIMIT:
		nearby.sort_custom(brighter)
		cutoff = nearby[LIMIT].score

func gather(a,view:Rect2):
	var lit = a.world.lit
	select_fixtures(view,lit.size()>=2)
	# Flicker, color and shrine activation can change without a pan.
	count = mini(nearby.size(),LIMIT)
	for i in count:
		var f := nearby[i]
		var color:Color = f.hue
		var power:float = f.power
		match f.kind:
			ALTAR:
				if f.shrine in lit:
					color = SKY
					power = .53
			MIRROR:
				if f.shrine in lit:
					color = HONEY
					power = .54
			VOTIVE:
				if f.shrine in lit: power = .45
			GLASS:
				if not lit.is_empty():
					color = HONEY
					power = .41
		var fade = smoothstep(cutoff,cutoff+.21,f.score)
		if not a.gear.reduced_motion and f.kind in [BRAZIER,VOTIVE,BEACON]:
			var t = a.clock+f.p.x*.017
			fade *= 1.+.045*sin(t*7.)+.026*sin(t*13.7)
		lamps[i] = f.lamp
		hues[i] = Vector4(color.r,color.g,color.b,power*fade)
		# The baked fire still casts its full shadow.
		weights[i] = fade*(1.18 if f.kind==BRAZIER else power*1.65/(1.+f.lamp.w*f.lamp.z))

func influence(feet:Vector2)->Vector3:
	var cast := Vector2.ZERO
	var weight := 0.
	for i in count:
		var lamp:Vector4 = lamps[i]
		var offset := feet-Vector2(lamp.x,lamp.y)
		var distance_sq := offset.x*offset.x+offset.y*offset.y*2.1025
		if distance_sq*lamp.z*lamp.z>=1.: continue
		var dist := sqrt(distance_sq)
		var strength:float = weights[i]*(1.-smoothstep(.18,1.,dist*lamp.z))
		cast += offset/maxf(maxf(40.,lamp.w*.75),dist)*strength
		weight += strength
	return Vector3(cast.x,cast.y,weight)

# A light has finite support. Intersect one column and one row mask in
# the shaders to skip lights outside that support. Bits 0..3 are spells,
# 4..15 fixtures. The two projections include both feet and raised faces.
const COLS = 16
const ROWS = 12
var bins := PackedInt32Array()
var grid := Vector4.ZERO

func bin_source(lamp: Vector4, bit: int, squash: float):
	var r := 1. / lamp.z
	var ground := sqrt(r*r + lamp.w*lamp.w)
	var raised := lamp.y - lamp.w
	var top := minf(raised-r/.91, lamp.y-ground/squash)
	var bottom := maxf(raised+r/.91, lamp.y+ground/squash)
	# Guard rounding at tile seams. Collapse overhangs into the edge
	# bins so samples just outside the viewport stay conservative too.
	var left := clampi(floori((lamp.x-ground-2.-grid.x)*grid.z),0,COLS-1)
	var right := clampi(floori((lamp.x+ground+2.-grid.x)*grid.z),0,COLS-1)
	var first := clampi(floori((top-2.-grid.y)*grid.w),0,ROWS-1)
	var last := clampi(floori((bottom+2.-grid.y)*grid.w),0,ROWS-1)
	for x in range(left,right+1): bins[x] |= bit
	for y in range(first,last+1): bins[COLS+y] |= bit

func index_lights(view: Rect2, magic, actors: ShaderMaterial, ground: ShaderMaterial):
	if count+magic.count==0: return
	if bins.is_empty(): bins.resize(COLS+ROWS)
	bins.fill(0)
	grid = Vector4(view.position.x,view.position.y,COLS/maxf(1.,view.size.x),ROWS/maxf(1.,view.size.y))
	for i in magic.count: bin_source(magic.lamps[i],1<<i,1.55)
	for i in count: bin_source(lamps[i],1<<(i+4),1.43)
	for shader in [actors,ground]:
		shader.set_shader_parameter(&"light_grid",grid)
		shader.set_shader_parameter(&"light_bins",bins)
