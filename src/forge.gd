extends RefCounted
# A palette shared by the character rigs and both districts. Sizes are in metres.
var mats := {}
var shapes := {}

func _init():
	var cyl = CylinderMesh.new()
	cyl.radial_segments = 20
	cyl.height = 1
	var orb = SphereMesh.new()
	orb.radial_segments = 24
	orb.rings = 12
	var cone = CylinderMesh.new()
	cone.radial_segments = 10
	cone.top_radius = 0.018
	cone.height = 1
	var box = BoxMesh.new()
	shapes = {"b":box,"c":cyl,"o":orb,"t":cone}
	for key in ["r","s"]:
		var rounded = BoxMesh.new()
		rounded.subdivide_width = 4
		rounded.subdivide_depth = 4
		rounded.subdivide_height = 4
		var a = rounded.get_mesh_arrays()
		var points = a[Mesh.ARRAY_VERTEX]
		var normals = a[Mesh.ARRAY_NORMAL]
		var f = 0.09 if key == "r" else 0.21
		for i in points.size():
			var p = points[i]
			for j in 3:
				if absf(p[j]) < .45:
					p[j] *= (.5-f)/.3
			var q = p.clamp(Vector3.ONE*(f-.5),Vector3.ONE*(.5-f))
			normals[i] = (p-q).normalized()
			points[i] = q + normals[i]*f
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = normals
		var m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		shapes[key] = m

func mat(key:String):
	if mats.has(key): return mats[key]
	var m = StandardMaterial3D.new()
	var parts = key.split(":")
	m.albedo_color = Color(parts[0])
	m.roughness = .84
	if parts.size()>1:
		var tex = parts[1]
		if tex=="lit":
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 1.7
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			var field = tex in ["wood_floor","dirty_carpet","box_profile_metal_sheet","concrete_floor_worn_02","pine_bark","fabric_leather_02","forest_ground_04","wood_plank_wall","worn_brick_wall","worn_asphalt","snow_03","concrete_wall_004","metal_plate","rusty_corrugated_iron"]
			var path = "res://art/"+("field/" if field else "")+tex
			var ext = ".jpg" if field else ".png"
			m.albedo_texture = load(path+ext)
			m.roughness_texture = load(path+"_r.jpg") if field else m.albedo_texture
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.normal_enabled = true
			m.normal_texture = load(path+"_n"+ext)
			m.normal_scale = .58
			if tex in ["steel","metal_plate"]:
				m.metallic = .48
				m.roughness = .42
			if parts.size()>2:
				m.uv1_triplanar = true
				m.uv1_world_triplanar = true
				m.uv1_scale = Vector3.ONE*float(parts[2])
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m
	return m

func pivot(parent,at=Vector3.ZERO,angles=Vector3.ZERO):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = at
	n.rotation_degrees = angles
	return n

func part(parent,at,size,key,shape="b",angles=Vector3.ZERO):
	var n = MeshInstance3D.new()
	n.mesh = shapes[shape]
	n.material_override = mat(key)
	parent.add_child(n)
	n.position = at
	n.rotation_degrees = angles
	n.scale = size
	return n

func rod(parent,a,b,r,key,shape="c"):
	var n = part(parent,(a+b)/2,Vector3(r,a.distance_to(b),r),key,shape)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return n

# Combine repeated static pieces while preserving the pivots used for animation.
func batch(parent):
	var buckets = {}
	for child in parent.get_children():
		if child is MeshInstance3D:
			var key = [child.mesh,child.material_override,child.cast_shadow]
			if child.has_meta("perimeter"): key.append(child.get_meta("perimeter"))
			if not buckets.has(key): buckets[key] = []
			buckets[key].append(child)
	for key in buckets:
		var nodes = buckets[key]
		if nodes.size()<3 and key.size()==3: continue
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = nodes.size()
		var far_mesh
		if key.size()==4:
			far_mesh = MultiMesh.new()
			far_mesh.transform_format = MultiMesh.TRANSFORM_3D
			far_mesh.mesh = key[0].get_meta("lod")
			far_mesh.instance_count = nodes.size()
		for i in nodes.size():
			if far_mesh: far_mesh.set_instance_transform(i,nodes[i].transform)
			mm.set_instance_transform(i,nodes[i].transform)
			nodes[i].free()
		var inst = MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = key[1]
		inst.cast_shadow = key[2]
		parent.add_child(inst)
		if key.size()==4:
			var distant = MultiMeshInstance3D.new()
			distant.multimesh = far_mesh
			distant.material_override = key[1]
			distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.visibility_range_end = 44.
			distant.visibility_range_begin = 44.
			distant.visibility_range_end = 88.
			parent.add_child(distant)
