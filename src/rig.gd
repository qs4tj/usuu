extends "res://src/forge.gd"
const R = preload("res://src/roster.gd")
const DARK = "25292e:steel"
const PLATE = "4d5357:steel"
const WEB = "303235:cloth"
const BLACK = "111419:steel"
const BONE = "bfa88c:skin"
const ORANGE = "ef8a13:steel"

const FIELD = preload("res://art/taskforce/fieldkit.glb")
var kit_meshes = {}
var kit_materials = {}

func material_for(id:int):
	var role = id%4
	var uniform = career.outfits[role] if career else 0
	var coating = career.wraps[role] if career else 0
	var key = Vector4i(role,uniform,coating,team_style)
	if kit_materials.has(key): return kit_materials[key]
	var m = ShaderMaterial.new()
	m.shader = preload("res://src/players/fieldkit.gdshader")
	m.set_shader_parameter("fabric",preload("res://art/cloth.png"))
	m.set_shader_parameter("weave",preload("res://art/cloth_n.png"))
	m.set_shader_parameter("steel",preload("res://art/steel.png"))
	m.set_shader_parameter("abrasion",preload("res://art/steel_n.png"))
	m.set_shader_parameter("outfit",[Vector3.ONE,Vector3(3.4,3.5,3.6),Vector3(.9,.94,1.28),Vector3(2.86,2.15,1.6),Vector3(2.83,.84,.57)][uniform])
	m.set_shader_parameter("gear",[Vector3.ONE,Vector3(.89,.97,.88),Vector3(.84,1.04,1.12),Vector3(.76,.91,.69)][role])
	m.set_shader_parameter("finish",[Vector3.ONE,Vector3(2.4,1.83,1.34),Vector3(.8,1.55,2.1),Vector3(2.6,1.91,.85),Vector3(.53,.52,.54)][coating])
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
	kit(g,"Receiver",id)
	if not first_person: kit(g,"Buttstock" if id==0 else "Stock"+str(id),id)
	kit(g,"Upper"+str(id),id)
	kit(g,"Scope" if id==3 else "Reflex",id)
	kit(mag,"Clip"+str(id),id).position = -mag.position
	g.get_node("Muzzle").position = Vector3(0,0,[-.542,-.672,-.431,-.902][id])
	g.get_node("Support").position = Vector3(-.027,-.103 if id in [0,2] else -.046,-.168)
	return g

func sculpt(parent,key,skin,at=Vector3.ZERO):
	if not shapes.has(key): shapes[key] = load("res://art/sculpts/"+key+".obj")
	return part(parent,at,Vector3.ONE,skin,key)

func soldier(h,id):
	kit(h,"Hood",id)
	if id==0: kit(h,"Night",id)
	if id==1: kit(h,"Defender",id)
	if id==2:
		var mask = preload("res://art/relay/old_gas_mask/old_gas_mask.gltf").instantiate()
		h.add_child(mask)
		mask.rotation.y = PI
		mask.position.z = -.071
	if id==3:
		kit(h,"Recon",id)
		kit(h,"Night",id).rotation.x = .21

func infected(h,id):
	var skin = fabric(id)
	sculpt(h,"hollow",skin)
	part(h,Vector3(0,-.088,-.083),Vector3(.09,.081,.027),"210c0f","o")
	for s in [-1,1]:
		var socket = Vector3(s*.041,.004,-.094)
		part(h,socket,Vector3(.059,.041,.037),"22151a","o",Vector3(0,0,16*s))
		part(h,socket+Vector3(0,0,-.015),Vector3(.024,.016,.014),R.TRIM[id]+":lit","o")
		part(h,socket+Vector3(0,0,-.022),Vector3(.006,.012,.003),BLACK,"o")
		for j in 5:
			var z = -.107+.00059*j*j
			var x = s*(.005+j*.009)
			part(h,Vector3(x,-.058,z),Vector3(.009,.019+.009*sin(j*3.),.011),BONE,"s",Vector3(0,0,j*2*s))
			part(h,Vector3(x,-.118,z),Vector3(.008,.024+.014*sin(j*1.2),.011),BONE,"t")
		for j in 4:
			var a = Vector3(s*(.087+.007*sin(j)),.053-j*.018,.023+j*.012)
			rod(h,a,a+Vector3(.045*s,.061+j*.011,.045),.023,skin,"t")
	batch(h)

