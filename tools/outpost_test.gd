extends SceneTree
## Validate actual character movement across the ramps, not just graph connectivity.
var game
var failures := 0
var checks := 0

func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func check(ok, message):
	checks += 1
	if not ok:
		printerr("FAIL ", message)
		failures += 1

func climb(unit, start, direction, height):
	unit.position = start + Vector3.UP*.04
	unit.velocity = Vector3.ZERO
	for frame in 144:
		await physics_frame
		game.move_actor(unit,direction,1./60.)
		if unit.position.y>=height-.02 and unit.position.distance_to(start)>9.0:
			break
	print("Ramp from ",start," to ",unit.position)
	check(absf(unit.position.y-height)<.08, "ramp height from "+str(start))

func run():
	game.set_physics_process(false)
	game.set_process(false)
	var d = game.deathmatch
	var ui = game.ui
	ui.show_page("home")
	ui.selected = ui.rows().find("MULTIPLAYER")
	ui.confirm()
	ui.selected = ui.rows().find("LOCAL")
	ui.confirm()
	check(ui.page=="mp_local" and "OUTPOST 7" in ui.value(3),"Outpost is visible on entering the local lobby")
	ui.selected = 3
	ui.change(1)
	check(d.map_id==0,"other arenas remain available")
	ui.change(-1)
	check(d.map_id==3,"Outpost selectable via lobby controls")
	game.versus = true
	for seats in range(1,5):
		d.count = seats
		for team_size in range(d.minimum_size(),9):
			d.team_size = team_size
			game.start(seats)
			check(game.active_map()==3 and game.views.size()==seats and game.counts()==[team_size,team_size],
				"Outpost with %d local players and %d per team" % [seats, team_size])
	check(load("res://art/previews/outpost.png")!=null,"lobby image")
	d.team_size = 8
	game.start(4)
	await physics_frame
	await physics_frame
	var arena = game.arena
	var meshes = arena.root.find_children("*","MeshInstance3D",true,false)
	check(meshes.size()>=4,"imported districts")
	var positions = []
	for actor in game.soldiers:
		check(not actor.test_move(actor.transform,Vector3.UP*.1) and actor.position not in positions,"clear spawn")
		positions.append(actor.position)
	for start in [Vector3(-31,0,1),Vector3(31,0,1)]:
		for goal in [arena.SITE_A,arena.SITE_B,Vector3(-9,1.78,-22),Vector3(15,0,0),Vector3(-15,0,19),Vector3(4,0,27),Vector3(15,0,19),Vector3.ZERO]:
			var key = Vector2i(roundi(goal.x),roundi(goal.z))
			check(not arena.grid.get_id_path(arena.cell(start),key).is_empty(),"route "+str(start)+" to "+str(goal))
	var unit = game.views[0].actor
	await climb(unit,Vector3(-10,0,-17),Vector3.RIGHT,2.5)
	await climb(unit,Vector3(20,0,-17),Vector3.LEFT,2.5)
	await climb(unit,Vector3(0,0,-4.5),Vector3.FORWARD,2.5)
	await climb(unit,Vector3(-18,0,-22),Vector3.RIGHT,1.78)
	game.bots_only = true
	d.team_size = 5
	game.start(1)
	game.set_physics_process(true)
	for frame in 1150:
		await physics_frame
		if d.scores[0]+d.scores[1]>0: break
	check(d.scores[0]+d.scores[1]>0,"5v5 bots reach combat")
	print(checks," Outpost checks, ",failures," failures")
	game.sounds.stop_all()
	quit(int(failures!=0))
