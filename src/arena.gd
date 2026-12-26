extends "res://src/forge.gd"
const DOOR = Vector3(0,0,-13)
const CORE = Vector3(0,0,-19.6)
const IRON = "505861:steel:0.66"
const YELLOW = "f7a52a:steel:0.75"
const INK = "262a2e:steel"
const LIGHT = "ff9315:lit"
var root
var solid
var snow
var gate
var obstacles = []
var grid = AStarGrid2D.new()
var terrain
var navigation
var navigation_bounds
var masks = []

func mask_wall(at,size):
	# The proxy stays inside an opaque, axis-aligned wall. Never mask a door,
	# glass, chain link, a ramp or a small prop using an approximate box.
	if size.y<2.45 or maxf(size.x,size.z)<3.5 or minf(size.x,size.z)<.34: return
	var mask_node = OccluderInstance3D.new()
	var bounds = BoxOccluder3D.new()
	bounds.size = size-Vector3.ONE*.24
	mask_node.occluder = bounds
	mask_node.position = at
	root.add_child(mask_node)
	masks.append(mask_node)

func bake_routes(locked):
	# Bake from authored colliders, never from visual meshes or foliage.
	if not navigation:
		navigation = NavigationRegion3D.new()
		navigation.name = "InfantryRoutes"
		root.add_child(navigation)
	var source = NavigationMeshSourceGeometryData3D.new()
	var boxes = {}
	for col in solid.get_children():
		if col is CollisionShape3D and not col.disabled and col.shape is BoxShape3D:
			var size = col.shape.size
			if not boxes.has(size):
				var mesh = BoxMesh.new()
				mesh.size = size
				boxes[size] = mesh.get_mesh_arrays()
			source.add_mesh_array(boxes[size],col.transform)
	if locked:
		var seal = BoxMesh.new()
		seal.size = Vector3(3,3,.46)
		source.add_mesh_array(seal.get_mesh_arrays(),Transform3D(Basis.IDENTITY,Vector3(0,1.5,-14)))
	var nav = NavigationMesh.new()
	nav.cell_size = .25
	nav.cell_height = .25
	nav.agent_radius = .5
	nav.agent_height = 2.
	nav.agent_max_climb = .25
	nav.agent_max_slope = 36.
	nav.filter_baking_aabb = navigation_bounds
	nav.filter_ledge_spans = true
	nav.filter_walkable_low_height_spans = true
	NavigationServer3D.bake_from_source_geometry_data(nav,source)
	navigation.navigation_mesh = nav


func wall(at,size,material="",record=true,obstacle=true):
	var col = CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	if record:
		solid.add_child(col)
		if obstacle and at.y>=0 and at.y-size.y/2<1.8:
			obstacles.append(Rect2(at.x-size.x/2,at.z-size.z/2,size.x,size.z))
	if material!="":
		part(root,at,size,material)
		if record and obstacle: mask_wall(at,size)
	col.position = at
	return col

func signboard(at,words,height,color):
	var l = Label3D.new()
	root.add_child(l)
	l.font = preload("res://art/NotoSansDisplay-Bold.ttf")
	l.text = words
	l.modulate = Color(color)
	l.font_size = 86
	l.pixel_size = height/86.
	l.position = at
	l.outline_size = 0

