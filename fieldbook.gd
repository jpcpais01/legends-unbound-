extends RefCounted

# Ten direct-access tabs. Each leaf holds one animated observation and
# one response a player can try immediately on returning to the court.
const SPECIMEN=preload("res://specimen.gd")
const FIRST=100
const TRY=112
const PLAY=110
const PACE=111
const SIZE=Vector2(1160,634)
const STAGE=Vector2(520,472)
const SITE=[0,2,0,1,1,2,2,3,5,4]
const HUES=[Color("72ebca"),Color("dc92ff"),Color("ffb252"),Color("89faff"),Color("ff758d"),Color("73c8ff")]
const NOTES=[
	["Nightjaw","Pounce","It drops its chin just before it leaps.",
		"Step across the snout as the paws lift.",
		"Cut the flank before it turns."],
	["Firecaster","Firebird","Each ember carries a pair of wings.",
		"Follow the shadow beneath the bird.",
		"Swing as it dives to send it back."],
	["Corrupted Bramble-Terror","Lashing roots","The roots grew around a fallen sentry.",
		"As the claws spread, step to one side.",
		"Strike while the arms are low."],
	["Spindle","Silk dive","It hangs its whole weight on one thread.",
		"Cut the shining silk before the dive.",
		"The fall leaves it open and gives you energy."],
	["Weaver of Thorns","Thorn garden","Her hands sow the stone with briars.",
		"Keep moving as the circles bloom.",
		"Step into a gap and fire Shard Fan."],
	["Glass Lancer","Lance thrust","The long reach leaves one side unguarded.",
		"Cut across the spear as it thrusts.",
		"Or circle behind to break the shield."],
	["The Cinder Warden","Hammerfall","Every blow used to ring the furnace bell.",
		"Leave the red circle as the hammer rises.",
		"Dodge near impact and counter at its back."],
	["Keeper of the Crossing","Talon dive","Once, it carried letters across the gulf.",
		"Move across the lane as the wings fold.",
		"Chase the landing with a counterstrike."],
	["Oryn","Sundering dive","Three chains hold a piece of the sky.",
		"Cross the dive at a right angle.",
		"Strike to break each chain and set Oryn free."],
	["The Hollow King","Royal sweep","His wings once lit the royal chapel.",
		"Meet his sweep with a cut to counter.",
		"Dodge the overhead blow. It can’t be turned."]]
var ui
var actor
var frame
var art
var scenes
var parent=""
var page=0
var seeking=false
var last_heading=0
var last_page=-1
var duel
var practicing=false
var seals:=0
var last_seal:=-10.
var stamp:=-1
var recorded=false

func _init(canvas):
	ui=canvas

func origin()->Vector2:
	return (ui.a.center-SIZE*.5).round()

func turn_area()->Rect2:
	return Rect2(origin()+Vector2(31,28),STAGE)

func ruler()->Rect2:
	return Rect2(origin()+Vector2(643,338),Vector2(434,48))

static func index_of(m)->int:
	for i in SPECIMEN.STOCK.size():
		var p=SPECIMEN.STOCK[i]
		if p[1]==m.kind and (not m.boss or p[0]==m.room):return i
	return -1

func begin(previous:String):
	parent=previous
	var saved=ui.a.records.get("practice",0)
	seals=saved if saved is int and saved>=0 and saved<1024 else 0
	if not frame:
		# Allocate the cropped viewport only on the first visit. It clips
		# foreground glows without an extra render target or physics world.
		frame=Control.new()
		frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
		frame.clip_contents=true
		frame.use_parent_material=true
		frame.size=STAGE-Vector2(16,54)
		ui.add_child(frame)
		actor=SPECIMEN.new()
		actor.etchings=ui.a.etchings
		frame.add_child(actor)
	art=load("res://art/field.png")
	scenes=load("res://art/habitats.png")
	frame.show()
	last_heading=ui.book.angle
	ui.book.angle=2
	var i=last_page if last_page>=0 else 0
	if previous=="death" and ui.a.elegy.page>=0:
		i=ui.a.elegy.page
	elif previous=="death" or last_page<0:
		var distance=INF
		for enemy in ui.a.enemies:
			if enemy.hp<=.0 or enemy.room!=ui.a.region:continue
			var q=enemy.p.distance_squared_to(ui.a.hero)
			if q>=distance:continue
			var candidate=index_of(enemy)
			if candidate>=0:
				i=candidate
				distance=q
	select(i)
	refresh(.0)

