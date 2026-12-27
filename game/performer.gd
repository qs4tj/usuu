extends Node3D
## Only the exported WASD MakeHuman characters and WASD's two animation catalogs are used.
const ROSTER=["ranger","scout","marksman","breacher","ravager","stalker","siren","bulwark"]
const UAL=preload("res://addons/universal_animation_library/AnimationLibrary_Godot_Standard.glb")
const UAL2=preload("res://addons/universal_animation_library_2/UAL2_Standard.glb")
const LONG=preload("res://art/stock/blaster-repeater.glb")
const SHORT=preload("res://art/stock/blaster.glb")
const HAND="RightHand"
var body
var skeleton:Skeleton3D
var player:AnimationPlayer
var role:int
var first=false
var layer=1
var tool_socket
var gun
var sidearm=false
var pose=""
var rig_height=1.
var attack_time=0.
var hit_time=0.
var is_down=false
var grip:Transform3D
var last_weapon=-1
var skull=-1
var palm=-1

# Keep only triangles weighted to the arms on the camera's private MPFB copy.
# World meshes, weights, material slots, hit testing and other viewports are unchanged.
static var arm_cache={}
func mask_for_camera(node:MeshInstance3D):
	var key=ROSTER[role]+"/"+str(node.name)
	if not arm_cache.has(key):
		var surface=node.mesh
		var subset=ArrayMesh.new()
		var skin=node.skin
		var include=PackedByteArray()
		if skin:
			for bind in skin.get_bind_count():
				var label=String(skin.get_bind_name(bind))
				if label.is_empty() and skin.get_bind_bone(bind)>=0:
					label=skeleton.get_bone_name(skin.get_bind_bone(bind))
				var id=skeleton.find_bone(label)
				while id>=0 and skeleton.get_bone_name(id) not in ["LeftUpperArm","RightUpperArm"]:
					id=skeleton.get_bone_parent(id)
				include.push_back(1 if id>=0 else 0)
			for j in surface.get_surface_count():
				var data=surface.surface_get_arrays(j)
				if data[Mesh.ARRAY_BONES]==null or data[Mesh.ARRAY_INDEX]==null:continue
				var bones=data[Mesh.ARRAY_BONES]
				var weights=data[Mesh.ARRAY_WEIGHTS]
				var indices=data[Mesh.ARRAY_INDEX]
				var count=data[Mesh.ARRAY_VERTEX].size()
				var stride=int(bones.size()/count)
				var visible_vertex=PackedByteArray()
				for i in count:
					var amount=0.
					for k in range(i*stride,(i+1)*stride):
						amount+=include[bones[k]]*weights[k]
					visible_vertex.push_back(1 if amount>.65 else 0)
				var tris=PackedInt32Array()
				for i in range(0,indices.size(),3):
					if visible_vertex[indices[i]] and visible_vertex[indices[i+1]] and visible_vertex[indices[i+2]]:
						tris.append(indices[i])
						tris.append(indices[i+1])
						tris.append(indices[i+2])
				if tris.is_empty():continue
				data[Mesh.ARRAY_INDEX]=tris
				subset.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},surface.surface_get_format(j)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
				subset.surface_set_material(subset.get_surface_count()-1,surface.surface_get_material(j))
		arm_cache[key]=subset
	var masked=arm_cache[key]
	if masked.get_surface_count()==0:
		node.hide()
	else:
		node.mesh=masked