func bunker():
	wall(Vector3(0,2.5,-23),Vector3(15,5,1),IRON)
	for s in [-1,1]:
		wall(Vector3(7*s,2.5,-18.5),Vector3(1,5,9),IRON)
		wall(Vector3(4.5*s,2.5,-14.5),Vector3(6,5,1),"696d66:concrete_wall_004:0.24")
		part(root,Vector3(4.7*s,.41,-13.95),Vector3(5.6,.55,.12),YELLOW)
		for j in 6:
			part(root,Vector3((2.53+j*.86)*s,.41,-13.86),Vector3(.34,.62,.04),INK,"b",Vector3(0,0,-28))
		for j in 3:
			part(root,Vector3((6.2+j*.39)*s,2.32,-13.91),Vector3(.21,4.8,.24),IRON)
		part(root,Vector3(1.64*s,1.6,-13.93),Vector3(.32,3.2,.46),INK)
		part(root,Vector3(1.65*s,2.68,-13.68),Vector3(.095,.74,.05),LIGHT)
		part(root,Vector3(5*s,3.86,-17.7),Vector3(.15,.16,5.8),"b5ebff:lit")
	wall(Vector3(0,4,-14.5),Vector3(3,2,1),IRON)
	wall(Vector3(0,4.9,-18.45),Vector3(15.4,.43,9.65),IRON)
	part(root,Vector3(0,3.83,-13.92),Vector3(9,1.34,.25),INK)
	signboard(Vector3(0,3.85,-13.76),"09    /    SHELTER",.92,"ffad28")
	signboard(Vector3(-3.89,2.19,-13.95),"09",1.82,"dee3dd")
	part(root,Vector3(3.72,2,-13.91),Vector3(1.91,.93,.12),INK)
	signboard(Vector3(3.72,2,-13.82),"<<<",.76,"ffac15")
	gate = StaticBody3D.new()
	root.add_child(gate)
	var shape = wall(Vector3.ZERO,Vector3(3,3,.46),"",false)
	gate.add_child(shape)
	gate.position = Vector3(0,1.5,-14.48)
	part(gate,Vector3.ZERO,Vector3(3,3,.46),IRON)
	for i in 10: part(gate,Vector3(0,-1.36+i*.3,.23),Vector3(2.96,.042,.05),INK)
	part(gate,Vector3(0,0,.37),Vector3(.6,.78,.28),INK,"r")
	for i in 3: part(gate,Vector3(0,.18-i*.18,.521),Vector3(.39,.093,.03),LIGHT)
	wall(Vector3(0,.59,-21),Vector3(2.5,1.18,1.15),IRON)
	part(root,Vector3(0,1.48,-21),Vector3(2.31,.87,.39),INK,"r",Vector3(-17,0,0))
	part(root,Vector3(0,1.49,-20.79),Vector3(1.93,.64,.04),"bb310a:lit","b",Vector3(-17,0,0))
	signboard(Vector3(0,1.58,-20.56),"CORE   /   09",.28,"fffadb")
	for pos in [Vector3(0,2.8,-20),Vector3(0,3.1,-12.6)]:
		var l = OmniLight3D.new()
		root.add_child(l)
		l.position = pos
		l.omni_range = 6.
		l.light_color = Color("ff9a42")
		l.light_energy = 2.