func body(parent,id):
	var scene = preload("res://scenes/units/Character.tscn").instantiate()
	parent.add_child(scene)
	var rig = scene.get_node("Body")
	var chest = rig.get_node("Spine")
	var head = chest.get_node("HeadSocket")
	var skin = fabric(id)
	var zombie = id>=4
	var legs = []
	var arms = []
	var knees = []
	var elbows = []
	var socket = chest.get_node("WeaponSocket")
	if zombie:
		sculpt(chest,"ribs",skin)
		infected(head,id)
		equipment(id,chest,head,skin)
		head.position.z = -.096
		var jacket = sculpt(chest,"jacket",["5b4232:cloth","423c3a:cloth","415452:cloth","443c52:cloth"][id-4],Vector3(0,-.029,.012))
		jacket.scale = Vector3(1.007,.976,1.06)
		for i in 7:
			var p = Vector3(.182*sin(i*1.03),.046+.014*sin(i*8),.119*cos(i*1.03))
			part(chest,p,Vector3(.079,.217+.098*sin(i*3.7),.052),WEB,"r",Vector3(i*5,10*i,-17))
		rod(chest,Vector3(.146,.458,-.123),Vector3(-.121,.053,-.129),.048,"4d4039:cloth","s")
		for i in 3:
			part(chest,Vector3(.095-.056*i,.34-.077*i,-.143),Vector3(.062,.052,.025),DARK,"r",Vector3(0,0,-32))
		for i in [-1,1]:
			part(chest,Vector3(.14*i,.025,-.071),Vector3(.116,.144,.108),"463f3b:cloth","s")
		if id in [4,5]:
			sculpt(chest,"scarf","625141:cloth",Vector3(0,.428,0)).scale *= .88
		for i in 6: part(chest,Vector3(0,.284+i*.025,.113),Vector3(.055,.055,.1),skin,"o")
		part(chest,Vector3(0,-.013,0),Vector3(.37,.246,.271),WEB,"o")
	else:
		soldier(head,id)
		head.position.y = .624
		kit(chest,"Torso",id)
		if id!=3: kit(chest,["Radio","Shells","Medic"][id],id)
		weapon(socket,id).scale *= .77
	for s in [-1,1]:
		var thigh = pivot(rig,Vector3(.096*s,.926,0))
		var shin = pivot(thigh,Vector3(0,-.417,0))
		legs.append(thigh)
		knees.append(shin)
		if zombie:
			sculpt(thigh,"thigh",WEB)
			sculpt(shin,"calf",WEB)
			sculpt(shin,"boot","393731:cloth",Vector3(0,-.367,-.005))
		else:
			kit(thigh,"Thigh",id).scale.x = s
			kit(shin,"Shin",id).scale.x = s
		var arm = pivot(chest,Vector3(.214*s,.408 if zombie else .421,0))
		var fore = pivot(arm,Vector3(0,-.293,0))
		arms.append(arm)
		elbows.append(fore)
		if not zombie:
			kit(arm,"Sleeve",id).scale.x = s
			kit(fore,"Fore",id).scale.x = s
			var glove = kit(fore,"Glove",id)
			glove.scale.x = s
			glove.position.y = -.263
			arm.rotation_degrees = Vector3(24 if s>0 else 60,0,s*12)
			fore.rotation_degrees = Vector3(87 if s>0 else 42,30 if s>0 else -26,0)
		else:
			sculpt(arm,"zarm",skin)
			sculpt(fore,"zfore",skin)
			for j in 4:
				part(fore,Vector3(0,-.131+j*.025,0),Vector3(.154,.018,.166),"51443c:cloth","c",Vector3(j*6,0,9*sin(j)))
			arm.rotation_degrees.x = 29
			fore.rotation_degrees.x = 36
		if zombie:
			for n in 2:
				part(thigh,Vector3(0,-.28+n*.045,0),Vector3(.19,.033,.199),"63615d:cloth","c",Vector3(-6,0,7*n))
				part(shin,Vector3(0,-.124-n*.046,0),Vector3(.192,.036,.186),"574941:cloth","c",Vector3(11,0,-13*n))
			part(thigh,Vector3(.085*s,-.18,0),Vector3(.068,.183,.163),"4a4942:cloth","s")
			var hand = sculpt(fore,"hand",skin,Vector3(0,-.263,0))
			hand.scale.x = s
			if id==5:
				var shell = sculpt(fore,"crust","73574a:skin",Vector3(0,-.29,0))
				shell.scale = Vector3(.61,.72,.68)
			elif id in [4,6]:
				var spike = sculpt(arm,"hook",BONE,Vector3(s*.045,-.03,0))
				spike.rotation = Vector3(.73,0,-.42*s)
				spike.scale *= .56 if id==4 else .89
			for j in (0 if id==5 else 4): rod(fore,Vector3((j-1.5)*.022,-.376,0),Vector3((j-1.5)*.032,-.462,.052),.015,BONE,"t")
		batch(arm)
		batch(fore)
	if id in [1,5]: chest.scale = Vector3(1.15,1,1.11)
	batch(chest)
	var components = [scene,chest,head,legs,arms,knees,elbows,socket]
	scene.mount(components,socket)
	if not zombie:
		socket.position = Vector3(.091,.34,-.407)
		socket.rotation.y = .13
		scene.grip(components)
	return components

