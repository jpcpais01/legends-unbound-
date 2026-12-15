extends RefCounted

# Sun swallow. Coordinates are in the bird's frame, with the bill pointing
# along x. The ground contracts to .78 in the distance, leaving .63 for lift.
const INK = Color("301932")
const BRONZE = Color("93402a")
const COPPER = Color("e2601e")
const GOLD = Color("ffb323")
const SILK = Color("ffe594")
const LIGHT = Color("ffffee")
const SEA = Color("08617a")
const FOAM = Color("61f5e1")
const UP = Vector2(0,-.63)
const GLINT_INTERVAL = .06
const MAX_GLINTS = 9
var _empty_uv = PackedVector2Array()
var retreat = 0.
var time = 0.
var beat = 0.
var power = 0.
var bank = 0.
var cruise = 0.
var wake = PackedVector3Array()
var wake_time = 0.

func advance(dt:float,speed:float,turn:float,still:bool,at:Vector2,heading:Vector2):
	if still:
		time = 0.
		beat = 0.
		power = 0.
		bank = 0.
		cruise = 0.
		wake.clear()
		wake_time = 0.
		return
	time += dt
	cruise = lerpf(cruise,smoothstep(30.,165.,speed),1.-exp(-dt*5.))
	bank = lerpf(bank,clampf(turn*.65,-.56,.56),1.-exp(-dt*8.))
	# Short, supple strokes into the sea breeze when waiting. Once the
	# knight sets off, let the swallow coast on the lift of each burst.
	beat += TAU*dt*(4.7+.23*sin(time*4.)-.48*cruise)
	var cycle = fposmod(beat/TAU,7.)
	var coast = smoothstep(3.75,4.7,cycle)*(1.-smoothstep(6.18,7.,cycle))
	power = (1.-coast*lerpf(.5,1.,cruise))*smoothstep(0.,.75,beat/TAU)

	# Drop a glint from alternating tail feathers. Leave them in the world
	# so that a turn traces a curve rather than swinging a rigid trail.
	if retreat>.01:
		wake.clear()
		wake_time = time
	elif time>=wake_time:
		wake_time += GLINT_INTERVAL
		var point = at-Vector2(0,altitude())-heading*25.+heading.orthogonal()*sin(beat*1.9)*7.
		wake.append(Vector3(point.x,point.y,time))
		if wake.size()>MAX_GLINTS: wake.remove_at(0)

func altitude():
	# Crest at the end of the powered strokes and lose height on the glide.
	var lift = lerpf(5.*sin(time*3.1),-6.*sin(beat/7.+.68),cruise)
	return 55.+lift+2.*sin(time*5.4)-1.3*power*sin(beat-.8)

func drift():
	return Vector2(11.*sin(time*2.7),15.*sin(time*1.72))*(1.-.52*cruise)

