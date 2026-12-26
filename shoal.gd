extends RefCounted

const BODY=preload("res://art/pilgrims.png")
const DRIFT=Vector2(1.,-.51)
const HUES=[Color("5887cb"),Color("aa83f7"),Color("61e6da")]
const INK=[Color(.94,.94,1.),Color(1.58,.81,1.18),Color(.83,1.23,.89)]
var frames:Array[Rect2]=[]
var dest:Array[Rect2]=[]
var a
var schools=[]
var next=0.
var trail=[]

func _init(world):
	a=world
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/pilgrims.json"))
	for entry in info:
		var sz=Vector2(entry[2],entry[3])
		frames.append(Rect2(Vector2(entry[0],entry[1]),sz))
		dest.append(Rect2(Vector2(entry[4],entry[5]),sz))

func reset():
	schools.clear()
	trail.clear()
	next=.0

func tick():
	while schools and a.time>schools[0].start+12.:schools.pop_front()
	if a.time<next or not a.cleared[0]:return
	var cell=a.grid(a.hero)
	for i in a.ROADS.size():
		var road=a.ROADS[i]
		var side=i>=6 and i<9
		if not road.grow(26.).has_point(cell):continue
		if i in trail and not side:continue
		# The rays can be seen in the gaps *beside* the pier. Cross
		# beneath an east-west span and run with a north-south span.
		var at=a.plane(road.get_center())
		var along=road.size.y>road.size.x
		var pos=at+Vector2(-451.,249.) if not along else at-Vector2(554.,54.)
		if i in [2,4]:pos=at+Vector2(-199.,403.)
		if i==5:pos=Vector2(-982.,271.)
		if i>=9:pos=at+Vector2(-460.,196.)
		# Local currents carry a second, smaller school over each eyrie.
		if side:
			pos=a.aeries[i-6]+Vector2(-399.,44.)
		schools.append({"start":a.time,"at":pos,"scale":1.13 if side else 1.08,
			"pace":118. if side else 119. if along else 161.,"id":i,"hue":i%3})
		next=a.time+(14. if side else 18.)
		if i not in trail:trail.append(i)
		return

func drift(layer,view):
	var fringe=view.grow(332.)
	for school in schools:
		var age=a.time-school.start
		var n=school.id
		for i in [2,1,0]:
			var u=age-.63*i
			if u<.0:continue
			var rate=school.pace-8.*i
			var phase=u*(.585+i*.08)+73.31*i+n*.267
			var breath=sin(phase*TAU)
			var scale=school.scale*[1.,.51,.63][i]
			var horizontal=u*rate
			var up=20.*sin(u*.85+i)+3.6*breath
			var center=school.at+DRIFT*horizontal+Vector2(.0,up)
			if i==1:center+=Vector2(-59.,-44.)
			elif i==2:center+=Vector2(38.,64.)
			var depth=.32-.125*scale
			var p=center+(a.focus-center)*depth
			if not fringe.has_point(p):continue
			var tilt=.083*cos(u*.85)-.039*breath
			var power=smoothstep(.0,1.63,u)*(1.-smoothstep(8.,10.4,u))
			if power<.008:continue
			var fade=(.44+.23*scale)*power
			var ink=HUES[school.hue]
			var frame=floori(fposmod(phase,1.)*frames.size())
			a.halo(p,ink,205.*scale,.18*fade)
			var shade=INK[school.hue].lerp(ink,.13)
			layer.draw_set_transform(p.round(),tilt,Vector2.ONE*scale)
			layer.draw_texture_rect_region(BODY,dest[frame],frames[frame],Color(shade,fade))
			layer.draw_set_transform(Vector2.ZERO)
			var crest=p+Vector2(12.,-19.+breath*3.)*scale
			a.halo(crest,a.AQUA,46.*scale,fade*.33)
			a.flare(crest,a.IVORY,19.*scale,a.time*.58,power*.46)
			# Shed a few dim scales on the upstroke. Use a world clock so
			# hidden sprites need neither simulation nor particle storage.
			for j in 17:
				var t=fposmod(j*.63+i*.7+a.time*.48,1.)
				var q=p+Vector2(-52.-t*214.,22.+t*(75.+51.*sin(j*3.93)))*scale
				var hue=ink.lerp(a.AQUA,.34)
				layer.draw_rect(Rect2(q.round(),Vector2.ONE*2.),Color(hue,sin(t*PI)*fade))
				if j%6==0:a.flare(q,hue,14.*scale,t,fade*sin(t*PI))