func building(x,z,w,d,h,tone,playable=true):
	var p = Vector3(x,h*.5,z)
	var surf = tone+(":wood_plank_wall:0.27" if snow else (":worn_brick_wall:0.19" if h<=9 else ":concrete_wall_004:0.12"))
	if playable: wall(p,Vector3(w,h,d),surf)
	else: part(root,p,Vector3(w,h,d),surf)
	part(root,Vector3(x,.31,z),Vector3(w+.09,.62,d+.09),IRON)
	if snow:
		for s in [-1,1]:
			part(root,Vector3(x+s*w*.25,h+.47,z),Vector3(w*.56,.34,d+.86),"bdcddd:snow_03:0.25","b",Vector3(0,0,-s*14))
		part(root,Vector3(x,h+.14,z),Vector3(w*.83,.81,d-.05),surf)
		for s in [-1,1]:
			part(root,Vector3(x+s*w*.49,h-.29,z),Vector3(.32,.24,d+1.),"584437:wood")
			for i in int(d):
				part(root,Vector3(x+s*w*.49,h-.419,z-d*.5+.55+i),Vector3(.6,.17,.16),"483634:wood")
		part(root,Vector3(x+.21*w,h+.82,z),Vector3(.84,2.57,.84),IRON)
		part(root,Vector3(x+.21*w,h+2.16,z),Vector3(1.1,.2,1.1),"d1e2ed")
	else:
		part(root,Vector3(x,h+.61,z),Vector3(w*.56,1.23,d*.55),IRON)
		for i in range(3,int(h)+1,3): part(root,Vector3(x,i,z),Vector3(w+.23,.19,d+.23),IRON)
	for j in 4:
		var face = pivot(root,Vector3(x,0,z),Vector3(0,j*90,0))
		var width = w if j%2==0 else d
		var front = (d if j%2==0 else w)*.5
		var count = maxi(1,int(width/2.27))
		for i in count:
			for f in maxi(1,int(h/3)):
				var u = (i+.5)*width/count-width*.5
				var door = i==0 and f==0 and j%2==0
				var y = 1.16 if door else 1.82+f*3
				var a = 2.32 if door else 1.33
				part(face,Vector3(u,y,front+.054),Vector3(1.45,a+.19,.132),INK)
				var glass = "ffad50:lit" if (i*3+j+int(z)+f*5)%9==0 else "283a46:steel"
				part(face,Vector3(u,y,front+.123),Vector3(1.23,a,.025),IRON if door else glass)
				part(face,Vector3(u,y,front+.139),Vector3(.064,a,.035),INK)
				part(face,Vector3(u,y-a*.5,front+.138),Vector3(1.54,.12,.274),"e3eef3" if snow else IRON)
				if playable:
					part(face,Vector3(u,y+a*.5+.16,front+.171),Vector3(1.69,.095,.349),IRON)
					if door:
						part(face,Vector3(u+.4,1.16,front+.201),Vector3(.18,.05,.137),YELLOW)
						part(face,Vector3(u,2.66,front+.141),Vector3(.62,.106,.174),LIGHT)
					else:
						part(face,Vector3(u,y+.12,front+.149),Vector3(1.29,.054,.042),INK)
					if not snow and f>0 and (f+i)%3==0:
						part(face,Vector3(u,y-.99,front+.281),Vector3(1.35,.507,.553),IRON)
						for k in 5:
							part(face,Vector3(u,y-1.16+k*.084,front+.569),Vector3(1.17,.037,.034),INK)
				if f==0 and i%3==1 and playable:
					for s in [-1,1]:
						part(face,Vector3(u,y+.12*s,front+.212),Vector3(1.67,.238,.079),"87674a:wood","b",Vector3(0,0,14*s))
		if playable and snow:
			for edge in [-1,1]:
				part(face,Vector3(edge*(width/2-.11),h/2,front),Vector3(.225,h,.228),"4a3a2e:wood")
		if playable: part(face,Vector3(.46*width,h*.48,front+.1),Vector3(.15,h*.95,.15),IRON,"c")
		# Merge static window details across facades, retaining baked transforms.
		for panel in face.get_children(): panel.reparent(root,true)
		face.free()

func cover(x,z,w,d,h):
	for sign_x in [-1,1]:
		cover_nodes.append(Vector3(x+sign_x*(w*.5+.83),0,z))
	wall(Vector3(x,h*.5,z),Vector3(w,h,d),"86867e:rusty_corrugated_iron:0.46" if h>1.5 else "a7a397:concrete_wall_004:0.38")
	part(root,Vector3(x,h,z),Vector3(w+.08,.095,d+.08),"95a6b9" if snow else IRON)
	for s in [-1,1]:
		part(root,Vector3(x+s*(w/2-.18),h*.5,z),Vector3(.136,h,d+.06),IRON)
		part(root,Vector3(x,h*.69,z+s*d*.5),Vector3(w*.94,.129,.045),YELLOW)
		if h>1.5:
			for i in int(w*2): part(root,Vector3(x-w*.5+.24+i*.5,h*.5,z+s*d*.5),Vector3(.13,h,.074),IRON)

