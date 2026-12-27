extends RefCounted

# Pixels in the survey are derived from plan.py and dressing.py.
const MAP=preload("res://art/chart.png")
const SMALL=preload("res://art/minimap.png")
const ORIGIN=Vector2(364,399)
const SCALE=.176
const INK=Color("090718")
const PROSE=[
	["Drive the thorn host from the stair.","Three bridges lead out of the ruins."],
	["Follow the silk beneath the violet moon.","Defeat the Weaver to free the Moon Seal."],
	["The Warden silenced the great organ.","Defeat him to free the Sun Seal."],
	["Two roads meet beneath the orrery.","The Keeper guards the final ascent."],
	["Break the Hollow King’s guard.","Pass beneath the arch when it opens."],
	["Find the Star Lotus under the lanterns.","It grants a blessing and fills every flask."],
	["The water holds the last bell song.","Follow its notes across the pools."],
	["A storm ray is bound to the old ship.","Break the chains of lightning."],
	["Vesper echoes the last cut of your combo.","Restore the Moon Seal or free Oryn."],
	["Sol attacks whenever you cast a spell.","Light the Sun Seal or play the bells."],
	["Rill fetches shards and each heals 9 HP.","Take the Star Lotus or play the bells."]
]
const RESTORED=[
	["The thorn host has fallen.","The bridges are clear."],
	["The Moon Seal shines again.","Vesper’s shrine is across the west bridge."],
	["The Sun Seal burns again.","Sol’s shrine lies across the east bridge."],
	["The Keeper rests beneath the orrery.","Both seals will open the last bridge."],
	["The Hollow King is gone.","Enter the arch to finish your journey."],
	["A petal rests in your flask.","Rill waits beyond the lantern tree."],
	["Bellwater sings again.","The pools remember your footsteps."],
	["The storm has passed.","The ray is free to cross the sky."]
]
const STATIONS=[
	["shroom","reactor","mint"],["wisteria","moon","purple"],
	["brazier","choir","kiln"],["pillar","orrery","lamp"],
	["chapel","crown","chapel"],["tinder","sanctuary","lanternvine"],
	["carillon0","carillon1","carillon2"],["foredeck","mainsail","stern"],
	["foxglove","perch","purple"],["candle","perch_sun","amber"],["bells","perch_tide","waterlily"]]
const OFFSETS=[Vector2(0,50),Vector2(-2,46),Vector2(2,44),Vector2(0,43),Vector2(0,42),Vector2(-4,39),Vector2(2,48),Vector2(-1,46),Vector2(-13,-50),Vector2(25,38),Vector2(0,42)]
var ui

func _init(canvas):
	ui=canvas

func color(i):
	var a=ui.a
	return a.HUES[i] if i<a.WORLD.FIRST_AERIE else a.companions.HUES[i-a.WORLD.FIRST_AERIE]

func name_of(i):
	var a=ui.a
	return a.TITLES[i] if i<a.WORLD.FIRST_AERIE else a.companions.NESTS[i-a.WORLD.FIRST_AERIE]

func coord(at,world,scale):
	return (at+(ORIGIN+world*SCALE)*scale).round()

func trail(at,source,large):
	var a=ui.a
	var nav=a.navigator
	if not a.cleared[0]:return
	var path=nav.path_to(source)
	var scale=1. if large else .25
	var tint=ui.GOLD if nav.pin<0 or source!=nav.pin else ui.TEAL
	var clock=ui.clock if large else a.time
	for i in range(1,path.size()):
		# A line of travelling points can turn corners at the Crossing.
		var left=coord(at,nav.sites[path[i-1]],scale)
		var right=coord(at,nav.sites[path[i]],scale)
		var span=left.distance_to(right)
		var steps=maxi(4,roundi(span/(16. if large else 7.)))
		ui.draw_line(left,right,Color(INK,.53),4. if large else 2.,true)
		ui.draw_line(left,right,Color(tint,.48),1.25,true)
		for j in steps:
			var u=fposmod(float(j)/steps+clock*(.29 if large else .4),1.)
			var p=left.lerp(right,u)
			var intensity=sin(u*PI)
			if large:ui.glow(p,17,17,tint,.45*intensity)
			ui.draw_circle(p,(2.3 if large else 1.53)*intensity,Color(tint,.97),true,-1.,true)

