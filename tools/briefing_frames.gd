extends SceneTree
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()
func snap(label):
	for i in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../"+label+".png"))
	print(label)
func run():
	g.ui.selected = 2
	g.ui.cursor = 2.
	await snap("Loadout")
	g.seats[0] = 7
	await snap("Zombie")
	g.transition_to(1)
	g.set_process(false)
	for i in 2:
		g.loading.begin(1,i,[0])
		g.loading.tick(1.37)
		await snap("Assault"+str(i))
		g.loading.begin(0,i,[5])
		g.loading.tick(.95)
		await snap("Horde"+str(i))
	g.loading.begin(4,1,[0,4,1,5])
	g.loading.tick(1.46)
	await snap("Together")
	g.sounds.stop_all()
	for i in 4: await process_frame
	quit()