func truck(x,z):
	wall(Vector3(x,.78,z),Vector3(5.6,1.56,2.47))
	var paint = "7c8274:steel"
	part(root,Vector3(x,.88,z),Vector3(5.62,.81,2.42),paint,"r")
	part(root,Vector3(x-.44,1.51,z),Vector3(3.66,1.12,2.38),paint,"r")
	part(root,Vector3(x+.12,1.709,z),Vector3(2.237,.61,2.41),"1b2934:steel","r")
	part(root,Vector3(x+.06,1.713,z),Vector3(.153,.69,2.447),paint)
	part(root,Vector3(x-.31,2.057,z),Vector3(3.61,.169,2.41),"dfedf5" if snow else IRON,"r")
	wall(Vector3(x-.44,1.8,z),Vector3(3.66,.6,2.38))
	for s in [-1,1]:
		for t in [-1,1]:
			part(root,Vector3(x+1.732*s,.52,z+1.12*t),Vector3(1.09,.419,1.09),INK,"c",Vector3(90,0,0))
			part(root,Vector3(x+1.732*s,.52,z+1.12*t),Vector3(.582,.443,.582),IRON,"c",Vector3(90,0,0))
			part(root,Vector3(x+2.79*s,1.04,z+.84*t),Vector3(.083,.202,.371),LIGHT,"r")
		part(root,Vector3(x+s*2.77,.648,z),Vector3(.24,.25,2.549),IRON)

