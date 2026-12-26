extends RefCounted

# A dodge, a heal and the next committed attack have separate deadlines.
# Only one future blade stroke can be queued. Tapping early on a slow
# finisher never locks the player into an entire new chain.
const WINDOW=[.235,.143,.236,.236,.219]
var a
var left=[.0,.0,.0,.0,.0]
var stamp=[0,0,0,0,0]
var serial=0
var pointed=null
var direct=Vector2.ZERO

func _init(world):
	a=world

func clear():
	left.fill(.0)
	pointed=null
	direct=Vector2.ZERO

func last():
	var request=-1
	for k in 5:
		if left[k]>0. and (request<0 or stamp[k]>stamp[request]):request=k
	return request

func from_body(p:Vector2)->Vector2:
	# Use the actual chest on screen, also while running, during a shake
	# or when the camera is making extra space for a tall enemy.
	var offset=p-a.position-a.hero+Vector2(0,51.)
	return offset.normalized() if offset.length_squared()>121. else Vector2.ZERO

func under(p:Vector2):
	var best=1.
	var who=null
	for m in a.enemies:
		if m.hp<=0 or not a.active[m.room]:continue
		var point=p-a.position-m.p
		var h=a.CROWN_HEIGHT[m.room]-31. if m.boss else a.BAR_HEIGHT[m.kind]-10.
		var w=88. if m.boss else 51.
		# Prefer a solid torso to the transparent space beside a wing.
		var score=Vector2(point.x/w,(point.y+.46*h)/(.67*h)).length_squared()
		if score>=best:continue
		best=score
		who=m
	return who

func lock(reach:float):
	var who=under(a.pointer) if a.active_mouse else pointed
	if who==null or who.hp<=0. or not a.active[who.room]:return null
	if a.hero.distance_squared_to(who.p)>reach*reach:return null
	return who

func bearing():
	if a.active_mouse:return from_body(a.pointer)
	if a.controller.active and a.controller.pointing()!=Vector2.ZERO:return a.controller.pointing()
	return direct

func queue(k:int):
	serial+=1
	stamp[k]=serial
	left[k]=WINDOW[k]
	if k==0:
		if a.swing>=.0:
			left[k]=clampf(a.cooldown[0]+.051,WINDOW[k],.49)
		if a.active_mouse:
			direct=from_body(a.pointer)
			pointed=under(a.pointer)
		else:
			direct=a.controller.pointing() if a.controller.active else Vector2.ZERO
			pointed=null
	elif k==1:
		a.swipe_direction=Vector2.ZERO

func cancel_cut():
	left[0]=.0
	pointed=null
	direct=Vector2.ZERO

func tick(dt:float):
	# A potion neither consumes nor postpones a perfectly timed parry.
	if left[4]>.0:
		if a.potions<=0 or a.hero_hp>=a.maximum() or a.action(4):
			left[4]=.0
	if left[1]>.0 and a.action(1):
		# Rolling cancels all earlier commitments. Retain fresh attacks
		# entered after the dodge, even on a slow display.
		for k in [0,1,2,3]:
			if stamp[k]<=stamp[1]:left[k]=.0
	else:
		var waiting=false
		var first=3 if stamp[3]>stamp[2] else 2
		for k in [first,5-first]:
			if left[k]<=.0:continue
			if a.cooldown[k]>left[k] or a.energy+13.*left[k]<a.COST[k]:
				left[k]=.0
				continue
			waiting=true
			if a.action(k):
				left[2]=.0
				left[3]=.0
				if stamp[0]<=stamp[k]:left[0]=.0
			break
		if not waiting and (left[0]>.0 or a.attack_held()):
			if a.action(0):left[0]=.0
	for k in 5:
		if left[k]>.0:left[k]=maxf(.0,left[k]-dt)
	if left[0]<=.0:cancel_cut()
	if left[1]<=.0:a.swipe_direction=Vector2.ZERO
