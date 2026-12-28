extends RefCounted

# Attack signs are drawn on the floor, through the same depth mask as
# moving shadows. The upper half of the spell follows the animated joint.
const AI=preload("res://encounters.gd")
const VERMILION=Color("f85245")
const HOT=Color("ffb365")
const IVORY=Color("fff3c3")
const SCARLET=Color("ff4763")
const SILVER=Color("a7fffb")
var a

func _init(world):
	a=world

func ground_stamp(key:String,p:Vector2,width:Vector2,height:Vector2,pivot:Vector2,hue:Color):
	var rect:Rect2=a.etchings[key]
	var along=width*AI.FLAT/rect.size.x
	var cross=height*AI.FLAT/rect.size.y
	a.paper.draw_set_transform_matrix(Transform2D(along,cross,p))
	a.paper.draw_texture_rect_region(a.RUNES,Rect2(-rect.size*pivot,rect.size),rect,hue)
	a.paper.draw_set_transform(Vector2.ZERO)

func compass(key:String,p:Vector2,radius:float,heading:Vector2,opacity:float):
	var x=(heading*AI.DIRECT).normalized()*radius*2.
	ground_stamp(key,p,x,Vector2(-x.y,x.x),Vector2(.5,.5),Color(1.09,1.04,1.,opacity))

func warn_lane(m,u:float):
	var heading=m.aim*AI.DIRECT
	var length=a.ground_distance(m.target,m.start)
	var cross=Vector2(-heading.y,heading.x)
	var radius=AI.radius(m)
	if length<11.:
		a.warn_ground(m.start,radius,u)
		return
	var alpha=.53+.41*u
	var w=radius*112./48.
	ground_stamp("lane",m.start,heading*length,cross*w,Vector2(.0,.5),Color(1.,1.,1.,alpha))
	var ground_cross=cross*AI.FLAT
	var ready=m.start.lerp(m.target,pow(u,1.31))
	a.pool(ready,VERMILION,radius*1.41,.4*u)
	for sign in [-1,1]:
		var brim=ready+ground_cross*radius*sign
		a.flare(brim,HOT,34.,u*.7,.58+.35*u)
		a.paper.draw_line(m.start+ground_cross*radius*sign,brim,Color(IVORY,.9),2.)
	a.flare(ready,IVORY,31.,.71,.73*u)
	a.edge_wave(m.target,radius,Color(VERMILION,.82),1.8)
	a.edge_wave(m.target,radius*u,Color(HOT,.66),1.57)

func sweep(m,u:float):
	var facing=(m.aim*AI.DIRECT).angle()
	var r=218.
	compass("sweep",m.p,r*224./207.,m.aim,.63+.34*u)
	var approach=1.68-3.36*u
	var marked=m.p+Vector2.from_angle(facing+approach)*r*AI.FLAT
	a.paper.draw_set_transform(m.p,.0,AI.FLAT)
	a.paper.draw_arc(Vector2.ZERO,r,facing+approach,facing+1.68,44,Color(IVORY,.91),2.6,true)
	a.paper.draw_set_transform(Vector2.ZERO)
	a.flare(marked,IVORY,49.,u*4.,1.)
	a.halo(marked,HOT,58.,.41)
	a.pool(m.p+m.aim*113.,VERMILION,185.,.22*u)

func jaws(m,u:float):
	# A fixed danger mark on the stone. The red inlay stays at full
	# size while two points converge, leaving the feet visible.
	var r=AI.HUNT.RADIUS
	var aim=m.aim*AI.DIRECT
	var cross=Vector2(-aim.y,aim.x)
	var alpha=.61+.37*u
	var from=m.bite_from
	a.pool(m.target,VERMILION,r*2.35,.27+.17*u)
	compass("maw",m.target,r*76./64.,m.aim,alpha)
	if from.distance_squared_to(m.target)>49.:
		a.paper.draw_line(from-cross*AI.FLAT*r,m.target-cross*AI.FLAT*r,Color("ff785a",alpha),1.6)
		a.paper.draw_line(from+cross*AI.FLAT*r,m.target+cross*AI.FLAT*r,Color("ff785a",alpha),1.6)
		a.edge_wave(from,r,Color(VERMILION,.61*alpha),1.2)
	for side in [-1,1]:
		var inward=cross*-side
		var place=m.target-inward*AI.FLAT*(r+15.*(1.-u))
		var depth=10.+18.*u
		ground_stamp("fanglit",place,inward*depth,aim*(.54*depth)*side,Vector2(.16,.54),Color(1.17,1.08,1.03,alpha))
		a.flare(place,IVORY,17.,inward.angle(),.83*u)
	a.edge_wave(m.target,(r-4.)*(1.-u),Color(HOT,.66*u),1.7)