func setup(parent,is_snow):
	root = pivot(parent)
	snow = is_snow
	solid = StaticBody3D.new()
	root.add_child(solid)
	if snow: terrain = preload("res://src/world/snowfield.gd").build(root)
	var floor_mat = "dde6ef:snow_03:0.18" if snow else "96938c:worn_asphalt:0.17"
	wall(Vector3(0,-.16,0),Vector3(120,.32,120),"" if terrain else floor_mat)
	for s in [-1,1]:
		wall(Vector3(s*34.4,2,0),Vector3(.8,4,49),IRON)
		wall(Vector3(0,2,s*24.4),Vector3(68,4,.8),IRON)
		for i in range(-32,33,4):
			part(root,Vector3(i,2.1,s*24),Vector3(.231,4.2,.24),INK)
			if abs(i)<24: part(root,Vector3(s*34,2.1,i),Vector3(.24,4.2,.231),INK)
		if snow:
			for i in range(-45,46,3):
				conifer(i,1.*s*(29+3*cos(i)),10+3*sin(i))
				conifer(40*s+3*sin(i),i,11+4*cos(i*7))
		else:
			for i in range(-42,43,11):
				building(i,s*34,10,11,19+6*sin(i),"938e89",false)
				building(s*45,i,11,10,21+9*cos(i),"838990",false)
			for j in range(-30,31,5):
				part(root,Vector3(j,.009,2+s*3.21),Vector3(3,.018,.154),"d3b962:asphalt:1")
		for lane in 3:
			var plate = Vector3(s*32.8,1.54,lane_z[lane])
			var loc = ["SHELTER","CROSSING","LOOKOUT" if snow else "MARKET"][lane]
			var label = Label3D.new()
			root.add_child(label)
			label.font = preload("res://art/Rajdhani-Bold.ttf")
			label.text = "0"+str(lane+1)+"   /   "+loc
			label.font_size = 64
			label.pixel_size = .009
			label.position = plate
			label.modulate = Color("ffab47")
			label.rotation.y = -s*PI*.5
			part(root,plate+Vector3(s*.13,0,0),Vector3(.14,.91,5.),INK)
		lodge(s)
		building(9*s,-4 if snow else -3,6,7,4 if snow else 9,"839399")
		building(19*s,12,10,8,6 if snow else 9,"8c9084")
		building(24*s,-18,8,7,4 if snow else 15,"93877d")
		cover(12*s,-16,3.2,2.4,2.56)
		cover(3.5*s,-9,3.1,1.35,1.19)
		cover(26*s,5.1,2.37,3.2,1.96)
		cover(14*s,2.8,3.2,1.42,1.13)
		cover(23*s,19.4,4.2,1.9,1.24)
		cover(30*s,-10,2.7,2.1,1.51)
		if snow:
			building(7*s,12,6,9,4,"815849")
			cover(2*s,20,2.54,2.6,2.49)
			for k in [-11,6,18]:
				conifer(17*s,k,6.8)
				wall(Vector3(17*s,1,k),Vector3(.51,2,.51))
		else:
			building(9*s,16,6,8,9,"ab7061")
			cover(9*s,8,3.5,2.2,2.27)
			cover(17*s,-11,3,1.26,1.1)
		for i in [-1,1]:
			var p = Vector3(23*s,0,10*i+2)
			part(root,p+Vector3.UP*4.2,Vector3(.14,8.4,.14),INK,"c")
			part(root,p+Vector3.UP*8.21,Vector3(.27,.24,2.8),IRON)
			for t in [-1,1]:
				rod(root,p+Vector3(0,8.3,t),Vector3(0,6.76,p.z+t),.038,INK)
	bunker()
	for s in [-1,1]:
		# Painted curb markings and interrupted tyre tracks trace the central lane.
		for j in range(-14,15):
			if snow:
				for k in 2:
					part(root,Vector3(j*2,.006,(1.19+.24*k)*s+3+sin(j*.4)*.21),Vector3(2.02,.01,.182),"94a5b5:snow:0.41","b",Vector3(0,-2*cos(j*.4),0))
			elif j%5==0:
				for k in 6:
					part(root,Vector3(j*2,.006,s*(k*.491+.4)+2.56),Vector3(1.82,.01,.23),"c7c5b5:asphalt:0.7")
		for j in [-1,1]:
			var p = Vector3(23*s,0,10*j+2)
			part(root,p+Vector3(0,5.7,-1.1*j),Vector3(.12,.12,2.25),IRON)
			part(root,p+Vector3(0,5.61,-2.15*j),Vector3(.56,.21,1.21),INK)
			part(root,p+Vector3(0,5.49,-2.15*j),Vector3(.46,.063,1.1),"ffce80:lit")
			if snow:
				for k in 7:
					part(root,p+Vector3(.93*sin(k),.048,.92*cos(k)),Vector3(1.78,.35,.89),"b0c2d2:snow","o")
		for j in 3:
			part(root,Vector3(s*(3.14+j*.58),5.85,-15.8),Vector3(.313,2.3,.327),IRON,"c")
			part(root,Vector3(s*(3.14+j*.58),6.8,-15.8),Vector3(.417,.31,.431),INK,"c")
	if snow:
		tower()
		truck(0,2.18)
		for s in [-1,1]:
			for spot in [Vector2(16,18),Vector2(28,15),Vector2(31,-17),Vector2(21,21),Vector2(14.4,7.1)]:
				conifer(s*spot.x,spot.y,8.3+.95*cos(spot.x))
				wall(Vector3(s*spot.x,1,spot.y),Vector3(.52,2.,.52))
		cover(0,-4,2.4,1.6,2.14)
	else:
		wreck(-4,2.4,"96553e")
		wreck(-16,18.68,"62675e")
		wreck(16,18.68,"535865")
		for s in [-1,1]:
			# Sheared masonry and exposed structural members at the east and west markets.
			for j in 12:
				var p = Vector3(9*s+2.74*sin(j*3.8),9.41+.43*cos(j),16.+2.29*sin(j))
				part(root,p,Vector3(.42,2.27,.62),"886356:worn_brick_wall:0.33","b",Vector3(j*7-35,j*17,j*13))
			for i in 7:
				var base = Vector3(19*s-4.61+i*1.42,4.5,7.79)
				rod(root,base,base+Vector3(0,-1.14,.67),.096,INK)
				part(root,base+Vector3(.5,-.73,.59),Vector3(1.3,.17,1.6),"654337:rusty_corrugated_iron:0.43","b",Vector3(i*3,6,-8))
			signboard(Vector3(19*s,4.77,7.74),"EVACUATION   /   CLOSED",.46,"ffb453")
			source(Vector3(17*s,3.,7.63),"ff6325",2.45,5.5)
		truck(4,6.6)
		cover(0,15,4.5,2.1,2.46)
		cover(0,-4.2,2.25,2.2,1.92)
	for s in [-1,1]:
		var at = Vector3(5.46*s,0,-8.9)
		for j in 3:
			for i in range(4-j):
				part(root,at+Vector3((.56*i+.25*j)*s,.142+.225*j,.15*sin(i*3)),Vector3(.643,.31,.57),"897861:fabric_leather_02","s",Vector3(2,i*14,4))
		wall(at+Vector3(.8*s,.35,0),Vector3(2.32,.7,.61))
		if not snow:
			var fire_at = Vector3(14.3*s,.53,18.69)
			source(fire_at,"ff5424",3.,4.)
			for i in 3:
				var quad = MeshInstance3D.new()
				root.add_child(quad)
				quad.mesh = QuadMesh.new()
				quad.mesh.size = Vector2(.91,1.95)
				quad.position = fire_at+Vector3(i*.22,.89,0)
				quad.rotation.y = i*1.19
				var flame = ShaderMaterial.new()
				flame.shader = preload("res://src/world/flame.gdshader")
				flame.set_shader_parameter("noise_tex",preload("res://art/skin.png"))
				flame.set_shader_parameter("offset",i*2.5)
				quad.material_override = flame
	for i in 145:
		var p = Vector3(32*sin(i*1.7),.037,23*cos(i*6.1))
		part(root,p,Vector3(.11+.07*sin(i),.079,.19),IRON,"r",Vector3(0,i*77,0))
	batch(root)
	build_grid(true)
	return root

