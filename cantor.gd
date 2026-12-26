extends RefCounted

# A water spirit conducts from the shallowest shelf. The finger and the
# strand of light share a pose. The last glint reaches the sound bow on
# the same clock tick as the note, independent of the display rate.
const ATLAS=preload("res://art/iona.png")
const VOICE=Color("f9d5a5")
const PEARL=Color("a7ffed")
const TEACH=.23
var a
var p:=Vector2.ZERO
var dir=Vector2.RIGHT
var key=0
var lift=.0
var speed=.0
var wake=.0
var gesture=-1
var part=Vector2.ZERO
var faded=-100.
var source=Vector2.ZERO
var origin=Vector2.ZERO
var destination=Vector2.ZERO
var due=-100.
var next_note=-1
var rects:Array[Rect2]=[]
var dest:Array[Rect2]=[]
var tips=PackedVector2Array()

func _init(world):
	a=world
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/iona.json"))
	var hand=JSON.parse_string(FileAccess.get_file_as_string("res://art/fingers.json"))
	for j in info.cels.size():
		var ink=info.cels[j]
		var size=Vector2(ink[2],ink[3])
		rects.append(Rect2(Vector2(ink[0],ink[1]),size))
		dest.append(Rect2(Vector2(ink[4],ink[5]),size))
		tips.append(Vector2(hand[j][0],hand[j][1]))

func reset():
	p=a.centers[a.BELLWATER]+a.music_box.SEAT
	part=Vector2.ZERO
	faded=-100.
	dir=Vector2.RIGHT.rotated(-.67)
	lift=.0
	gesture=-1
	wake=.0
	due=-100.
	speed=.0
	picture()

func picture():
	var angle=posmod(roundi(dir.angle()*8./PI),16)
	var frame=16+roundi(lift*13.) if lift>.03 else floori(fposmod(a.time*6.28,16.))
	key=frame*16+angle
	source=p.round()+tips[key]

func cue_point(i:int):
	var frame=a.music_box.towers[i]
	return frame.p-Vector2(0,104)*frame.s

func dismiss():
	if due>a.time and next_note>=0:
		# An early answer breaks the light before it can hit the wrong bell.
		faded=a.time
		gesture=-1

func tick(dt:float):
	if not Rect2(-a.position,a.bounds).grow(313.).has_point(p):return
	var book=a.music_box
	var center=a.centers[a.BELLWATER]
	var target=center+Vector2(-79.+25.*sin(a.time*.68),145.+9.*sin(a.time*.91))
	var drift=a.velocity.limit_length(345.)
	var d=(a.hero+drift*.207-target)*Vector2(1.,1.4)
	# Pick a bank on approach, then stay on that bank as the Courier
	# passes. Predict the crossing so we move before their boots arrive.
	if d.length_squared()>24180.:
		part=Vector2.ZERO
	elif part==Vector2.ZERO:
		if absf(drift.x)>112. and absf(drift.y)<71.:
			part=Vector2(-12.,-51. if d.y>=0. else 45.)
		else:part=Vector2(-91. if d.x>0. else 94.,5.)
	# If the player turns towards the chosen bank, let her slip
	# behind their turn instead of racing them to the edge of the pool.
	if absf(part.x)>50. and signf(drift.x)==signf(part.x) and absf(drift.x)>110.:
		part=Vector2(12.*signf(part.x),49. if drift.y<.0 else -53.)
	var prior=p
	var avoid=1.-smoothstep(56.,153.,d.length())
	var goal=target+part*avoid
	goal.y=clampf(goal.y,center.y+86.,center.y+195.)
	# Steer towards the nearer side of the player's *path*. Choosing
	# a side relative only to the current feet sent Iona back into
	# a fast turn as soon as the Courier was level with her.
	var flat=Vector2(1.,1.51)
	var course=drift*flat
	var delta=(p-a.hero)*flat
	var ahead=clampf(delta.dot(course)/maxf(1.,course.length_squared()),.0,.38)
	var lane=delta-course*ahead
	var overlap=1.-smoothstep(42.,116.,delta.length())
	var margin=1.-smoothstep(55.,103.,lane.length())
	if margin>.0 and delta.length_squared()<25000.:
		var side=lane.normalized() if lane.length()>1. else course.orthogonal().normalized()
		var step_away=a.hero+(course*ahead+side*87.)/flat
		goal=goal.lerp(step_away,margin*(1.-smoothstep(100.,158.,delta.length())))
	goal.x=clampf(goal.x,center.x-215.,center.x+102.)
	goal.y=clampf(goal.y,center.y+81.,center.y+202.)
	p=p.lerp(goal,1.-exp(-dt*(3.25+3.75*avoid+4.4*overlap)))
	if delta.length_squared()<2401. and a.dash<=.0:
		var offset=(p-a.hero)*flat
		if offset.length_squared()>.0 and offset.length_squared()<2401.:
			var clear=a.hero+offset.normalized()*49./flat
			p=p.move_toward(clear,dt*232.)
	speed=lerpf(speed,clampf(prior.distance_to(p)/(maxf(.001,dt)*136.),.0,1.),minf(1.,dt*5.7))
	if wake<=a.time and p.distance_squared_to(a.hero)<372100.:
		a.pond.ripple(p,46.+speed*22.,.27,PEARL,1.66)
		wake=a.time+.91-speed*.64
	var watch=book.nearby and book.step<book.score.size()
	var delay=book.next-a.time
	var capture=-1
	if watch and delay<=.41:
		if book.repeat>=0:capture=book.score[book.repeat]
		elif a.hints or a.time-book.missed<2.:capture=book.score[book.step]
	if capture>=0:gesture=capture
	elif due<a.time-.145:gesture=-1
	goal=p.direction_to(a.hero)
	if gesture>=0:
		goal=p.direction_to(book.towers[gesture].p)
	elif p.distance_squared_to(a.hero)>244036.:
		goal=Vector2.RIGHT.rotated(-.57+.29*sin(a.time*.61))
	if goal.length_squared()>.1:
		dir=dir.rotated(clampf(dir.angle_to(goal),-8.8*dt,8.8*dt)).normalized()
	lift=move_toward(lift,1. if gesture>=0 or a.time-book.solved<1.38 else .0,dt*(6.09 if gesture>=0 else 4.7))
	picture()
	if capture>=0 and delay<=TEACH and due!=book.next:
		faded=-100.
		origin=source
		due=book.next
		destination=cue_point(capture)
		next_note=capture