static func windup(m)->float:
	var stop=AI.HUNT.OPEN if m.kind==AI.JAW else AI.CONTACT
	if m.pattern==AI.DIVE:stop=.506
	if AI.is_sweep(m):stop=.538
	if m.pattern==AI.LANCE:stop=.568
	return m.phase/stop

func warn_ground(m):
	if m.phase<.0:return
	var u=windup(m)
	if u>=1.:return
	if m.kind==AI.JAW:
		jaws(m,u)
		return
	if AI.is_sweep(m):
		sweep(m,u)
		return
	match m.pattern:
		AI.THORNS:
			for q in m.thorns:a.warn_ground(q,AI.THORN_RADIUS,u,true)
		AI.VOLLEY:
			for j in m.rays.size():
				var ray=m.rays[j]
				var dim=m.spans[j]
				if dim<8.:continue
				var dir=ray*AI.DIRECT
				ground_stamp("salvo",m.socket,dir*dim,Vector2(-dir.y,dir.x)*42.,
					Vector2(.0,.5),Color(1.,1.,1.,.51+u*.44))
				var p=m.socket+ray*dim*smoothstep(.0,1.,u)
				a.flare(p,HOT,21.,dir.angle(),.86*u)
			a.pool(m.socket,VERMILION,94.,.55*u)
		AI.DIVE,AI.LANCE:warn_lane(m,u)
		_:
			a.warn_ground(m.target,AI.radius(m),u)
			if m.pattern==AI.SLAM:
				var count=10 if m.room==4 else 8
				for i in count:
					var v=Vector2.from_angle((i+.5)*TAU/count+(m.cycle%3)*.255)
					var at=m.target+v*AI.FLAT*AI.radius(m)*.94
					ground_stamp("salvo",at,v*110.,Vector2(-v.y,v.x)*27.,
						Vector2(.0,.5),Color(1.,.86,.79,.8*u))

func flash(m):
	if m.phase<.0:return
	var gain=smoothstep(.03,.34,m.phase)*(1.-smoothstep(.525,.693,m.phase))
	var color=a.HUES[m.room] if m.boss else HOT
	if m.get("falcon",false):return
	if m.pattern in [AI.VOLLEY,AI.THORNS]:
		var focus=m.p+m.muzzle
		a.flare(focus,IVORY,58.*gain,a.time*1.6,gain*.81)
		a.halo(focus,color,62.,gain*.66)
		a.threads(focus,color,m.phase,35.,47.,8,.77*gain)
	elif m.kind==AI.JAW:
		var fang=m.p+m.muzzle
		var bite=smoothstep(.285,.5,m.phase)*(1.-smoothstep(.611,.735,m.phase))
		var open=smoothstep(.293,.456,m.phase)*(1.-smoothstep(.529,.625,m.phase))
		if bite>.01:
			a.halo(fang,VERMILION,31.,.32*bite)
			for side in [-1,1]:
				var angle=m.aim.angle()+side*.49*open
				var direction=Vector2.from_angle(angle)
				var pivot=fang+Vector2(-direction.y,direction.x)*side*(1.+8.*open)
				a.rune("fanglit",pivot,Vector2(12.+18.*open,8.-open*2.),angle,Color(1.3,1.21,1.,.87*bite),Vector2(.96,.5))
			a.flare(fang,HOT,19.,m.aim.angle(),bite*.68)
	elif m.kind==AI.LANCER:
		a.halo(m.p+m.edge,SCARLET,53.,gain*.51)
		a.flare(m.p+m.edge,IVORY,41.,m.edge.angle()*.71,gain)
	elif m.boss and m.room==2:
		a.halo(m.p+m.mallet,HOT,83.,gain*.54)
		a.flare(m.p+m.mallet,IVORY,63.,m.mallet.angle()*.6,gain)
	elif m.pattern==AI.DIVE and m.phase>=.44 and m.phase<.8:
		var j=smoothstep(.44,.55,m.phase)*(1.-smoothstep(.66,.8,m.phase))
		var pos=m.p-Vector2(0,49 if m.boss else 31)
		var heading=m.aim.angle()
		for side in [-1,1]:
			var q=pos+Vector2(-m.aim.y,m.aim.x)*side*(52. if m.boss else 20.)
			a.rune("missile4",q,Vector2(157.,58.)*j,heading,Color(1.,1.,1.,.71*j),Vector2(.9,.5))
			a.flare(q,IVORY,28.,heading,j*.87)

