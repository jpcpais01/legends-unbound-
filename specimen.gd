extends "res://pen.gd"

# This canvas is the size of one engraving in the folio. Motion is sampled
# from the real rigs, even while the player scrubs backwards through a cut.
const STORM=preload("res://storm.gd")
const HUNT=preload("res://hunt.gd")
const STOCK=[
	# Court, anatomy, attack, reach of the demonstration, scale, baseline
	[0,0,TACTICS.BITE,76.,1.62,284.],[2,1,TACTICS.VOLLEY,.0,1.841,308.],
	[0,2,TACTICS.BITE,35.,1.288,296.],[1,3,TACTICS.DIVE,116.,1.52,323.],
	[1,2,TACTICS.THORNS,.0,1.016,333.],[2,4,TACTICS.LANCE,42.,1.395,289.],
	[2,2,TACTICS.SLAM,.0,.923,318.],[3,2,TACTICS.DIVE,106.,.943,309.],
	[7,2,TACTICS.DIVE,110.,.691,249.],[4,2,TACTICS.BITE,.0,.64,326.]]
const IVORY=Color("fff5d8")
var soft_light=false
var missile
var disc=Node2D.new()
var shade=Node2D.new()
var hero=Vector2(5000,5000)
var tells=preload("res://tells.gd").new(self)
var vows={"active":null}
var anatomy=preload("res://beasts.gd").new()
var crown=preload("res://regalia.gd").new(self)
var skate=preload("res://skate.gd").new()
var firebird=preload("res://firebird.gd").new(self)
var quiver=preload("res://quiver.gd").new()
var silk=preload("res://silk.gd").new(self)
var m
var page=-1
var tint=Color.WHITE
var facing:=2.
var elapsed=.0
var hold=false
var rate=1.
var still=false
var cue=Vector2.ZERO

func _init():
	paper=self
	eye_line=hero
	use_parent_material=true
	disc.show_behind_parent=true
	disc.material=ShaderMaterial.new()
	disc.material.shader=preload("res://plinth.gdshader")
	disc.draw.connect(etch)
	shade.show_behind_parent=true
	shade.material=disc.material.duplicate()
	shade.material.set_shader_parameter("silhouette",true)
	shade.draw.connect(silhouette)
	add_child(shade)
	add_child(disc)

func display(i:int,ink:Color):
	page=i
	tint=ink
	var row=STOCK[i]
	m={"kind":row[1],"dir":Vector2.DOWN,"p":Vector2.ZERO,"boss":row[1]==2,
		"room":row[0],"seed":.331,"hit":.0,"pattern":row[2],"phase":-1.,
		"stride":.26,"speed":.0,"broken":.0,"target":Vector2.ZERO,
		"enraged":page==9,"mantle":1.5,"falcon":page==1,"skein":page==3,
		"cycle":1,"trails":[],"pounce":smoothstep(12.,143.,row[3]),"buckler":page==5}
	if page==8:
		m.merge({"loose":1,"scale":1.,"opacity":1.,"charge":.0,"bank":.0})
		STORM.cadence(m,STORM.SWOOP)
		cue=Vector2(m.delay,m.delay+m.span)/m.duration
	else:
		m.duration=TACTICS.cadence(m)
		cue=Vector2(TACTICS.CONTACT,TACTICS.CONTACT+.065)
		if page==0:cue=Vector2(HUNT.OPEN,HUNT.CLOSE)
		elif m.pattern==TACTICS.DIVE:cue=Vector2(silk.LAUNCH,.65)
		elif TACTICS.uses_blade(m):cue=Vector2(.48,.758)
	# Body and blade share one scale, without reflecting any layers.
	scale=Vector2.ONE*row[4]
	position=Vector2(252,row[5])
	elapsed=.0
	hold=false
	still=false
	time=.0
	sample(.0,2)

func phase():
	var u=(elapsed-.82)/m.duration
	return clampf(u,.0,1.) if u>=-.00001 and u<=1.00001 else -1.

func set_phase(u:float):
	hold=true
	still=false
	elapsed=.82+m.duration*clampf(u,.0,1.)
	time=elapsed
	sample(.0,facing)

