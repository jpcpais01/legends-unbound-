extends RefCounted

# A much lower viewing angle in the title panorama. Silhouettes resolve to
# a bent leading edge, swept primary, breast, head and short trailing fan.
static func distant(canvas,center:Vector2,velocity:Vector2,clock:float,index:int,scale:float,opacity:float):
	if opacity<.015 or scale<=0.: return
	var phase = clock*(5.8+.43*sin(index*3.2))+index*2.35
	var beat = sin(phase)
	var flap = smoothstep(-.76,.46,cos(clock*1.76+index*.8))
	var bank = .29*cos(index*.67+clock*1.06)
	var ink = Color("20192a",opacity)
	var edge = Color("66494a",opacity)
	var f = velocity.normalized() if not velocity.is_zero_approx() else Vector2.RIGHT
	var down = Vector2(-f.y,f.x)*(1. if f.x>=0. else -1.)
	var p = center-down*(beat*flap*.54*scale)
	for i in [-1,1]:
		var arm = f*float(i)*(1.-bank*i)+down*bank*i
		var wrist = p+(arm*2.65+down*(beat*flap*1.54-1.6))*scale
		var tip = p+(arm*5.8+down*(sin(phase-.54)*flap*3.85-.39))*scale
		canvas.draw_polyline(PackedVector2Array([p,wrist,tip]),ink,scale,true)
		canvas.draw_line(p,wrist+down*.62*scale,edge if i<0 else ink,scale*.86,true)
	canvas.draw_line(p-f*3.45*scale,p+f*2.7*scale,ink,1.35*scale,true)
	canvas.draw_line(p-f*scale,p+f*1.4*scale,ink,2.1*scale,true)


const SUN_CAST = preload("res://exploration.gd").SUN_CAST
const INK = Color("191932")
const SHADE = Color("130f24")
static var _empty_uv = PackedVector2Array()


static func shadows(a,view:Rect2):
	_pass(a,view,true)


static func flight(a,view:Rect2):
	_pass(a,view,false)


static func _pass(a,view:Rect2,shadow:bool):
	var shore = a.area==a.world.PROLOGUE
	if a.gear.reduced_motion or (not shore and a.area!=a.world.MEADOW): return
	var density = .84 if shore else 1.-a.world.threshold(a.hero)
	if density<.01: return
	var time:float = a.clock
	var vx = -102. if shore else 131.
	var padding = view.grow(34.)
	# Repeat a world-space flight lane only outside the camera. No bird
	# follows the player or changes heading when the player turns.
	var spacing = 880. if shore else 690.
	var stride = 2880. if shore else 2050.
	var start = 151. if shore else 142.
	# Include the flight envelope, wingspan and the longest cast shadow.
	var first = ceili((view.position.y-350.-start)/spacing)
	var last = floori((view.end.y+180.-start)/spacing)
	for lane in range(first,last+1):
		var lead = (1340. if shore else -94.)+vx*time+lane*773.
		var left = ceili((view.position.x-364.-lead)/stride)
		var right = floori((view.end.x+364.-lead)/stride)
		for lap in range(left,right+1):
			for i in (3 if shore else 5):
				var t = time+lane*2.7+lap*.83-i*.35
				var offset = (1. if i%2 else -1.)*(18.+10.*i)
				var drift = 11.*sin(t*1.35+i)
				var x = lead+lap*stride-vx*i*.44+drift
				var y = start+lane*spacing+offset+42.*sin(t*.83)+25.*sin(t*.52)+9.*cos(t*1.4+i)
				var speed_y = 34.86*cos(t*.83)+13.*cos(t*.52)-12.6*sin(t*1.4+i)
				var heading = Vector2(vx+14.85*cos(t*1.35+i),speed_y)
				var size = (.99 if shore else .87)+.09*sin(i*3.7+lane)
				var body = Vector2(x,y)
				var alpha = density*smoothstep(46.,119.,body.distance_to(a.hero-Vector2(0,51)))
				if shore and a.strand.bird.is_finite():
					alpha *= smoothstep(40.,88.,body.distance_to(a.strand.bird-Vector2(0,55)))
				if alpha<.02: continue
				if shadow:
					var height = 86.+16.*sin(t*.8+i)+i*4.
					body += (SUN_CAST+Vector2.DOWN)*height
				if not padding.has_point(body): continue
				var bank = -.29*sin(t*.83)-.12*cos(t*1.4+i)
				_bird(a,body,heading,time+i*.61+lane*2.1,i,size,bank,shore,shadow,alpha)
	a.draw_set_transform(Vector2.ZERO)


# Landmark coordinates use the projected floor axes and a separate vertical.
# The same pose projects onto the path along the sunlight vector.
static func _bird(a,body:Vector2,heading:Vector2,t:float,i:int,size:float,bank:float,shore:bool,shadow:bool,alpha:float):
	var course = Vector2(heading.x,heading.y/.76).normalized()
	var x = Vector2(course.x,.76*course.y)
	var y = Vector2(-course.y,.76*course.x)
	var up = SUN_CAST if shadow else Vector2.UP
	var phase = t*(13.5 if shore else 25.4)*(1.+.041*cos(i*2.))
	var power = smoothstep(-.33,.58,sin(t*(1.71 if shore else 3.32)+i))
	var sway = sin(t*2.7+i)
	var pulse = sin(phase)*power
	var pos = body+up*(1.3*sway-1.6*pulse)*size
	a.draw_set_transform(pos,0.,Vector2.ONE*size)
	if shadow:
		a.halo(Vector2.ZERO,SHADE,14.,.24*alpha)
		a.draw_line(x*8.,-x*8.,Color(SHADE,.19*alpha),4.4,true)
		a.draw_line(x*6.,-x*6.,Color(SHADE,.1*alpha),6.6,true)
		if not shore:
			for s in [-1,1]:
				a.draw_line(-x*5.,-x*14.+y*(s*4.+sway),Color(SHADE,.22*alpha),1.6,true)
	else:
		_tail(a,x,y,up,sway,pulse,shore,alpha)
	var near_side = 1. if y.y>=0. else -1.
	for s in [-near_side,near_side]:
		if not shadow and s==near_side:
			_breast(a,x,y*s,shore,alpha)
		_wing(a,x,y*s,up,phase,power,bank*s,shore,shadow,alpha)


