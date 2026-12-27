extends SceneTree

# Route a fresh Courier from the cover to the lanterns. Feed screen
# touches through Godot's window transform, including overlapping fingers.
# A place in ROUTE is a court (0–7), an aerie (8–10) or the last arch (11).
const ROUTE=[0,5,10,6,9,2,3,1,8,7,3,4,11]
const STOOPS=[Vector2(96,17),Vector2(103,14),Vector2(-104,16)]
const STEP=1./60.
var opening
var a
var frame=0
var title_frames=0
var stage=0
var entered=0
var command=Vector2.ZERO
var stopped=false
var visited=false
var fox=0
var blessings=0
var study=0
var dawn=0
var presses=0
var drags=0
var combined=0
var failure=""

func _initialize():
	if OS.get_environment("STARFALL_TEST")!="1" or OS.get_environment("XDG_DATA_HOME").is_empty():
		printerr("Select an empty XDG_DATA_HOME and set STARFALL_TEST=1.")
		quit(1)
		return
	if FileAccess.file_exists("user://spire.dat"):
		printerr("This journey needs a fresh test directory.")
		quit(1)
		return
	boot.call_deferred()

func boot():
	seed(7628)
	opening=load("res://Arrival.tscn").instantiate()
	root.add_child(opening)
	opening.set_process(false)

func send(event,point,id):
	event.index=id
	event.position=root.get_final_transform()*point
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func finger(p,id,down):
	var tap=InputEventScreenTouch.new()
	tap.pressed=down
	send(tap,p,id)
	if down:presses+=1

func click(at,id=0):
	finger(at,id,true)
	finger(at,id,false)

func select(index):
	for slot in a.overlay.controls:
		if slot[1]==index:
			click(slot[0].get_center())
			return
	failure="Missing control %d in %s"%[index,a.panel]

func press_action(k):
	click(a.overlay.button_center(k),k+2)

func walk(toward,attack=false):
	command=command.move_toward(toward,.153 if attack else .098)
	if command.length()<.05:command=Vector2.ZERO
	if command==Vector2.ZERO:
		if a.stick_id>=0:finger(a.finger,1,false)
		return
	if a.stick_id<0:finger(Vector2(171.,a.bounds.y-187.),1,true)
	send(InputEventScreenDrag.new(),a.finger+command*(69.*a.pad_scale),1)
	drags+=1
	if a.stick_id==1 and a.touch_ids.has(2):combined+=1

func sword(hold):
	if hold!=a.touch_ids.has(2):finger(a.overlay.button_center(0),2,hold)

func _process(_delta):
	if stopped or opening==null:return false
	if not a:
		title_frames+=1
		if title_frames>3600:
			printerr("FAILED to enter the first court")
			quit(1)
			return false
		opening._process(STEP)
		if opening.warmed and not opening.accepted and opening.picture.age>1.63:
			click(Vector2(496,445))
		if opening.cover==null:
			a=opening.world
			a.set_process(false)
			for i in 240:
				if a.dispatch.age<.0 or a.dispatch.age>=3.788:break
				a._process(STEP)
			print("Touch start ",a.touch," at ",a.bounds)
		return false
	for i in 48:
		frame+=1
		var panel=a.panel
		advance()
		if failure!="" or dawn>746:
			stopped=true
			finish.call_deferred()
			break
		a._process(STEP)
		# Let the new panel draw and register its actual hit regions.
		if a.panel!=panel:break
	return false

func advance():
	if a.panel=="death" or stage>=ROUTE.size() or frame-entered>2000:
		failure="Stopped at stage %d on frame %d in %s"%[stage,frame,a.panel]
		return
	if a.panel=="boon":
		study+=1
		if study==104:
			select(blessings%3)
			blessings+=1
			study=0
		return
	if a.panel in ["victory","dance"]:
		dawn+=1
		if dawn==202:select(17)
		if dawn in [317,428,568]:click(a.center-Vector2(0,125))
		return
	var room=ROUTE[stage]
	var target=a.exit_point() if room==11 else (a.centers+a.aeries)[room]
	var opponent=false
	if room<8 and a.active[room] and not a.cleared[room]:
		var best=INF
		for enemy in a.enemies:
			if enemy.room!=room or enemy.hp<=0.:continue
			var d=enemy.p.distance_to(a.hero)
			if d<best:
				best=d
				target=enemy.p
				opponent=true
	if room==6 and a.region==6 and not a.cleared[6] and a.hero.distance_to(a.centers[6])<403.:
		var tune=a.music_box
		target=tune.stones[tune.score[tune.step]]
		# Walk around the plinth on the last note.
		if tune.step==3 and a.hero.y<a.centers[6].y+49. and a.hero.x>target.x+91:
			target.y=a.centers[6].y+73.
	if room==7 and a.cleared[7] and a.storm.ending>.0 and a.storm.ending<3.36:
		walk(Vector2.ZERO)
		sword(false)
		return
	var visiting=room in [0,1,2] and a.cleared[room] and not visited
	if visiting:
		target=a.post.spots[room]+STOOPS[room]
		if a.post.delivered(room) and a.post.age>=4.21:
			visiting=false
			visited=true
			target=a.centers[room]
	if room==5 and a.cleared[room] and not a.unspent_blessings and a.hero.distance_to(target)<62. and fox<=58:
		if a.lumen.visited:fox+=1
		walk(Vector2.ZERO)
		sword(false)
		return
	var distance=a.hero.distance_to(target)
	var reach=77. if opponent else 10.
	var power=.435+.565*smoothstep(reach,reach+83.,distance)
	if frame<61:power*=.304+.696*smoothstep(7.,61.,frame)
	if visiting:power*=.75
	walk(a.hero.direction_to(target)*power if distance>reach else Vector2.ZERO,opponent)
	sword(opponent and distance<144.)
	if a.hero_hp<a.maximum()*.55 and a.potions>0 and a.cooldown[4]==0.:
		press_action(4)
	elif opponent and a.region!=0:
		if a.cooldown[3]==0. and a.energy>=45 and distance<170.:press_action(3)
		elif a.cooldown[2]==0. and a.energy>=23 and distance<240.:press_action(2)
	elif room==5 and distance>390. and distance<477. and a.cooldown[1]==0. and stage==1:
		press_action(1)
	var court=room<8 and distance<24. and a.cleared[room] and (room!=5 or fox>58)
	var aerie=room>=8 and room<11 and distance<31. and a.rescued[room-8]
	if not visiting and (court or aerie):
		print("Reached ",room," at ",frame," · ",a.kills," foes · delivered ",a.post.count(),"/3 · HP ",a.hero_hp)
		entered=frame
		stage+=1
		visited=false

func finish():
	var ok=failure.is_empty() and fox>58 and a.panel=="dance" and a.overlay.wedding.count==3
	ok=ok and a.cleared.count(true)==8 and a.posted==7 and a.rescued.count(true)==3
	ok=ok and a.skills==[1,1,1] and a.kills==23 and drags>0 and combined>0 and a.touch
	print("Touches ",presses,", drags ",drags,", simultaneous sword and stick ",combined," · ",a.panel," · ",frame)
	if not ok:printerr("FAILED ",failure," ",a.cleared," ",a.skills," ",a.rescued," ",a.posted)
	opening.queue_free()
	await create_timer(.48).timeout
	quit(0 if ok else 1)
