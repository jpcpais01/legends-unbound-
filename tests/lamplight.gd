extends SceneTree

var lights = preload("res://lamplight.gd").new()
var world = preload("res://exploration.gd").new()
var gear = {"reduced_motion":true}
var clock = 0.
var failures = 0

func check(ok,what):
	if ok: print("PASS: ",world.data.names[0]," ",what)
	else:
		printerr("FAIL ",world.data.names[0]," ",what)
		failures += 1

func _initialize():
	var field = preload("res://art/clerestory.png").get_image()
	if field.is_compressed(): field.decompress()
	for i in world.regions.size():
		world.begin(i,false)
		lights.build(self)
		var shafts = 0
		var pools = 0
		for y in range(i*336,(i+1)*336,4):
			for x in range(0,512,4):
				var color = field.get_pixel(x,y)
				if color.g>.12: shafts+=1
				if color.r>.52: pools+=1
		check(shafts==0 if i==world.MEADOW else shafts>0 and shafts<320,"shafts stay confined to openings")
		check(pools>10,"patches of direct light")
		var total = lights.fixtures.size()
		check(total>0 and lights.lamps.size()==12 and lights.hues.size()==12,"valid fixture buffers")
		var fixture = lights.fixtures[0]
		var view = Rect2(fixture.p-Vector2(480,270),Vector2(960,540))
		lights.gather(self,view)
		var original = lights.hues.duplicate()
		clock += 1.
		lights.gather(self,view)
		check(original==lights.hues,"steady in Reduced")
		check(lights.count>0 and lights.count<=12,"visible count")
		check(lights.influence(fixture.p).z>0.,"casts local shadow")
		check(lights.influence(Vector2(-5000,-5000))==Vector3.ZERO,"shadow limited in range")
		print(world.data.names[0]," has ",total," fixtures, first at ",fixture.lamp)
		if not world.data.shrines.is_empty():
			var p = world.data.shrines[0]
			view.position = p-view.size*.5
			lights.gather(self,view)
			original = lights.hues.duplicate()
			world.lit.append(p)
			lights.gather(self,view)
			check(original!=lights.hues,"shrine glow responds")
		lights.gather(self,Rect2(-6000,-6000,300,300))
		check(lights.count==0,"distant fixtures culled")
		if i==world.PROLOGUE: world.lit.append(world.data.shrines[1])
		lights.gather(self,Rect2(-6000,-6000,12000,12000))
		check(lights.count==mini(total,12),"uniform budget")
	quit(1 if failures else 0)
