extends RefCounted

# Suspended votive lamps. All nine rings are set into the keystones of
# the painted arches. Keep the pendulum pivot fixed as the chain sways.
const FLAMES=[Color("c585ff"),Color("ffb55b"),Color("81c9ff"),
	Color("81f3ea"),Color("ff7c54"),Color("78fedf"),Color("cc77fc"),
	Color("ffbb57"),Color("57ffee")]
const EYE_HEIGHT=[23,19,22,24,27,19,21,22,20]
const LANTERNS=preload("res://art/lanterns.png")
var a
var lamps=[]

func _init(world):
	a=world
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/pendants.json"))
	for entry in info:
		var i=int(entry[0])
		var pivot=Vector2(entry[1],entry[2])
		var cut=Rect2((i%3)*140+45,floori(i/3.)*92,50,82)
		lamps.append([pivot,entry[3],cut,i,i*.731+.17])

func draw(layer,view):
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