func sample(dt:float,heading:float):
	if still and hold and facing==heading:return
	still=hold
	if not hold:
		var step=minf(dt,.085)*rate
		time+=step
		elapsed=fposmod(elapsed+step,1.46+m.duration)
	facing=fposmod(heading,16.)
	m.phase=phase()
	m.aim=Vector2.from_angle(PI*facing/8.)*TACTICS.FLAT
	m.dir=m.aim.normalized()
	var offset=m.aim*STOCK[page][3]
	var start=-offset*.5
	var walk=TACTICS.approach_phase(m.kind,m.pattern,m.phase)
	var rest=smoothstep(.817,1.,m.phase)
	m.start=start
	m.landing=start+offset
	m.p=start+offset*walk*(1.-rest)
	m.target=m.p+m.aim*108.
	match page:
		0:
			m.bite_from=m.start.lerp(m.landing,HUNT.travel(HUNT.OPEN))+m.aim*HUNT.extension(HUNT.OPEN)
			m.target=m.landing+m.aim*HUNT.extension(HUNT.SNAP)
			position=Vector2(252,285)-m.aim*53.
		1:
			m.rays=[m.aim]
			m.spans=[99.]
			m.socket=m.aim*13.
			m.perch=169.
			position=Vector2(252,292)-Vector2(82.,70.)*m.aim
		2:m.target=m.landing+m.aim*78.
		3,7,8:
			m.target=m.landing
			if page==8:position=Vector2(252,249)+m.aim*79.
		4:m.thorns=[m.aim*84.]
		5:m.target=m.landing+m.aim*94.
	if page==8:
		var age=m.phase*m.duration
		var u=clampf(age/m.delay,.0,1.)
		m.clock=time
		m.charge=smoothstep(.0,.83,u)*(1.-smoothstep(m.delay,m.delay+.271,age))
		m.stroke_power=.86+.35*m.charge
		m.stroke=time*3.86+1.+sin(m.phase*TAU)*.15*minf(u,1.-u)
		m.bank=sin(time*2.7)*.127
		STORM.dive(m,u,age)
		m.p=m.p.lerp(start,rest)
		skate.pose(m)
		anatomy.open()
		anatomy.flock.expose(self,skate,true)
	else:
		missile=null
		if page==1 and m.phase>=TACTICS.CONTACT:
			# Freeze the actual release socket before returning the hand
			# to the follow-through pose. The arc stays anchored on replay.
			var age=(m.phase-TACTICS.CONTACT)*m.duration
			var release=m.duplicate(false)
			release.erase("harness")
			release.phase=TACTICS.CONTACT
			anatomy.pose(release,time-age)
			var v=m.aim*190.
			missile={"p":m.socket+v*age,"age":age,"v":v,"foe":true,
				"len":.457-age,"offset":release.muzzle-m.socket+firebird.OFFSET}
			firebird.fledge(m,missile,release)
		anatomy.open()
		anatomy.pose(m,time)
		if page==9:m.wing_yaw=(m.dir*TACTICS.DIRECT).angle()
		anatomy.expose(self,m,true)
		if page==3:
			quiver.open()
			silk.set_needle(m)
			quiver.close(self)
		if missile!=null:firebird.expose(missile,anatomy.flock,true)
		if page in [5,9]:
			m.trails.clear()
			if m.phase>.48 and m.phase<.862:
				var through=minf(.758,m.phase)
				for k in 14:
					var f=maxf(.48,through-(13-k)*.009)
					var hit=anatomy.royal_probe(m,f,time+(f-m.phase)*m.duration)
					var root=m.start.lerp(m.landing,TACTICS.approach_phase(m.kind,m.pattern,f))
					m.trails.append([root+anatomy.screen(hit[1])-Vector2(0,hit[1].z),
						root+anatomy.screen(hit[0])-Vector2(0,hit[0].z),f])
	shade.queue_redraw()
	disc.queue_redraw()
	queue_redraw()

func hand_signal():
	if page==1:
		if missile!=null:firebird.display(missile)
		else:firebird.kindle(m)
	elif page==3:silk.show(m)
	else:tells.flash(m)

func forecast():
	if m.phase<.0:return
	if page==8:
		var u=clampf(m.phase/cue.x,.0,1.)
		var h=m.aim*TACTICS.DIRECT
		var cross=Vector2(-h.y,h.x)
		if u<1.:tells.ground_stamp("lane",m.start,h*110.,cross*146.,Vector2(.0,.5),Color(1.,1.,1.,.51+u*.44))
	elif page in [2,6]:
		var radius=63. if page==2 else 87.
		if m.phase<TACTICS.CONTACT:warn_ground(m.target,radius,m.phase/TACTICS.CONTACT)
		else:
			var u=clampf((m.phase-TACTICS.CONTACT)*m.duration/.33,.0,1.)
			edge_wave(m.target,(.4+.6*u)*radius,Color(tint,1.-u),3.)
			pool(m.target,tint,radius*1.6,(1.-u)*.63)
	else:
		tells.warn_ground(m)

# These short, translucent casts stay inside the brass lip of the dial.
# Each part uses the same floor transform as the full-sized encounter.
static func project(layer:Node2D,foe):
	foe.harness.cast_on(layer,foe.p.round(),.324)

func silhouette():
	if not m:return
	if page==8:skate.cast_sail(shade)
	else:project(shade,m)
	if page==1 and missile!=null:firebird.cast_on(shade,missile)
	if page==3:quiver.shadows(shade)

func etch():
	if not m:return
	paper=disc
	forecast()
	if page==9:crown.cast(m)
	paper=self

func _draw():
	if not m:return
	var z=scale.x
	pool(m.p,Color("060413"),171./z,.865)
	threads(Vector2.DOWN*14./z,tint,time*.29,174./z,241./z,15,.53)
	if page==4 and m.phase>=TACTICS.CONTACT:
		tells.thorn({"t":(m.phase-TACTICS.CONTACT)*m.duration,"len":.657,
			"p":m.thorns[0],"key":"spine1_1","c":tint})
	if page==8:
		skate.paint(self)
		return
	if page==9:
		crown.wings(m)
	anatomy.shadow(self,m)
	var back=m.dir.y<-.27 or (page==1 and missile==null)
	if back:hand_signal()
	if page in [5,9]:tells.draw_cut(m)
	anatomy.draw(self,m,Color(1.13,1.13,1.105))
	if page==9:crown.wings(m,true)
	if not back:hand_signal()
	if page in [5,9] and m.cutting:
		var pulse=sin(clampf((m.phase-.472)/.288,.0,1.)*PI)
		halo(m.p+m.edge,tint,47.,pulse*.52)
		flare(m.p+m.edge,Color("fff1bf"),37.,m.phase*7.,pulse*.87)