func build_grid(locked, region=Rect2i(-34,-24,69,49)):
	grid.region = region
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for r in obstacles:
		var rect = r.grow(.53)
		for x in range(ceili(rect.position.x),floori(rect.end.x)+1):
			for y in range(ceili(rect.position.y),floori(rect.end.y)+1):
				if grid.is_in_bounds(x,y): grid.set_point_solid(Vector2i(x,y))
	if locked:
		for x in range(-1,2): grid.set_point_solid(Vector2i(x,-14))

	navigation_bounds = AABB(Vector3(region.position.x,-1,region.position.y),Vector3(region.size.x-1,7,region.size.y-1))
	bake_routes(locked)

func unlock():
	gate.collision_layer = 0
	for x in range(-1,2): grid.set_point_solid(Vector2i(x,-14),false)
	bake_routes(false)

func cell(p):
	var key = Vector2i(roundi(p.x),roundi(p.z))
	if grid.is_in_boundsv(key) and not grid.is_point_solid(key): return key
	for radius in range(1,5):
		for i in range(-radius,radius+1):
			for j in range(-radius,radius+1):
				var c = key+Vector2i(i,j)
				if grid.is_in_boundsv(c) and not grid.is_point_solid(c): return c
	return Vector2i.ZERO

func next_point(p,target):
	var path = grid.get_id_path(cell(p),cell(target))
	if path.size()<2: return target
	return Vector3(path[1].x,0,path[1].y)

var cover_nodes = []
var lane_z = [-11.,3.,19.]
var tree_material


func cover_point(g,a,enemy):
	var best = a.position
	var cost = 15.
	for c in cover_nodes:
		var d = a.position.distance_to(c)
		if d>10. or d>cost: continue
		if not g.ray_line(enemy+Vector3.UP*1.5,c+Vector3.UP*1.1).is_empty():
			cost = d
			best = c
	return best

func conifer(x,z,h):
	if tree_material==null:
		tree_material = StandardMaterial3D.new()
		tree_material.vertex_color_use_as_albedo = true
		tree_material.vertex_color_is_srgb = true
		tree_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		for j in 3: shapes["fir"+str(j)] = preload("res://src/world/pines.gd").create(j)
	var at = Vector3(x,0,z)
	part(root,at+Vector3.UP*h*.405,Vector3(.32,h*.81,.32),"664838:pine_bark:0.7","c")
	var tree = part(root,at,Vector3.ONE*h,"344138","fir"+str(posmod(int(h*79),3)),Vector3(0,x*39+z*76,0))
	tree.material_override = tree_material
	if absf(z)>25 or absf(x)>35:
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree.set_meta("perimeter",Vector2i(floori(x/24.),floori(z/24.)))

func source(at,c,power,radius):
	var light = OmniLight3D.new()
	root.add_child(light)
	light.position = at
	light.light_color = Color(c)
	light.light_energy = power
	light.omni_range = radius
	return light

