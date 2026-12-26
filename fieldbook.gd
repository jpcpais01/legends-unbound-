extends RefCounted

# Ten direct-access tabs. Each leaf holds one animated observation and
# one response a player can try immediately on returning to the court.
const SPECIMEN=preload("res://specimen.gd")
const FIRST=100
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
		"Circle the spear or time a critical cut.",
		"Breaking the shield stops the thrust."],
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
		"Watch the sword arm beneath the glass.",
		"Step through the sweep and cut his guard."]]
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

func _init(canvas):
	ui=canvas

func origin()->Vector2:
	return (ui.a.center-SIZE*.5).round()

func turn_area()->Rect2:
	return Rect2(origin()+Vector2(31,28),STAGE)

func ruler()->Rect2:
	return Rect2(origin()+Vector2(643,338),Vector2(434,48))

func begin(previous:String):
	parent=previous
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
	if previous=="death" or last_page<0:
		var distance=INF
		for enemy in ui.a.enemies:
			if enemy.hp<=.0 or enemy.room!=ui.a.region:continue
			var q=enemy.p.distance_squared_to(ui.a.hero)
			if q>=distance:continue
			distance=q
			for index in SPECIMEN.STOCK.size():
				var p=SPECIMEN.STOCK[index]
				if p[1]==enemy.kind and (not enemy.boss or p[0]==enemy.room):i=index;break
	select(i)
	refresh(.0)

func leave():
	cancel()
	ui.book.angle=last_heading
	frame.hide()
	art=null
	scenes=null

func select(i:int):
	page=i
	last_page=i
	actor.display(page,HUES[SITE[page]])
	actor.sample(.0,ui.book.angle)

func choose(id):
	if id==0:
		ui.a.toggle()
		return
	if id==PLAY:actor.hold=not actor.hold
	elif id==PACE:actor.rate=.4 if actor.rate==1. else 1.
	elif id>=FIRST and id<PLAY:
		select(id-FIRST)
	else:return
	ui.a.sound("leaf",-13.,1.+.014*page)

func grab(id,p):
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
		actor.disc.material.set_shader_parameter("dial",corner+Vector2(252,319))
		actor.disc.queue_redraw()
	actor.sample(dt,ui.book.angle)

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
	ui.button(base+Vector2(751,431),212,"Play" if actor.hold else "Hold pose",PLAY,"primary")
	ui.button(base+Vector2(970,431),212,"Slow motion" if actor.rate==1. else "Full speed",PACE)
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
	ui.centered(base+Vector2(291,475),hint,20,ui.PEARL)
	var x=base+Vector2(860,0)
	ui.centered(x+Vector2(0,53),"Field guide     ·     %02d   /   10"%(page+1),21,ui.GOLD)
	var size=32
	while size>22 and ui.size_of(row[0],size,ui.TITLE)>482.:size-=1
	ui.centered(x+Vector2(0,103),row[0],size,ui.PEARL,0,ui.TITLE)
	ui.centered(x+Vector2(0,150),ui.chart.name_of(actor.m.room),21,hue)
	ui.centered(x+Vector2(0,191),row[2],21,ui.PALE)
	for n in 2:ui.centered(x+Vector2(0,238+29*n),row[3+n],23,ui.PEARL)
	playback(base,row)
	stamps(base)