func marker(p,i):
	var a=ui.a
	var nav=a.navigator
	var tint=color(i)
	var last=nav.complete(i)
	var base=tint if nav.open(i) else tint.darkened(.42)
	var b=Rect2(p-Vector2(46,38),Vector2(92,76))
	var t=p+OFFSETS[i]
	var w=ui.size_of(nav.SHORT[i],21)
	var lab=Rect2(t-Vector2(w*.5+14,15),Vector2(w+28,31))
	ui.controls.append([b,40+i])
	ui.controls.append([lab,40+i])
	var hot=ui.active(b,40+i) or ui.active(lab,40+i)
	var selected=nav.selected==i
	if hot or selected:
		# Keep the halo outside the small pin denoting the hero.
		ui.glow(p,115.,76.,tint,.29)
		for k in range(4):
			var t0=k*PI*.5+ui.clock*.34
			ui.draw_arc(p,23.,t0,t0+1.23,12,ui.PEARL if selected else tint,1.4,true)
	var paper=Color("281b28ec") if selected else Color("060715b3")
	var edges=ui.GOLD if selected else tint if hot else Color("dab57963")
	var left=lab.position.x
	var right=lab.end.x
	var tag=PackedVector2Array([Vector2(left-6,t.y),Vector2(left,t.y-14),Vector2(right,t.y-14),
		Vector2(right+6,t.y),Vector2(right,t.y+14),Vector2(left,t.y+14),Vector2(left-6,t.y)])
	ui.draw_colored_polygon(tag,paper)
	if selected or hot:ui.draw_polyline(tag,edges,1.,true)
	else:ui.draw_line(tag[4],tag[5],edges,1.)
	ui.centered(t,nav.SHORT[i],21,ui.GOLD if selected else ui.PEARL if nav.open(i) else ui.PALE)
	if last:
		var flag=t+Vector2(-w*.5-7,-.5)
		ui.gem(flag,5.,ui.TEAL)
	if a.post.active(i) and not a.post.delivered(i):
		# The seal sits at the keeper, even if the player rotates on the
		# central diamond. Allow the seal itself to select this island.
		var pin=(p+a.post.SPOTS[i]*SCALE).round()
		ui.controls.append([Rect2(pin-Vector2(22,18),Vector2(44,36)),40+i])
		ui.glow(pin,61.,52.,INK,.94)
		ui.glow(pin,46.,44.,a.post.PULSE[i],.35+.08*sin(ui.clock*3.))
		a.post.seal(ui,pin,73.)
	if i>=a.WORLD.FIRST_AERIE:
		ui.draw_circle(p,14.,Color(INK,.74))
		a.companions.portrait(ui,i-a.WORLD.FIRST_AERIE,p,.409,-PI*.5,.13+.12*sin(ui.clock*2.+i),Color.WHITE)
		return
	var radius=12.
	var gain=.8+.15*sin(ui.clock*3.)
	if i==nav.destination():
		ui.glow(p,radius*6.,radius*5.,tint,.38*gain)
	ui.gem(p,radius+2,INK)
	ui.gem(p,radius,ui.TEAL if last else base)
	ui.gem(p,radius*.64,INK)
	if last:ui.gem(p,radius*.43,ui.TEAL)
	elif i==4 and not nav.open(i):
		ui.draw_line(p-Vector2(2,0),p+Vector2(2,0),ui.GOLD,4.)
	else:ui.gem(p,radius*.3,tint)

# All eleven little diamonds, including their dark outlines and inner
# facets, change only when the islands do. Store the triangulation on
# the GPU. The route and the pulsing ring still follow the live player.
var engraving: ArrayMesh
var state:=-1