func configure(index:int,visibility_layer:int=1,first_person=false):
	role=index
	first=first_person
	layer=visibility_layer
	body=load("res://art/people/"+ROSTER[role]+".glb").instantiate()
	add_child(body)
	skeleton=body.find_children("*","Skeleton3D",true,false)[0]
	skull=skeleton.find_bone("Head")
	palm=skeleton.find_bone(HAND)
	var head=skull
	rig_height=1.56/skeleton.get_bone_global_rest(head).origin.y
	body.scale=Vector3.ONE*rig_height
	player=AnimationPlayer.new()
	body.add_child(player)
	player.add_animation_library("A",UAL)
	player.add_animation_library("B",UAL2)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for mesh in body.find_children("*","MeshInstance3D",true,false):
		mesh.layers=layer
		if first:
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var n=mesh.name.to_lower()
			if "suit" in n or "body" in n:mask_for_camera(mesh)
			else:mesh.hide()
		for j in mesh.mesh.get_surface_count():
			var base=mesh.mesh.surface_get_material(j)
			if not base is StandardMaterial3D:continue
			var id=base.resource_name.to_lower()
			var cloth="suit" in id or "shoes" in id
			if not cloth and role<4:continue
			var m=base.duplicate()
			if cloth:
				m.albedo_color=Color(["908366","768785","888d92","786653","6e544a","5d6d63","71515b","56595f"][role])
			elif "eyes" in id:
				m.emission_enabled=true
				m.emission=Color("ff4414")
				m.emission_energy_multiplier=2.75
				m.albedo_color=Color("fa5019")
			elif "body" in id:
				m.albedo_color=Color(["91aea4","8fc0bd","a9b5ae","a6ad9b"][role-4])
				m.roughness=.76
			mesh.set_surface_override_material(j,m)
		if role>=4 and mesh.mesh is ArrayMesh:
			for j in mesh.mesh.get_blend_shape_count():
				var mood=String(mesh.mesh.get_blend_shape_name(j)).to_lower()
				if "angry" in mood or "anger" in mood:mesh.set_blend_shape_value(j,.85)
				if "jawopen" in mood or "surpris" in mood:mesh.set_blend_shape_value(j,.48)
	if role<4:
		play("A/Pistol_Aim_Neutral",0)
		player.seek(.2,true)
		tool_socket=BoneAttachment3D.new()
		tool_socket.name="Equipment"
		skeleton.add_child(tool_socket)
		tool_socket.bone_name=HAND
		var hand=skeleton.get_bone_global_pose(skeleton.find_bone(HAND))
		grip=hand.affine_inverse()*Transform3D(Basis.IDENTITY,hand.origin+Vector3(.017,.012,.195))
		equip(0)
	play(idle(),0)
	player.seek(.13+index*.023,true)

func equip(slot:int):
	if role>=4 or last_weapon==slot:return
	last_weapon=slot
	sidearm=slot==1
	if gun:
		gun.hide()
		gun.queue_free()
	gun=(SHORT if sidearm else LONG).instantiate()
	tool_socket.add_child(gun)
	gun.transform=grip
	var size=.145 if sidearm else .168
	gun.scale=Vector3.ONE*size
	for mesh in gun.find_children("*","MeshInstance3D",true,false):
		mesh.layers=layer
		if first:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var base=mesh.mesh.surface_get_material(i)
			if base is StandardMaterial3D:
				var finish=base.duplicate()
				finish.albedo_color=Color("665444" if not sidearm else "48515c")
				finish.metallic=.42
				finish.roughness=.47
				mesh.set_surface_override_material(i,finish)

func bone_point(id:int):
	return skeleton.global_transform*skeleton.get_bone_global_pose(id).origin

func face_point():
	return bone_point(skull)+Vector3.UP*.057

func idle():
	if role>=4:return "A/Push" if first else "B/Zombie_Idle"
	return "A/Pistol_Idle"

func play(key,blend=.135):
	if pose==key:return
	pose=key
	player.play(key,blend)
	player.advance(0)

func sample(dt,speed=1.):
	player.speed_scale=speed
	player.advance(dt)

func follow(p,dt):
	if not p.zombie:equip(p.weapon)
	attack_time=maxf(0.,attack_time-dt)
	if p.recoil>.96 and attack_time<=0:attack_time=.41 if p.zombie else .135
	var clip=idle()
	var rate=1.
	if p.life:
		clip="A/Death01"
		is_down=true
	elif is_down:
		clip="B/LayToIdle"
		if pose==clip and not player.is_playing():is_down=false
	elif p.interacting:
		clip="A/Fixing_Kneeling" if "REVIV" in p.task else "A/Interact"
	elif p.reloading>0:clip="A/Pistol_Reload"
	elif attack_time>0:
		clip=("A/Punch_Jab" if first else "B/Zombie_Scratch") if p.zombie else "A/Pistol_Shoot"
		rate=1.55
	elif not first:
		if p.slide>0:clip="B/Slide"
		elif p.crouch:clip="A/Crouch_Fwd" if p.moving>.12 else "A/Crouch_Idle"
		elif not p.is_on_floor() and absf(p.velocity.y)>1.5:clip="A/Jump"
		elif p.sprint:clip="A/Sprint"
		elif p.moving>.1:
			clip="B/Zombie_Walk_Fwd" if p.zombie else "A/Jog_Fwd"
			rate=clampf(p.moving*1.32,.65,1.63)
		elif p.ads>.45 and not p.zombie:clip="A/Pistol_Aim_Neutral"
	play(clip,.07 if attack_time>0 else .155)
	sample(dt,rate)
