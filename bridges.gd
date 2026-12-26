extends RefCounted

# Suspended votive lamps. All rings are set into the keystones of
# the painted arches. Keep the pendulum pivot fixed as the chain sways.
const FLAMES=[Color("c585ff"),Color("ffb55b"),Color("81c9ff"),
	Color("81f3ea"),Color("ff7c54"),Color("78fedf"),Color("cc77fc"),
	Color("ffbb57"),Color("57ffee"),Color("ff9ba7"),Color("52eedf"),
	Color("8698ff"),Color("ffceec")]
const EYE_HEIGHT=[23,19,22,24,27,19,21,22,20,21,19,24,20]
const LANTERNS=preload("res://art/lanterns.png")
const UNDERLIGHT=[Color("a670ff"),Color("d276ff"),Color("ffa135"),
	Color("45cede"),Color("f55f76"),Color("33edcc"),Color("ff9aac"),Color("8395fb"),Color("db98ff"),
	Color("ffbb4e"),Color("69f2de")]
var a
var lamps=[]
var windows=[]
const SCREENS=preload("res://art/parapets.png")
const STONE=Color(.953,.971,.993)
var rails=[]
var by_span=[]

func _init(world):
	a=world
	for i in a.ROADS.size():by_span.append({"bounds":Rect2(),"strips":[]})
	var panels=JSON.parse_string(FileAccess.get_file_as_string("res://art/parapets.json"))
	for entry in panels:
		var frame=Rect2(entry[0],entry[1],entry[2],entry[3])
		var at=Rect2(entry[4],entry[5],entry[2],entry[3])
		rails.append({"rail":frame,"at":at,"z":entry[6],"road":int(entry[7])})
		var span=by_span[rails[-1].road]
		span.bounds=span.bounds.merge(at) if span.strips else at
		span.strips.append(rails[-1])
	var seeds=JSON.parse_string(FileAccess.get_file_as_string("res://art/candles.json"))
	for entry in seeds:
		var p=Vector2(entry[0],entry[1])
		windows.append([p,entry[2],entry[3],fposmod(p.x*.617+p.y*.33,13.)])
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/pendants.json"))
	for entry in info:
		var i=int(entry[0])
		var pivot=Vector2(entry[1],entry[2])
		var cut=Rect2((i%3)*140+45,floori(i/3.)*92,50,82)
		lamps.append([pivot,entry[3],cut,i,i*.731+.17])

func queue(stack,view):
	# A foreground span is sloped, so use short sections instead of
	# one y-sort origin hundreds of pixels from either end.
	for span in by_span:
		if not view.intersects(span.bounds):continue
		for s in span.strips:
			if view.intersects(s.at):stack.append(s)

func draw(layer,view):
	var nearby=view.grow(41.)
	for lamp in windows:
		var tip=lamp[0]
		if not nearby.has_point(tip):continue
		var clock=a.time+lamp[3]
		var power=.74+.15*sin(clock*1.14)+.08*cos(clock*2.85)
		var gain=lamp[2]*(.82+.58*a.illuminated[lamp[1] if lamp[1]<a.WORLD.FIRST_AERIE else a.WORLD.PARENTS[lamp[1]-a.WORLD.FIRST_AERIE]])
		var tint=UNDERLIGHT[lamp[1]]
		a.halo(tip,tint,42.*gain,.37*power)
		a.flare(tip,tint,13.*gain,clock*.27,power*gain*.91)
	var fringe=view.grow(181.)
	for lamp in lamps:
		var p=lamp[0]
		if not fringe.has_point(p):continue
		var clock=a.time*sqrt(121./lamp[1])+lamp[4]
		var angle=.085*sin(clock)+.049*sin(clock*.41+lamp[4])
		var f=Vector2.DOWN.rotated(angle)
		var dist=lamp[1]*.78
		var at=p+f*dist
		var size=.72 if lamp[3]>=6 else .84
		var q=at+f*(size*EYE_HEIGHT[lamp[3]])
		var light=FLAMES[lamp[3]]
		var power=.86+.071*sin(clock*4.64)+.049*sin(clock*9.12)
		layer.draw_line(p,at,Color("060916"),2.8)
		for j in range(2,int(dist),5):
			var k=p+f*j
			layer.draw_line(k,k+f*2.,Color("6d5947"),1.)
		layer.draw_set_transform(q,angle,Vector2.ONE*size)
		layer.draw_texture_rect_region(LANTERNS,Rect2(-25,-40,50,82),lamp[2])
		layer.draw_set_transform(Vector2.ZERO)
		a.halo(p,light,37.,.19*power)
		a.halo(q,light,78.*size,.46*power)
		a.flare(q,a.IVORY,24.,.41*angle,power*.76)
		for j in 3:
			var u=fposmod(clock*.17+j*.377,1.)
			var spot=q+Vector2(12.*sin(u*5.87+4.*j),19.+42.*u)
			layer.draw_rect(Rect2(spot.round(),Vector2.ONE*1.52),Color(light,sin(u*PI)*.71))
