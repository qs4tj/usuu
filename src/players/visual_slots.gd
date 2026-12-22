extends Node3D
## Optional imported model adapter. The default art is assembled by rig.gd.
@export var imported_model: PackedScene
@export var grip_bone: StringName = &"RightHand"
@export var head_bone: StringName = &"Head"
@export var grip_offset := Transform3D.IDENTITY
@export var head_offset := Transform3D.IDENTITY
@export var body_material: StandardMaterial3D
var clips: AnimationPlayer
var head_attachment
var grip_attachment

func mount(source,slot):
	if not imported_model: return
	var visual = imported_model.instantiate()
	$ImportedRig.add_child(visual)
	var skeleton = visual.find_children("*","Skeleton3D",true,false)
	if skeleton.is_empty():
		push_warning("Character needs a Skeleton3D. Using built-in body.")
		visual.free()
		return
	var bones = skeleton[0]
	if bones.find_bone(head_bone)<0 or bones.find_bone(grip_bone)<0:
		push_warning("Assign the head and grip bones in Character.tscn.")
		visual.free()
		return
	var players = visual.find_children("*","AnimationPlayer",true,false)
	if not players.is_empty(): clips = players[0]
	if body_material:
		for mesh in visual.find_children("*","MeshInstance3D",true,false):
			mesh.material_override = body_material
	head_attachment = attach(bones,head_bone,head_offset)
	grip_attachment = attach(bones,grip_bone,grip_offset)
	$Body.visible = false
	slot.reparent(grip_attachment,false)
	slot.transform = Transform3D.IDENTITY
	source[2] = head_attachment
	play_pose("idle")

func attach(bones,bone,offset):
	var socket = BoneAttachment3D.new()
	bones.add_child(socket)
	socket.bone_name = bone
	var point = Marker3D.new()
	socket.add_child(point)
	point.transform = offset
	return point

func play_pose(label):
	if not clips: return
	if clips.has_animation(label): clips.play(label,.09)
	elif clips.has_animation("idle"): clips.play("idle",.14)

## Analytic two-bone arm solve in the local space of the chest.
func grip(rig,reload_blend=0.):
	if grip_attachment or not rig[7].get_child_count(): return
	var gun = rig[7].get_child(0)
	var to_chest = rig[7].transform*gun.transform
	for i in 2:
		var hand = gun.get_node("Grip" if i else "Support").position
		if i==0:
			hand = hand.lerp(gun.get_node("Magazine").position+Vector3(-.035,-.12,0),reload_blend)
		reach(rig,i,to_chest*hand)

func reach(rig,i,point,weight=1.):
	var arm = rig[4][i]
	var fore = rig[6][i]
	var delta = point-arm.position
	var d = clampf(delta.length(),.09,.638)
	var aim = delta.normalized() if delta.length_squared()>.00001 else Vector3.FORWARD
	var pole = Vector3((2*i-1)*.5,-1.,.17)
	var bend = (pole-aim*pole.dot(aim)).normalized()
	if bend.length_squared()<.001: bend = aim.cross(Vector3.RIGHT).normalized()
	var split = (.293*.293-.348*.348+d*d)/(2.*d)
	var elbow = aim*split+bend*sqrt(maxf(0.,.293*.293-split*split))
	var upper = Quaternion(Vector3.DOWN,elbow.normalized())
	var lower = upper.inverse()*Quaternion(Vector3.DOWN,(aim*d-elbow).normalized())
	arm.quaternion = arm.quaternion.slerp(upper,weight)
	fore.quaternion = fore.quaternion.slerp(lower,weight)

# The motion controller works in character space. Rotate each joint through its
# Blender rest basis so both axial twists and mirrored elbows keep their roll.
var skeleton: Skeleton3D
var leg_meshes: Array[MeshInstance3D] = []
var joints := {}
var rest_axes: Array[Quaternion] = []
var controls: Array
var infected := false
var heavy := false
var tracked: Array = []

func bind_personnel(skin_rig: Skeleton3D, source: Array, id: int):
	skeleton = skin_rig
	controls = source
	infected = id>=4
	heavy = id in [1,5]
	for i in skeleton.get_bone_count():
		joints[str(skeleton.get_bone_name(i))] = i
		rest_axes.append(skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion())
	for side in 2:
		var suffix = "_L" if side==0 else "_R"
		for j in [0,2,3]:
			var name_in_rig = ["Thigh","Arm","Knee","Elbow"][j]+suffix
			tracked.append([joints[name_in_rig],source[3+j][side]])
	# Run after the match, menu preview and replay have placed their controls.
	process_priority = 30
	update_skin()

