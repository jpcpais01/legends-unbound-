extends RefCounted

# A recovered bolt belongs to the player, even on a fresh journey.
# Preview ink is deliberately separate from the character in the world.
const INDEX=preload("res://frame_index.gd")
const BOLTS=preload("res://art/vestments.png")
const NAMES=["Night Courier","Tidesilk","Stormwake","Lanternmoth","First Dawn","White Crane"]
const THREAD=[Color("b78fff"),Color("79f6cf"),Color("86c3ff"),Color("ffa857"),Color("ffcd81"),Color("c2f0db")]
const SHEEN=[
	[Color("67f9ff"),Color("ae8bff"),Color("ffcc78"),Color("75ffe6")],
	[Color("53f9dd"),Color("5af4e9"),Color("ffbb66"),Color("67ffcb")],
	[Color("6abaff"),Color("73afff"),Color("ffda85"),Color("97ccff")],
	[Color("ff9845"),Color("ff7d98"),Color("ffdf6d"),Color("ff85ca")],
	[Color("ffbf90"),Color("eea1ff"),Color("ffd685"),Color("ff968d")],
	[Color("ff7056"),Color("65e9c8"),Color("ffc266"),Color("ff9980")]]
const TALES=[
	["They say a courier stole the night sky","and made this scarf from its stars."],
	["Three golden carp swim upstream","through the folds of Iona’s scarf."],
	["Salvaged from the sails of the Dawn.","Thunder still runs through the seams."],
	["A hundred lanterns burn in the silk.","Three small wings cast their shadows."],
	["Once, light fell through the rose window","and caught in the thread of a cloak."],
	["Ten patient lessons, stitched in gold.","A crane takes flight on the last fold."]
]
const NEED=[
	"Your first mantle.",
	"Echo Iona’s song in Bellwater.",
	"Free the storm ray at the Wreck of Dawn.",
	"Rescue all three moths in one journey.",
	"Reach the far side of the starlit arch.",
	"Complete all ten Field Guide drills."
]
const FIRST=72
const WEAR=FIRST+6
var a
var preview=0

func _init(world):
	a=world

func owns(index:int)->bool:
	return INDEX.owns_coat(index,a.records,a.rescued)

func apply():
	if not owns(a.costume):a.costume=0
	preview=a.costume
	a.painter.costume=a.costume
	if not a.overlay:return
	a.material.set_shader_parameter("costume",a.costume)
	a.pond.mirror.material.set_shader_parameter("costume",a.costume)
	present()

func present():
	if not a.overlay:return
	var i=preview if a.panel=="wardrobe" else a.costume
	a.overlay.material.set_shader_parameter("costume",i)
	if a.overlay.book.actor:a.overlay.book.actor.costume=i

func choose(index:int):
	if index==0:
		a.toggle()
	elif index>=FIRST and index<FIRST+NAMES.size():
		preview=index-FIRST
		present()
		a.sound("leaf",-9.,.92+preview*.043)
	elif index==WEAR and owns(preview) and preview!=a.costume:
		a.costume=preview
		apply()
		a.sound("clasp",-6.)
		a.save_settings()
		a.overlay.key_focus=FIRST+preview if a.controller.active else -1

func paint(ui,p):
	ui.book.title(p-Vector2(0,237),"Wardrobe",36)
	var unlocked=0
	for i in NAMES.size():
		var have=owns(i)
		if have:unlocked+=1
		var q=p+Vector2(80*(i-2.5),-91.)
		var id=FIRST+i
		var touch=Rect2(q-Vector2(39,58),Vector2(78,116))
		ui.controls.append([touch,id])
		var on=ui.active(touch,id)
		var current=preview==i
		var accent=THREAD[i]
		var shade=Color.WHITE if have or current else Color(.58,.57,.65)
		ui.draw_rect(touch.grow(-5.),Color("171223") if current else Color("100d1c"))
		if current or on:
			ui.glow(q,171.,174.,accent,.21+.06*sin(ui.clock*3.1))
			ui.nine("focus" if on else "gilt",touch,17)
		ui.draw_texture_rect_region(BOLTS,Rect2(q-Vector2(42,52),Vector2(84,104)),
			Rect2(84*i,0,84,104),shade)
		if i==a.costume:
			ui.gem(q+Vector2(0,55),8,ui.TEAL)
			ui.gem(q+Vector2(0,55),3.7,ui.PEARL)
		elif not have:
			var at=q+Vector2(0,42)
			ui.draw_arc(at-Vector2(0,3),5.,PI,TAU,10,ui.PALE,2.,true)
			ui.draw_rect(Rect2(at-Vector2(7,3),Vector2(14,10)),ui.STEEL)
			ui.draw_rect(Rect2(at-Vector2(1.5,2),Vector2(3,6)),ui.SHADE)
	ui.centered(p-Vector2(0,171),str(unlocked)+" of "+str(NAMES.size())+" collected",20,ui.GOLD)
	var color=THREAD[preview]
	ui.centered(p+Vector2(0,16),NAMES[preview],30,color,0,ui.TITLE)
	for i in 2:
		ui.centered(p+Vector2(0,68+27*i),TALES[preview][i],22,ui.PEARL)
	var worn=a.costume==preview
	var hint="Equipped" if worn else ("Ready to wear" if owns(preview) else NEED[preview])
	ui.centered(p+Vector2(0,153),hint,21,ui.TEAL if worn else ui.GOLD)
	if owns(preview) and not worn:
		ui.button(p+Vector2(-91,229),158,"Back",0)
		ui.button(p+Vector2(91,229),181,"Equip",WEAR,"primary")
	else:ui.button(p+Vector2(0,229),318,"Back",0)
