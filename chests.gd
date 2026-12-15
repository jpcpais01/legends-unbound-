extends RefCounted

# Same 56 by 32 footprint and 24 high sill as the depth-sorted relief.
const World = preload("res://exploration.gd")
const E = World.EAST
const S = World.SOUTH
const INK = Color("211424")
const BRONZE = Color("7e5236")
const GOLD = Color("c69b58")
const SUN = Color("f6dc99")
const REST = 106.
const DURATION = 1.52
var front
var end
var barrel
var lining
var well

# Four metal bands across the curved roof continue down the box.
# The same small, nearest-sampled panels are reused on every map.
func oak(width,height,roof=false):
	var img = Image.create_empty(width,height,false,Image.FORMAT_RGBA8)
	img.fill(INK)
	for y in range(0,height,6):
		var grain = Color("743e2c") if y%12 else Color("874e37")
		img.fill_rect(Rect2i(1,y,width-2,5),grain)
		img.fill_rect(Rect2i(1,y,width-2,1),Color("bc7e4c"))
		img.fill_rect(Rect2i(1,y+4,width-2,1),Color("462539"))
		for i in 5:
			var x = 1+(y*3+13*i)%(width-7)
			img.fill_rect(Rect2i(x,y+1+i%3,2+i,1),grain.darkened(.24))
	# End-grain checks, knots and pale nicks stop at the iron bands.
		for i in 3:
			var start = 2+(i*19+y*13)%(width-12)
			var line = 1+(i+y)%3
			img.fill_rect(Rect2i(start,y+line,3+((y+3*i)%7),1),grain.lightened(.12) if i==0 else grain.darkened(.37))
			img.set_pixel(start-1,y+line+1,grain.darkened(.19))
	var straps = [0,width-6] if width==32 else [0,10,40,50]
	for x in straps:
		for i in 6:
			img.fill_rect(Rect2i(x+i,0,1,height),[INK,GOLD,BRONZE,Color("463045"),BRONZE,INK][i])
		for y in range(2,height,10):
			img.fill_rect(Rect2i(x+2,y,2,2),GOLD)
			img.set_pixel(x+2,y,SUN)
			img.set_pixel(x+3,y+1,BRONZE)
			if y+4<height: img.set_pixel(x+1,y+4,Color("79837a"))
	if not roof:
		for i in 4:
			img.fill_rect(Rect2i(0,i,width,1),[SUN,GOLD,BRONZE,INK][i])
			img.fill_rect(Rect2i(0,height-4+i,width,1),[GOLD,BRONZE,Color("472335"),INK][i])
	return ImageTexture.create_from_image(img)

func interior(lid):
	var img = Image.create_empty(56,32,false,Image.FORMAT_RGBA8)
	for i in 5:
		img.fill_rect(Rect2i(i,i,56-2*i,32-2*i),[INK,SUN,GOLD,BRONZE,INK][i])
	if lid:
		img.fill_rect(Rect2i(6,6,44,20),Color("622740"))
		img.fill_rect(Rect2i(7,7,42,18),Color("40192f"))
		# Quilted lining and an embroidered compass rose.
		for y in range(7,25):
			for x in range(7,49):
				if (x+y)%8==0 or (x-y)%8==0: img.set_pixel(x,y,Color("5c2540"))
				var d = absf(x-27.5)+absf(y-15.5)
				if d==8: img.set_pixel(x,y,BRONZE)
				if d<=4 or (d<=7 and (x in [27,28] or y in [15,16])):
					img.set_pixel(x,y,GOLD if x<28 else BRONZE)
	else:
		# The back and right walls are visible below the rim.
		img.fill_rect(Rect2i(5,5,46,22),Color("331831"))
		for i in 12:
			img.fill_rect(Rect2i(5,6+i,45-i,1),Color("56233b") if i%5 else INK)
		img.fill_rect(Rect2i(5,18,34,9),Color("281329"))
		img.fill_rect(Rect2i(5,25,34,2),Color("471d31"))
	return ImageTexture.create_from_image(img)

func angle(age,reduced):
	if reduced: return REST*smoothstep(0.,.31,age)
	# The catch lifts before the barrel swings back against its stop.
	return 5.*smoothstep(.03,.13,age)+108.*smoothstep(.13,.47,age) \
		-9.*smoothstep(.47,.59,age)+2.*smoothstep(.59,.74,age)

func brightness(age):
	return smoothstep(.13,.39,age)*(1.-smoothstep(.46,1.14,age))

