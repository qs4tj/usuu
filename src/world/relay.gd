extends "res://src/arena.gd"
## Relay Rooftop. Two dispatch offices, a central plant deck and two service walks.
const DECK = "b2b1ac:concrete_floor_worn_02:0.22"
const WEB_TRIM = "473733:wood_floor:0.3"
const PANEL = "d49e79:wood_floor:0.26"
const SLATE = "b3bbb9:box_profile_metal_sheet:0.34"
const BOARD = "c4bfb4:concrete_wall_004:0.25"
const LAMP = "fff1cd:lit"
var resources = {}
var night_windows = false

func prop(key,at,yaw=0.,factor=1.):
	if not resources.has(key): resources[key] = load("res://art/relay/"+key+"/"+key+".gltf")
	var p = pivot(root)
	var model = resources[key].instantiate()
	p.add_child(model)
	var bounds
	for node in model.find_children("*","MeshInstance3D",true,false):
		var aabb = node.global_transform*node.get_aabb()
		bounds = aabb if bounds==null else bounds.merge(aabb)
		node.visibility_range_end = 49.
		node.visibility_range_end_margin = 2.
	if bounds:
		var center = bounds.get_center()
		model.position -= Vector3(center.x,bounds.position.y,center.z)
	p.position = at
	p.rotation.y = deg_to_rad(yaw)
	p.scale = Vector3.ONE*factor
	return p

func fence_run(side):
	# Three separate culling sectors per side. Copy the exact transforms and
	# imported materials. Fine chain link doesn't need to cast distant shadows.
	var panel = prop("modular_chainlink_fence",Vector3(-8.5*2.04,1.42,24.19*side),0,1.1)
	for piece in panel.find_children("*","MeshInstance3D",true,false):
		var local = root.global_transform.affine_inverse()*piece.global_transform
		for sector in 3:
			var instances = MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = piece.mesh
			instances.instance_count = 6
			for i in 6:
				instances.set_instance_transform(i,local.translated(Vector3.RIGHT*2.04*(6*sector+i)))
			var fence = MultiMeshInstance3D.new()
			fence.multimesh = instances
			fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fence.visibility_range_end = 52.
			fence.visibility_range_end_margin = 2.
			root.add_child(fence)
	panel.free()

func setup(parent,_snow):
	root = pivot(parent)
	snow = false
	lane_z = [-13.,0.,13.]
	solid = StaticBody3D.new()
	root.add_child(solid)
	wall(Vector3(0,-.22,0),Vector3(68,.44,48),DECK)
	for s in [-1,1]:
		fence_run(s)
		for i in range(-9,10):
			part(root,Vector3(i*2.04,2.72,24.19*s),Vector3(.09,2.68,.09),IRON,"c")
		rod(root,Vector3(-18.4,3.98,24.19*s),Vector3(18.4,3.98,24.19*s),.07,IRON)
		wall(Vector3(34.3*s,2,0),Vector3(.6,4.1,48),BOARD)
		wall(Vector3(0,.69,24.25*s),Vector3(68,1.38,.5),DECK)
		wall(Vector3(0,2.7,24.44*s),Vector3(68,3.2,.1))
		part(root,Vector3(0,1.4,24.25*s),Vector3(68,.08,.61),IRON)
		office(s)
		for dz in [-1,1]:
			service(s*10,dz*6.8)
			crates(s*5,dz*15.8)
			barrier(s*15,dz*11)
			barrier(s*7.5,dz*20.7)
			barrier(s*2.4,dz*8.5)
			for stripe in [-1,1]:
				part(root,Vector3(0,.008,dz*17.4+stripe*.12),Vector3(37,.008,.065),YELLOW)
		for i in range(-5,6):
			part(root,Vector3(3.43*i,.008,2.45*s),Vector3(1.8,.008,.11),"eee4bc:concrete_floor_worn_02:1")
		barrier(s*12.5,1.25*s)
		barrier(s*4,-1.75*s)
		service(s*12,17.3*s)
		for n in 12:
			var h = 9.+fposmod(n*7.6+s*11.,24.)
			tower_block(Vector3(n*11-60.,-24.,s*(39.+11.*absf(sin(n)))),h+13.,n)
			tower_block(Vector3(s*(51.+10.*cos(n)), -24.,n*12-66.),h+17.,n)
	# Offset the relay to preserve a direct crossing just south of center.
	service(0,-4.55)
	rod(root,Vector3(0,3,-4.55),Vector3(0,13,-4.55),.15,IRON)
	for i in 6:
		part(root,Vector3(0,5+i*1.3,-4.55),Vector3(.42,.44,.42),YELLOW,"c")
		rod(root,Vector3(0,5+i*1.3,-4.55),Vector3(1.3,5+i*1.3,-4.55),.051,IRON)
	part(root,Vector3(0,13,-4.55),Vector3.ONE*.22,"ff3510:lit","s")
	for s in [-1,1]:
		cable(Vector3(19*s,4,9*s),Vector3(s*10,4,6.8*s),.79)
		cable(Vector3(19*s,4,9*s),Vector3(s*10,4,6.8*s),.58)
		cable(Vector3(10*s,4,-6.8),Vector3(0,7.2,-4.55),1.11)
		cable(Vector3(10*s,4,-6.8),Vector3(0,7.2,-4.55),1.37)
		for i in 25:
			var loc = Vector3(s*(1+fposmod(i*5.3,17.)),.018,14*sin(i*52.4))
			part(root,loc,Vector3(.14,.016,.27),"a0988b:concrete_wall_004:2","b",Vector3(0,i*57,0))
	prop("old_military_compressor",Vector3(0,0,5),90)
	wall(Vector3(0,.56,5),Vector3(1.67,1.12,.64))
	batch(root)
	build_grid(false)
	return root