static func _tail(a,x:Vector2,y:Vector2,up:Vector2,sway:float,pulse:float,shore:bool,alpha:float):
	var tip = -x*(10. if shore else 14.)+y*sway+up*pulse
	var ink = Color(INK,alpha)
	if shore:
		var fan = PackedVector2Array([-x*3.-y,-x*3.+y,tip+y*3.,tip-y*3.])
		a.draw_primitive(fan,PackedColorArray([Color("606e88",alpha),Color("606e88",alpha),
			Color("fcf4da",alpha),Color("fcf4da",alpha)]),_empty_uv)
		a.draw_line(tip-y*3.,tip+y*3.,ink,1.)
	else:
		for s in [-1,1]:
			var end = tip+y*s*(4.+.72*sway)
			var stem = -x*8.+y*s*1.9
			a.draw_line(-x*2.,stem,ink,3.)
			a.draw_line(stem,end,ink,1.65)
			a.draw_line(stem,stem.lerp(end,.53),Color("acc6e5",alpha),.86)


static func _breast(a,x:Vector2,near_axis:Vector2,shore:bool,alpha:float):
	var ink = Color(INK,alpha)
	var cream = Color("fff3d4",alpha)
	var mantle = Color("8792a2" if shore else "325579",alpha)
	var head = x*5.45+Vector2.UP*.72
	a.draw_line(-x*6.8,x*4.,ink,5.6)
	a.draw_line(-x*6.,x*4.,mantle,4.)
	a.draw_line(-x*3.+near_axis*1.58,x*3.7+near_axis*1.58,cream,1.35)
	a.draw_line(head,head+x*4.2,ink,2.)
	a.draw_line(head,head+x*4.2,Color("fbb343" if shore else "c38652",alpha),1.)
	a.draw_circle(head,3.04,ink)
	a.draw_circle(head,2.38,cream if shore else mantle)
	a.draw_line(head+near_axis*1.86,head+near_axis*1.86-x*2.8,cream if shore else Color("f0883e",alpha),1.8)
	a.draw_circle(head+x*.87+near_axis*.33,.93,ink)


static func _wing(a,x:Vector2,y:Vector2,up:Vector2,phase:float,power:float,bank:float,shore:bool,shadow:bool,alpha:float):
	# A raised shoulder leads the hand. The primaries lag the wrist and
	# sweep back on the recovery stroke while the tail checks the roll.
	var arm = bank+.18+.77*power*sin(phase)
	var hand = bank+.10+.97*power*sin(phase-.61)
	var tip = bank-.07+1.08*power*sin(phase-.94)
	var fold = maxf(0.,cos(phase))*power
	var root = y*1.48+up*.4
	var elbow = root+(y*cos(arm)+up*sin(arm))*(6.4 if shore else 5.3)
	var wrist = elbow+(y*cos(hand)+up*sin(hand))*5.2-x*fold
	var axis = y*cos(tip)+up*sin(tip)
	var end = wrist+axis*(10. if shore else 9.2)-x*((4. if shore else 7.)+3.*fold)
	var bend = wrist+axis*4.
	var front = PackedVector2Array([root+x*1.9,elbow+x*1.5,wrist+x*3.,bend+x*.95,end])
	var back = PackedVector2Array([root-x*3.4,elbow-x*4.,wrist-x*3.,bend-x*3.3,end])
	if shadow:
		var path = PackedVector2Array([root-x,elbow-x,wrist,bend-x,end])
		var inner = PackedColorArray([Color(SHADE,.16*alpha)])
		for k in 4:
			var facet = PackedVector2Array([front[k],front[k+1],back[k+1],back[k]])
			a.draw_primitive(facet,inner,_empty_uv)
		a.draw_polyline(path,Color(SHADE,.083*alpha),5.65,true)
		a.draw_line(bend-x,end,Color(SHADE,.14*alpha),1.85,true)
		return
	var light = clampf(.6+.29*sin(hand)*signf(y.y)-.24*y.x,.16,1.)
	var bottom = Color("737f96" if shore else "242645",alpha)
	var top = Color("fff9e6" if shore else "557fa2",alpha)
	var coat = bottom.lerp(top,light)
	var rim = Color("fdf5db" if shore else "a4c7c5",alpha)
	var ink = Color(INK,alpha)
	a.draw_polyline(front,ink,1.84)
	a.draw_polyline(back,ink,1.84)
	for k in 4:
		var corners = PackedVector2Array([front[k],front[k+1],back[k+1],back[k]])
		var lit = coat if k<3 else bottom
		var aft = bottom if k<2 else ink
		a.draw_primitive(corners,PackedColorArray([lit,lit,aft,aft]),_empty_uv)
		if k<3:
			a.draw_line(front[k],front[k+1],rim,1.)
			a.draw_line(front[k].lerp(back[k],.54),back[k+1],ink,.85)
	var stripe = front[2].lerp(back[2],.54)
	a.draw_line(stripe,front[3].lerp(back[3],.65),rim,1.17)
	a.draw_line(back[3],end+x*1.4,ink,1.3)