func leave():
	cancel()
	practicing=false
	if duel:
		duel.hide()
		duel.queue_free()
		duel=null
	actor.show()
	ui.book.angle=last_heading
	frame.hide()
	art=null
	scenes=null

func select(i:int):
	page=i
	last_page=i
	actor.display(page,HUES[SITE[page]])
	actor.sample(.0,ui.book.angle)
	if practicing:drill()

func drill():
	cancel()
	practicing=true
	actor.hide()
	if not duel:
		duel=preload("res://rehearsal.gd").new(ui.a)
		frame.add_child(duel)
	duel.show()
	duel.hue=actor.tint
	duel.draw_up(page)
	recorded=false
	refresh(.0)

func attempt():
	if duel.can_answer():duel.reply()
	elif duel.finish:drill()
	else:duel.respond()

func choose(id):
	if id==0:
		ui.a.toggle()
		return
	if id==TRY:
		if practicing:
			duel.hide()
			actor.show()
			practicing=false
		else:
			drill()
			if ui.key_focus==TRY:ui.key_focus=PLAY
	elif id==PLAY and practicing:
		attempt()
		return
	elif id==PACE and practicing:
		duel.pace_rate=.48 if duel.pace_rate==1. else 1.
	elif id==PLAY:actor.hold=not actor.hold
	elif id==PACE:actor.rate=.4 if actor.rate==1. else 1.
	elif id>=FIRST and id<PLAY:
		select(id-FIRST)
	else:return
	ui.a.sound("leaf",-13.,1.+.014*page)

func grab(id,p):
	if practicing:
		if not turn_area().has_point(p):return false
		attempt()
		return true
	if ruler().has_point(p):
		seeking=true
		ui.book.turn_id=id
		seek(p)
		return true
	if turn_area().has_point(p):
		ui.book.grab(id,p)
		return true
	return false

func seek(p):
	actor.set_phase(inverse_lerp(ruler().position.x,ruler().end.x,p.x))

func cancel():
	seeking=false
	ui.book.turn_id=-99

func refresh(dt):
	var corner=turn_area().position+Vector2(8,8)
	if frame.position!=corner:
		frame.position=corner
		for sheet in [actor.disc,actor.shade]:
			sheet.material.set_shader_parameter("dial",corner+Vector2(252,319))
			sheet.queue_redraw()
	if practicing:
		duel.practice(dt,ui.a.bounds,corner)
		if duel.finish and not recorded:
			recorded=true
			if duel.achieved():
				if (seals&(1<<page))==0:
					seals|=1<<page
					stamp=page
					last_seal=ui.clock
					if seals==1023:ui.a.sound("clasp",-6.,1.04)
					ui.a.records["practice"]=seals
					ui.a.save_settings()
				ui.a.sound("signet",-10.,1.126)
	else:actor.sample(dt,ui.book.angle)

