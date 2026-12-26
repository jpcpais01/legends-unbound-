extends RefCounted

# A physical threshold, then four receding planes. The skirt of the carpet
# stays sewn to the top step. Towers and the sun travel past at different
# rates as the player moves across the forecourt.
const LIGHTS=preload("res://votives.gd")
const DAWN=preload("res://art/threshold.png")
const WIDTH=296.
const HEIGHT=320.
const VEIL=1.03
const SPAN=1.57
const SUN=Color("ffb054")
var a
var rows:=PackedVector2Array()
var indices:=PackedInt32Array()
var uv:=PackedVector2Array()
var points:=PackedVector2Array()
var fade:=PackedColorArray([Color.WHITE])
var age=-1.
var start=Vector2.ZERO
var framing=Vector2.ZERO
var post=Vector2.ZERO
var step=.0

func _init(world):
	a=world
	for j in 17:
		var t=PI*.5*j/16.
		row(103.-96.*cos(t),maxf(.125,96.*sin(t)))
	for h in [138.,175.,199.,227.,253.,275.]:row(h,96.)
	uv.resize(rows.size())
	points.resize(rows.size())

func row(y,x):
	var i=rows.size()
	if i>0:indices.append_array(PackedInt32Array([i-2,i-1,i,i,i-1,i+1]))
	rows.append(Vector2(-x,y))
	rows.append(Vector2(x,y))

func begin():
	age=0.
	start=a.hero
	framing=a.camera
	step=a.gait
	a.cast=0
	a.swing=-1.
	a.dash=.0
	a.hurt=.0
	a.counter=.0
	a.shake=.0
	a.click_lock=SPAN
	a.blade_path.clear()
	a.effects.clear()
	a.bursts.clear()

func crossing()->bool:
	return age>=.0 and age<SPAN

func advance(dt):
	age=minf(age+dt,SPAN)
	a.click_lock=maxf(a.click_lock,SPAN-age)
	a.time+=dt
	var u=smoothstep(.0,VEIL,age)
	a.camera=framing.lerp(a.exit_point()-Vector2(0,145.),u*(.54 if a.calm else .93))
	step=fposmod(step+dt*1.63,1.)
	var p=a.hero-Vector2(0,age*192.)
	var pose=a.painter.pose(Vector2.UP,a.time,step,2,-1.,0,.0)
	a.painter.stream(dt,p,Vector2.UP,Vector2(0,-201),-1.,.0,0,pose)

func layer(id:int,offset:float,alpha:float):
	if alpha<=.001:return
	fade[0]=Color(1.,1.,1.,alpha)
	for i in rows.size():
		var p=rows[i]
		var x=p.x+WIDTH*.5
		if id==3:
			x-=offset*(1.-clampf((p.y-174.)/101.,.0,1.))
		else:x-=offset
		uv[i]=Vector2((id+x/WIDTH)*.25,p.y/HEIGHT)
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),indices,points,fade,uv,PackedInt32Array(),PackedFloat32Array(),DAWN.get_rid())

