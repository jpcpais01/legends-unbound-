extends RefCounted

# One trimmed sprite per facing and action. The last two coordinates are
# the projected sword point in the same local space used by the painter.
const ART = preload("res://art/hero.png")
const IDLE = 16
const RUN = 20
const STRIKE = 17
const DASH = 8
const STRIDE = IDLE + RUN + STRIKE*3 + DASH
const CONTACT = .38

var frames: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/hero.json"))

func _row(dir: Vector2) -> int:
	return (4+roundi(atan2(dir.y,absf(dir.x))*8./PI))*STRIDE

func _mirror(dir: Vector2) -> bool:
	# A touch moving around vertical can cross x=0 on every frame.
	# Pick one silhouette for the whole north/south sector.
	return dir.x < -absf(dir.y)*.198912367

func _hit(phase: float, combo: int) -> int:
	var frame := 6.*phase/CONTACT if phase<=CONTACT else 6.+10.*(phase-CONTACT)/(1.-CONTACT)
	return IDLE+RUN+STRIKE*posmod(combo,3)+clampi(roundi(frame),0,STRIKE-1)

func tip(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: Array = frames[_row(dir)+_hit(phase,combo)]
	return Vector2(-key[6] if _mirror(dir) else key[6],key[7])

func draw(a: Node2D, p: Vector2, dir: Vector2, t: float, motion: float,
		phase: float, combo: int, dash: float, hurt: float):
	var index := _row(dir)
	if dash>0.:
		index += STRIDE-DASH+floori(fposmod(t*4.8,1.)*DASH)
	elif phase>=0.:
		index += _hit(phase,combo)
	elif motion>.09:
		index += IDLE+floori(fposmod(t*2.15,1.)*RUN)
	else:
		index += floori(fposmod(t*.64,1.)*IDLE)
	var key: Array = frames[index]
	var region := Rect2(key[0],key[1],key[2],key[3])
	var anchor := Vector2(key[4],key[5])
	var tint := Color.WHITE.lerp(Color(2.4,.84,1.08),clampf(hurt,0.,1.))
	a.draw_set_transform(p.round(),0.,Vector2(-1. if _mirror(dir) else 1.,1.))
	a.draw_texture_rect_region(ART,Rect2(anchor,region.size),region,tint)
	a.draw_set_transform(Vector2.ZERO)