func draw_cut(m):
	var n=m.trails.size()
	if m.phase<.475 or m.phase>=.862 or n<2:return
	var fade=(1.-smoothstep(.715,.861,m.phase))*smoothstep(.475,.538,m.phase)
	var end=m.trails[-1][0]
	if m.pattern==AI.LANCE:
		var dir=(m.edge-m.hilt).angle()
		var energy=fade*(1.-smoothstep(.62,.742,m.phase))
		a.rune("missile0",end,Vector2(127.,58.)*energy,dir,Color(1.08,1.12,1.,energy),Vector2(.96,.5))
		a.flare(end,IVORY,47.,dir,energy)
		a.halo(end,HOT,50.,.48*energy)
		return
	var points=PackedVector2Array()
	var uvs=PackedVector2Array()
	var tints=PackedColorArray()
	var indices=PackedInt32Array()
	var hue=Color(1.26,.714,.694,.96*fade)
	for i in n:
		var u=i/float(n-1)
		var p=m.trails[i][0]
		var width=(p-m.trails[i][1]).limit_length(105.)*(.25+.75*sin(u*2.88))
		points.append(p+width*.28)
		points.append(p-width*.68)
		uvs.append(Vector2(u,193./384.))
		uvs.append(Vector2(u,287./384.))
		tints.append(hue)
		tints.append(hue)
		if i==n-1:break
		var j=i*2
		indices.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
	RenderingServer.canvas_item_add_triangle_array(a.get_canvas_item(),indices,points,tints,uvs,
		PackedInt32Array(),PackedFloat32Array(),a.ARCS.get_rid())
	a.halo(end,SCARLET,60.,.42*fade)
	a.flare(end,IVORY,58.,.36,fade)

# A heavy robe or wing can hide a second enemy's entire wind-up. Keep
# up to two faces and raised shoulders legible in the boss silhouette.
# Each elliptical window stays with the head, not the health bar.
var sheltered=false
var watchers=[Vector4.ZERO,Vector4.ZERO]

func sightlines(master):
	var old=sheltered
	sheltered=false
	if master!=null and a.active[master.room]:
		var best=Vector2(-1.,-1.)
		var span=343. if master.has("mantle") else 182.
		watchers[0]=Vector4.ZERO
		watchers[1]=Vector4.ZERO
		for m in a.enemies:
			if m.boss or m.room!=master.room or m.p.y>master.p.y+1. or not a.can_hit(m):continue
			var d=master.p-m.p
			if absf(d.x)>span or d.y>span+27.:continue
			var head:Rect2=m.get("head_box",Rect2())
			if not head.has_area():continue
			var action=smoothstep(.0,.13,m.phase)*(1.-smoothstep(.72,.93,m.phase))
			var urgency=.66*action+1.-clampf(d.length()/(span*1.73),.0,1.)
			if urgency<=best.y:continue
			var target=m.p+head.get_center().lerp(Vector2.ZERO,.215)
			var radius=clampf(head.size.x*.53+8.,29.,47.)
			# Preserve the guardian's own face when the two line up.
			var face:Rect2=master.get("head_box",Rect2())
			var margin=INF
			if face.has_area():
				var local=target-master.p
				margin=local.distance_to(local.clamp(face.position,face.end))
			var weight=(.826+action*.15)*smoothstep(.0,radius*1.16,margin)
			if weight<.01:continue
			var mask=Vector4(target.x,target.y,1./(radius*radius),weight)
			if urgency>best.x:
				best.y=best.x
				watchers[1]=watchers[0]
				best.x=urgency
				watchers[0]=mask
			else:
				best.y=urgency
				watchers[1]=mask
			sheltered=true
	if sheltered or old:
		a.material.set_shader_parameter("bystander_a",watchers[0] if sheltered else Vector4.ZERO)
		a.material.set_shader_parameter("bystander_b",watchers[1] if sheltered else Vector4.ZERO)

