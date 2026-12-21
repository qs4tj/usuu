extends SceneTree
# Diagnostic only. Do not compare software rasterizer timings to console targets.
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func run():
	g.set_physics_process(false)
	g.settings.graphics = 0
	for count in [1,4]:
		g.map_index = 1
		g.start(count)
		for v in g.views: v.update(.1)
		for i in 3: await RenderingServer.frame_post_draw
		var t = Time.get_ticks_usec()
		for i in 8: await RenderingServer.frame_post_draw
		print("views=",count,"  mean wall ms=",snappedf((Time.get_ticks_usec()-t)/8000.,.1),"  calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	g.sounds.stop_all()
	for i in 3: await process_frame
	quit()