func bend(index: int, delta: Quaternion):
	var axis = rest_axes[index]
	var rest = skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(index,rest*axis.inverse()*delta*axis)

var sole_angles := Vector2.ZERO
var physics_pose
var recovery_source := []
var recovery_time := 0.

func capture_recovery():
	recovery_source.clear()
	for i in skeleton.get_bone_count():
		recovery_source.append(skeleton.global_transform*skeleton.get_bone_global_pose(i))
	recovery_time = .32

func _process(_delta):
	if skeleton and is_visible_in_tree() and not imported_model:
		if physics_pose:
			return
		if recovery_time>0.: skeleton.reset_bone_poses()
		update_skin()
		if recovery_time>0.:
			recovery_time = maxf(0.,recovery_time-_delta)
			var weight = smoothstep(0.,.32,recovery_time)
			var inv = skeleton.global_transform.affine_inverse()
			var pose = []
			for i in skeleton.get_bone_count():
				pose.append(skeleton.get_bone_global_pose(i).interpolate_with(inv*recovery_source[i],weight))
			for i in pose.size(): skeleton.set_bone_global_pose(i,pose[i])
			if recovery_time==0.: recovery_source.clear()

func update_skin():
	if physics_pose: return
	var spine = controls[1]
	var head = controls[2]
	var lumbar: int = joints["Lumbar"]
	var origin = skeleton.get_bone_rest(lumbar).origin
	origin.y += spine.position.y-1.
	skeleton.set_bone_pose_position(lumbar,origin)
	bend(lumbar,spine.quaternion)
	if heavy:
		skeleton.set_bone_pose_scale(joints["Chest"],Vector3(1.11,1.,1.07))
	var nod = Quaternion.IDENTITY.slerp(head.quaternion,.32)
	bend(joints["Neck"],nod)
	bend(joints["Head"],nod.inverse()*head.quaternion)
	if infected:
		var neck: int = joints["Neck"]
		var neck_origin = skeleton.get_bone_rest(neck).origin
		neck_origin.z += head.position.z+.025
		skeleton.set_bone_pose_position(neck,neck_origin)
		bend(joints["Jaw"],Quaternion(Vector3.RIGHT,-.074-.049*sin(head.rotation.x*6.)))
	for pair in tracked:
		bend(pair[0],pair[1].quaternion)
	for side in 2:
		var suffix = "_L" if side==0 else "_R"
		# Reverse the shoulder rotation on the upper arm. Its controller already
		# gives the desired chest-relative axis, including its IK solution.
		var sign_x = 2.*side-1.
		var arm = controls[4][side]
		var base = Vector3(.04*sign_x,.42,0)
		var clav = Quaternion(Vector3.RIGHT*sign_x,(arm.position-base).normalized())
		bend(joints["Clavicle"+suffix],clav)
		bend(joints["Arm"+suffix],clav.inverse()*arm.quaternion)
		var knee = controls[5][side].rotation.x
		var thigh = controls[3][side].rotation.x
		var planted = controls[3][side].quaternion*controls[5][side].quaternion
		var level = planted.inverse()*Quaternion(Vector3.RIGHT,sole_angles[side])
		var amount = smoothstep(0.,.12,absf(controls[3][side].rotation.z))
		var ankle = Quaternion(Vector3.RIGHT,clampf(sole_angles[side]-.97*(knee+thigh),-1.07,.93))
		bend(joints["Foot"+suffix],ankle.slerp(level,amount*.68))
		bend(joints["Toes"+suffix],Quaternion(Vector3.RIGHT,clampf(-.21*knee,0.,.39)))
		var lift = controls[4][side].rotation.x
		var wrist = -.12 if infected else -.24
		bend(joints["Wrist"+suffix],Quaternion(Vector3.RIGHT,wrist*clampf(lift,0.,1.)))
		var curl = clampf(lift*.13,.018,.27) if infected else .095
		for j in 5:
			var axis = Vector3.BACK if side==0 else Vector3.FORWARD
			bend(joints["Digit"+str(j)+suffix],Quaternion(axis,curl))
			bend(joints["Tip"+str(j)+suffix],Quaternion(axis,curl*.63))