# Closed lock spill is local to the threshold. Only the opening flare
# spends a combat light slot, and only while the prize is in motion.
func illuminate(a,lights):
	for p in a.world.data.caches:
		var reveal = a.chest_openings.get(p)
		if not reveal: continue
		var age = a.clock-reveal.start
		if age>=DURATION: continue
		var rise = smoothstep(.16,.61,age)*(1.-smoothstep(1.23,DURATION,age))
		var tier = a.Gear.TIERS[reveal.slot][reveal.item]
		var hue = GOLD.lerp(a.Gear.COLORS[tier],.34*rise)
		var intensity = .26 if a.gear.reduced_motion else .93
		lights.light(p,hue,129.+27.*rise,29.+38.*rise,brightness(age)*intensity)

func paint(a,m):
	if front==null:
		front = oak(56,24)
		end = oak(32,24)
		barrel = oak(56,48,true)
		well = interior(false)
		lining = interior(true)
	var opened = m.p in a.world.opened
	var reveal = a.chest_openings.get(m.p)
	var age = a.clock-reveal.start if reveal else DURATION
	var reduced = a.gear.reduced_motion
	var theta = deg_to_rad(angle(age,reduced)) if opened else 0.
	var light = Color(.79,.84,1.08) if a.area==1 else Color(1.,.98,.97)
	var base = Transform2D(0.,m.p).scaled_local(Vector2.ONE*m.scale)
	var hinge = S*-16.+Vector2.UP*24.
	var lip = hinge+S*32.
	a.draw_set_transform_matrix(base*Transform2D(E*1.35,S,Vector2(3,4)))
	a.halo(Vector2.ZERO,INK,43.,.87)
	if not opened:
		var ember = 0. if reduced else .04*sin(a.clock*2.7+m.p.y)
		a.halo(Vector2(0,27),Color("f79235"),43.,.32+ember)
		a.halo(Vector2(0,23),Color("ffd890"),21.,.19+ember)
	a.draw_set_transform_matrix(base*Transform2D(E,S,Vector2(1,2)))
	a.draw_rect(Rect2(-29,-16,58,33),Color("1b1024",.66))
	a.draw_set_transform_matrix(base*Transform2D(S,Vector2.DOWN,hinge-E*28.))
	a.draw_texture(end,Vector2.ZERO,light.darkened(.18))
	# Drop handle, hanging from two escutcheons on the west end.
	for x in [9,20]:
		a.draw_rect(Rect2(x,6,4,6),INK)
		a.draw_rect(Rect2(x+1,7,2,3),GOLD)
	a.draw_polyline(PackedVector2Array([Vector2(11,10),Vector2(11,15),Vector2(21,15),Vector2(21,10)]),INK,3.)
	a.draw_line(Vector2(10,14),Vector2(22,14),GOLD)
	a.draw_set_transform_matrix(base*Transform2D(E,Vector2.DOWN,lip))
	a.draw_texture(front,Vector2(-28,0),light)
	for i in 3:
		a.draw_rect(Rect2(-7+i,i,14-2*i,14-2*i),[INK,BRONZE,GOLD][i])
	a.draw_rect(Rect2(-2,4,4,4),INK)
	a.draw_rect(Rect2(-1,7,2,4),INK)
	a.draw_set_transform_matrix(base*Transform2D(E,S,hinge))
	a.draw_texture(well,Vector2(-28,0),light)
	lid(a,base,hinge,theta,light)
	a.draw_set_transform(Vector2.ZERO)
	if not opened:
		var lock = base*(lip+Vector2.DOWN*5.)
		var shine = 0. if reduced else smoothstep(.7,1.,sin(a.clock*2.7+m.p.y))
		a.halo(lock,GOLD,42.,.34+.31*shine)
		if shine>0.:
			a.draw_line(lock-Vector2(15,0)*shine,lock+Vector2(15,0)*shine,Color(SUN,shine))
			a.draw_line(lock-Vector2(0,12)*shine,lock+Vector2(0,12)*shine,Color(SUN,shine))
	elif age<DURATION:
		prize(a,base*Vector2(0,-24),reveal,age,reduced)

