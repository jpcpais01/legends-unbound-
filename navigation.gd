extends RefCounted

# Chart markers, compass and the trail on a bridge all refer to the same
# nodes. Select a side quest without losing the main route to the King.
const W=preload("res://world.gd")
const SHORT=["Broken Stair","Orchid Vault","Ember Choir","The Crossing","The Spire","Quiet Garden","Vesper","Sol","Rill"]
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
	for j in [2,3,4,0,1,5,6,7,8]:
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
	return a.cleared[i] if i<6 else a.rescued[i-6]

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
	if id>=6 or not a.floors[a.region].grow(60.).has_point(a.grid(a.hero)):
		return id if open(id) else a.region
	return a.region

func reached():
	if pin<0:return false
	if stop_at==1:return complete(pin)
	return sites[pin].distance_to(a.hero)<100.

func track(i):
	pin=i if open(i) else -1
	stop_at=int(pin>=0 and not complete(pin))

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

func destination():
	if pin<0:return story()
	if pin>=6 and not a.cleared[W.PARENTS[pin-6]]:return W.PARENTS[pin-6]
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
	if pin<0:return a.quest()
	var dest=destination()
	if dest!=pin:return ("Find the Star Lotus" if dest==5 else "Clear "+SHORT[dest])
	if dest>=6 and not complete(dest):return "Find "+SHORT[dest]
	if dest==5 and not complete(dest):return "Find the Star Lotus"
	return ("Visit " if complete(dest) else "Clear ")+SHORT[dest]

func waypoints():
	var path=route()
	# Only light an outgoing road in the quiet between encounters.
	if not a.cleared[0]:return []
	if not a.hints and pin<0:return []
	if a.region<5 and a.active[a.region] and not complete(a.region):return []
	if a.region==5 and not complete(5):return []
	if path.size()==1:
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