func paint(a, at:Vector2, direction:Vector2, glow:float):
	if retreat>=.98: return
	var fire = clampf(glow,0.,1.)
	var f = Vector2(direction.x,direction.y/.78).normalized()
	if f==Vector2.ZERO: f = Vector2.RIGHT
	var x = Vector2(f.x,.78*f.y)
	var y = Vector2(-f.y,.78*f.x)
	var roll = bank+.11*sin(time*1.72)
	var near_side = 1. if y.y>0. else -1.
	var spread = 1.-.38*power*absf(sin(beat-.49))
	a.draw_set_transform(at+Vector2(3,1),0.,Vector2(1.,.51)*(1.-retreat))
	a.halo(Vector2.ZERO,Color("1e1634"),22.,.53)
	for s in [-1,1]:
		a.halo(Vector2(y.x,y.y*1.68)*14.*s*spread,Color("251839"),16.*spread,.31)
	var center = at-Vector2(0,altitude()+5.*fire+retreat*75.)
	a.draw_set_transform(Vector2.ZERO)
	for glint in wake:
		var age = clampf((time-glint.z)/(MAX_GLINTS*GLINT_INTERVAL),0.,1.)
		var p = Vector2(glint.x,glint.y+age*age*15.)
		var pulse = (1.-age)*(.75+.25*sin(time*13.+glint.z*47.))
		a.halo(p,GOLD,9.+4.*fire,.65*pulse)
		a.diamond(p,.7+pulse*1.4,Color(SILK,pulse))
		if pulse>.66:
			a.draw_line(p-Vector2(0,3),p+Vector2(0,3),Color(LIGHT,pulse),1.)
	a.draw_set_transform(center,0.,Vector2.ONE*(1.-retreat))
	a.halo(Vector2.ZERO,Color("ffbb39"),49.+15.*fire,.39+.24*fire)
	a.halo(Vector2.ZERO,Color("2c1722"),36.,.58)
	_tail(a,x,y)
	_wing(a,x,y*(-near_side),near_side*roll)
	_body(a,x,y)
	_wing(a,x,y*near_side,-near_side*roll)
	_head(a,x,y)
	a.draw_set_transform(Vector2.ZERO)

func _panel(a,p:Vector2,q:Vector2,r:Vector2,s:Vector2,top:Color,bottom:Color):
	a.draw_primitive(PackedVector2Array([p,q,r,s]),PackedColorArray([top,top,bottom,bottom]),_empty_uv,null)

func _tail(a,x:Vector2,y:Vector2):
	# A fanned rump and a deeply forked pair of trailing feathers. The
	# streamers spread for braking, narrowing during a fast straight glide.
	var sway = y*(-bank*7.+sin(time*4.)*1.5)+UP*(power*2.*sin(beat-1.6)+sin(time*6.))
	var spread = 9.-3.*cruise+3.*absf(bank)
	var rump = -x*6.
	var cleft = -x*15.+sway*.46
	for s in [-1,1]:
		var edge = -x*14.+y*s*4.2+sway*.43
		var tip = -x*27.+y*s*spread+sway
		var root = rump+y*s*2.
		var bend = cleft+y*s*.95
		a.draw_polyline(PackedVector2Array([root,edge,tip,bend,cleft]),INK,2.4)
		_panel(a,rump,root,edge,cleft,COPPER,GOLD)
		_panel(a,edge,tip,tip,bend,GOLD,COPPER)
		a.draw_line(edge,tip,LIGHT,1.3)
		a.draw_line(root,edge,SILK,1.3)
		a.draw_line(edge.lerp(tip,.3),edge.lerp(tip,.55),GOLD,1.3)

func _body(a,x:Vector2,y:Vector2):
	var rump = -x*10.
	var breast = x*2.
	a.draw_circle(breast,6.6,INK)
	a.draw_circle(breast,5.5,LIGHT)
	for s in [-1,1]:
		var hip = -x*2.+y*s*6.
		var shoulder = x*4.+y*s*5.
		a.draw_line(rump,hip,INK,2.5)
		_panel(a,rump,breast,shoulder,hip,GOLD,COPPER)
		a.draw_line(rump,hip,SILK,1.3)
	a.draw_line(rump,x*2.,BRONZE,4.)
	a.draw_line(rump,x*2.,GOLD,3.)
	a.draw_line(-x*7.,-x*4.,LIGHT,2.)
	a.draw_circle(x*2.,4.7,SEA)
	a.draw_circle(x,3.8,FOAM)
	a.draw_circle(-x*.5,3.3,GOLD)
	a.draw_line(-x,x*1.6,LIGHT,1.8)

