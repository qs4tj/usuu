extends Node3D
const GRID=Vector2i(74,54)
const LOCATIONS=["FROSTLINE","MERIDIAN","OUTPOST 07"]
const NOISE=preload("res://art/patina.png")
const CAST=preload("res://art/cast.png")
const SKY=preload("res://art/vault.gdshader")
const BUILDINGS=["lodge","ruin","hangar"]
var grid=AStarGrid2D.new()
var blockers=[]
var scene_cache={}
var env:Environment
var solar:DirectionalLight3D
var night=false
var arena=0
var logs=[]
var beacon=Vector3.ZERO
var objective
var sky_light
var applied={}
var gate=[]
var briefing=false

func light(pos:Vector3,tint:Color,power:float,radius:float):
	var lamp=OmniLight3D.new()
	lamp.light_color=tint
	lamp.light_energy=power
	lamp.omni_range=radius
	add_child(lamp)
	lamp.position=pos
	return lamp

func sky_setup():
	var world=WorldEnvironment.new()
	env=Environment.new()
	world.environment=env
	add_child(world)
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_128
	var shader=ShaderMaterial.new()
	shader.shader=SKY
	shader.set_shader_parameter("dark",night)
	env.sky.sky_material=shader
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("89a6db" if night else "cfdef3")
	env.ambient_light_energy=.58 if night else .74
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.92 if night else .86
	env.fog_enabled=true
	env.fog_density=.039 if briefing else (.012 if night else .006)
	env.fog_light_color=Color("293f53" if night else ("d2e0eb" if arena==0 else "e5c7aa"))
	env.fog_light_energy=.63 if night else .88
	env.fog_sky_affect=.1
	solar=DirectionalLight3D.new()
	add_child(solar)
	solar.light_color=Color("a7cfff" if night else "ffdea5")
	solar.light_energy=.85 if night else 1.16
	solar.shadow_enabled=true
	solar.directional_shadow_max_distance=47
	solar.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	solar.shadow_bias=.046
	solar.shadow_normal_bias=1.33
	solar.look_at(Vector3(-.65,-.5,.57))

func equip(model,role):
	for prefix in ["Loadout","Weapon"]:
		for k in 4:
			var piece=model.find_child(prefix+str(k),true,false)
			if piece:piece.visible=(k==role%4)

func weather(m:StandardMaterial3D,density:float):
	if applied.has(m):return
	if m.emission_enabled:
		if m.resource_name=="lamp":m.emission_energy_multiplier=.45
		return
	applied[m]=true
	m.albedo_texture=NOISE
	m.uv1_triplanar=true
	m.uv1_scale=Vector3.ONE*density
	m.normal_enabled=true
	m.normal_texture=CAST
	m.normal_scale=.31 if density>1 else .48
	m.albedo_color=m.albedo_color.lightened(.017)

func instance(name_id:String,pos:Vector3,yaw=0.0,finish=true):
	if not scene_cache.has(name_id):scene_cache[name_id]=load("res://art/"+name_id+".glb")
	var ob=scene_cache[name_id].instantiate()
	add_child(ob)
	ob.position=pos
	ob.rotation.y=yaw
	if finish:
		for mesh in ob.find_children("*","MeshInstance3D",true,false):
			for idx in mesh.mesh.get_surface_count():
				var m=mesh.mesh.surface_get_material(idx)
				if m is StandardMaterial3D:weather(m,.34 if name_id in ["lodge","ruin","hangar","spruce"] else (2.9 if name_id in ["vanguard","hollow","talons"] or name_id.begins_with("kit") else .64))
	return ob

func obstacle(pos:Vector3,size:Vector3,block_nav=true):
	var solid=StaticBody3D.new()
	add_child(solid)
	solid.position=pos
	var collider=CollisionShape3D.new()
	solid.add_child(collider)
	collider.shape=BoxShape3D.new()
	collider.shape.size=size
	if block_nav:blockers.append(Rect2(Vector2(pos.x-size.x*.5,pos.z-size.z*.5),Vector2(size.x,size.z)))
	return solid

func slab(pos:Vector3,size:Vector3,tint:Color,solid=false,tex=false):
	var v=MeshInstance3D.new()
	v.mesh=BoxMesh.new()
	v.mesh.size=size
	var m=StandardMaterial3D.new()
	m.albedo_color=tint
	if tex:weather(m,.25)
	v.material_override=m
	add_child(v)
	v.position=pos
	if solid:obstacle(pos,size)
	return v

