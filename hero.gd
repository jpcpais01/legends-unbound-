extends RefCounted

# Every facing owns a full set of projected poses. No negative scales.
const ATLAS = [preload("res://art/hero.png"),preload("res://art/hero1.png")]
const IDLE = 20
const WALK = 24
const RUN = 24
const STRIKE = 23
const DASH = 8
const STRIDE = IDLE + WALK + RUN + STRIKE*3 + DASH
const CONTACT = .38
var frames: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/hero.json"))

func _row(dir: Vector2) -> int:
	return posmod(roundi(dir.angle()*8./PI),16)*STRIDE

func _hit(phase: float, combo: int) -> int:
	var frame := 8.*phase/CONTACT if phase<=CONTACT else 8.+14.*(phase-CONTACT)/(1.-CONTACT)
	return IDLE+WALK+RUN+STRIKE*combo+clampi(roundi(frame),0,STRIKE-1)

func tip(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: Array = frames[_row(dir)+_hit(phase,combo)]
	return Vector2(key[6],key[7])

func edge(dir: Vector2, phase: float, combo: int) -> Vector2:
	var key: Array = frames[_row(dir)+_hit(phase,combo)]
	return Vector2(key[8],key[9])

func draw(a:Node2D,p:Vector2,dir:Vector2,t:float,gait:float,mode:int,
		phase:float,combo:int,dash:float,hurt:float):
	var index := _row(dir)
	if dash>0.:
		index += STRIDE-DASH+clampi(floori((1.-dash)*DASH),0,DASH-1)
	elif phase>=0.:
		index += _hit(phase,combo)
	elif mode==2:
		index += IDLE+WALK+floori(gait*RUN)
	elif mode==1:
		index += IDLE+floori(gait*WALK)
	else:
		index += floori(fposmod(t*.64,1.)*IDLE)
	var key: Array = frames[index]
	var region := Rect2(key[0],key[1],key[2],key[3])
	var anchor := Vector2(key[4],key[5])
	var tint := Color.WHITE.lerp(Color(2.4,.84,1.08),clampf(hurt,0.,1.))
	a.draw_texture_rect_region(ATLAS[key[10]],Rect2(p.round()+anchor,region.size),region,tint)
