extends Node3D
## Placement only. All visible geometry comes from WASD catalog imports.
var sources={}
var ground_mat
var paints={}

func piece(key:String,point:Vector3,yaw=0.0,factor=Vector3.ONE,parent=null):
	if not sources.has(key):sources[key]=load("res://art/stock/"+key+".glb")
	var thing=sources[key].instantiate()
	if not parent:parent=self
	parent.add_child(thing)
	thing.position=point
	thing.rotation.y=yaw
	thing.scale=factor
	if key.begins_with("race/"):
		for mesh in thing.find_children("*","MeshInstance3D",true,false):
			for j in mesh.mesh.get_surface_count():
				var base=mesh.mesh.surface_get_material(j)
				if not base is StandardMaterial3D:continue
				var m=base.duplicate()
				m.albedo_color=Color("9a7657" if "truck" in key else "63818a")
				m.roughness=.72
				mesh.set_surface_override_material(j,m)
	return thing

func depot(point,kind,heading):
	# Place whole facade bays from Poly Haven. No runtime mesh construction.
	var building=Node3D.new()
	add_child(building)
	building.position=point
	building.rotation.y=heading
	var floors=2 if kind=="ruin" else 1
	var rise=3.48 if kind!="hangar" else 4.27
	for side in [-1,1]:
		for level in floors:
			var y=level*rise
			var rot=0. if side==1 else PI
			var bay="tall" if kind=="ruin" else "bay"
			if kind=="hangar" or (kind=="ruin" and level==0):
				piece("gate",Vector3(0,y,2.99*side),rot,Vector3(1.34,rise/3,1),building)
			else:
				for j in [-1,0,1]:
					piece(bay if j else "solid",Vector3(j*2.67,y,3*side),rot,Vector3(.897,rise/3,1),building)
			for j in [-1,1]:
				piece("bay" if level or kind=="lodge" else "solid",Vector3(4*side,y,j*1.5),side*PI*.5,Vector3(1.01,rise/3,1),building)
		piece("lintel",Vector3(0,rise*floors-.11,side*3.05),0 if side>0 else PI,Vector3(2.78,1,1),building)
	var roof=piece("solid",Vector3(0,rise*floors,-3.06),0,Vector3(2.74,2.04,1),building)
	roof.rotation.x=PI*.5
	if kind=="lodge":
		var snow=StandardMaterial3D.new()
		snow.albedo_color=Color("dceaf0")
		for m in roof.find_children("*","MeshInstance3D",true,false):m.material_override=snow
	return building

func instance(key:String,pos:Vector3,yaw=0.):
	match key:
		"ruin","lodge","hangar":return depot(pos,key,yaw)
		"freight":return piece("race/vehicle-truck-green",pos,yaw+PI*.5,Vector3(2.65,2.32,2.73))
		"cache":return piece("chest",pos,yaw,Vector3(2.07,2.99,2.93))
		"spruce":return piece("race/decoration-forest",pos-Vector3.UP*.16,yaw,Vector3(.47,1.41,.47))
		"gateway":return piece("wire",pos,yaw,Vector3(1.3,1.25,1))
		"reactor":return piece("compressor",pos,yaw,Vector3(3.52,2.65,1.61))
		_:return piece(key,pos,yaw)

func strip(pos:Vector3,extent:Vector3,tint:Color):
	var item=piece("platform",pos,0.,extent/Vector3(2.2,.5,2.2))
	var mesh=item.find_children("*","MeshInstance3D",true,false)[0]
	mesh.position-=mesh.get_aabb().get_center()
	if not paints.has(tint):
		paints[tint]=StandardMaterial3D.new()
		paints[tint].albedo_color=tint
	mesh.material_override=paints[tint]
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item
