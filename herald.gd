extends RefCounted

# A little sun swallow. The leading edge runs shoulder -> elbow -> wrist
# -> long primaries. The hand folds on recovery, lagging the upper arm.
const INK = Color("492638")
const UMBER = Color("99492c")
const GOLD = Color("ffb735")
const SILK = Color("ffe6a0")
const LIGHT = Color("ffffe6")
const SEAGLASS = Color("3ecbc2")
var retreat = 0.
var _empty_uv = PackedVector2Array()

func paint(a, at:Vector2, direction:Vector2, glow:float):
	if retreat>=.98: return
	var still = a.gear.reduced_motion
	var t:float = 0. if still else a.clock
	var fire = clampf(glow,0.,1.)
	# Four quick beats, then an open-winged glide and a gentle bank.
	var cycle = fposmod(t,1.58)
	var strength = smoothstep(.0,.13,cycle)*(1.-smoothstep(.85,1.08,cycle))
	var beat = cycle*TAU*4.
	var stroke = strength*sin(beat)
	var bank = .15*sin(3.1*t)+.07*sin(5.5*t)
	var rise = 55.+3.6*sin(t*4.)-1.6*stroke+5.*fire
	var f = Vector2(direction.x,direction.y/.78).normalized()
	if f==Vector2.ZERO: f = Vector2.RIGHT
	var forward = Vector2(f.x,.78*f.y)
	var side = Vector2(-f.y,.78*f.x)
	var spread = 1.-.2*absf(stroke)
	a.draw_set_transform(at+Vector2(3,1),0.,Vector2(1.,.51)*(1.-retreat))
	a.halo(Vector2.ZERO,Color("1e1634"),19.,.51)
	for s in [-1,1]:
		a.halo(Vector2(side.x,side.y*1.68)*10.*s*spread,Color("251839"),13.*spread,.25)
	a.draw_set_transform(at-Vector2(0,rise+retreat*75.),0.,Vector2.ONE*(1.-retreat))
	a.halo(Vector2.ZERO,Color("ffbb39"),41.+15.*fire,.32+.24*fire)
	a.halo(Vector2.ZERO,Color("2c1722"),32.,.74)
	# Sparks drop behind the two trailing streamers.
	for i in 7:
		var u = fposmod(.88*t+i*.38197,1.)
		var p = -forward*(12.+u*31.)+side*(4.+4.*u)*sin(i*11.+t*2.)+Vector2.DOWN*(13.*u*u)
		var pulse = sin(u*PI)*(.67+.33*sin(t*7.+i*5.))
		a.halo(p,GOLD,6.+4.*fire,.58*pulse)
		a.diamond(p,.72+pulse*1.08,Color(SILK,pulse))
		if pulse>.74:
			a.draw_line(p-Vector2(0,3),p+Vector2(0,3),Color(LIGHT,pulse),1.)
	_tail(a,forward,side,t,stroke)
	var near_side = 1. if side.y>0. else -1.
	_wing(a,forward,side*(-near_side),beat,strength,-near_side*bank,false)
	_body(a,forward,side)
	_wing(a,forward,side*near_side,beat,strength,near_side*bank,true)
	a.draw_set_transform(Vector2.ZERO)


func _tail(a,x:Vector2,y:Vector2,t:float,stroke:float):
	var sway = y*sin(4.4*t)*1.6+Vector2.DOWN*(1.4*stroke+sin(7.*t))
	for s in [-1,1]:
		var root = -x*4.+y*s*.75
		var knee = -x*10.+y*s*2.7+sway*.4
		var end = -x*18.+y*s*(5.6+1.2*sin(4.*t))+sway
		var fork = PackedVector2Array([root,knee,end])
		a.draw_polyline(fork,INK,3.)
		a.draw_polyline(fork,GOLD,1.7)
		a.draw_line(knee,end,LIGHT,1.)
		a.draw_line(root,knee,SILK,1.5)


func _body(a,x:Vector2,y:Vector2):
	# A teardrop breast, a warm nape and a bright white brow.
	var head = x*6.+Vector2.UP*1.5
	var neck = x*2.
	var tail = -x*8.
	var n = Vector2(-x.y,x.x).normalized()
	a.draw_line(tail,neck,INK,5.)
	a.draw_line(tail,neck,GOLD,3.)
	a.draw_circle(Vector2.ZERO,4.7,INK)
	a.draw_circle(Vector2.ZERO,3.8,UMBER)
	a.draw_circle(Vector2.UP*.53,3.6,SILK)
	a.draw_line(-x*6.-n*.9,neck-n*.9,LIGHT,2.)
	a.draw_line(head,head+x*6.,INK,2.)
	a.draw_line(head,head+x*5.+Vector2.UP*.4,GOLD,1.)
	a.draw_circle(head,3.9,INK)
	a.draw_circle(head,3.12,GOLD)
	a.draw_circle(head+Vector2.UP*.5,2.7,LIGHT)
	a.draw_line(neck-n*2.,neck+n*2.,UMBER,2.2)
	a.draw_line(neck-n*2.,neck+n*2.,GOLD,1.)
	a.diamond(neck,1.7,SEAGLASS)
	if x.y>-.69:
		var eye = head+x*1.12+Vector2(y.x*signf(y.y)*.86,.24)
		a.draw_circle(eye,1.18,INK)


func _wing(a,x:Vector2,y:Vector2,beat:float,strength:float,bank:float,near_wing:bool):
	var arm = .17+bank+.91*strength*sin(beat)
	var wrist = .11+bank+1.12*strength*sin(beat-.42)
	var finger = .03+bank+1.32*strength*sin(beat-.85)
	var fold = maxf(0.,cos(beat))*strength
	var base = y*1.7+Vector2.UP
	var elbow = base+(y*cos(arm)+Vector2.UP*sin(arm))*5.2
	var joint = elbow+(y*cos(wrist)+Vector2.UP*sin(wrist))*7.-x*(2.5*fold)
	var axis = y*cos(finger)+Vector2.UP*sin(finger)
	var tip = joint+axis*13.8-x*(10.+3.*fold)
	var front = PackedVector2Array([base+x*2.3,elbow+x*2.,joint+x*3.,joint+axis*5.+x*.25,tip])
	var back = PackedVector2Array([base-x*4.,elbow-x*4.8,joint-x*3.,joint+axis*5.-x*5.4,tip])
	var lit = LIGHT if near_wing else SILK
	# Quads stay drawable even while seen edge-on during a wingbeat.
	a.draw_polyline(front,INK,3.2)
	a.draw_polyline(back,INK,3.)
	for j in 4:
		var fills = PackedVector2Array([front[j],front[j+1],back[j+1],back[j]])
		a.draw_primitive(fills,PackedColorArray([lit,lit,GOLD,GOLD]),_empty_uv,null)
		var root = front[j].lerp(back[j],.46)
		var end = front[j+1].lerp(back[j+1],.46)
		a.draw_line(root,end,lit,1.75)
		if j<3:
			a.draw_line(root,back[j+1],UMBER,1.)
			a.draw_line(root,back[j+1].lerp(back[j],.21),SILK,1.)
	a.draw_line(front[1],front[2],LIGHT,1.)
	a.draw_line(front[2],front[3],LIGHT,1.)
	a.draw_line(front[3],front[4],LIGHT,1.)
