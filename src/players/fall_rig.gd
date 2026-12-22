extends Node3D
## Spawn only on elimination. The body proxies collide with the map, never with
## hit queries, other ragdolls, or the player's dormant movement capsule.
var bodies := {}
var bindings := []
var age := 0.
var skin: Skeleton3D
var frozen := false
var velocities := {}
var anchor := Vector3.ZERO
var recording: Array = []

func capture():
	# Retain local transforms so replay interpolation preserves bone lengths.
	if age>1.43 or (recording and age-recording.back()[0]<.032): return
	var pose_data = []
	for i in skin.get_bone_count(): pose_data.append(skin.get_bone_pose(i))
	recording.append([age,pose_data,focus()])


func joint_point(label):
	return (skin.global_transform*skin.get_bone_global_pose(skin.find_bone(label))).origin

func link(label,start,end,radius,mass_kg,parent="",limit=0.,hinge=false):
	var body = RigidBody3D.new()
	body.name = label
	body.mass = mass_kg
	body.collision_layer = 0
	body.collision_mask = 1
	body.linear_damp = .38
	body.angular_damp = 2.6
	body.continuous_cd = true
	var span = end-start
	var shape = CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = radius
	shape.shape.height = maxf(2.*radius,span.length()+radius*.52)
	body.add_child(shape)
	body.transform = Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())),(start+end)*.5)
	add_child(body)
	bodies[label] = body
	var idx = skin.find_bone(label)
	var original = skin.global_transform*skin.get_bone_global_pose(idx)
	bindings.append([idx,body,body.global_transform.affine_inverse()*original])
	if not parent: return
	var connection
	if hinge:
		connection = HingeJoint3D.new()
		connection.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
		var knee = label.begins_with("Knee")
		connection.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-1.57 if knee else -.65)
		connection.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,.46 if knee else 1.24)
		# The hinge uses local Z as its axis.
		connection.basis = skin.global_basis.orthonormalized()*Basis(Vector3.UP,PI*.5)
	else:
		connection = ConeTwistJoint3D.new()
		connection.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN,limit)
		connection.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN,limit*.52)
		connection.basis = Basis(Quaternion(Vector3.RIGHT,span.normalized()))
	connection.position = start
	add_child(connection)
	connection.node_a = connection.get_path_to(bodies[parent])
	connection.node_b = connection.get_path_to(body)

func start(unit,source):
	top_level = true
	global_transform = Transform3D.IDENTITY
	skin = unit.rig[0].skeleton
	unit.rig[0].update_skin()
	var hip = joint_point("Pelvis")
	var chest = joint_point("Chest")
	var neck = joint_point("Neck")
	var up = hip.direction_to(neck)
	anchor = chest
	link("Pelvis",hip-up*.093,chest,.133,12.)
	link("Chest",chest,neck+up*.046,.161,18.,"Pelvis",.46)
	var axis = (skin.global_transform*skin.get_bone_global_pose(skin.find_bone("Head"))).basis.y.normalized()
	link("Head",neck+up*.046,joint_point("Head")+axis*.151,.109,5.,"Chest",.64)
	for suffix in ["_L","_R"]:
		var elbow = joint_point("Elbow"+suffix)
		var wrist = joint_point("Wrist"+suffix)
		var knee = joint_point("Knee"+suffix)
		var heel = joint_point("Foot"+suffix)
		link("Arm"+suffix,joint_point("Arm"+suffix),elbow,.072,3.5,"Chest",1.45)
		link("Elbow"+suffix,elbow,wrist+elbow.direction_to(wrist)*.071,.056,2.,"Arm"+suffix,0.,true)
		link("Thigh"+suffix,joint_point("Thigh"+suffix),knee,.096,7.7,"Pelvis",1.09)
		link("Knee"+suffix,knee,heel,.082,4.4,"Thigh"+suffix,0.,true)
	var impact = (unit.global_position-source).slide(Vector3.UP).normalized()
	if impact.length()<.1: impact=unit.basis.z
	var drift = unit.velocity.limit_length(6.)*.28
	for id in bodies:
		var factor = 1.47 if id=="Chest" or id=="Head" else (.15 if id.begins_with("Knee") else .73)
		bodies[id].linear_velocity = drift+impact*factor
		bodies[id].angular_velocity = Vector3.UP.cross(impact)*factor
	capture()
	unit.rig[0].show()
	unit.rig[7].hide()
	var holster = unit.rig[3][1].get_node_or_null("Holstered")
	if holster: holster.hide()

func set_paused(stop):
	if frozen==stop: return
	frozen = stop
	for body in bodies.values():
		if stop:
			velocities[body]=[body.linear_velocity,body.angular_velocity]
			body.freeze = true
		else:
			body.freeze = false
			body.linear_velocity = velocities[body][0]
			body.angular_velocity = velocities[body][1]

func focus():
	return bodies["Chest"].global_position.lerp(bodies["Pelvis"].global_position,.4)

func pose():
	var inv = skin.global_transform.affine_inverse()
	# Keep the rig's authored bone lengths, even when a constraint stretches.
	for entry in bindings:
		var idx = entry[0]
		var wanted = inv*entry[1].global_transform*entry[2]
		var bone = skin.get_bone_global_pose(idx)
		if idx!=bindings[0][0]: wanted.origin = bone.origin
		if wanted.is_finite():
			skin.set_bone_global_pose(idx,wanted)

func tick(dt):
	if frozen: return
	age += dt
	if age>2.48 or focus().distance_to(anchor)>3.6:
		set_paused(true)
	pose()
	capture()