func playback(base,row):
	var q=base+Vector2(860,314)
	var u=actor.phase()
	var within=u>=actor.cue.x and u<=actor.cue.y
	var hue=actor.tint
	var action="At rest" if u<.0 else "Windup" if u<actor.cue.x else "Strike" if within else "Recovery"
	# Amber marks the strike. A Spindle can be disarmed earlier,
	# during the violet band when the silk is taut.
	ui.centered(q-Vector2(216,0),row[1],23,ui.GOLD,-1)
	ui.centered(q+Vector2(216,0),action,23,Color("ffb55f") if within else hue,1)
	var start=ruler().get_center()-Vector2(217,0)
	var span=Vector2(434,0)
	ui.draw_line(start,start+span,Color("040312"),15.)
	ui.draw_line(start,start+span,Color("655168"),9.)
	ui.draw_line(start,start+span,Color("21182d"),5.)
	ui.draw_line(start,start+span*maxf(.0,u),hue.darkened(.24),5.)
	if page==3:ui.draw_line(start+span*actor.silk.TAUT,start+span*actor.silk.LAUNCH,hue,5.)
	ui.draw_line(start+span*actor.cue.x,start+span*actor.cue.y,Color("f39750"),8.)
	for t in [actor.cue.x,actor.cue.y]:
		var here=start+span*t
		ui.draw_line(here+Vector2(0,-8),here+Vector2(0,8),Color("ffc986"),2.)
	var point=start+span*maxf(.0,u)
	ui.glow(point,62,62,hue,.34)
	ui.gem(point,15.,Color("160e1e"))
	ui.gem(point,12.,ui.GOLD)
	ui.gem(point,9.,Color("3b2338"))
	ui.gem(point,6.,ui.PEARL if within else hue)
	ui.button(base+Vector2(713,431),138,"Play" if actor.hold else "Hold pose",PLAY,"button",21)
	ui.button(base+Vector2(860,431),148,"Slow motion" if actor.rate==1. else "Full speed",PACE,"button",21)
	ui.button(base+Vector2(1007,431),138,"Practice",TRY,"primary",21)
	ui.centered(base+Vector2(860,477),"X   ·   Hold pose" if ui.a.controller.active else "Drag to study the strike",18,ui.PALE)

func stamps(base):
	for i in NOTES.size():
		var ink=HUES[SITE[i]]
		var at=base+Vector2(72+86*i,565)
		var box=Rect2(at-Vector2(42,44),Vector2(84,88))
		ui.controls.append([box,FIRST+i])
		var lit=ui.active(box,FIRST+i)
		var on=page==i
		if on or lit:
			ui.glow(at,156,135,ink,.45 if lit else .32)
			ui.draw_arc(at,38.,.0,TAU,54,ui.PEARL if lit else ink,2.,true)
		if on:
			ui.gem(at+Vector2(0,-40),8.,ui.GOLD)
			ui.gem(at+Vector2(0,-40),6.,ink)
		var size=Vector2(76,76)
		var tint=Color.WHITE if on or lit else Color("b0a7b3")
		ui.draw_texture_rect_region(art,Rect2(at-size*.5,size),Rect2(i*76,634,76,76),tint)
		if (seals&(1<<i))!=0:
			var pin=at+Vector2(23,23)
			var age=ui.clock-last_seal
			if i==stamp and age<.87:
				var beat=1.-age/.87
				ui.glow(pin,116.,116.,ui.TEAL,.75*beat)
				ui.draw_arc(pin,12.+24.*sqrt(1.-beat),.0,TAU,32,Color(ui.GOLD,beat*beat),2.,true)
			ui.gem(pin,12.,Color("160e1e"))
			ui.gem(pin,10.,ui.GOLD)
			ui.gem(pin,7.,Color("254850"))
			ui.gem(pin,4.,ui.TEAL)
	ui.button(base+Vector2(1011,565),214,"Back",0)

func paint():
	var base=origin()
	var row=NOTES[page]
	var hue=actor.tint
	var area=turn_area()
	var site=SITE[page]
	ui.draw_texture_rect_region(art,Rect2(base,SIZE),Rect2(Vector2.ZERO,SIZE))
	ui.draw_texture_rect_region(scenes,area,Rect2(Vector2(site%3,site/3)*STAGE,STAGE))
	var hint="LB   ·   RB   to rotate" if ui.a.controller.active else "Drag to rotate" if ui.a.touch else "Drag or press A and D to rotate"
	if practicing:
		hint="Press X to respond" if ui.a.controller.active else "Tap the scene to respond" if ui.a.touch else "Click the scene or press Space"
		if duel.finish and not duel.can_answer():hint="Select another opponent or try again"
	ui.centered(base+Vector2(291,475),hint,20,ui.PEARL)
	var x=base+Vector2(860,0)
	ui.centered(x+Vector2(0,53),"Field guide     ·     %02d   /   10"%(page+1),21,ui.GOLD)
	var size=32
	while size>22 and ui.size_of(row[0],size,ui.TITLE)>482.:size-=1
	ui.centered(x+Vector2(0,103),row[0],size,ui.PEARL,0,ui.TITLE)
	if practicing:
		lesson(base,x,row)
		stamps(base)
		return
	ui.centered(x+Vector2(0,150),ui.chart.name_of(actor.m.room),21,hue)
	ui.centered(x+Vector2(0,191),row[2],21,ui.PALE)
	for n in 2:ui.centered(x+Vector2(0,238+29*n),row[3+n],23,ui.PEARL)
	playback(base,row)
	stamps(base)

