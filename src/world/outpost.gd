extends "res://src/arena.gd"
## Dimensions use metres. The Blender script exports collision boxes with the GLB.
const ART = preload("res://art/outpost/outpost.glb")
const Layout = preload("res://src/world/outpost_layout.gd")
const SITE_A = Vector3(5,2.5,-16)
const SITE_B = Vector3(1.57,0,17.7)

func setup(parent,_snow):
	root = pivot(parent)
	root.add_child(ART.instantiate())
	snow = false
	lane_z = [-17.,0.,17.]
	solid = StaticBody3D.new()
	root.add_child(solid)
	for row in Layout.BOXES:
		var at = Vector3(row[0],row[1],row[2])
		var size = Vector3(row[3],row[4],row[5])
		var is_deck = at==Vector3(5,1.25,-18.6) or at==Vector3(-9,.89,-21.76)
		var box = wall(at,size,"",true,not is_deck and row[6]==0)
		box.rotation.z = row[6]
		if is_deck or row[6]!=0: continue
		if size.y>=4. and at.y-size.y*.5<=.01: mask_wall(at,size)
		if at.y>0 and at.y<.8 and size.x>1.5:
			for side in [-1,1]:
				cover_nodes.append(at*Vector3(1,0,1)+Vector3(0,0,side*1.12))
		var bottom = at.y-size.y*.5
		if bottom>=1.8 and bottom<3. and at.z< -12.9 and absf(at.x)<=12:
			obstacles.append(Rect2(at.x-size.x/2,at.z-size.z/2,size.x,size.z))
	var incline = atan2(2.5,7.4)
	var mid = wall(Vector3(0,1.19,-9.2-.06*sin(incline)),Vector3(3.84,.12,Vector2(7.4,2.5).length()),"",true,false)
	mid.rotation.x = incline
	# Restrict navigation across high drop-offs to the ramp mouths.
	for side in [-1,1]:
		for z in [-14.,-22.]:
			obstacles.append(Rect2(Vector2(5.+side*7.,z-1.),Vector2(.1,2.)))
		for x in [-5.5,15.5]:
			obstacles.append(Rect2(x-3.5,-17.+side*2.14,7.,.08))
		obstacles.append(Rect2(side*1.94,-12.8,.08,7.1))
	obstacles.append(Rect2(2.,-12.96,10.,.12))
	obstacles.append(Rect2(-2.,-24.3,14.,.1))
	obstacles.append(Rect2(-17.,-20.,11.,.1))
	obstacles.append(Rect2(-6.,-23.4,.1,3.4))
	build_grid(false,Rect2i(-37,-29,75,59))
	return root

func spawn_points(side):
	var points = []
	for x in [31.,33.]:
		for z in [-1.,1.,-3.5,3.5]:
			points.append(Vector3(x*(2*side-1),.035,z))
	return points