func queue(stack,view):
	if not view.grow(168.).has_point(p):return
	stack.append({"z":p.y,"singer":true})
	# A broken ellipse underneath the visible skirt. Two pearls skirt it.
	var breath=.5+.5*sin(a.time*2.7)
	a.pool(p,PEARL,114.,.12+.05*breath)
	a.draw_set_transform(p.round(),0.,Vector2(1.,.51))
	a.draw_circle(Vector2.ZERO,31.,Color("09162e77"))
	for j in 3:
		var t=a.time*.37+TAU*j/3.
		a.draw_arc(Vector2.ZERO,32.+breath,t,t+1.29,11,Color(PEARL,.67),1.81,true)
	a.draw_set_transform(Vector2.ZERO)

func paint():
	var v=p-a.hero
	var coverage=1.
	if v.y>.0:
		var side=absf(v.x)
		coverage=.21+.79*smoothstep(29.,74.,side+.47*maxf(0.,v.y-92.))
	var c=a.light_at(p).lerp(Color(1.09,1.,1.02),.71)
	var pulse=.5+.5*sin(a.time*2.57)
	var upper=p-Vector2(0,96)
	a.halo(upper,PEARL,108.,.14*coverage)
	var d=dest[key]
	a.draw_texture_rect_region(ATLAS,Rect2(p.round()+d.position,d.size),rects[key],Color(c,coverage))
	var tone=VOICE if gesture<0 else a.music_box.TINT[gesture]
	var light=(.25+.41*pulse+.39*lift)*coverage
	a.halo(source,tone,56.,light*.57)
	a.flare(source,tone,26.+lift*13.,a.time*.94,light)
	a.draw_circle(source,1.56,Color(a.IVORY,light))
	var book=a.music_box
	if book.nearby and coverage>.75 and book.instructor and upper.distance_to(a.hero-Vector2(0,54))>82.:
		var label=upper-Vector2(0,54)
		a.txt(label,"Iona",18,a.IVORY)

func trace():
	var u=1.-(due-a.time)/TEACH
	if u<.0 or u>1.27 or next_note<0:return
	var fade=1.-smoothstep(.0,.08,a.time-faded) if faded>.0 else 1.
	if fade<=.0:return
	var hue=a.music_box.TINT[next_note]
	var prev=Vector2.ZERO
	for j in 9:
		var z=clampf(u-.034*j,.0,1.)
		var gain=fade*(1.-j*.11)*(1.-smoothstep(.97,1.27,u))
		var at=origin.lerp(destination,z)-Vector2(0,51.*sin(z*PI))
		if j>0:a.draw_line(prev,at,Color(hue,.78*gain),2.*gain,true)
		else:
			a.halo(at,hue,51.,gain*.86)
			a.flare(at,a.IVORY,29.,a.time*2.,gain)
		prev=at