func office(s):
	var x = 26.55*s
	var ink = "ec6823" if s>0 else "53c4ee"
	var team = "EMBER" if s>0 else "FROST"
	part(root,Vector3(x,.003,0),Vector3(15,.012,39),PANEL)
	wall(Vector3(x,4.2,0),Vector3(15.42,.4,39.5),BOARD)
	for d in [-1,1]:
		part(root,Vector3(x,.112,19.25*d),Vector3(15,.215,.12),WEB_TRIM)
		for z in [6.5,17.4]:
			var width = 8.57 if z<10 else 4.35
			part(root,Vector3(19.32*s,.125,z*d),Vector3(.12,.23,width),WEB_TRIM)
			part(root,Vector3(19.32*s,3.22,z*d),Vector3(.12,.11,width),WEB_TRIM)
			part(root,Vector3(19.32*s,1.19,z*d),Vector3(.12,.09,width),WEB_TRIM)
			for i in range(-2,3):
				part(root,Vector3(19.29*s,2.0,z*d+i*width/5.),Vector3(.06,4,.033),WEB_TRIM)
		prop("wall_clock",Vector3(19.43*s,2.11,6.47*d),90*s,1.8)
		for i in 4:
			var loc = Vector3(32*s,.02,d*(9.4+i*.7))
			prop("cardboard_box_01",loc,19*i,1.32)
			if i%2==0: prop("cardboard_box_01",loc+Vector3.UP*.45,17,1.24)
		wall(Vector3(32*s,.4,10.45*d),Vector3(.72,.8,2.77))
		for i in 8:
			prop("office_notepads",Vector3(26*s+.91*sin(i*16),.029+.0008*i,d*(2.36+i*.34)),i*39)
	part(root,Vector3(x,3.975,0),Vector3(15,.046,39),"745f52:wood_floor:0.31")
	part(root,Vector3(33.93*s,2.,0),Vector3(.12,4,39),PANEL)
	for n in range(-6,7):
		part(root,Vector3(x,3.91,n*3.),Vector3(15,.13,.12),INK)
		for off in [-3.75,3.75]:
			part(root,Vector3(x+off,3.88,n*3),Vector3(.1,.06,2.88),LAMP)
	for d in [-1,1]:
		wall(Vector3(x,2,d*19.5),Vector3(15.4,4,.4),PANEL)
		# Glazed interior dividers with walking space at both ends.
		wall(Vector3(25.6*s,.65,d*7.8),Vector3(5.4,1.3,.17),PANEL)
		wall(Vector3(25.6*s,2.49,d*7.8),Vector3(5.47,2.42,.1))
		var glass = part(root,Vector3(25.6*s,2.49,d*7.8),Vector3(5.4,2.42,.06),"82adbb")
		var pane = glass.material_override
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color.a = .26
		for i in 12:
			part(root,Vector3(25.6*s,3.72-i*.075,7.8*d-.07*d),Vector3(5.35,.057,.083),"a6a098:steel","b",Vector3(12,0,0))
		for i in range(-2,3):
			part(root,Vector3(25.6*s+1.32*i,2.55,7.8*d),Vector3(.07,2.6,.155),INK)
		for z in [6.5,17.4]:
			var span = 8.6 if z==6.5 else 4.4
			wall(Vector3(19*s,2,z*d),Vector3(.46,4,span),BOARD)
			part(root,Vector3(19.24*s,2,z*d),Vector3(.036,4,span),PANEL)
			part(root,Vector3(18.76*s,1.55,z*d),Vector3(.034,.27,span),ink+":steel")
		for z in [4.,11.1,15.]:
			prop("potted_plant_02",Vector3(20.4*s,.02,d*z),z*44,1.9)
		for z in [2.7,10.3,15.8]:
			prop("industrial_wall_lamp",Vector3(18.71*s,2.44,d*z),-90*s)
		for z in [3.6,13.4]:
			var pos = Vector3(24.3*s,.026,d*z)
			part(root,pos-Vector3.UP*.012,Vector3(3.86,.008,5.6),"9babad:dirty_carpet:0.33")
			shade(pos+Vector3(0,.003,0),2.8,3.6)
			shade(pos+Vector3(1.12*s,.003,.28*d),1.84,1.96)
			prop("metal_office_desk",pos,90*s)
			prop("office_notepads",pos+Vector3(.26*s,.802,.03*d),73*d)
			prop("office_notepads",pos+Vector3(.23*s,.807,-.05*d),86*d)
			wall(pos+Vector3.UP*.395,Vector3(.96,.79,2.04))
			prop("modern_arm_chair_01",pos+Vector3(1.12*s,0,.28*d),-68*s)
			wall(pos+Vector3(1.12*s,.44,.28*d),Vector3(.78,.88,.78))
			prop("desk_lamp_arm_01",pos+Vector3(.08,.79,-.63*d),94*s)
			if z<5: prop("vintage_radio_transceiver",pos+Vector3(0,.8,.33*d),86*s)
			else: prop("potted_plant_02",pos+Vector3(0,.8,.47*d),23,.87)
			cover_nodes.append(pos+Vector3(2.45*s,0,0))
		for i in 3:
			var pos = Vector3(33.56*s,.02,d*(4.2+1.16*i))
			prop("drawer_cabinet",pos,-90*s)
			wall(pos+Vector3.UP*.93,Vector3(.52,1.86,1.14))
		source(Vector3(x,3.3,d*12),"ffebc7",1.55,8.)
	for z in [-13,0,13]:
		wall(Vector3(19*s,3.5,z),Vector3(.5,1.,4.45),INK)
		part(root,Vector3(19*s,2.96,z),Vector3(.54,.08,4.4),ink+":lit")
		signboard(Vector3(18.72*s,3.5,z),team+"    /    0"+str(2+int(z/13.)),.43,"ffffff")
		root.get_child(-1).rotation.y = -s*PI*.5
		for d in [-1,1]: part(root,Vector3(19*s,1.5,z+2.2*d),Vector3(.55,3,.12),IRON)
	source(Vector3(x,3.33,0),"ffdebd",1.42,10.)
	for z in [-3.6,3.6]:
		source(Vector3(23.98*s,1.7,z),"ffbd7c",.96,2.8)