func icons(at:Vector2,goal:int):
	var a=ui.a
	var nav=a.navigator
	var mask=0
	for i in nav.sites.size():
		if nav.complete(i):mask|=1<<i
	if mask!=state:
		state=mask
		var pins:=PackedVector2Array()
		var ink:=PackedColorArray()
		var triangles:=PackedInt32Array()
		for i in nav.sites.size():
			var p=coord(Vector2.ZERO,nav.sites[i],.25)
			var r=4.1 if i<a.WORLD.FIRST_AERIE else 3.2
			var done=nav.complete(i)
			var tint=color(i)
			if not nav.open(i):tint=tint.darkened(.42)
			var sizes=[r+2.,r,r*.64,r*.43]
			var palette=[INK,ui.TEAL if done else tint,INK,ui.TEAL]
			for j in (4 if done else 3):
				var high=Vector2(0,sizes[j])
				var wide=Vector2(sizes[j]*.74,0)
				var first=pins.size()
				pins.append_array(PackedVector2Array([p-high,p+wide,p+high,p-wide]))
				for k in 4:ink.append(palette[j])
				for k in [3,0,1,1,2,3]:triangles.append(first+k)
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=pins
		data[Mesh.ARRAY_COLOR]=ink
		data[Mesh.ARRAY_INDEX]=triangles
		engraving=ArrayMesh.new()
		engraving.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var p=coord(at,nav.sites[goal],.25)
	var r=4.1 if goal<a.WORLD.FIRST_AERIE else 3.2
	var gain=.8+.15*sin(ui.clock*3.)
	ui.glow(p,r*6.,r*5.,color(goal),.38*gain)
	ui.draw_circle(p,r+2.7,Color(ui.GOLD,gain),false,1.,true)
	ui.draw_mesh(engraving,null,Transform2D(.0,at))


func map_at(at,large):
	var a=ui.a
	var nav=a.navigator
	ui.draw_texture(MAP if large else SMALL,at)
	var scale=1. if large else .25
	var goal=nav.selected if large and nav.open(nav.selected) else nav.destination()
	if large or a.hints or nav.pin>=0:trail(at,goal,large)
	if large:
		var t=at+Vector2(18,33)
		ui.label(t,"Isles of the Spire",24,ui.PEARL,-1,ui.TITLE)
		ui.draw_line(t+Vector2(0,12),t+Vector2(126,12),Color("8e7757"))
		ui.gem(t+Vector2(128,12),4,ui.GOLD)
		var total=[int(a.cleared[1])+int(a.cleared[2]),a.rescued.count(true),a.post.count()]
		for k in 3:
			var pos=t+Vector2(0,36+k*24)
			ui.label(pos,"%d/%d"%[total[k],2 if k==0 else 3],19,ui.GOLD,-1)
			ui.label(pos+Vector2(27,0),["seals","moths","letters"][k],19,ui.PEARL,-1)
		ui.centered(at+Vector2(651,465),"N",16,ui.GOLD,0,ui.TITLE)
		ui.centered(at+Vector2(651,585),"S",16,ui.GOLD,0,ui.TITLE)
		ui.centered(at+Vector2(713,525),"E",16,ui.GOLD,0,ui.TITLE)
		ui.centered(at+Vector2(589,525),"W",16,ui.GOLD,0,ui.TITLE)
		for i in nav.sites.size():marker(coord(at,nav.sites[i],scale),i)
	else:icons(at,goal)
	if a.cleared[4]:
		var arch=coord(at,a.exit_point(),scale)
		ui.glow(arch,28.,28.,ui.GOLD,.53)
		ui.gem(arch,9. if large else 4.,ui.PEARL)
		ui.gem(arch,6. if large else 2.,Color("771056"))
	for m in a.enemies:
		if not a.can_hit(m) or a.cleared[m.room]:continue
		var point=coord(at,m.p,scale)
		var r=(4. if large else 1.9)*(1.26 if m.boss else 1.)
		ui.draw_circle(point,r+1.,INK)
		ui.draw_circle(point,r,Color("f76a61"),true,-1.,true)
	var p=coord(at,a.hero,scale)
	var r=6.9 if large else 3.4
	var strength=sin(ui.clock*4.)*.5+.5
	ui.draw_circle(p,r*2.+strength*r*.5,Color(ui.TEAL,.16+.15*strength))
	var f=a.face
	var s=f.orthogonal()
	ui.draw_colored_polygon(PackedVector2Array([p+f*r*2.35,p+f*r*.68-s*r*.91,p+f*r*.68+s*r*.91]),ui.GOLD)
	ui.draw_circle(p,r+1.4,INK,true,-1.,true)
	ui.draw_circle(p,r,ui.TEAL,true,-1.,true)
	ui.draw_circle(p,r*.56,Color.WHITE,true,-1.,true)
	if large:
		var q=at+Vector2(35,570)
		ui.draw_circle(q,6,ui.TEAL)
		ui.draw_circle(q,3,Color.WHITE)
		ui.centered(q+Vector2(14,0),"You",20,ui.PEARL,-1)
		ui.gem(q+Vector2(75,0),7,ui.TEAL)
		ui.centered(q+Vector2(87,0),"Restored",20,ui.PEARL,-1)
		if a.cleared[0]:
			var pin=at+Vector2(393,570)
			a.post.seal(ui,pin,73.)
			ui.centered(pin+Vector2(20,0),"Letters delivered" if a.post.count()==3 else "Letter to deliver",20,ui.PEARL,-1)

