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

func reach(rig,i,point):
	var arm = rig[4][i]
	var fore = rig[6][i]
	var delta = point-arm.position
	var d = clampf(delta.length(),.09,.638)
	var aim = delta.normalized()
	var pole = Vector3((2*i-1)*.5,-1.,.17)
	var bend = (pole-aim*pole.dot(aim)).normalized()
	var split = (.293*.293-.348*.348+d*d)/(2.*d)
	var elbow = aim*split+bend*sqrt(maxf(0.,.293*.293-split*split))
	arm.quaternion = Quaternion(Vector3.DOWN,elbow.normalized())
	fore.quaternion = arm.quaternion.inverse()*Quaternion(Vector3.DOWN,(aim*d-elbow).normalized())
