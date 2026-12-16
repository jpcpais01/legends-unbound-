extends RefCounted

# Tag a surface with only the actors already behind it in painter order.
# Untagged scenery bypasses the fade, even when it is close to the hero.
const LIMIT = 8
const REST = Vector2(66.,89.)
const BATTLE = Vector2(114.,116.)
const HEIGHT = [42.,34.,46.,70.]
const RADII = [87.,92.,98.,134.]
var fighters = PackedVector4Array()
var used = 0
var combat_bounds: Rect2
var region: Rect2
var layers = 0

func install(a):
	fighters.resize(LIMIT)
	a.add_child(a.stage3d)

func begin(a):
	used = 0
	layers = 0
	var center = a.hero+Vector2(0.,a.wading.depth-46.)
	var radii = REST.lerp(BATTLE,smoothstep(0.,1.,a.combat_view))
	region = Rect2(center-radii,radii*2.)
	a.material.set_shader_parameter("hero_window",Vector4(center.x,center.y,1./radii.x,1./radii.y))

func fighter(m):
	if used>=LIMIT or m.hp<=0 or m.exposure<=0.: return
	# Follow the rendered point, including airborne enemies and recoil.
	var center = m.draw_point-Vector2(0.,HEIGHT[m.k])
	var r = RADII[m.k]
	fighters[used] = Vector4(center.x,center.y,1./r,smoothstep(0.,1.,m.exposure))
	var bounds = Rect2(center-Vector2.ONE*r,Vector2.ONE*2.*r)
	combat_bounds = bounds if used==0 else combat_bounds.merge(bounds)
	used += 1

func tag(bounds: Rect2,front: bool) -> float:
	var count = used if used and bounds.intersects(combat_bounds) else 0
	var hero = front and bounds.intersects(region)
	if not hero and count==0: return 1.
	return (1.+count)/32. + (0. if hero else .5)

# Point details (axle hardware, lamp glare, dust) follow the same soft
# edge as the surface shader. Overlap takes the stronger fade only once.
func detail_alpha(point: Vector2,front: bool) -> float:
	var fade := 0.
	if front and region.has_point(point):
		var d := (point-region.get_center())*2./region.size
		fade = 1.-smoothstep(.16,1.,d.length_squared())
	for i in used:
		var m = fighters[i]
		var r2 = point.distance_squared_to(Vector2(m.x,m.y))*m.z*m.z
		fade = maxf(fade,m.w*(1.-smoothstep(.16,1.,r2)))
	return 1.-.88*fade

func finish(a):
	if used: a.material.set_shader_parameter("fighters",fighters)
