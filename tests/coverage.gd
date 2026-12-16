extends SceneTree

var failures = 0

func check(ok,msg):
	if ok: print("PASS: ",msg)
	else:
		printerr("FAIL: ",msg)
		failures += 1

func _initialize():
	var cover = preload("res://occlusion.gd").new()
	cover.fighters.resize(cover.LIMIT)
	cover.region = Rect2(-66,-89,132,178)
	var here = Rect2(-10,-20,20,40)
	var far = Rect2(300,300,30,30)
	check(cover.tag(here,false)==1. and cover.tag(far,true)==1.,"backdrop and distant props are opaque")
	check(cover.tag(here,true)==1./32.,"only a front surface receives the player tag")
	var last = 0.
	var monotone = true
	for x in 68:
		var alpha = cover.detail_alpha(Vector2(x,0),true)
		if alpha<last or (x>0 and alpha-last>.06): monotone = false
		last = alpha
	check(monotone and last==1. and cover.detail_alpha(Vector2.ZERO,true)<.2,"smooth return to full opacity")
	var foe = {"hp":10,"exposure":1.,"k":0,"draw_point":Vector2(0,42)}
	cover.fighter(foe)
	check(cover.tag(here,false)==.5+2./32. and cover.tag(here,true)==2./32.,"depth order separates intervening surfaces")
	var one = cover.detail_alpha(Vector2.ZERO,false)
	for i in 12: cover.fighter(foe)
	check(cover.used==cover.LIMIT and cover.detail_alpha(Vector2.ZERO,true)==one,"overlap does not stack or overrun uniforms")
	check(cover.tag(far,true)==1.,"distant surface skips all fighter tests")
	quit(failures)