func slope(x,z,rise,run,width,side=1.):
	var len = sqrt(rise*rise+run*run)
	var pitch = rad_to_deg(atan2(rise,run))*side
	var p = Vector3(x,rise*.5-.108,z)
	var col = wall(p,Vector3(width,.21,len))
	obstacles.pop_back()
	obstacles.append(Rect2(x-width*.5,z-run*.5,width,run))
	col.rotation_degrees.x = pitch
	part(root,p,Vector3(width,.21,len),"80634c:wood_plank_wall:0.52" if snow else "7b7976:metal_plate:0.45","b",Vector3(pitch,0,0))
	for j in 15:
		var d = float(j)/15.
		part(root,Vector3(x,rise*d+.012,z+side*run*(.5-d)),Vector3(width,.031,.083),IRON,"b",Vector3(pitch,0,0))

func lodge(s):
	# Four entrances cross the shell. The adjacent service ramp connects to the city roof.
	var x = 20.*s
	var z = -4.
	var surface = "b09678:wood_plank_wall:0.35" if snow else "b8a597:worn_brick_wall:0.28"
	var ceiling = 3.24
	wall(Vector3(x,3.11,z),Vector3(9.1,.26,8.09),IRON)
	part(root,Vector3(x,.012,z),Vector3(8.85,.024,7.78),"8f725a:wood_plank_wall:0.42" if snow else "777779:concrete_wall_004:0.43")
	for u in [-1,1]:
		for v in [-1,1]:
			wall(Vector3(x+u*2.83,1.5,z+3.89*v),Vector3(3.34,3.,.23),surface)
			wall(Vector3(x+4.38*u,1.5,z+2.52*v),Vector3(.24,3.,2.94),surface)
			part(root,Vector3(x+u*1.16,1.43,z+3.89*v),Vector3(.124,2.86,.31),INK)
			part(root,Vector3(x+u*2.88,1.71,z+4.04*v),Vector3(1.85,1.31,.11),INK)
			for i in [-1,1]:
				part(root,Vector3(x+u*2.88+i*.411,1.71,z+4.11*v),Vector3(.765,1.14,.058),"362f28:steel" if v<0 else "b46324:lit")
				part(root,Vector3(x+u*2.88,1.62+i*.28,z+4.18*v),Vector3(2.24,.17,.083),"695541:wood","b",Vector3(0,0,13*i))
		wall(Vector3(x,2.75,z+3.89*u),Vector3(2.36,.51,.23),surface)
		wall(Vector3(x+4.38*u,2.75,z),Vector3(.24,.51,2.21),surface)
		part(root,Vector3(x,2.62,z+4.06*u),Vector3(1.41,.073,.107),LIGHT)
		for j in 4:
			part(root,Vector3(x+u*3.83,.32+j*.58,z-2.53),Vector3(.82,.065,2.21),IRON)
			part(root,Vector3(x+u*3.84,.52+j*.58,z-2.51+j*.16),Vector3(.57,.33,1.),"82684d:wood","r")
		wall(Vector3(x+u*3.84,1.11,z-2.5),Vector3(.93,2.22,2.24))
		# Worn tables and discarded stools.
		var table = Vector3(x+u*2.38,.92,z+2.69)
		wall(table,Vector3(2.02,.12,1.04),"876147:wood_plank_wall:0.7")
		for k in [-1,1]:
			part(root,table+Vector3(k*.81,-.46,0),Vector3(.1,.92,.74),INK)
			part(root,table+Vector3(k*.36,.16,.24),Vector3(.16,.23,.16),IRON,"c")
		part(root,table+Vector3(.12,-.29,-.72),Vector3(.51,.09,.51),"67584e:wood","c")
		part(root,table+Vector3(.12,-.61,-.72),Vector3(.13,.62,.13),IRON,"c")
	source(Vector3(x,2.36,z),"ffad67",2.7,5.3)
	part(root,Vector3(x,2.92,z),Vector3(1.32,.1,.26),"ffdfab:lit")
	if snow:
		for u in [-1,1]:
			part(root,Vector3(x+u*2.33,ceiling+.72,z),Vector3(5.22,.46,8.94),"c9d8e9:snow_03:0.4","b",Vector3(0,0,-u*16.))
		part(root,Vector3(x,3.66,z),Vector3(6.62,.89,8.04),surface)
		part(root,Vector3(x-1.81,4.33,z-1.55),Vector3(.76,2.89,.76),"957f71:worn_brick_wall:0.32")
		signboard(Vector3(x,3.61,.071),"FROST   /   LODGE",.4,"fff3c1")
	else:
		slope(s*25.58,-3.24,ceiling,6.27,2.24)
		wall(Vector3(25.55*s,3.11,-7.19),Vector3(2.23,.26,1.79),IRON)
		for j in [-1,1]:
			wall(Vector3(x,3.59,z+j*3.83),Vector3(6,.72,.31),surface)
		part(root,Vector3(x,3.62,-.005),Vector3(5.93,.69,.16),"182329:steel")
		signboard(Vector3(x,3.64,.102),"09    /    TRIAGE",.49,"ff9746")
		for j in 4: wall(Vector3(x+2.83*s,3.31+j*.49,-1.17),Vector3(.62,.22,.74),IRON)
		for j in 16:
			part(root,Vector3(x+2.9*sin(j*8),3.28,-4.+2.46*cos(j)),Vector3(.53,.18,.4),"948779:concrete_wall_004","r",Vector3(7,64*j,11))

