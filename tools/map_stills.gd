extends SceneTree
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()
func run():
	g.set_physics_process(false)
	g.set_process(false)
	for map in 2:
		g.map_index = map
		g.start(1)
		g.views[0].hand.hide()
		g.panels.hide()
		for a in g.soldiers: a.hide()
		var locations = [[Vector3(8.8,4.9,22.),Vector3(-2,3.14,10.)],[Vector3(-24,2.,4.),Vector3(-18,1.8,-4)],[Vector3(5,1.6,-7.2),Vector3(-1,2,-15)],[Vector3(22,42,31),Vector3.ZERO],[Vector3(-12,2.04,5.8),Vector3(5,1.94,0)]]
		if map==1:
			locations[0] = [Vector3(-9,2.8,1.21),Vector3(1,2.39,3.3)]
			locations[2] = [Vector3(14,3.6,23),Vector3(17.5,1.2,11)]
		var cam = g.camera
		cam.fov = 59
		for j in locations.size():
			cam.look_at_from_position(locations[j][0],locations[j][1],Vector3.UP)
			for i in 2: await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../cache/new/map%d_%d.png"%[map,j]))
			print(map," ",j)
	g.sounds.stop_all()
	for i in 4: await process_frame
	quit()
