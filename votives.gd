extends RefCounted

# A lamp from each open letter sails through the court and into
# the morning sky. Its tassel is hinged below the silk, off the rim.
const SILK=preload("res://art/votives.png")
const FIRE=[Color("ff7e39"),Color("ff6982"),Color("ffb448")]

static func light(canvas,k:int,p:Vector2,s:float,alpha:float,theta:float,beat:float):
	if alpha<=.001:return
	var tint=Color(1.05,1.+.085*sin(beat*4.1),1.,alpha)
	var size=Vector2.ONE*s
	canvas.draw_set_transform(p,theta,size)
	canvas.draw_texture_rect_region(SILK,Rect2(-33,-26,68,61),Rect2(68*k,0,68,61),tint)
	canvas.draw_set_transform(p+Vector2(0,35.*s).rotated(theta),theta*.68+.125*sin(beat-.8),size)
	canvas.draw_texture_rect_region(SILK,Rect2(-33,0,68,27),Rect2(68*k,61,68,27),tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func through(a,sky:Vector2,z:float,brightness:float,side:float):
	for k in 3:
		if not a.post.delivered(k):continue
		var beat=a.time*1.52+k*3.1
		var t=fposmod(.252+.335*k+.101*a.time,1.)
		var p=sky+Vector2([-52.,51.,-23.][k]+20.*side+9.*sin(t*5.+k),183.-140.*t)*z
		var strength=brightness*smoothstep(.04,.21,t)*(1.-smoothstep(.75,1.,t))
		var scale=z*(.359-.12*t)
		a.halo(p,FIRE[k],scale*112.,strength*.77)
		light(a,k,p,scale,strength,.109*sin(beat),beat)

static func morning(ui,at:Vector2):
	for k in 3:
		if not ui.a.post.delivered(k):continue
		var t=fposmod(.36+.289*k+.073*ui.clock,1.)
		var beat=ui.clock*1.4+1.83*k
		var p=at+Vector2([-123.,128.,-64.][k]+18.*sin(4.72*t+.7*k),119.-294.*t)
		var strength=smoothstep(.0,.157,t)*(1.-smoothstep(.759,1.,t))
		for i in 3:
			if not ui.a.rescued[i]:continue
			var m=at+ui.book.flight(i,ui.clock)-Vector2(0,24.*ui.book.flock_shift[i])
			strength*=smoothstep(27.,67.,m.distance_to(p))
		var scale=(.65-.22*t)
		ui.glow(p,155.*scale,155.*scale,FIRE[k],strength*.55)
		light(ui,k,p,scale,strength,.123*sin(beat),beat)
