extends "res://src/forge.gd"
const R = preload("res://src/roster.gd")
const DARK = "25292e:steel"
const PLATE = "4d5357:steel"
const FIELD = preload("res://art/taskforce/fieldkit.glb")
var kit_meshes = {}
var kit_materials = {}
const PERSONNEL = preload("res://art/taskforce/personnel.glb")
const INFECTED_FACES = ["Face","CragFace","WailerFace","WraithFace"]
const ROLE_PARTS = [
	["Shell","Night","Radio"], ["Shell","Breather","Guard"], ["Shell","Medic","MedicBand"],
	["Hood","Mantle"], ["Runners"], ["Broken","Shell","Wards","Feral"], ["Growth","Contagion"], ["Hood","Shroud"]
]

func material_for(id:int, foreground=false):
	var role = id%4
	var character = id if id<8 else role
	var uniform = career.outfits[character] if career else 0
	var coating = career.wraps[role] if career else 0
	var key = Vector4i(character,uniform,coating,team_style+int(foreground)*4)
	if kit_materials.has(key): return kit_materials[key]
	var m = ShaderMaterial.new()
	m.shader = preload("res://src/players/fieldkit.gdshader")
	m.set_shader_parameter("foreground",foreground)
	m.set_shader_parameter("fabric",preload("res://art/cloth.png"))
	m.set_shader_parameter("weave",preload("res://art/cloth_n.png"))
	m.set_shader_parameter("steel",preload("res://art/steel.png"))
	m.set_shader_parameter("abrasion",preload("res://art/steel_n.png"))
	m.set_shader_parameter("outfit",[Vector3.ONE,Vector3(3.4,3.5,3.6),Vector3(.9,.94,1.28),Vector3(2.86,2.15,1.6),Vector3(2.83,.84,.57)][uniform])
	m.set_shader_parameter("gear",[Vector3.ONE,Vector3(.89,.97,.88),Vector3(.84,1.04,1.12),Vector3(.76,.91,.69)][role])
	m.set_shader_parameter("finish",[Vector3.ONE,Vector3(2.4,1.83,1.34),Vector3(.8,1.55,2.1),Vector3(2.6,1.91,.85),Vector3(.53,.52,.54)][coating])
	if character>=4:
		var tint = Color.from_string(R.TRIM[character],Color.WHITE)
		m.set_shader_parameter("infection",Vector3(tint.r,tint.g,tint.b))
	if team_style>=0:
		m.set_shader_parameter("insignia",[Vector3(.3,1.7,2.9),Vector3(1.9,.6,.24)][team_style])
	kit_materials[key] = m
	return m

func kit(parent,key,id):
	if kit_meshes.is_empty():
		var library = FIELD.instantiate()
		for shape in library.find_children("*","MeshInstance3D",true,false):
			kit_meshes[str(shape.name)] = shape.mesh
		library.free()
	var node = MeshInstance3D.new()
	node.name = key
	node.mesh = kit_meshes[key]
	node.material_override = material_for(id)
	parent.add_child(node)
	return node

func weapon(parent,id,first_person=false):
	var g = preload("res://scenes/weapons/Weapon.tscn").instantiate()
	parent.add_child(g)
	if g.mount(): return g
	var mag = g.get_node("Magazine")
	if id>=8:
		kit(g,"Backup"+str(id-8),id)
		mag.position = Vector3(0,-.181,.183)
		kit(mag,"SmallClip",id).position = -mag.position
		g.get_node("Muzzle").position.z = [-.08,-.2,-.13,-.29][id-8]
		g.get_node("Support").position = Vector3(-.045,-.094,.132)
		return g
	if not first_person: kit(g,"Stock"+str(id),id)
	kit(g,"Upper"+str(id),id)
	kit(g,"Scope" if id==3 else "Reflex",id)
	kit(mag,"Clip"+str(id),id).position = -mag.position
	g.get_node("Muzzle").position = Vector3(0,0,[-.542,-.672,-.431,-.902][id])
	g.get_node("Support").position = Vector3(-.027,-.103 if id in [0,2] else -.046,-.168)
	return g

func dress(scene,id,components):
	var visual = PERSONNEL.instantiate()
	scene.get_node("Body").add_child(visual)
	var skeleton = visual.find_children("*","Skeleton3D",true,false)[0]
	var prefix = "Sick" if id>=4 else "Patrol"
	var common = [INFECTED_FACES[id-4],"Mandible","Quarantine"] if id>=4 else ["Carrier","Harness","Mask","Shemagh","Holster"]
	for shape in visual.find_children("*","MeshInstance3D",true,false):
		var key = str(shape.name)
		if not (key.begins_with(prefix) or key in common or key in ROLE_PARTS[id]):
			shape.free()
			continue
		shape.material_override = material_for(id)
		# Skin vertices are in armature space. Parenting them to a limb
		# would apply the limb transform a second time.
		if key.begins_with(prefix+"Leg"):
			scene.leg_meshes.append(shape)
	scene.bind_personnel(skeleton,components,id)

func infected_hand(parent,id,side,offset):
	var hand = kit(parent,"Fist" if id==5 else "Claw",id)
	hand.position = offset
	hand.scale.x = side
	if id==6: hand.scale.y = 1.12

func body(parent,id):
	var scene = preload("res://scenes/units/Character.tscn").instantiate()
	parent.add_child(scene)
	var rig = scene.get_node("Body")
	var chest = rig.get_node("Spine")
	var head = chest.get_node("HeadSocket")
	var zombie = id>=4
	var legs = []
	var arms = []
	var knees = []
	var elbows = []
	var socket = chest.get_node("WeaponSocket")
	if zombie:
		head.position.z = -.096
	else:
		head.position.y = .624
		weapon(socket,id).scale *= .77
	for s in [-1,1]:
		var thigh = pivot(rig,Vector3(.096*s,.926,0))
		var shin = pivot(thigh,Vector3(0,-.417,0))
		legs.append(thigh)
		knees.append(shin)
		if not zombie and s==1:
			var sidearm = weapon(thigh,id+8)
			sidearm.name = "Holstered"
			sidearm.position = Vector3(.124,-.146,-.01)
			sidearm.rotation.x = -PI*.5
			sidearm.scale *= .72
		var arm = pivot(chest,Vector3(.206*s,.42,0))
		var fore = pivot(arm,Vector3(0,-.293,0))
		arms.append(arm)
		elbows.append(fore)
		if zombie:
			arm.rotation_degrees.x = 29
			fore.rotation_degrees.x = 36
	var components = [scene,chest,head,legs,arms,knees,elbows,socket]
	dress(scene,id,components)
	scene.mount(components,socket)
	if not zombie:
		socket.position = Vector3(.091,.34,-.407)
		socket.rotation.y = .13
		scene.grip(components)
	return components

func viewmodel(camera,id):
	var model = pivot(camera)
	if id<4 or id>=8:
		var gun = weapon(model,id,true)
		gun.name = "Firearm"
		model.set_script(preload("res://src/players/first_person_arms.gd"))
		model.build(self,id)
	else:
		for s in [-1,1]:
			var a = pivot(model,Vector3(.312*s,.071,-.128),Vector3(132,s*24,s*15))
			infected_hand(a,id,s,Vector3.ZERO)
			var limb = kit(a,"Tendon",id)
			limb.position.y = .263
			limb.scale.x = s
	for piece in model.find_children("*","GeometryInstance3D",true,false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if piece.material_override == material_for(id):
			piece.material_override = material_for(id,true)
	return model

var career
var team_style := -1
