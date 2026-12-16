extends SceneTree
# Isolate the procedural rig. The heel can lift while the toe still bears
# weight, so a nonzero ankle height alone cannot identify flight.
const Arms = preload("res://arms.gd")
const Feet = preload("res://footwork.gd")
var failures = 0

func check(ok,message):
	if not ok:
		printerr("FAIL: ",message)
		failures += 1
	else: print("PASS: ",message)

func toe(feet,i):
	var pitch = feet.pitch[i]
	var extent = Feet.TOE*cos(pitch)-Feet.ANKLE_HEIGHT*sin(pitch)
	return feet.sole[i]+Vector2.from_angle(feet.heading[i])*Feet.FLOOR*extent*feet.stature

func inspect_run(speed,angle):
	var feet = Feet.new()
	var front = Vector2.from_angle(angle)
	var point = Vector2.ZERO
	feet.reset(point,angle)
	var step = front*speed/120.
	var label = " at %d px/s, %d degrees"%[speed,roundi(rad_to_deg(angle))]
	var planted = true
	var rolls = 0
	var recoveries = 0
	var lowest = -INF
	var highest = INF
	var load_phase = 0.
	var apex_phase = 0.
	var drive = 0.
	var drive_phase = 0.
	for frame in 240:
		var prior = [toe(feet,0),toe(feet,1)]
		point += step
		feet.advance(point,step,angle,1./120.,false)
		if frame<80: continue
		if feet.landed>=0:
			if feet.lift[1-feet.landed]>17.: recoveries += 1
			continue
		var leg = feet.active
		var rear = 1-leg
		if feet.pitch[rear]>0. and feet.u<1.-Feet.FLIGHT:
			rolls += 1
			if toe(feet,rear).distance_to(prior[rear])>.001: planted = false
		var bend = feet.spatial[leg][1]-feet.spatial[leg][0]
		var reach = Vector2(bend.x,bend.y).dot(front)
		if reach>drive:
			drive = reach
			drive_phase = feet.u
		if feet.dip>lowest:
			lowest = feet.dip
			load_phase = feet.u
		if feet.dip<highest:
			highest = feet.dip
			apex_phase = feet.u
	check(planted and rolls>=4,"toe holds its world position until release"+label)
	check(recoveries>=3,"trailing heel folds through opposite strike"+label)
	check(drive>15. and drive_phase>.4 and drive_phase<.78,"knee leads extension"+label)
	check(load_phase<.4 and apex_phase>.6 and lowest-highest>2.5,"load and rebound"+label)

func check_carry():
	var rig = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig.json"))
	var offsets={}
	var start=0
	for clip in rig.hero_clips:
		offsets[clip]=start
		start+=int(rig.hero_clips[clip])
	var f=Feet.new()
	var a={"feet":f,"clock":0.,"frames":rig,"hero_start":offsets,"recovery":null}
	var worst=0.
	var smallest=100.
	var error=0.
	var opposite = true
	for k in Arms.SPAN.size():
		for i in 16:
			var face = i*TAU/16.
			f.reset(Vector2.ZERO,face)
			f.run_mix=1.
			f.speed=165.
			var prior=Vector3.ZERO
			for j in 33:
				f.phase=j/32.
				var h=Arms.pose(a,k,"run",f.phase,face)
				if j>0:worst=maxf(worst,Arms.xy(h.grip-prior).length())
				if h.rig[2]:
					var span=h.rig[0][2]-h.rig[1][2]
					smallest=minf(smallest,Arms.xy(span).length())
					error=maxf(error,(span-h.shaft*h.spacing).length())
				prior=h.grip
				# At strike the shoulder on the leading leg travels
				# back. Under load the empty hand comes up and in.
				if j in [8,24]:
					var side=1. if j==8 else -1.
					if h.twist*side>=0.: opposite=false
					if k%6==0 and (h.local.free.y-h.local.lead.y)*side<12.: opposite=false
	check(opposite,"shoulders counter the pelvis and empty hand leads opposite boot")
	check(worst<4.,"grip remains continuous through phase wrap in every direction")
	check(smallest>=3. and error<=.001,"two hands stay separated on the shaft")

func _initialize():
	check_carry()
	for angle in [0.,PI*.25,PI*.5,PI]:
		for speed in [162.,175.,215.]:
			inspect_run(speed,angle)
	quit(1 if failures else 0)
