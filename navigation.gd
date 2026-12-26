extends RefCounted

# Chart markers, compass and the trail on a bridge all refer to the same
# nodes. Select a side quest without losing the main route to the King.
const W=preload("res://world.gd")
const SHORT=["Broken Stair","Orchid Vault","Ember Choir","The Crossing","The Spire","Quiet Garden","Bellwater","Wreck of Dawn","Vesper","Sol","Rill"]
var a
var sites=[]
var paths=[]
var pin=-1
var selected=-1
var stop_at=-1

func _init(world):
	a=world

func prepare():
	sites=a.centers+a.aeries
	# Both routes between the seals are the same length. Prefer the
	# Crossing to immediately sending the player back to the first room.
	var edges=[]
	for i in sites.size():edges.append([])
	for j in [2,3,4,0,1]+range(5,W.LINKS.size()):
		var pair=W.LINKS[j]
		edges[pair[0]].append(pair[1])
		edges[pair[1]].append(pair[0])
	for i in sites.size():
		var row=[]
		row.resize(sites.size())
		row[i]=[i]
		var todo=[i]
		while not todo.is_empty():
			var from=todo.pop_front()
			for q in edges[from]:
				if row[q]!=null:continue
				row[q]=row[from]+[q]
				todo.append(q)
		paths.append(row)

func reset():
	pin=-1
	selected=-1
	stop_at=-1

func open(i):
	if i==0:return true
	if not a.cleared[0]:return false
	if i==4:return a.cleared[1] and a.cleared[2] and a.cleared[3]
	return true

func complete(i):
	return a.cleared[i] if i<W.FIRST_AERIE else a.rescued[i-W.FIRST_AERIE]

func nearest():
	var p=a.grid(a.hero)
	var d=INF
	var node=a.region
	for i in sites.size():
		var c=a.floors[i].get_center().distance_squared_to(p)
		if c<d:
			d=c
			node=i
	return node

func start():
	if not a.cleared[0]:return 0
	# When traversing a long bridge, keep the first leg attached to the
	# actual entrance. A nest's parent stays the combat room throughout.
	var id=nearest()
	if id>=W.FIRST_AERIE or not a.floors[a.region].grow(60.).has_point(a.grid(a.hero)):
		return id if open(id) else a.region
	return a.region

func waiting(i:int)->bool:
	return a.post.active(i) and not a.post.delivered(i)

func reached():
	if pin<0:return false
	if stop_at==2:return not waiting(pin)
	if stop_at==1:return complete(pin)
	return sites[pin].distance_to(a.hero)<100.

func track(i):
	pin=i if i>=0 and i<W.SITE_COUNT and open(i) else -1
	stop_at=2 if waiting(pin) else int(pin>=0 and not complete(pin))

func check():
	if pin>=0 and (reached() or not open(pin)):
		pin=-1
		stop_at=-1

func story():
	if not a.cleared[0]:return 0
	if a.region in [1,2,3] and not a.cleared[a.region]:return a.region
	if not a.cleared[1] and not a.cleared[2]:return 2 if a.hero.x>0 else 1
	if not a.cleared[1]:return 1
	if not a.cleared[2]:return 2
	if not a.cleared[3]:return 3
	return 4

func host(slot:int)->int:
	# A moth can be reached from either of its neighboring courts.
	# Prefer the unlocked path we came from when both sides are lit.
	var first=W.PARENTS[slot]
	var second=a.WRECK if slot==0 else a.BELLWATER
	if a.cleared[first]!=a.cleared[second]:return first if a.cleared[first] else second
	if a.region in [first,second]:return a.region
	return second if path_to(second).size()<path_to(first).size() else first

func destination():
	if pin<0:return story()
	if pin>=W.FIRST_AERIE:
		var parent=host(pin-W.FIRST_AERIE)
		if not a.cleared[parent]:return parent
	return pin

func path_to(id):
	var first=start()
	return paths[first][id]

func route():
	return path_to(destination())

func step():
	var path=route()
	return path[1] if path.size()>=2 else path[0]

func objective():
	if a.region==a.WRECK and not complete(a.WRECK) and pin in [-1,a.WRECK]:return "Break the chains"
	if a.music_box.nearby and not a.cleared[a.BELLWATER] and pin in [-1,a.BELLWATER]:return a.music_box.goal()
	if pin<0:return a.quest()
	var dest=destination()
	if stop_at==2:
		return "Stand by "+a.post.NAMES[pin] if a.post.target==pin else "Find "+a.post.NAMES[pin]+" in "+SHORT[pin]
	if dest!=pin:
		if dest==a.WRECK:return "Free the storm ray"
		if dest==a.BELLWATER:return "Play the bells"
		return ("Find the Star Lotus" if dest==5 else "Clear "+SHORT[dest])
	if dest>=W.FIRST_AERIE and not complete(dest):return "Find "+SHORT[dest]
	if dest==5 and not complete(dest):return "Find the Star Lotus"
	if dest==a.BELLWATER and not complete(dest):return "Play the bells"
	if dest==a.WRECK and not complete(dest):return "Free the storm ray"
	return ("Visit " if complete(dest) else "Clear ")+SHORT[dest]

func waypoints():
	var path=route()
	# Only light an outgoing road in the quiet between encounters.
	if not a.cleared[0]:return []
	if not a.hints and pin<0:return []
	if (a.region<5 or a.region==a.WRECK) and a.active[a.region] and not complete(a.region):return []
	if a.region==5 and not complete(5):return []
	if a.music_box.nearby and not complete(a.BELLWATER) and pin in [-1,a.BELLWATER]:return []
	if path.size()==1:
		if pin>=0 and stop_at==2 and waiting(pin):
			var end=a.post.spots[pin]
			if a.visible_line(a.hero,end):return [a.hero,end]
			return [a.hero,sites[pin]]
		if path[0]==4 and complete(4):return [a.centers[4],a.exit_point()]
		return []
	return [sites[path[0]],sites[path[1]]]

func waylight():
	var leg=waypoints()
	if not leg:return
	var road=leg[0].direction_to(leg[1])
	var length=leg[0].distance_to(leg[1])
	var forward=(a.hero-leg[0]).dot(road)
	var end=145. if length>430. else 35.
	var midleg=clampf(length*.44,77.,465.)
	var begin=maxf(midleg-112.,forward+103.)
	var travelled=clampf((begin-midleg+95.)*.68,.0,151.)
	if begin>=length-end:return
	var tint=a.AQUA if pin>=0 else a.GOLD
	var span=minf(length-begin-end,224.-travelled*.34)
	var lean=Vector2(road.x,road.y/a.FLOOR_Y).normalized()
	var wing=lean.orthogonal()
	var slope=Vector2(1.,a.FLOOR_Y)
	for i in 4:
		var t=fposmod(a.time*.33+float(i)/4.,1.)
		var p=leg[0]+road*(begin+t*span)
		var d=p.distance_to(a.hero)
		if d>648.:continue
		var strength=sin(t*PI)*smoothstep(80.,128.,d)*(1.-smoothstep(505.,648.,d))
		if strength<.03:continue
		var v=p-lean*12.*slope
		a.pool(p,tint,42.,.31*strength)
		a.flare(p,tint,27.,a.time*.4,.66*strength)
		for s in [-1,1]:
			var outer=v+wing*8.*s*slope
			a.paper.draw_line(outer,p,Color(tint,strength*.76),1.6,true)
			a.paper.draw_line(outer+lean*5.*slope,p,Color(a.IVORY,strength*.61),1.,true)
