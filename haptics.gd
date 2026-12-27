extends RefCounted

# One transient per rendered contact, even if a blade finds a whole rank
# in one frame. Order by priority. A glancing impact has very little bass.
enum { QUIET, FAN, STEP, TAP, SLICE, BURST, BREAK, CLASH, HURT }
const MILLIS=[0,12,17,14,20,27,26,29,34]
const SCALE=[.0,.22,.29,.26,.38,.45,.53,.58,.47]
const HISS=[.0,.22,.28,.41,.42,.29,.56,.63,.18]
const BASS=[.0,.0,.04,.05,.13,.33,.31,.23,.49]
var a
var pending:=QUIET
var rest:=.0
var previous:=QUIET
var motor:=-1

func _init(world):
	a=world

func cue(kind:int):
	if a.vibration and a.panel=="" and (a.touch or a.controller.active):
		pending=maxi(kind,pending)

func resolve(dt:float)->int:
	rest=maxf(.0,rest-dt)
	var pulse=pending
	pending=QUIET
	if not a.vibration or pulse==QUIET or a.panel!="":return QUIET
	# A block may replace the click of the brief preceding contact.
	# Suppress repeated subcontacts, including the estoc's second point.
	if rest>.0 and (pulse<=previous or pulse<CLASH or rest>.068):return QUIET
	previous=pulse
	rest=.124
	return pulse

func play(kind:int):
	if a.controller.active:
		var id:int=a.controller.device
		if id<0 or not Input.has_joy_vibration(id):return
		motor=id
		Input.start_joy_vibration(id,HISS[kind],BASS[kind],MILLIS[kind]*.0018)
	elif a.touch and OS.has_feature("android"):
		Input.vibrate_handheld(MILLIS[kind],SCALE[kind])

func flush(dt:float):
	if pending==QUIET and rest<=.0:return
	var kind=resolve(dt)
	if kind!=QUIET:play(kind)

func stop():
	pending=QUIET
	rest=.0
	if motor>=0:
		if Input.has_joy_vibration(motor):Input.stop_joy_vibration(motor)
		motor=-1