func _head(a,x:Vector2,y:Vector2):
	var head = x*7.8+UP*2.
	var bill = head+x*10.+Vector2.DOWN*.5
	var n = Vector2(-x.y,x.x).normalized()
	_panel(a,head-n*3.,bill,bill,head+n*3.,INK,INK)
	a.draw_line(head,bill-x*2.,COPPER,1.)
	a.draw_circle(head,5.7,INK)
	a.draw_circle(head,4.7,COPPER)
	a.draw_circle(head+UP*1.4,4.,GOLD)
	a.draw_circle(head-x+UP*2.,3.,SILK)
	for s in [-1,1]:
		var cheek = head-x*4.2+y*s*2.5
		var eye = head+x*2.35+y*s*3.+Vector2.DOWN*1.2
		_panel(a,cheek,eye,head+x*3.,head-x*5.,COPPER,SILK)
		# The far eye disappears around the crown in profile.
		if s*y.y<-.3 or x.y<-.62: continue
		a.draw_line(cheek+x*1.5,eye,INK,2.4)
		a.draw_line(cheek+Vector2.UP,eye+Vector2.UP*1.4,LIGHT,1.5)
		a.draw_circle(eye,1.72,INK)
		a.draw_circle(eye+Vector2(.33,-.46),.59,LIGHT)

func _spars(x:Vector2,y:Vector2,roll:float):
	# The elbow lifts first, with the wrist and flexible primaries following.
	# During recovery the wrist draws in and the hand sweeps aft, slicing
	# back through the air instead of tracing the downstroke in reverse.
	var arm = .16+roll+.82*power*sin(beat)
	var wrist = .1+roll+.86*power*sin(beat-.46)
	var fingers = -.08+roll+.97*power*sin(beat-1.04)
	var fold = power*smoothstep(-.14,.91,cos(beat-.24))
	var shoulder = y*3.1+UP
	var elbow = shoulder+(y*cos(arm)+UP*sin(arm))*7.5-x*(.3+2.6*fold)
	var joint = elbow+(y*cos(wrist)+UP*sin(wrist))*8.+x*(1.-2.*fold)
	var hand = (y*cos(fingers)+UP*sin(fingers))*(1.-.32*fold)-x*(.73+.4*fold)
	return [shoulder,elbow,joint,hand]

func _wing(a,x:Vector2,y:Vector2,roll:float):
	var pose = _spars(x,y,roll)
	var base = pose[0]
	var elbow = pose[1]
	var wrist = pose[2]
	var hand = pose[3]
	var lead = [base+x*2.,elbow+x*3.9,wrist+x*4.2,wrist+hand*5.+x*5.7,
		wrist+hand*11.+x*3.8,wrist+hand*17.-x*1.4]
	var trail = [base-x*4.5,elbow-x*7.,wrist-x*9.,wrist+hand*5.-x*6.8,
		wrist+hand*11.-x*4.1,lead[5]]
	a.draw_polyline(PackedVector2Array(lead),INK,2.8)
	a.draw_polyline(PackedVector2Array(trail),INK,2.6)
	var shading = smoothstep(-.4,.7,y.y*sin(beat)*power)
	var edge = GOLD.lerp(COPPER,shading*.65)
	for i in 5:
		var root = lead[i].lerp(trail[i],.44)
		var end = lead[i+1].lerp(trail[i+1],.44)
		_panel(a,root,end,trail[i+1],trail[i],BRONZE,COPPER)
		# Short scalloped secondaries give way to long swept primaries.
		var count = 2 if i<2 else 1
		for j in count:
			var start = float(j)/count
			var stop = float(j+1)/count
			var p = root.lerp(end,start)
			var q = root.lerp(end,stop)
			var heel = trail[i].lerp(trail[i+1],start)
			var tip = trail[i].lerp(trail[i+1],stop)
			_panel(a,p,q,tip,heel.lerp(tip,.32),COPPER,edge)
			a.draw_line(p,tip,SILK,1.25)
		_panel(a,lead[i],lead[i+1],end,root,LIGHT,edge)
		a.draw_line(lead[i],lead[i+1],LIGHT,1.2)
		if i<4:
			a.draw_line(root,end,SILK,1.4)