func tower():
	wall(Vector3(0,3.05,12.9),Vector3(4.46,.27,4.14),"886e5b:wood_plank_wall:0.31")
	for s in [-1,1]:
		for t in [-1,1]:
			wall(Vector3(s*1.92,3.,12.91+t*1.78),Vector3(.26,6.,.26),"634533:wood")
			rod(root,Vector3(s*1.92,.14,12.91+t*1.78),Vector3(s*1.92,2.9,12.91-t*1.78),.16,"715941:wood","b")
		wall(Vector3(s*2.04,3.58,12.9),Vector3(.22,.83,3.82),"725340:wood")
		part(root,Vector3(s*1.22,6.25,12.9),Vector3(2.66,.32,4.82),"bad1df:snow_03:0.41","b",Vector3(0,0,-s*14))
	wall(Vector3(0,3.58,14.81),Vector3(4.,.83,.17),"775942:wood")
	part(root,Vector3(0,5.74,12.9),Vector3(.3,.34,.3),LIGHT,"o")
	source(Vector3(0,5.46,12.9),"ffaf62",2.4,4.)
	slope(0,7.51,3.37,5.92,2.24,-1.)
	wall(Vector3(0,3.05,10.65),Vector3(2.24,.27,.68),IRON)

func wreck(x,z,paint):
	if not shapes.has("wreck"): shapes.wreck = preload("res://art/sculpts/wreck.obj")
	wall(Vector3(x,.7,z),Vector3(4.42,1.4,1.82))
	part(root,Vector3(x,0,z),Vector3.ONE,paint+":steel","wreck")
	part(root,Vector3(x-.24,1.12,z),Vector3(2.96,.63,1.71),"151e26:steel","s")
	part(root,Vector3(x-.27,1.46,z),Vector3(2.87,.11,1.68),paint+":steel","s")
	for s in [-1,1]:
		part(root,Vector3(x,1.16,z+.86*s),Vector3(.098,.61,.091),INK)
		part(root,Vector3(x+2.21*s,.46,z),Vector3(.23,.201,1.78),INK,"r")
		for k in [-1,1]:
			part(root,Vector3(x+1.44*s,.349,z+.83*k),Vector3(.734,.239,.734),INK,"c",Vector3(90,0,0))
			part(root,Vector3(x+1.44*s,.349,z+.95*k),Vector3(.463,.05,.463),IRON,"c",Vector3(90,0,0))
			part(root,Vector3(x+2.27*s,.766,z+.57*k),Vector3(.091,.13,.33),"c75623:lit" if s==-1 else "b7c7cd:steel","r")
	for i in 17:
		var p = Vector3(x+2.6*sin(i*5.),.039,z+1.5*cos(i*7.))
		part(root,p,Vector3(.16,.092,.33),"776b66:concrete_wall_004","r",Vector3(i*16,i*61,13))
