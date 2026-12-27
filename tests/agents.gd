extends SceneTree
func _initialize():call_deferred("run")
func run():
	seed(283)
	var g=load("res://game/command.tscn").instantiate()
	root.add_child(g)
	g.no_save=true
	g.sound.loops.stop()
	RenderingServer.force_draw(false)
	await process_frame
	await process_frame
	g.team_size=4
	g.local_count=1
	for mode in 3:
		g.mode=mode
		g.arena=mode
		g.deploy()
		g.is_testing=true
		g.intro=.01
		for i in 14800:
			await physics_frame
			if i%900==899 or g.state=="end":
				print("SIM ",mode," / ",i," ",g.frags," ",g.hold," ",g.hacking," ",g.ending," ",g.victory)
				if g.state=="end":break
		if g.state!="end" and g.state!="results":
			push_error("No result for mode %d"%mode)
			quit(1)
			return
	g.queue_free()
	await process_frame
	quit()