func miniature():
	var a=ui.a
	var nav=a.navigator
	var margin=Vector2(a.bounds.x*(.033 if a.touch else .017),a.bounds.y*(.032 if a.touch else .02)).round()
	var scale=.815 if a.touch and a.bounds.x<1460. else .903 if a.touch else .945
	var size=(SMALL.get_size()*scale).round()
	var rect=Rect2(Vector2(a.bounds.x-size.x-margin.x-7,margin.y+7),size)
	ui.map_box=rect.grow(7)
	ui.pause_box=Rect2(ui.map_box.position-Vector2(77,0),Vector2(65,65))
	ui.draw_rect(ui.map_box.grow(-4),INK)
	ui.draw_set_transform(rect.position,0.,size/SMALL.get_size())
	map_at(Vector2.ZERO,false)
	ui.draw_set_transform(Vector2.ZERO)
	ui.nine("gilt" if ui.active(ui.map_box,-2) else "edge",ui.map_box,27.)
	var center=ui.pause_box.get_center()
	ui.sprite("pause",center,74. if ui.active(ui.pause_box,-2) else 69.)
	var right=ui.map_box.end
	if ui.chief and a.active[a.region] and nav.pin<0:
		# The boss bar already names the active threat. Keep the four
		# corners clear of duplicate quest text while dodging.
		return
	var aim=nav.objective()
	var w=maxf(148.,ui.size_of(aim,21)+44.)
	var tint=ui.TEAL if nav.pin>=0 else ui.GOLD
	var text=right+Vector2(-7,50)
	ui.glow(text-Vector2(w*.5,13),w*2.,104.,Color("070614"),.91)
	var here=nav.nearest()
	ui.label(text-Vector2(17,30),nav.SHORT[here] if here<a.WORLD.FIRST_AERIE else name_of(here),19,tint,1)
	ui.gem(text-Vector2(2,36),6,tint)
	ui.gem(text-Vector2(2,36),3,INK)
	ui.draw_line(text-Vector2(w,23),text-Vector2(0,23),Color("958264"))
	ui.label(text,aim,21,ui.PEARL,1)

func cameo(p,i):
	var a=ui.a
	var tint=color(i)
	var nest=i>=a.WORLD.FIRST_AERIE
	var origin=p+Vector2(0,89)
	ui.glow(p,398.,234.,tint,.29)
	for r in [90.,97.,118.]:
		ui.draw_arc(p,r,-2.97,-.17,64,Color(tint,.21 if r!=97. else .52),1.,true)
	for k in 27:
		var v=fposmod(k*.613+ui.clock*.062,1.)
		var t=p+Vector2(155.*sin(k*4.793),137.-v*232.)
		ui.draw_circle(t,1.3,Color(tint,sin(PI*v)*.73))
	for j in [0,2,1]:
		var tex=a.timbers[STATIONS[i][j]]
		var h=[79.,180.,71.][j]
		if i==4 and j!=1:h=164.
		if i==a.BELLWATER and j!=1:h=114.
		if i==a.WRECK:h=[123.,174.,140.][j]
		if i==1 and j==0:h=124.
		if nest and j==1:h=140.
		var extent=(tex.get_size()*(h/tex.get_height())).round()
		var base=origin+Vector2((j-1)*110,0)
		var upper=base-Vector2(extent.x*.5,extent.y)
		ui.glow(base,extent.x,32,INK,.89)
		ui.draw_texture_rect(tex,Rect2(upper.round(),extent),false,Color.WHITE if j==1 else Color("b3a3b7"))
		if i==a.BELLWATER:
			a.music_box.swing(ui,a,j,base,h/300.,ui.clock,Vector2(.126*sin(ui.clock*4.+j),.17*sin(ui.clock*4.-j)),1.)
	ui.glow(origin+Vector2(0,11),336,44,Color("080813"),.83)
	if a.post.active(i):
		var resident=origin+Vector2(-61 if i!=2 else 63,2)
		ui.glow(resident-Vector2(0,49),136.,182.,INK,.82)
		a.post.portrait(ui,i,resident,a.post.delivered(i))
	if nest:
		var q=p-Vector2(0,41+4.*sin(ui.clock*2.7))
		ui.glow(q,150,108,tint,.64)
		a.companions.portrait(ui,i-a.WORLD.FIRST_AERIE,q,1.04,-PI*.5,ui.clock*.64)
	else:
		var g=p-Vector2([19,0,1,1,0,44,0,0][i],[4,20,19,24,64,0,22,10][i])
		ui.glow(g,82.,83.,tint,.3+.14*sin(ui.clock*2.))

