extends RefCounted

# Heights use the same units as the skeleton. Knees reach 25, hips 45.
const MAX_DEPTH = 36.
const DRY_RATE = 2.4
var depth = 0.
var flow = Vector2.ZERO
var damp = {}
var soak = 0.

func advance(water,travel,cape,dt):
	if dt<=0.: return
	# Smooth the bank step, particularly when dashing across a tile.
	depth = move_toward(depth,water*MAX_DEPTH,dt*138.)
	flow = flow.lerp((travel/dt).limit_length(180.)/180.,1.-exp(-dt*11.))
	# Keep the tide mark in cloth coordinates, even when running lifts
	# the hem. Stowed capes continue drying independently.
	for index in damp.keys():
		damp[index] -= dt*DRY_RATE
		if damp[index]<=0.: damp.erase(index)
	# Easing out of the water must not wet a fresh cape on shore.
	soak = maxf(minf(depth,water*MAX_DEPTH),damp.get(cape,0.))
	if soak>0.: damp[cape] = soak