func barrier(x,z):
	shade(Vector3(x,.014,z),1.72,3.32)
	prop("concrete_road_barrier_02",Vector3(x,0,z),90,1.22)
	wall(Vector3(x,.66,z),Vector3(.55,1.32,1.93))
	for s in [-1,1]: cover_nodes.append(Vector3(x+s,0,z))

func crates(x,z):
	for i in 3:
		for j in [-1,1]: prop("old_military_crate",Vector3(x,.4*i,z+.46*j),90)
	wall(Vector3(x,.58,z),Vector3(.64,1.16,1.8))

func service(x,z):
	var pos = Vector3(x,0,z)
	shade(pos+Vector3.UP*.018,8.,7.9)
	var finish = SLATE if absf(z)<10. else "d7ddd6:rusty_corrugated_iron:0.46"
	wall(pos+Vector3.UP*1.65,Vector3(4.7,3.3,4.35),finish)
	for side in [-1,1]:
		var face = pos+Vector3(0,0,2.19*side)
		prop("power_box_01",face+Vector3(-1,.99,.073*side),0 if side==1 else 180,1.95)
		for i in 2:
			prop("modular_industrial_pipes_01",face+Vector3(1.03+.68*i,0,.18*side),0,1.65)
		part(root,face+Vector3(0,.12,0),Vector3(4.8,.24,.21),INK)
		for i in [-1,1]: part(root,face+Vector3(2.32*i,1.65,0),Vector3(.13,3.3,.14),IRON)
		var plate = pos+Vector3(2.43*side,2.99,0)
		part(root,plate,Vector3(.08,.48,1.7),INK)
		signboard(plate+Vector3(.05*side,0,0),"RX   "+str(roundi(30+x+z)),.34,"f4e4c4")
		root.get_child(-1).rotation.y = side*PI*.5
		prop("industrial_wall_lamp",plate+Vector3(.01*side,-.13,1.39),90*side)
		part(root,plate+Vector3(.01*side,-2.86,0),Vector3(.11,.26,4.41),INK)
	part(root,pos+Vector3.UP*3.37,Vector3(4.93,.14,4.6),IRON)
	for s in [-1,1]:
		part(root,pos+Vector3(s*2.37,1.53,0),Vector3(.085,2.45,2.85),INK)
		for j in 17:
			part(root,pos+Vector3(s*2.43,.43+.147*j,0),Vector3(.135,.088,2.7),IRON,"b",Vector3(0,0,s*22))
		part(root,pos+Vector3(0,.64,s*2.19),Vector3(4.7,.21,.06),YELLOW)
		cover_nodes.append(pos+Vector3(3.3*s,0,0))
		cover_nodes.append(pos+Vector3(0,0,3.2*s))
		part(root,pos+Vector3(1.12*s,3.56,0),Vector3(1.86,.24,1.86),INK,"c")
		for j in 7: part(root,pos+Vector3(1.12*s,3.69,0),Vector3(.1,.025,1.81),IRON,"b",Vector3(0,j*25,0))

