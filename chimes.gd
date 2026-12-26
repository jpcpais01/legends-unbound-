extends RefCounted

# A call and response, played entirely with the usual movement controls.
# The same carved moon, bloom and tide appear on the brass, the stepping
# stones and the score. There is no timer, and no penalty for a missed note.
const TINT=[Color("e5a1ff"),Color("ffb28a"),Color("6dffdb")]
const NOTES=["alba","petal","foam"]
const WORDS=["Moon","Blossom","Tide"]
const BRONZE=Color("dfaf6c")
const PATHS=[[0,2,1,0],[1,0,2,0,1],[2,1,2,0,1],[0,1,2,1,0,2]]
const PAD=preload("res://art/carp.png")
const SEAT=Vector2(-81.,146.)
const MOUTH=Vector2(0,-156)
var a
var singer
var stones=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var towers=[null,null,null]
var heard=[-20.,-20.,-20.]
var struck=[-20.,-20.,-20.]
var played=[-20.,-20.,-20.]
var score=[]
var seat:Vector2
var step=0
var touching=-1
var repeat=-1
var next=.0
var missed=-100.
var first=-100.
var last=-100.
var reply=-100.
var solved=-100.
var nearby=false
var opacity=.0
var instructor=false

func _init(world):
	a=world
	singer=preload("res://cantor.gd").new(a)

func bind(tower):
	var i=tower.key.right(1).to_int()
	towers[i]=tower
	stones[i]=tower.p+Vector2(0,40 if i!=1 else 45)
	seat=a.centers[a.BELLWATER]+SEAT

func reset():
	singer.reset()
	seat=singer.p
	score=PATHS[posmod(a.ascension,PATHS.size())]
	first=-100.
	last=-100.
	reply=-100.
	solved=-100.
	missed=-100.
	next=.0
	step=score.size() if a.cleared[a.BELLWATER] else 0
	nearby=false
	instructor=false
	touching=-1
	repeat=-1
	opacity=.0
	heard.fill(-100.)
	played.fill(-100.)
	struck.fill(-100.)

func local()->bool:
	return a.region==a.BELLWATER and a.ground_distance(a.centers[a.BELLWATER],a.hero)<675.

func listen():
	singer.dismiss()
	first=a.time
	repeat=step
	next=a.time+.33

func note(i:int,echo:bool):
	var t=a.time
	var s=towers[i]
	heard[i]=t
	if echo:played[i]=t
	else:struck[i]=t
	var world=s.p+Vector2(0,-92)*s.s
	# Keep the answer intelligible when a bell is off the side of a
	# narrow screen. Preview is heard from the keeper, reply from brass.
	a.sound(NOTES[i],-7.5 if echo else -4.4,1.,seat.lerp(world,.22) if echo else world,1)
	a.pond.ripple(stones[i],144. if echo else 201.,.71 if echo else .98,TINT[i],.94)
	if not echo:a.sparks(world,TINT[i],7,.59,Vector2.UP)

func hit(i:int):
	note(i,false)
	if step>=score.size():return
	singer.dismiss()
	repeat=-1
	last=a.time
	if i!=score[step]:
		missed=a.time
		next=a.time+1.26
		return
	step+=1
	next=a.time+3.46
	missed=-100.
	reply=a.time
	if step==score.size():complete()

func complete():
	if a.cleared[a.BELLWATER]:return
	solved=a.time
	next=a.time+.31
	a.cleared[a.BELLWATER]=true
	a.checkpoint=a.BELLWATER
	a.roost=-1
	a.rites.light(a.BELLWATER)
	a.hero_hp=a.maximum()
	a.energy=100.
	var first=not a.records.get("bellwater",false)
	a.records["bellwater"]=true
	a.ring_fx(a.centers[a.BELLWATER],a.AQUA,316.,1.4)
	a.sound("song",-4.,1.,seat,2)
	a.note("Glassreed and Tidesilk unlocked" if first else "Bellwater   ·   Checkpoint")
	a.save()

func tick(dt:float):
	seat=singer.p
	var active=local()
	opacity=move_toward(opacity,1. if active else .0,dt*4.)
	if not active:
		if nearby:singer.dismiss()
		repeat=-1
		nearby=false
		instructor=false
		touching=-1
		return
	if not nearby:
		nearby=true
		if step<score.size():listen()
	var on= -1
	for j in 3:
		var gap=a.hero-stones[j]
		var d=gap.x*gap.x+gap.y*gap.y*3.2
		if d<(78.*78. if touching==j else 62.*62.):on=j
	if on!=touching:
		touching=on
		if touching>=0:hit(touching)
	# Listening is anchored to the shallow dais. A polite sidestep
	# must never move the interaction away from the approaching player.
	var gap=minf(a.ground_distance(a.hero,seat),a.ground_distance(a.hero,a.centers[a.BELLWATER]+SEAT))
	var close=gap<(131. if instructor else 91.)
	if close and not instructor:
		if step<score.size() and repeat<0 and a.time-last>1.62:listen()
	instructor=close
	if step>=score.size():return
	if repeat>=0:
		if a.time>=next:
			note(score[repeat],true)
			next+=.72
			repeat+=1
			if repeat>=score.size():
				repeat=-1
				next=a.time+5.73
	elif a.time>=next:
		if a.hints or a.time-missed<2.:note(score[step],true)
		next=a.time+6.53

func goal():
	if a.cleared[a.BELLWATER]:return "Bellwater sings"
	return "Echo the bell song" if repeat>=0 else "Play "+WORDS[score[step]]

