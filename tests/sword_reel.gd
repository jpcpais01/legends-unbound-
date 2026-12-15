extends SceneTree
# Record at 960x540, 30 fps, using an isolated save folder.
# The same held attack plays twice per sword, in profile and at a turn.
const SWORDS = [0,1,6,7,12]
const AREAS = [0,1,1,0,5]
const BEARINGS = [.42,PI-.39,-.35,PI+.31,.39]
const TINTS = ["ffdaa2","91d5dc","ff90aa","ff9c5e","ffadc9"]
const STEP = .022
const CENTER = Vector2(480,270)

class Stage extends "res://arena.gd":
	var contacts = 0

	func hud():
		pass

	# Keep the target rooted but preserve the normal hit reaction.
	func enemy_turn(m,dt):
		m.flash = maxf(0.,m.flash-dt)
		if m.hp<m.max:
			contacts += 1
			m.hp = m.max

var stage = Stage.new()
var caption = Node2D.new()
var sword = 0
var reverse = false
var tick = 0

func _initialize():
	if FileAccess.file_exists("user://relics.cfg"):
		quit(2)
		return
	seed(78)
	stage.exploring = false
	root.add_child(stage)
	var layer = CanvasLayer.new()
	root.add_child(layer)
	layer.add_child(caption)
	caption.draw.connect(titles)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Score"),-8.)

func titles():
	var item = stage.gear.equipped[0]
	var label = stage.Gear.NAMES[0][item]
	var color = Color(TINTS[SWORDS.find(item)])
	caption.draw_rect(Rect2(0,480,960,60),Color("0d101bf0"))
	caption.draw_line(Vector2(0,480),Vector2(960,480),stage.BRASS)
	var width = stage.TITLE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	caption.draw_string(stage.TITLE,Vector2(480-width*.5,515),label,HORIZONTAL_ALIGNMENT_LEFT,-1,26,stage.CREAM)
	for side in [-1,1]:
		var start = Vector2(480+side*(width*.5+17),505)
		caption.draw_line(start,start+Vector2(side*79,0),stage.BRASS)
	for i in 3:
		var at = Vector2(464+16*i,528)
		caption.draw_set_transform(at,PI*.25)
		caption.draw_rect(Rect2(-3,-3,6,6),color if i<stage.contacts else stage.BRASS,i<stage.contacts)

func stage_take():
	stage.set_process(false)
	stage.area = AREAS[sword]
	stage.gear.equipped = [SWORDS[sword],[1,1,4,2,5][sword],[0,1,4,0,3][sword],1,1]
	stage.reset()
	stage.started = true
	stage.contacts = 0
	stage.face = BEARINGS[sword] if reverse else .01
	stage.travel_face = stage.face
	var reach = stage.REACH[SWORDS[sword]%stage.Gear.FAMILIES]
	var offset = Vector2.from_angle(stage.face)*(reach*.72+19.)
	var center = stage.world.START
	stage.hero = center-offset*.5
	stage.feet.reset(stage.hero,stage.face)
	var foe = stage.dict_mob(center+offset*.5,0,999)
	foe.dir = stage.face+PI
	stage.mobs = [foe]
	stage.follow(0.)
	# Zoom the canvas, preserving the world coordinates sampled by lighting.
	var zoom = [2.26,2.24,2.66,2.05,2.22][sword] - (.10 if reverse else 0.)
	root.canvas_transform = Transform2D(0.,Vector2.ONE*zoom,0.,Vector2(480,240)-CENTER*zoom)

func _process(_delta):
	if sword==SWORDS.size():
		tick += 1
		return tick>=6
	if tick==0: stage_take()
	if tick==4: stage.touches[1] = 0
	stage._process(STEP)
	if stage.combo==0 and stage.swing>0.: stage.touches.clear()
	stage.effects = stage.effects.filter(func(f): return f.kind!="text")
	stage.camera = (stage.world.START-CENTER-Vector2(0,[70,70,53,64,74][sword])).round()
	stage.position = -stage.camera
	caption.queue_redraw()
	tick += 1
	if tick==(74 if SWORDS[sword] in [1,7] else 57):
		print(stage.Gear.NAMES[0][SWORDS[sword]]," at ",stage.face,": ",stage.contacts," hits, swing ",stage.swing)
		tick = 0
		if reverse: sword += 1
		reverse = not reverse
		if sword==SWORDS.size():
			stage.sound.suspend(true)
			stage.sound.music.stop()
			stage.sound.outgoing.stop()
			stage.sound.set_process(false)
	return false
