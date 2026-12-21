extends SceneTree
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()
func snap(label):
	for i in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../cache/"+label+".png"))
	print(label)
func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.settings.graphics = 0
	g.map_index = 1 if "urban" in OS.get_cmdline_user_args() else 0
	g.start(1+g.map_index)
	g.open_door()
	var a = g.soldiers[0]
	a.position = g.Arena.CORE
	a.hold = true
	g.objective(a,3.1)
	for i in [2,6,16,22,28,33,38,41,47,53,56,63,73,78,84,90,94,97,103,115,129,135]:
		g.strike.pose(i*.1)
		await snap("test"+str(g.map_index)+"_"+str(i))
	g.sounds.stop_all()
	for i in 4: await process_frame
	quit()
