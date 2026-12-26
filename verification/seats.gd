extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.versus=true
	var d=game.deathmatch
	var matches=0
	var failures=0
	for map in 4:
		d.map_id=map
		for seats in range(1,5):
			d.count=seats
			for size in range(d.minimum_size(),9):
				d.team_size=size
				game.start(seats)
				await physics_frame
				await process_frame
				matches+=1
				var success=game.views.size()==seats and game.counts()==[size,size] and game.active_map()==map
				if map==0: success=success and game.arena.terrain!=null
				for a in game.soldiers:
					success=success and not a.test_move(a.transform,Vector3.UP*.08)
				if not success:
					failures+=1
					printerr("Failed ",map," players ",seats," team size ",size)
		print("Completed map ",map,", ",matches," total matches")
	print(matches," seat and team size checks, ",failures," failures")
	game.sounds.stop_all()
	quit(int(failures>0))
