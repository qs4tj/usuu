extends SceneTree

var game
var checks := 0
var errors := 0

func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func verify(ok,note):
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",note)

func inspect():
	var button = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_Y
	button.pressed = true
	game._input(button)

func run():
	game.set_physics_process(false)
	game.set_process(false)
	for role in 8:
		var body = game.models.body(game.world,role)
		var skin_rig = body[0].skeleton
		verify(skin_rig.get_bone_count()==42,"skeleton size")
		# Both feet, the hands and the jaw must survive the GLB import.
		for joint in ["Jaw","Toes_R","Toes_L","Wrist_R","Wrist_L","Tip3_R","Tip3_L"]:
			verify(skin_rig.find_bone(joint)>=0,"joint "+joint)
		verify(skin_rig.has_node(game.models.INFECTED_FACES[role-4] if role >= 4 else "Mask"),"face for role")
		body[5][0].rotation.x=-.8
		body[0].update_skin()
		var toe=skin_rig.find_bone("Toes_L")
		verify(skin_rig.get_bone_pose_rotation(toe).angle_to(skin_rig.get_bone_rest(toe).basis.get_rotation_quaternion())>.1,"toe flexion")
		body[0].free()
	for i in 4:
		game.seats[0] = i
		game.ui.show_page("operator")
		var b = game.backdrop
		b.advance(.1)
		var bones = b.preview[0].skeleton
		verify(bones.has_node("PatrolBody") and bones.has_node("Mask"),"kit")
		for part in ["Mask","PatrolBody","PatrolArms_L","PatrolLeg_R"]:
			var skin = bones.get_node(part)
			verify(skin.skin!=null and skin.get_node(skin.skeleton)==bones and skin.transform.is_equal_approx(Transform3D.IDENTITY),"single skin transform "+part)
		var upper = bones.find_bone("Arm_R")
		var wrist = bones.find_bone("Wrist_R")
		var before_wrist = bones.get_bone_global_pose(wrist).origin
		b.preview[4][1].rotation.x += .4
		b.preview[0].update_skin()
		verify(upper>=0 and before_wrist.distance_to(bones.get_bone_global_pose(wrist).origin)>.04,"shoulder drives wrist")
		for mode in [1,2]:
			inspect()
			b.advance(.1)
			verify(b.inspection==mode and not b.preview[0].visible,"preview mode")
			verify(b.display_gun.has_node(("Upper" if mode==1 else "Backup")+str(i)),"gun identity")
			game.ui.selected = 3
			var before = b.display_gun.rotation
			game.ui.change(1)
			b.advance(.1)
			verify(b.display_gun.rotation!=before,"rotation")
		inspect()
		verify(b.preview[0].visible and not is_instance_valid(b.display_gun),"return to body")
		game.ui.back()
	game.versus = true
	game.deathmatch.team_size = 8
	game.start(4)
	for v in game.views:
		var a = v.actor
		for j in 2:
			var gun = v.hand.get_node("Firearm")
			var kind = ("Upper" if j==0 else "Backup")+str(v.index)
			verify(gun.has_node(kind) and a.rig[7].get_child(0).has_node(kind),"view and world weapons")
			var model = a.rig[7].get_child(0).get_node(kind)
			for other in game.views:
				verify(bool(other.cam.cull_mask & model.layers)==(other!=v),"view isolation")
			a.zoom = true
			v.update(.2)
			verify(v.cam.fov<60.,"aim")
			a.zoom = false
			var mag = gun.get_node("Magazine")
			var start_y = mag.position.y
			a.ammo -= 1
			game.reload_gun(a)
			a.animate(a.reload_duration()*.5)
			v.update(.05)
			verify(mag.position.y<start_y-.17,"magazine travels")
			a.animate(a.reload_duration()*.51)
			v.update(.05)
			verify(is_equal_approx(mag.position.y,start_y) and a.ammo==game.R.MAG[a.weapon_id()],"reload settles")
			if j==0:
				var e = InputEventJoypadButton.new()
				e.device = v.device
				e.button_index = JOY_BUTTON_Y
				e.pressed = true
				v.input(e)
				a.animate(.54)
				v.update(.1)
	game.sounds.stop_all()
	print(checks," model checks, ",errors," failures")
	quit(int(errors>0))