const TASK=[
	"Step across the snout as the paws lift.",
	"Return the firebird as it dives.",
	"Slip past the claws before they close.",
	"Cut the silk before the Spindle leaps.",
	"Slip between the rising thorns.",
	"Meet the thrust with your sword.",
	"Step between the sparks of the hammer.",
	"Dodge as the Keeper folds its wings.",
	"Cross the wake of Oryn’s dive.",
	"Catch the royal sweep on your blade."]

# A pair of folded paper cranes rise from the margin of the last plate.
func crane(p,side,age):
	var lift=sin(PI*smoothstep(.0,.81,age))
	var breath=sin(ui.clock*3.1+side*.37)
	ui.draw_set_transform(p-Vector2(0,3.*lift+breath),.0,Vector2(side,1.))
	ui.draw_circle(Vector2.ZERO,11.5,Color("3b1a2c"))
	ui.draw_circle(Vector2.ZERO,10.,Color("b23b37"))
	ui.draw_circle(Vector2(0,-1),8.7,Color("ee6b3f"))
	ui.draw_arc(Vector2.ZERO,11.5,.0,TAU,32,ui.GOLD,1.1,true)
	var height=4.+breath*2.+6.*lift
	var back=Vector2(-13.,-height)
	var tip=Vector2(12.,-height-3.)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-1,4),back,Vector2(3,1)]),Color("b2cabb"))
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-5,1),Vector2(15,-3),Vector2(2,6)]),ui.GOLD)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-6,1),tip,Vector2(3,5)]),Color("fffbe6"))
	ui.draw_line(Vector2(-2,3),Vector2(-11,-1),ui.PEARL,2.)
	ui.draw_line(Vector2(-11,-1),Vector2(-16,2),ui.GOLD,1.5)
	ui.draw_line(Vector2(3,5),tip,ui.TEAL)
	ui.draw_set_transform(Vector2.ZERO)

