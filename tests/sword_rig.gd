extends "res://tests/carriage.gd"

const Rig = preload("res://sword_rig.gd")
const Cast = preload("res://cast.gd")

func _initialize():
	var a = Actor.new()
	var library = Forms.build()
	var arts = Forms.arts()
	for item in library:
		a.attack_item = item
		a.carriage.item = item
		for stroke in library[item]+[arts[item]]:
			a.stroke = stroke
			a.clip = stroke.clip
			var lengths = true
			var rotation = true
			var max_delta = 0.
			var clearance = INF
			var worst = ""
			for i in 32:
				var face = (i%16)*TAU/16.
				a.feet.reset(Vector2.ZERO,face)
				a.entry_pose = Arms.pose(a,item,"idle",0.,face).local
				a.close_grip = float(i>=16)
				var last
				for f in 241:
					var t = f/240.
					var p = Arms.pose(a,item,a.clip,t,face)
					var tip = p.tip
					if item==Arms.SABER: tip += Arms.project(p.model.x*Arms.CURVE,face)
					var bend = Rig.transfer(stroke,t).z
					clearance = minf(clearance,Cast.unproject(tip).z-bend)
					if not p.skeleton.torso.basis.is_conformal(): rotation = false
					for j in 2:
						var arm = p.rig[j]
						for k in 2:
							var size = Cast.unproject(arm[k]-arm[k+1]).length()
							if absf(size-Rig.ARM)>.002: lengths = false
						if last:
							var dist = Cast.unproject(arm[1]-last.rig[j][1]).length()
							if dist>max_delta:
								max_delta = dist
								worst = "%d at %d/240 bearing %d"%[j,f,i%16]
					last = p
			var kind = "art" if stroke==arts[item] else "attack"
			var label = "sword %d %s %s elbow %.2f (%s), clearance %.2f"%[item,kind,a.clip,max_delta,worst,clearance]
			check(lengths and rotation and max_delta<5. and clearance>=0.,label)
	quit(failures)