func portal(base,z,u):
	post=base
	var top=base-Vector2(0,275*z)
	var side=clampf((base.x-a.hero.x)/309.,-1.,1.)
	for i in points.size():points[i]=top+rows[i]*z
	var day=smoothstep(.07,.89,u)
	var sun=top+Vector2(34.*side,84.)*z
	var warm=Color("ffe2a3")
	layer(0,34.*side,day)
	if day>0.:
		a.halo(sun,SUN,92.*z,day*(.25+.05*sin(a.time*3.1)))
		a.flare(sun,warm,61.*z,a.time*.13,.5*day)
		# Three swifts ride the rising air above the city.
		for j in 3:
			var t=fposmod(a.time*.114-.031*j,1.)
			var alpha=day*smoothstep(.0,.21,t)*(1.-smoothstep(.76,1.,t))
			var p=top+Vector2(142.*t-71.,122.-41.*t+7.*cos(6.*t)+7.*j)*z
			var beat=sin(a.time*9.1+j*3.)*2.-.72
			var ink=Color("692844",alpha)
			a.draw_line(p,p+Vector2(-4.,beat-.5),ink,1.3)
			a.draw_line(p,p+Vector2(3.8,beat),ink,1.45)
	layer(1,26.*side,day)
	layer(2,18.*side,day)
	if day>.0 and a.posted:LIGHTS.through(a,top,z,day,side)
	layer(3,18.*side,day)
	var reach=top+Vector2(18.*side,173.)*z
	a.flare(reach,warm,41.*z,-.45+a.time*.08,day*(.74+.12*sin(a.time*1.6)))
	var portal_center=base-Vector2(0,135*z)
	var magic=1.-day
	if magic>.01:
		a.halo(portal_center,a.MAUVE,130*z,magic*.49)
		a.flare(portal_center,a.IVORY,139.*z,a.time*.26,.94*magic)
	for j in 18:
		var t=fposmod(j*.47+a.time*(.17+.053*(j%3)),1.)
		var arc=j*2.39+a.time*.76+t*1.86
		var point=portal_center+Vector2(77.*cos(arc),108.*sin(arc))*(1.-t)*z
		point=point.lerp(base+Vector2(sin(j*2.6+t)*77.,18.-230.*t)*z,day)
		var pulse=u*sin(t*PI)*(.94-.49*day)
		a.flare(point,a.AQUA.lerp(warm,day),14.+7.*magic,arc,pulse)

func walk():
	var u=clampf(age/VEIL,.0,1.)
	var old=1.-u
	var target=post-Vector2(0,92.)
	var foot=start.lerp(target,1.-old*old)
	foot.x=lerpf(start.x,post.x,smoothstep(.0,.53,u))
	var d=clampf((post.y-foot.y)/111.,.0,1.)
	var scale=1.-d
	var actor=a.painter
	var pose=actor.pose(Vector2.UP,a.time,step,2,-1.,0,.0)
	var knot=actor.frames[pose]
	var tint=Color(1.05,1.,1.05).lerp(Color(1.64,1.42,.96),d)
	a.pool(foot,a.INK,59.*scale,.83)
	var collar=foot+Vector2(knot[4],knot[5])*scale
	actor.fabric.show(a,collar,tint,false,scale)
	actor.book.draw(a,pose,foot,tint,scale)
	actor.fabric.show(a,collar,tint,true,scale)
	a.dispatch.delivered(age,foot,post)
	for j in 3:
		if not a.rescued[j]:continue
		var offset=Vector2(73.*sin(j*3.4+1.+u*1.93),-41.+j*23.-sin(a.time*5.+j)*9.)
		var k=foot+offset*scale
		var source=a.companions.wings[j].at
		k=source.lerp(k,smoothstep(.0,.49,u))
		a.halo(k,a.companions.HUES[j],56.*scale,.54)
		a.companions.portrait(a,j,k,(.36+.32*u)*scale,-PI*.5+.26*cos(a.time*2.+j),a.time*1.2+.22*j)

func light():
	if a.opening<=.04:return
	var p=a.exit_point()
	var col=a.MAUVE.lerp(SUN,smoothstep(.14,.81,a.opening))
	a.bounce(p-Vector2(0,69.),col,274.,.49*a.opening)

func veil(ui):
	# A warm dissolve meets the same sky in the victory gallery. The dim
	# setting uses a dusk dissolve instead of a bright wash.
	var peak=smoothstep(.52,VEIL,age)*(1.-smoothstep(VEIL,SPAN,age))
	var rect=Rect2(Vector2.ZERO,a.bounds)
	var point=post-Vector2(0,107)+a.position
	if a.soft_light:
		ui.draw_rect(rect,Color("221125",peak))
		return
	if age<VEIL:
		ui.glow(point,306.+1518.*peak,209.+1390.*peak,SUN,peak*.81)
		ui.glow(point,282.+1149.*peak,181.+661.*peak,Color("fff3d4"),peak)
	ui.draw_rect(rect,Color("ffe7ba",peak))
