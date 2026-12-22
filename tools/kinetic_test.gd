extends SceneTree
## Verify motion on the actual skin and first-person camera at three tick rates.
var game
var checks = 0
var failures = 0

func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	game.set_process(false)
	game.set_physics_process(false)
	game.versus=false
	game.start(1)
	var a=game.views[0].actor
	var hand=game.views[0].hand
	var cam=game.views[0].cam
	var rig=a.rig
	var sk=rig[0].skeleton
	var idx=sk.find_bone("Clavicle_R")
	var chest=sk.find_bone("Chest")
	var shoulder=sk.find_bone("Arm_R")
	for rate in [30,60,120]:
		var dt=1./rate
		var extent=[]
		for speed in [3.,8.]:
			a.sprinting=speed>6.
			a.velocity=-a.basis.z*speed
			var lo=1.
			var hi=-1.
			var gun_min=2.
			var gun_max=-2.
			var far=-1.
			var near=1.
			var ok=true
			var forearm_error=0.
			for frame in rate*2:
				a.animator.update(a,dt)
				a.animator.camera_pose(a,cam,hand,dt)
				rig[0].update_skin()
				if frame<rate: continue
				var z=sk.get_bone_global_pose(idx).basis.z.x
				var pivot=sk.get_bone_global_pose(chest).affine_inverse()*sk.get_bone_global_pose(shoulder).origin
				far=maxf(far,pivot.z)
				near=minf(near,pivot.z)
				lo=minf(lo,z)
				hi=maxf(hi,z)
				gun_min=minf(gun_min,rig[7].position.y)
				gun_max=maxf(gun_max,rig[7].position.y)
				ok=ok and cam.transform.is_finite() and hand.transform.is_finite()
				for i in 2:
					forearm_error=maxf(forearm_error,hand.sockets[i].global_position.distance_to(hand.sleeves[i].global_position))
			check(ok and forearm_error<.0001,"viewmodel wrists")
			check(hi-lo>.04,"clavicle travel")
			check(gun_max-gun_min>.02,"weapon follows gait")
			print(rate," Hz speed ",speed," global Z axis span ",hi-lo," shoulder travel m ",far-near)
			extent.append(far-near)
		check(extent[1]>extent[0],"sprint shoulder swing")
		a.sprinting=false
		a.glide=-a.basis.z
		a.velocity=Vector3.ZERO
		var lowest=1.
		var previous=rig[0].position.y
		var jump=0.
		for frame in rate:
			a.slide=maxf(0,.68-frame*dt)
			a.low=a.slide>0.
			a.animator.update(a,dt)
			lowest=minf(lowest,rig[0].position.y+.926)
			jump=maxf(jump,absf(previous-rig[0].position.y))
			previous=rig[0].position.y
		check(lowest>.07 and lowest<.16 and jump<11.*dt,"brake and settle")
		check(absf(previous)<.01,"back on feet")
		a.hacking=true
		for i in rate: a.animator.update(a,dt)
		check(not rig[7].visible,"hands free while hacking")
		a.hacking=false
		a.vault=.23
		a.animator.update(a,dt)
		check(a.animator.motion.vault>.98 and not rig[7].visible,"vault apex")
		a.vault=0.
		a.animator.update(a,0.)
	for role in 8:
		var unit=game.soldiers[role]
		unit.velocity=-unit.basis.z*4.
		unit.animator.update(unit,.03)
		unit.rig[0].update_skin()
		var bones=unit.rig[0].skeleton
		for label in ["Head","Wrist_L","Wrist_R","Foot_L","Foot_R"]:
			check(bones.get_bone_global_pose(bones.find_bone(label)).is_finite(),"finite "+label)
	game.sounds.stop_all()
	print(checks," kinetic checks, ",failures," failures")
	quit(int(failures>0))