func draw_body(m):
	var tint=a.light_at(m.p)
	if a.dispatch.rest>.0:tint=tint.lerp(tint*Color(.55,.58,.72),a.dispatch.sleepy(m))
	if m.arrival>.0:
		var amount=a.GATE.solid(m)
		tint.a*=amount
		a.gates.petals(m,false)
		if amount<.012:
			a.gates.petals(m,true)
			return
	if m.enraged:
		var flash=.065+.048*sin(a.time*5.)
		tint+=Color(1.,.24,.04,.0)*flash
	if m.broken>.0:tint=tint.lerp(Color(.67,1.16,1.29),.23)
	# If the sword passes behind the body, its trail also passes behind.
	var rear=m.has("edge") and m.edge.y<m.hilt.y-24.
	if rear:draw_cut(m)
	if m.get("falcon",false):a.firebird.kindle(m)
	if m.kind==AI.SPINDLE:a.silk.show(m)
	a.bestiary.draw(a,m,tint,.0,sheltered and m.boss and m.room==a.region)
	if m.arrival>.0:a.gates.petals(m,true)
	if not rear:draw_cut(m)
	flash(m)
	if m.broken>.0:
		var strength=smoothstep(.0,.3,m.broken)
		for j in 3:
			var u=a.time*5.+j*TAU/3.
			var p=m.p+Vector2(36.*cos(u),10.*sin(u)-m.top-5.)
			a.flare(p,SILVER,18.,u,strength)

func floor_impact(f):
	var u=f.t/f.len
	if f.type=="thorn":
		a.pool(f.p,Color("11081f"),78.,1.-u*u)
		a.pool(f.p,f.c,99.,.46*(1.-u))
		compass("fracture",f.p,63.,Vector2.from_angle(f.p.x),.96*(1.-u))
	if f.type=="rift":
		compass("fracture",f.p,f.val*1.34,Vector2.from_angle(f.angle),
			(1.-smoothstep(.1,.94,u))*smoothstep(.0,.056,u))

func thorn(f):
	var u=f.t/f.len
	var grow=smoothstep(.0,.159,u)
	var winddown=smoothstep(.57,1.,u)
	var height=(.22+.78*grow)*(1.-winddown)
	var d=f.p-a.hero
	var opacity=1.-smoothstep(.76,1.,u)
	if d.y>12.:
		opacity*=.38+.62*smoothstep(23.,68.,absf(d.x)+maxf(.0,d.y-84.))
	var lean=sin(f.p.x)*.084-.13*sin(u*6.)*(1.-grow)
	var scale=.76+.053*sin(f.p.x+13.)
	var extents=Vector2(160.,168.)*scale
	var uv=a.etchings[f.key]
	# Reveal from below the floor instead of stretching a complete spike.
	# The feet and cracks stay at one place for the entire attack.
	uv.size.y*=height
	extents.y*=height
	var root=Vector2(.5,.91)*extents
	a.draw_set_transform(f.p,lean)
	a.draw_texture_rect_region(a.RUNES,Rect2(-root,extents),uv,
		Color(1.11,1.08,1.07,opacity))
	a.draw_set_transform(Vector2.ZERO)
	a.flare(f.p-Vector2(0,23),f.c,95.,.2,(1.-grow)*.92)
	a.halo(f.p-Vector2(0,48.*height),f.c,73.,.36*(1.-u))
	a.threads(f.p,f.c,u*.79,63.,99.,8,.72*(1.-u))

func shards(f):
	var u=f.t/f.len
	for i in 12:
		var phi=2.4*i
		var dir=Vector2.from_angle(phi)
		var span=86.+42.*sin(i*7.42)
		var q=f.p+span*dir*(1.-pow(1.-u,2.3))+Vector2(0,-82.*u+157.*u*u)
		var size=Vector2(17.+9.*cos(i),22.+6.*sin(i))*(1.-u)
		a.rune("glass",q,size,phi+u*5.7,Color(1.,1.,1.,1.-u*u))
		if i%2:a.flare(q,SILVER,24.,phi,1.-u)
	a.halo(f.p,SILVER,130.,.35*(1.-u))