func lesson(base,x,row):
	var cut=page in duel.CUTS
	var verb="Cut" if cut else "Dodge"
	var ink=actor.tint
	var zone=duel.band()
	var span=duel.HORIZON[page]
	var dt=duel.elapsed
	var when=duel.effort
	var completed=duel.finish
	var success=completed and duel.achieved()
	var now=duel.in_time() and when<.0
	var status="Ready" if dt<.0 else "Watch" if dt<zone.x else verb+" now" if now else "Recovery"
	var cue=verb+" when the diamond reaches the gold band."
	if when>=.0 and not completed:status="In motion"
	if completed:
		if success:
			status="Perfect step"
			cue="Strike after the step to counter."
			if page==3:
				status="Thread cut"
				cue="The dive stops. You regain eight energy."
			elif page==1:
				status="Firebird returned"
				cue="Its own fire burns the caster."
			elif cut:
				status="Counter ready" if duel.counter>.0 else "Glancing block"
				cue="The next cut is a counterstrike." if duel.counter>.0 else "Meet it closer to the middle of your swing."
		elif when<.0:
			status="Try again"
		else:
			var early=when<(zone.x+zone.y)*.5
			status="Too early" if early else "Too late"
			cue="Wait until the diamond reaches gold." if early else "Begin a little earlier on the next pass."
	if duel.answer>=.0:
		status="Counter landed" if duel.connected() else "Out of reach" if completed else "Returning"
		cue="Your sword closes the gap on a counter."
	elif duel.can_answer():
		cue="Press Counter to follow through."
	var highlight=ui.TEAL if success else Color("ffaa86") if completed else ui.GOLD if now else ink
	ui.centered(x+Vector2(0,150),row[1]+"   ·   Practice",22,ink)
	ui.centered(x+Vector2(0,199),TASK[page],22,ui.PEARL)
	ui.centered(x+Vector2(0,235),cue,21,ui.PALE)
	var bar=x+Vector2(-216,351)
	var reach=Vector2(432,0)
	var dash=Vector2(0,10)
	ui.centered(bar-Vector2(0,43),"Slow motion" if duel.pace_rate<1. else "Full speed",21,ui.GOLD,-1)
	ui.centered(bar+reach-Vector2(0,43),status,23,highlight,1)
	var end=bar+reach
	ui.draw_line(bar,end,Color("040312"),15.)
	ui.draw_line(bar,end,Color("655168"),9.)
	ui.draw_line(bar,end,Color("21182d"),5.)
	if dt<.0:
		# Three beats on the track make slow motion's lead-in visible.
		for j in 3:
			var beat=clampf(3.*(1.+dt/duel.OPEN)-j,.0,1.)
			var more=bar+Vector2(12+j*16,-18)
			ui.gem(more,5.,Color("704c4e").lerp(ui.GOLD,beat))
			if beat>.0:ui.glow(more,24.,24.,ui.GOLD,.7*beat)
	var pos=bar+reach*clampf((dt+.28)/(span+.28),.0,1.)
	if pos!=bar:ui.draw_line(bar,pos,ink.darkened(.34),5.)
	var lo=bar+reach*(zone.x+.28)/(span+.28)
	var hi=bar+reach*(zone.y+.28)/(span+.28)
	ui.draw_line(lo,hi,Color("ffba56"),9.)
	for k in [lo,hi]:ui.draw_line(k-dash,k+dash,ui.GOLD,2.)
	if when>=.0:
		var mark=bar+reach*minf(1.,(when+.28)/(span+.28))
		var v=mark-dash*1.95
		ui.draw_line(v,mark+dash,highlight,2.)
		ui.gem(v,8.,highlight)
		ui.gem(v,4.,Color("160e1e"))
	if not completed:
		ui.glow(pos,86,86,highlight,.68 if now else .34)
		ui.gem(pos,16.,Color("140d21"))
		ui.gem(pos,13.,ui.GOLD)
		ui.gem(pos,10.,Color("3b2338"))
		ui.gem(pos,7.,ui.PEARL if now else ink)
	var point=base+Vector2(860,427)
	if now:ui.glow(point,258,123,ui.GOLD,.36)
	ui.button(point-Vector2(151,0),129,"Study",TRY,"button",21)
	var action="Begin" if dt<.0 else verb
	if completed:action="Counter" if duel.can_answer() else "Again"
	if not completed and when>=.0:
		var button=Rect2(point-Vector2(80,29),Vector2(160,58))
		ui.controls.append([button,PLAY])
		ui.nine("button",button,25,Color("d4cacc"))
		ui.centered(point,"Countering" if duel.answer>=.0 else "Cutting" if cut else "Dodging",21,ui.PALE)
	else:ui.button(point,160,action,PLAY,"primary",24)
	ui.button(point+Vector2(151,0),129,"Full speed" if duel.pace_rate<1. else "Slow down",PACE,"button",20)
	var count=0
	for i in NOTES.size():count+=(seals>>i)&1
	var foot=x+Vector2(0,477)
	if count<10:
		ui.centered(foot,"White Crane mantle   ·   %d of 10"%count,18,ui.PALE)
	else:
		var age=clampf((ui.clock-last_seal)/1.86,.0,1.)
		ui.glow(foot,331.,55.,ui.TEAL,.18+.37*(1.-age))
		for k in [-1,1]:
			var p=foot+Vector2(k*(106.+17.*smoothstep(.0,.44,age)),.0)
			crane(p,k,age)
		ui.centered(foot,"White Crane unlocked",20,ui.TEAL)
