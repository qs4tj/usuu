extends SceneTree
var g
var boot
func _initialize():
	boot = load("res://scenes/ui/Opening.tscn").instantiate()
	root.add_child(boot)
	run.call_deferred()

func capture(label):
	for i in 2: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../SVZ-"+label+".png"))
	print(label)

func run():
	for i in 13: await process_frame
	await capture("Opening")
	var e = InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	Input.parse_input_event(e)
	while boot.has_node("Film"): await process_frame
	g = boot.game
	g.set_physics_process(false)
	g.settings.graphics = 0
	g.apply_settings()
	g.ui.selected = 2
	g.ui.cursor = 2.
	await capture("Menu")
	g.ui.confirm()
	await capture("Soldier")
	g.seats[0] = 4
	g.backdrop.inspect_operator(4,g.career)
	await capture("Fang")
	g.ui.back()
	await capture("Infected")
	g.ui.show_page("arena")
	await capture("Location")
	g.start(1)
	var v = g.views[0]
	v.actor.position = Vector3(0,3.2,11.56)
	v.actor.rotation.y = .34
	v.actor.pitch = -.23
	v.update(.6)
	await capture("Sight")
	g.map_index = 1
	g.seats = [2,6,0,4]
	g.start(2)
	for player in g.views: player.update(.55)
	await capture("Split")
	g.open_door()
	var a = g.soldiers[6]
	a.position = g.Arena.CORE
	a.hold = true
	g.objective(a,3.05)
	g.set_process(false)
	for i in [8,19,29,39,47,56,66,74]:
		g.strike.pose(.1*i)
		await capture("Horde"+str(i))
	g.strike.advance(8.)
	await capture("MVP")
	g.sounds.stop_all()
	for i in 4: await process_frame
	quit()