func lid(a,base,hinge,theta,light):
	# Rotate the two perpendicular radii about the east axis before
	# projection. The rear hinge never moves, including during recoil.
	var d = S*cos(theta)+Vector2.UP*sin(theta)
	var h = Vector2.UP*cos(theta)-S*sin(theta)
	var arc = PackedVector2Array()
	for i in 13:
		var t = PI*i/12.
		arc.append(hinge+d*(16.+16.*cos(t))+h*(14.*sin(t)))
	for i in 12:
		var edge = arc[i+1]-arc[i]
		if E.cross(edge)>=-.01: continue
		var shade = .64+.41*maxf(0.,sin((i+.5)*PI/12.+theta))
		a.draw_set_transform_matrix(base*Transform2D(E,edge*.25,arc[i]))
		a.draw_texture_rect_region(barrel,Rect2(-28,0,56,4),Rect2(0,i*4,56,4),light*Color(shade,shade,shade))
	if E.cross(d)<-.01:
		a.draw_set_transform_matrix(base*Transform2D(E,-d,arc[0]))
		a.draw_texture(lining,Vector2(-28,0),light)
	a.draw_set_transform_matrix(base.translated_local(-E*28.))
	a.draw_colored_polygon(arc,Color("713734")*light)
	a.draw_polyline(arc,INK,5.)
	a.draw_polyline(arc,GOLD*light,2.4)
	a.draw_line(arc[0],hinge,BRONZE,2.)
	a.draw_circle(hinge+d*16.+h*5.,3.3,INK)
	a.draw_circle(hinge+d*16.+h*5.,2.,GOLD)
	# Clasp and jewel ride the moving front edge.
	a.draw_set_transform_matrix(base*Transform2D(E,-h,arc[0]))
	for i in 3:
		a.diamond(Vector2(0,5),10.-i*2.,[INK,GOLD,Color("a32836")][i])
	a.diamond(Vector2(-1,4),3.,SUN)

func prize(a,p,reveal,age,reduced):
	var tier = a.Gear.TIERS[reveal.slot][reveal.item]
	var hue = a.Gear.COLORS[tier]
	var glow = brightness(age)
	a.halo(p,GOLD,62.,glow*(.24 if reduced else .78))
	if glow>.01 and not reduced:
		a.draw_set_transform_matrix(Transform2D(E,S*.52,p))
		a.halo(Vector2.ZERO,SUN,28.,glow)
		a.draw_set_transform(Vector2.ZERO)
		for i in 7:
			var v = Vector2.UP.rotated((i-3)*.18+.05*sin(i+age*6.))
			var tip = p+v*(58.+30.*sin(i*4.)+25.*glow)
			var wing = v.orthogonal()*(5.+i%3)
			var source = p+E*(i-3)*4.
			a.draw_polygon(PackedVector2Array([source,tip-wing,tip+wing]),PackedColorArray([Color(SUN,.72*glow),Color(hue,0.),Color(hue,0.)]))
	if not reduced:
		for i in 18:
			var u = (age-.22-.07*(i%5))/.87
			if u<.05 or u>.95: continue
			var q = p+Vector2(sin(i*11.)*u*58.,-u*(132.+31.*cos(i))+76.*u*u)
			a.diamond(q,(1.6+i%3)*sin(PI*u),SUN if i%3 else hue)
	var show = smoothstep(.27,.53,age)*(1.-smoothstep(1.16,DURATION,age))
	if show<.02: return
	var rise = 1. if reduced else 1.-pow(1.-smoothstep(.27,.87,age),2.)
	var bob = 0. if reduced else 4.*sin(7.*age)
	# Choose a clear side on approach. The prize stays anchored to the
	# box even when the knight runs through it during the reveal.
	var offset = reveal.approach
	var room = (1.-smoothstep(0.,46.,absf(offset.x)))*(1.-smoothstep(-18.,29.,offset.y))
	var drift = (51. if offset.x<0. else -51.)*room
	var q = p+Vector2(drift*rise,-12.-82.*rise-bob)
	a.halo(q,INK,41.,.68*show)
	a.halo(q,hue,34.,.45*show)
	var tile = a.stage3d.exhibit(a,reveal.slot,reveal.item,(1.-rise)*PI)
	var size = a.exhibit_size(reveal.slot,reveal.item)*(1. if reduced else .62+.66*show)
	# The actor shader reserves alpha .79 through .91 for depth slices.
	var opacity = minf(show,.78) if show<.85 else maxf(show,.92)
	var key = 1.45 if a.area==1 else 1.08
	a.cast_piece(tile,q,Color(key,key,key,opacity),size,.74 if reveal.slot==0 else 0.)