func detail():
	var a=ui.a
	var nav=a.navigator
	if nav.selected<0:nav.selected=nav.start()
	var i=nav.selected
	var box=Rect2(a.center-Vector2(580,312),Vector2(1160,624))
	var at=box.position+Vector2(8,8)
	ui.plate(box,Color("0c0b19f9"))
	map_at(at,true)
	ui.nine("edge",Rect2(at,MAP.get_size()).grow(7.))
	var top=box.position+Vector2(949,0)
	var ink=color(i)
	var done=nav.complete(i)
	var locked=not nav.open(i)
	var status="Cleared" if done else "Guardian" if i<5 else "Sanctuary" if i==5 else "Star moth"
	if i==a.BELLWATER:status="Bell song" if not done else "Song restored"
	elif i==a.WRECK:status="Storm ray" if not done else "Ray released"
	elif i>=a.WORLD.FIRST_AERIE:status=a.companions.NAMES[i-a.WORLD.FIRST_AERIE]+("   ·   Companion" if done else "   ·   Star moth")
	elif i<5 and not done:status=ui.BOSS[i]
	elif done and i==5:status="Lotus claimed"
	elif a.post.active(i):status=("Delivered to " if a.post.delivered(i) else "Letter for ")+a.post.NAMES[i]
	ui.centered(top+Vector2(0,53),name_of(i),26,ui.PEARL,0,ui.TITLE)
	ui.centered(top+Vector2(0,89),status,22,ink)
	cameo(top+Vector2(0,218),i)
	ui.sprite("ornament",top+Vector2(0,331))
	var body=PROSE[i]
	if done:
		if i>=a.WORLD.FIRST_AERIE:body=["Flying at your side.",a.companions.TALENTS[i-a.WORLD.FIRST_AERIE]+"."]
		else:body=RESTORED[i].duplicate()
		if i in a.WORLD.PARENTS:
			var slot=a.WORLD.PARENTS.find(i)
			if a.rescued[slot]:body[1]=a.companions.NAMES[slot]+" now travels with you."
		if a.post.active(i) and not a.post.delivered(i):
			body[0]="Stand by "+a.post.NAMES[i]+" to deliver the letter."
	elif i>=a.WORLD.FIRST_AERIE and a.cleared[a.navigator.host(i-a.WORLD.FIRST_AERIE)]:
		body=body.duplicate()
		body[1]="Approach the shrine to make a friend."
	for k in 2:
		ui.centered(top+Vector2(0,370+29*k),body[k],21,ui.PEARL)
	var here=nav.nearest()
	var context="Route through "+nav.SHORT[nav.path_to(i)[1]] if nav.path_to(i).size()>2 else "One bridge away"
	if i==here:context="You are here"
	if locked:context="Restore both seals and the Crossing" if i==4 and a.cleared[0] else "First clear the Broken Stair"
	elif nav.pin==i:context="Marked on your compass"
	elif i==a.checkpoint and a.roost<0 or (i>=a.WORLD.FIRST_AERIE and a.roost==i-a.WORLD.FIRST_AERIE):context="Last checkpoint"
	ui.centered(top+Vector2(0,447),context,21,ink)
	if locked or i==here and not nav.waiting(i):
		if nav.pin<0:
			ui.centered(top+Vector2(0,505),"Select an island to mark a path.",20,ui.PALE)
		else:ui.button(top+Vector2(0,507),322,"Clear marker",10,"primary")
	else:
		var action="Find "+a.post.NAMES[i] if nav.waiting(i) else "Mark this path"
		ui.button(top+Vector2(0,507),322,"Clear marker" if i==nav.pin else action,10,"primary")
	ui.button(top+Vector2(0,573),322,"Return",0)
