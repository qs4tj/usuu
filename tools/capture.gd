extends SceneTree
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func snap(label):
	for i in 3: await RenderingServer.frame_post_draw
	var folder = ProjectSettings.globalize_path("res://").path_join("..")
	root.get_texture().get_image().save_png(folder.path_join("P1-"+label+".png"))
	print(label)

func run():
	g.headshots = 0
	await snap("Menu")
	if "--menu" in OS.get_cmdline_user_args():
		quit()
		return
	g.ui.local()
	await snap("Party")
	g.map_index = 1
	g.start(1)
	g.set_physics_process(false)
	g.notice_time = 0
	await snap("HUD")
	var actor = g.views[0].actor
	var enemy = g.soldiers[4]
	enemy.position = actor.position-actor.basis.z*3.75
	enemy.look_at(actor.position)
	enemy.animate(.016)
	g.damage.hit(actor,enemy.head_box,27.)
	await snap("Skull")
	g.map_index = 0
	g.start(2)
	g.notice_time = 0
	await snap("Split")
	g.start(4)
	g.notice_time = 0
	await snap("Four")
	g.menu()
	g.sounds.stop_all()
	for i in 4: await process_frame
	quit()
