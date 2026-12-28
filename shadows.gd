extends Node2D

# Each living body already supplies a cast in the light's direction.
# Reuse it here, with exactly the same joints and the same clock.
var game
var crop:=Rect2()
var armor:Array=[]

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func mark(m,opacity:float):
	if opacity<.018 or not m.has("harness"):return
	if crop.has_area() and not crop.intersects(Rect2(m.p+m.cast_box.position,m.cast_box.size)):return
	m.shadow_alpha=opacity
	armor.append(m)

func stage(view:Rect2):
	armor.clear()
	crop=Rect2(game.focus-game.center,game.bounds).grow(6.)
	for m in game.enemies:
		if m.room!=game.WRECK and m.hp>.0 and view.has_point(m.p):
			mark(m,1. if m.arrival<=.0 else game.GATE.solid(m))
	for f in game.effects:
		if f.type=="fall" and view.has_point(f.p):mark(f.m,game.aftermath.opacity(f))

static func courier(game,layer:Node2D):
	# One unified body and sword mask. Feet use their projected position
	# on the paving, including the heel roll on the return cut.
	var key:int=game.hero_key()
	game.painter.book.cast_on(layer,game.hero,.55)
	game.painter.fabric.cast_on(layer,game.hero.round()+game.painter.clasp(key,game.face))

func _draw():
	if game==null:return
	if game.threshold.age<.0:courier(game,self)
	var view=Rect2(game.focus-game.center,game.bounds).grow(246.)
	game.storm.shadow(self,view)
	game.quiver.shadows(self)
	for s in game.shots:
		if s.has("falcon"):game.firebird.cast_on(self,s)
	if game.vows.active.has("mirror"):game.vows.unsent.shadow(game.vows.active,self)
	game.lumen.shadow(self,view)
	game.post.shadow(self,view)
	game.companions.shadows(self)
	for m in armor:
		var at=m.p.round()+Vector2(.48,.31)*m.get("aloft",.0)
		m.harness.cast_on(self,at,.535*m.shadow_alpha)