func prop(key:String,x:float,z:float,across=false):
	var extent={"lodge":Vector3(8.27,5,6.32),"ruin":Vector3(8.32,7,6.34),"hangar":Vector3(8.32,4.3,6.34),
	"freight":Vector3(6.14,2.8,2.61),"cache":Vector3(2.56,1.42,1.53),"spruce":Vector3(.58,7,.58)}[key]
	if across:extent=Vector3(extent.z,extent.y,extent.x)
	var pos=Vector3(x,0,z)
	instance(key,pos,PI*.5 if across else 0.)
	obstacle(pos+Vector3.UP*extent.y*.5,extent)

func stencil(message:String,pos:Vector3,yaw:float,dimensions:float,tint:Color):
	var label=Label3D.new()
	label.text=message
	label.font=preload("res://ui/Rajdhani-Bold.ttf")
	label.font_size=108
	label.pixel_size=dimensions/108.
	label.outline_size=4
	label.outline_modulate=Color("2d2723")
	label.modulate=tint
	label.double_sided=false
	label.shaded=true
	add_child(label)
	label.position=pos
	label.rotation.y=yaw
	return label

func utility_line(x:float,z:float,sy:float):
	for side in [-1,1]:
		var tower=Vector3(x,0,z+side*sy)
		slab(tower+Vector3.UP*3.79,Vector3(.171,7.58,.2),Color("2a3337"))
		slab(tower+Vector3.UP*7.31,Vector3(1.94,.163,.17),Color("414a52"))
		slab(tower+Vector3.UP*6.14,Vector3(.12,.13,1.94),Color("414a52"))
		var lum=slab(tower+Vector3(0,6.021,-side*.91),Vector3(.29,.13,.69),Color("e59969"))
		lum.material_override.emission_enabled=true
		lum.material_override.emission=Color("ffb75a")
	for wire in [-1,1]:
		var prev=Vector3(x+wire*.71,7.35,z-sy)
		var cord=ImmediateMesh.new()
		cord.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(1,13):
			var t=j/12.
			var end=Vector3(prev.x,7.35-(.96+.19*wire)*sin(PI*t),z+sy*(t*2-1))
			var up=Vector3.UP*.044
			for v in [prev,end,end+up,prev,end+up,prev+up]:cord.surface_add_vertex(v)
			prev=end
		cord.surface_end()
		var cable=MeshInstance3D.new()
		cable.mesh=cord
		cable.material_override=StandardMaterial3D.new()
		cable.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		cable.material_override.albedo_color=Color("110f14")
		cable.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cable)

func dress(plan):
	for k in plan.size():
		var pair=plan[k]
		var side=signf(pair[1])
		var pos=Vector3(pair[0],2.42,pair[1]-side*3.365)
		var heading=0 if side<0 else PI
		if k%3==0 or k==5:
			slab(pos,Vector3(2.61,1.73,.11),Color("25353c" if arena!=1 else "522927"),false,true)
			stencil(["MED","EVAC","ZONE"][arena]+"  0"+str(k+1),pos-Vector3(0,0,.068*side),heading,.541,Color("f6c67b"))
			slab(pos+Vector3.UP*.631,Vector3(2.67,.11,.235),Color("ce6723"))
		else:
			var line=Vector3(pair[0],.66,pair[1]-side*3.225)
			stencil(["QUARANTINE","NO ACCESS","SHELTER  07"][arena],line,heading,.496,Color("f4d0a6"))
		if k%2==0:utility_line(pair[0],0,5.08)
	for i in [-1,1]:
		var x=i*31
		var forward=PI*.5*i
		stencil("NORTH   //   A",Vector3(x,.027,-17),forward,1.32,Color("ffe0ac")).rotation.x=-PI*.5
		stencil("SOUTH   //   B",Vector3(x,.027,17),forward,1.32,Color("ffe0ac")).rotation.x=-PI*.5
		if arena==2:
			instance("uplink",Vector3(i*29,0,24*i),i*1.7)
			obstacle(Vector3(i*29,3,24*i),Vector3(3.21,6,3.21))
		elif arena==1:
			for j in 3:
				var distant=instance("ruin",Vector3(i*(31+j*4),0,-36*i),j*.11)
				distant.scale.y=3.41+j*1.26
		else:
			for j in range(6):
				var pine=instance("spruce",Vector3(i*(12+j*4),0,29*i))
				pine.scale=Vector3.ONE*(1.15+j*.12)