func tower_block(base,height,index):
	var paint = ["64778a","71818d","91877b"][index%3]
	part(root,base+Vector3.UP*height*.5,Vector3(9,height,10),paint)
	for floor_id in range(1,int(height/3)):
		part(root,base+Vector3.UP*(height-3*floor_id),Vector3(9.15,1.7,10.15),"354c64")
		if not night_windows or height-3*floor_id+base.y<1.: continue
		# Only the inward-facing upper floors are visible from the roof.
		for column in range(-2,3):
			var seed_id = index*17 + floor_id*23 + column*7 + int(base.x+base.z)
			if sin(seed_id*53.47)<.43: continue
			var glow = "987247:lit" if posmod(seed_id,4) else "506784:lit"
			var center = base + Vector3.UP*(height-3*floor_id)
			var across = absf(base.x)>absf(base.z)
			var offset = Vector3(-signf(base.x)*4.59,0,column*2.+1.) if across else Vector3(column*2.,0,-signf(base.z)*5.09)
			if across and column==2: continue
			var size = Vector3(.024,1.59,1.77) if across else Vector3(1.73,1.59,.024)
			var pane = part(root,center+offset,size,glow)
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in [-3,-1,1,3]:
		part(root,base+Vector3(n,height*.5,0),Vector3(.23,height,10.22),paint)
	for n in range(-4,5,2):
		part(root,base+Vector3(0,height*.5,n),Vector3(9.22,height,.18),paint)
	for n in 3:
		var start = base+Vector3(n-3,height,2)
		rod(root,start,start+Vector3.UP*(1.4+n*.86),.085,IRON)
	part(root,base+Vector3.UP*(height+.9),Vector3(4.3,1.8,5.1),paint)

func cable(a,b,slack):
	var prev = a
	for i in range(1,13):
		var u = i/12.
		var point = a.lerp(b,u)-Vector3.UP*4.*slack*u*(1.-u)
		rod(root,prev,point,.032,INK,"b")
		prev = point

var occlusion
func shade(at,w,d):
	if not occlusion:
		var falloff = GradientTexture2D.new()
		falloff.width = 64
		falloff.height = 64
		falloff.fill = GradientTexture2D.FILL_RADIAL
		falloff.fill_from = Vector2(.5,.5)
		falloff.fill_to = Vector2(.99,.5)
		falloff.gradient = Gradient.new()
		falloff.gradient.offsets = PackedFloat32Array([0.,.44,1.])
		falloff.gradient.colors = PackedColorArray([Color("0c080595"),Color("0c08054a"),Color("0c080500")])
		var shadow = StandardMaterial3D.new()
		shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shadow.albedo_texture = falloff
		occlusion = PlaneMesh.new()
		occlusion.size = Vector2.ONE
		occlusion.material = shadow
	var instance = MeshInstance3D.new()
	root.add_child(instance)
	instance.mesh = occlusion
	instance.position = at
	instance.scale = Vector3(w,1,d)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
