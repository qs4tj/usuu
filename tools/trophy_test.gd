extends SceneTree
## Uses its own ledger and the actual game events. No progress in the player's trophy file.
var game
var errors = 0
var checks = 0
var events = []
var file = "user://trophy_test_%d.cfg"%Time.get_ticks_usec()

func _initialize():
	game = load("res://main.tscn").instantiate()
	game.trophies.save_path = file
	root.add_child(game)
	run.call_deferred()

func verify(ok,what):
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",what)

func run():
	game.set_process(false)
	game.set_physics_process(false)
	var book = game.trophies
	book.unlocked.connect(func(id,_actor): events.append(id))
	var screen = game.ui.archive
	game.ui.selected = game.ui.rows().find("TROPHIES")
	game.ui.confirm()
	verify(screen.visible and screen.ids.size()==14,"archive opens")
	screen.select_index(2)
	screen.play_selected()
	verify(not screen.playing,"locked movie")
	screen.close()
	var tiers = {"SILVER":0,"GOLD":0,"PLATINUM":0}
	for data in book.catalog.values(): tiers[data[0]] += 1
	verify(tiers=={"SILVER":2,"GOLD":11,"PLATINUM":1},"medal counts")
	game.seats = [0,4,2,6]
	for map in 2:
		game.map_index = map
		game.start(2)
		await physics_frame
		await physics_frame
		var soldier = game.soldiers[0]
		var zombie = game.soldiers[4]
		if map==0:
			game.damage.apply(game.soldiers[1],game.soldiers[7],1000.)
			game.damage.apply(game.soldiers[5],game.soldiers[3],1000.)
			verify(events.is_empty(),"bot kills ignored")
			game.damage.apply(soldier,game.soldiers[6],1.)
			verify(events.is_empty(),"nonfatal ignored")
			game.damage.apply(soldier,game.soldiers[6],1000.)
			game.damage.apply(zombie,game.soldiers[2],1000.)
			verify(events==["soldier_kill","zombie_kill"],"two human kills")
			verify(not book.award("soldier_kill",soldier),"repeated kill")
			verify(not book.award(book.PLATINUM,soldier),"manual platinum blocked")
		var pickups = game.recordings
		verify(pickups.markers.size()==(5 if map==0 else 4),"map pickup count")
		for id in pickups.markers.keys():
			var point = book.LOGS[id][1]
			var target = Vector2i(int(point.x),int(point.z))
			for x in [-29,29]:
				var route = game.arena.grid.get_id_path(Vector2i(x,2),target)
				verify(not route.is_empty(),id+" route from "+str(x))
			var player = soldier if events.size()%2 else zombie
			player.position = point+Vector3.UP*3.25
			pickups.update(1.,game.views)
			verify(not book.earned.has(id),id+" other floor")
			player.position = point+Vector3.UP*.04
			var hp = player.hp
			player.hp = 0
			pickups.update(1.,game.views)
			verify(not book.earned.has(id),id+" dead")
			player.hp = hp
			pickups.update(2.,game.views)
			pickups.update(3.,game.views)
			verify(events.count(id)==1 and not pickups.markers.has(id),id+" pickup")
			var reloaded = preload("res://src/systems/trophies.gd").new(file)
			reloaded.restore()
			verify(reloaded.earned.has(id),id+" persisted immediately")
		game.start(2)
		verify(game.recordings.markers.is_empty(),"no respawns")
		game.open_door()
		var operator = game.soldiers[0 if map==0 else 4]
		operator.position = game.Arena.CORE
		operator.hold = true
		game.objective(operator,2.95)
		verify(game.state=="play" and not book.earned.has(book.PLATINUM),"partial hold")
		game.objective(operator,.1)
		verify(game.state=="strike" and book.earned.has("core_armed" if map==0 else "core_disabled"),"objective")
		verify(book.earned.has(book.PLATINUM)==(map==1),"platinum timing")
	verify(events.size()==14 and events.back()==book.PLATINUM,"exact event count")
	game.menu()
	book.restore()
	verify(book.earned.size()==14 and book.recovered()==9,"complete after restore")
	screen.show()
	for id in book.LOGS:
		screen.select_index(screen.ids.find(id))
		screen.play_selected()
		verify(screen.playing and screen.voice.stream.get_length()>4.,id+" audio")
		verify(screen.movie.visible==(book.LOGS[id][3]=="VIDEO"),id+" format")
		if screen.movie.visible: verify(screen.movie.is_playing(),id+" video")
		screen.stop()
		await process_frame
	screen.close()
	verify(not screen.visible and not screen.voice.playing,"exit")
	# Allow the audio thread to release stopped streams before shutting down.
	for tick in 20:
		OS.delay_msec(15)
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print(checks," trophy checks, ",errors," failures")
	quit(1 if errors else 0)
