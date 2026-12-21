extends SceneTree
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()
func capture(title):
	for i in 2: await RenderingServer.frame_post_draw
	var path = ProjectSettings.globalize_path("res://").path_join("../"+title+".png")
	root.get_texture().get_image().save_png(path)
	print(title)
func run():
	g.set_physics_process(false)
	g.settings.graphics = 0
	g.apply_settings()
	g.ui.selected = 2
	g.ui.cursor = 2
	await capture("V2-Menu")
	g.ui.confirm()
	for i in [0,1,2,3,4,5,6,7]:
		g.seats[0] = i
		g.backdrop.inspect_operator(i,g.career)
		await capture("V2-Unit"+str(i))
	g.ui.back()
	g.ui.show_page("arena")
	await capture("V2-Maps")
	g.ui.back()
	g.ui.show_page("pad")
	await capture("V2-Pad")
	g.seats = [0,4,1,5]
	g.start(1)
	var a = g.soldiers[0]
	a.position = Vector3(-12,0,5.75)
	a.look_at(Vector3(5,0,0))
	g.views[0].update(.5)
	await capture("V2-Village")
	g.map_index = 1
	g.start(1)
	a = g.soldiers[0]
	a.position = Vector3(-12,0,5.75)
	a.look_at(Vector3(5,0,0))
	g.views[0].update(.5)
	await capture("V2-City")
	g.start(4)
	for v in g.views: v.update(.1)
	await capture("V2-Four")
	g.finish(false,"TEAM ELIMINATION")
	g._process(.95)
	await capture("V2-Results")
	g.sounds.stop_all()
	for i in 5: await process_frame
	quit()