func lighting():
	if opacity<=.0:return
	for i in 3:
		var life=1.-smoothstep(.0,1.4,a.time-heard[i])
		if life>.01:a.bounce(stones[i]-Vector2(0,60),TINT[i],213.,life*.84)
	if a.time-solved<2.1:a.bounce(seat,TINT[2],266.,.72*(1.-smoothstep(.3,2.1,a.time-solved)))

static func swing(canvas,world,i,base,scale,phase,motion,gain,foreground=false):
	var tilt=.017*sin(phase*1.6+i)+motion.x
	var brass=world.timbers["voice"+str(i)]
	var heart=world.timbers["clapper"+str(i)]
	var axis=(base+MOUTH*scale).round()
	var arm=axis+Vector2.DOWN.rotated(tilt)*(65.*scale)
	var texture_scale=Vector2.ONE*(scale*.93)
	var red=7. if foreground else 1.
	canvas.draw_set_transform(arm,tilt+motion.y+.027*sin(phase*1.91+i),texture_scale)
	canvas.draw_texture(heart,Vector2(-17,-2),Color(red,.98,.93,gain))
	canvas.draw_set_transform(axis,tilt,texture_scale)
	canvas.draw_texture(brass,Vector2(-57,-6),Color(red,1.,1.,gain))
	canvas.draw_set_transform(Vector2.ZERO)

func shell(tower,actors,foreground):
	var i=tower.key.right(1).to_int()
	var since=a.time-heard[i]
	var warm=a.time-struck[i]<a.time-played[i]
	var force=1. if warm else .64
	var r=tower.s
	var source=tower.p-Vector2(0,105)*r
	var coverage=1.
	for p in actors:coverage*=1.-.89*a.light_cover(p,source,Vector2(1.,.76),33.,92.)
	var arc=Vector2.ZERO
	if since<2.75:
		var angle=since*(14.3+i*1.31)
		arc.x=-sin(angle)*exp(-1.73*since)*.289*force
		arc.y=sin(angle*1.47)*exp(-1.41*since)*.51*force
	swing(a,a,i,tower.p,r,a.time,arc,coverage,foreground)
	var pulse=1.-smoothstep(.0,1.3,since)
	var tint=TINT[i]
	if pulse>.0:
		var point=tower.p-Vector2(0,156)*r+Vector2.DOWN.rotated(arc.x)*52.*r
		a.halo(point,tint,147.*r,pulse*.62*coverage)
		a.flare(point,a.IVORY,66.*r,a.time,pulse*coverage)
		var radius=36.+62.*since
		for j in 2:
			var start=j*PI-.34
			a.draw_arc(point,radius,start,start+.68,11,Color(tint,pulse*.61*coverage),1.6,true)

func inlay(view):
	for i in 3:
		var p=stones[i]
		if not view.grow(88.).has_point(p):continue
		var strength=1.-smoothstep(.0,1.21,a.time-heard[i])
		var glow=.0
		if a.cleared[a.BELLWATER]:glow=.34+.17*sin(a.time*2.7-i)
		elif nearby and step<score.size() and i==score[step] and repeat<0:
			glow=.62+.21*sin(a.time*4.2) if a.hints else .16
		var gain=.78+.21*opacity
		var b=Rect2(p-Vector2(86,42),Vector2(172,88))
		a.pool(p,TINT[i],157.,.15+.22*strength+.14*glow)
		a.draw_texture_rect_region(PAD,b,Rect2(320+i*172,192,172,88),Color(gain,gain,gain))
		if glow+strength>.01:
			a.pool(p,TINT[i],89.,glow*.42+.21*strength)
			for k in 2:
				var t=a.time*1.61+k*PI
				var light=p+Vector2(64*cos(t),31*sin(t))
				a.halo(light,TINT[i],26.,glow*.71+strength*.48)
				a.flare(light,a.IVORY,20.,-t,minf(1.,glow+strength)*.88)

func concert(ui):
	if opacity<=.0 or a.cleared[a.BELLWATER]:return
	var p=Vector2(a.center.x,68)
	var gap=55.
	ui.glow(p,420.,126.,Color("090515"),opacity*.89)
	var text="Step on the matching stones"
	if repeat>=0:text="Iona’s song"
	elif a.time-missed<1.6:text="Listen for "+WORDS[score[step]]
	elif instructor:text="Follow the bells, one note at a time"
	ui.centered(p-Vector2(0,37),text,20,Color(ui.PEARL,opacity))
	for j in score.size():
		var i=score[j]
		var place=p+Vector2(gap*(j-.5*(score.size()-1)),0.)
		var live=repeat-1==j if repeat>=0 else j==step
		var tint=TINT[i]
		if live or j<step:ui.glow(place,73.,52.,tint,(.58 if live else .18)*opacity)
		if live:ui.draw_circle(place,24.,Color(ui.GOLD,opacity),false,2.,true)
		var size=1. if not live else 1.04+.028*sin(a.time*5.)
		var ext=Vector2(48,48)*size
		ui.draw_texture_rect_region(PAD,Rect2((place-ext*.5).round(),ext.round()),
			Rect2(860+48*i,192,48,48),Color(1.,1.,1.,opacity*(1. if live or j<step else .74)))
		if j<step:
			ui.gem(place+Vector2(0,23),4.6,Color(ui.TEAL,opacity))
		if j<score.size()-1:ui.draw_line(place+Vector2(22,0),place+Vector2(gap-22,0),Color(ui.GOLD if j<step else ui.STEEL,opacity),1.)