func viewmodel(camera,id):
	var model = pivot(camera)
	var skin = fabric(id%8)
	if id<4 or id>=8:
		var gun = weapon(model,id,true)
		gun.name = "Firearm"
		var hand = kit(model,"Glove",id)
		hand.position = Vector3(.032,-.038,.197)
		hand.rotation_degrees = Vector3(-14,0,-6)
		var support = pivot(model,gun.get_node("Support").position)
		support.name = "SupportArm"
		var glove = kit(support,"Glove",id)
		glove.scale.x = -1
		glove.position = Vector3(0,.065,0)
		if id in [1,3]: glove.rotation_degrees.z = 76
		var arm = kit(support,"Fore",id)
		arm.position = Vector3(-.268,-.184,.341)
		arm.quaternion = Quaternion(Vector3.DOWN,-arm.position.normalized())
		arm.scale = Vector3(-1,1.61,1)
	else:
		for s in [-1,1]:
			var a = pivot(model,Vector3(.312*s,.071,-.128),Vector3(132,s*24,s*15))
			var hand = sculpt(a,"hand",skin)
			hand.scale.x = s
			var limb = sculpt(a,"zfore",skin,Vector3(0,.263,0))
			limb.scale = Vector3(.79,.96,.81)
			if id==5:
				var shell = sculpt(a,"crust","675344:skin",Vector3(0,.07,0))
				shell.scale = Vector3(.56,.53,.58)
			for j in (0 if id==5 else 4): rod(a,Vector3((j-1.5)*.021,-.121,0),Vector3((j-1.5)*.038,-.228,.052),.019,BONE,"t")
	return model

var career
var team_style := -1

func fabric(id):
	if team_style>=0: return ["536578:camo","906347:camo"][team_style]
	if career and career.outfits[id]!=0:
		return career.DYES[career.outfits[id]]+(":camo" if id<4 else ":skin")
	return R.CLOTH[id]

func equipment(id,chest,head,skin):
	# Different organic silhouettes for all four infected.
	if id in [4,6,7]:
		sculpt(head,"mange","41382e:cloth" if id==4 else "453745:skin")
	if id==4:
		for j in 7:
			var hook = sculpt(chest,"hook",BONE,Vector3(0,.47-.044*j,.124))
			hook.scale = Vector3(.6,.63-j*.057,.57)
			hook.rotation.x = 1.18
	elif id==5:
		var shell = sculpt(chest,"crust","704f46:skin",Vector3(0,.14,0))
		shell.scale = Vector3(.93,.91,.98)
		for s in [-1,1]:
			var horn = sculpt(head,"hook","675952:skin",Vector3(.073*s,.082,.028))
			horn.scale = Vector3(.8,.57,.75)
			horn.rotation.z = -.64*s
	elif id==6:
		for s in [-1,1]:
			sculpt(chest,"sac","829669:skin",Vector3(s*.147,.424,-.04))
			for i in 5: part(chest,Vector3(.14*s,.46-.024*i,-.147),Vector3(.093,.007,.018),"73bf66:lit","o")
	else:
		sculpt(head,"cowl","413a4f:cloth")
		sculpt(chest,"scarf","3b353d:cloth",Vector3(0,.425,0))
		for i in 15:
			var a = (i/14.-.5)*3.32
			part(chest,Vector3(sin(a)*.194,.213,cos(a)*.16),Vector3(.08,.55+.26*sin(i*2.6),.035),"392f3c:cloth","s",Vector3(-17,rad_to_deg(a),8*cos(i)))