func setup(index:int,dark:bool,lobby=false):
	arena=index
	briefing=lobby
	night=dark
	sky_setup()
	var floor_tint=["c3d1db","686261","777265"][index]
	slab(Vector3(0,-.17,0),Vector3(154,.34,124),Color(floor_tint),false,true)
	obstacle(Vector3(0,-.21,0),Vector3(88,.42,64),false)
	for i in [-1,1]:
		slab(Vector3(0,1.53,27.3*i),Vector3(75,3.06,1),Color("424953"),true,true)
		slab(Vector3(i*37.3,1.53,0),Vector3(1,3.06,54),Color("424953"),true,true)
		for j in range(-4,5):
			var x=j*8.15
			if index==0:
				for k in range(3):
					var tree=instance("spruce",Vector3(x+2.6*(k-1),0,(30+k*1.14)*i),float(j+k))
					tree.scale=Vector3.ONE*(1.15+.35*sin(float(j*4+k)))
			else:
				var distant=instance(BUILDINGS[index],Vector3(x,0,(33+(j%3)*1.2)*i))
				distant.scale.y=1.1+(j*j+4)%5*.38
		for j in range(-3,4):
			var distant=instance("spruce" if index==0 else BUILDINGS[index],Vector3(i*42,0,j*8),PI*.5)
			distant.scale.y=1.65+.54*cos(float(j))
		instance("uplink",Vector3(-19*i,0,31*i))
		for z in [-17.2,0.,17.2]:
			for offset in [-2.26,2.26]:
				for j in range(-4,5):
					slab(Vector3(j*8,.009,z+offset),Vector3(5.55,.013,.095),Color("ae7330" if index!=0 else "8a9599"))
			var spawn=Vector3(i*33,0,z)
			if z==0.0:
				instance("gateway",spawn,i*-PI*.5)
				light(spawn+Vector3(0,3,0),Color("ffaa51"),2.4 if night else .32,7)
				for s in [-1,1]:obstacle(spawn+Vector3(0,2.7,s*2.85),Vector3(1.6,5.4,.85))
			else:
				prop("freight",i*30,z*.67,true)
				prop("cache",i*28,z+i*1.3,true)
	# Two deliberately interrupted dividers, with different crossover positions on each map.
	var plan=[
		[[-24,-8],[-11,-10],[7,-9],[21,-8],[-20,9],[-6,8],[11,10],[24,9]],
		[[-23,-10],[-8,-8],[6,-10],[23,-8],[-24,9],[-11,8],[6,9],[20,10]],
		[[-23,-9],[-10,-9],[10,-9],[23,-9],[-22,10],[-8,10],[8,10],[22,10]]][index]
	for p in plan:prop(BUILDINGS[index],p[0],p[1])
	dress(plan)
	for i in [-1,1]:
		prop("cache",i*24,i*1.8,true)
		prop("freight",i*(13+index),-2*i,index==1)
		prop("cache",i*7,i*2.9)
		prop("cache",i*18,-17*i,true)
		prop("freight",i*6,i*(17+index),index==2)
		prop("cache",i*16,i*19)
		prop("cache",i*8,-21*i)
		if index==0:
			for j in range(7):prop("spruce",i*(j*6-18),24*i)
		elif index==1:
			prop("ruin",i*21,23*i)
		else:
			prop("hangar",-18*i,23*i)
		light(Vector3(i*13,3,2*i),Color("ff8637"),3.6 if night else .45,10)
		light(Vector3(2*i,3,i*16),Color("e76737"),5 if night else .6,10)
	objective=instance("reactor",beacon)
	obstacle(Vector3.UP*1.77,Vector3(2.73,3.54,2.73))
	sky_light=light(Vector3(0,4,0),Color("66dbff"),8,9)
	for i in range(32):
		var a=i*TAU/32
		slab(Vector3(sin(a)*4,.016,cos(a)*4),Vector3(.56,.024,.185),Color("f7a43a")).rotation.y=a
	for p in [Vector3(-18,.91,4),Vector3(1,.91,-17),Vector3(18,.91,-4)]:
		var chip=slab(p,Vector3(.28,.4,.065),Color("5ae4ff"))
		chip.material_override.emission_enabled=true
		chip.material_override.emission=Color("55e4ff")
		logs.append(chip)
	if not briefing:nav()

func nav():
	grid.region=Rect2i(-37,-27,75,55)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for b in blockers:
		var r=b.grow(.53)
		for x in range(ceili(r.position.x),floori(r.end.x)+1):
			for z in range(ceili(r.position.y),floori(r.end.y)+1):
				if grid.is_in_bounds(x,z):grid.set_point_solid(Vector2i(x,z))

func cell(pos:Vector3):
	var c=Vector2i(roundi(pos.x),roundi(pos.z)).clamp(Vector2i(-36,-26),Vector2i(36,26))
	if not grid.is_point_solid(c):return c
	for i in range(1,8):
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(1,1),Vector2i(-1,-1)]:
			var d=c+dir*i
			if grid.is_in_boundsv(d) and not grid.is_point_solid(d):return d
	return c

func route(pos:Vector3,target:Vector3):
	return grid.get_id_path(cell(pos),cell(target))

func clear_line(a:Vector3,b:Vector3):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty()
