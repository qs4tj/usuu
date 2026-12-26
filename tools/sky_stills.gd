extends SceneTree
## Capture native 16:9 game frames. Pass the output directory after --.
var game
var dest
var args

func _initialize():
	args = OS.get_cmdline_user_args()
	dest = args[0]
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func still(label):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var frame = root.get_texture().get_image()
	var result = frame.save_webp(dest+"/"+label+".webp",true,.94)
	print("FRAME ",label," ",result)
	if result!=OK: quit(1)

func run():
	game.set_physics_process(false)
	game.set_process(false)
	game.settings.graphics=1
	game.settings.night=0
	var ui=game.ui
	if "menu" in args:
		game.deathmatch.count=4
		ui.show_page("mp_local")
		game.backdrop.advance(.16)
		await still("party")
		ui.nav(3)
		game.settings.night=1
		ui.cursor=ui.selected
		game.backdrop.advance(.16)
		await still("arena")
		ui.nav(1)
		ui.cursor=ui.selected
		ui.change(1)
		game.backdrop.advance(.16)
		await still("select")
		ui.show_page("arena")
		await still("village")
		if "only" in args:
			quit()
			return
	game.versus=true
	game.deathmatch.count=1
	game.deathmatch.team_size=4
	if "gameplay" in args:
		game.deathmatch.map_id=3
		for seats in [1,4]:
			for night in [1,0]:
				game.settings.night=night
				game.start(seats,true)
				game.ui.hide()
				game.state="play"
				game.notice_time=0.
				for view in game.views:
					if view.index==0:
						view.actor.position=Vector3(-5.2,1.41,-17)
						view.actor.rotation.y=-1.31
						view.actor.pitch=.22
					view.update(.04)
				await still(("night" if night else "sunny")+"-fps-"+str(seats))
		game.sounds.stop_all()
		quit()
		return
	for id in [3,0,2,1]:
		if args.has("quick") and id!=3: continue
		for night in [1,0]:
			game.deathmatch.map_id=id
			game.settings.night=night
			game.start(1,true)
			game.panels.hide()
			game.ui.hide()
			var cam=game.camera
			var shot=[
				[Vector3(-12,2.1,5.9),Vector3(6,4.9,2.1)],
				[Vector3(-10,2.5,5.75),Vector3(6,5.85,-.3)],
				[Vector3(-13.3,2.15,3.7),Vector3(6,4.7,-2.55)],
				[Vector3(-6.75,4.75,-14.66),Vector3(5.1,7.80,-18.72)]
			][id]
			cam.cull_mask=31
			cam.fov=59.
			cam.look_at_from_position(shot[0],shot[1])
			await still(("night" if night else "sunny")+str(id))
			if id==3:
				cam.fov=69.
				cam.look_at_from_position(Vector3(-9,1.6,-1.),Vector3(7,6,-1.))
				await still("mid"+str(night))
				cam.look_at_from_position(Vector3(-1,9,0),Vector3(-1,9,0)+game.sun_light.basis.z)
				await still("dome"+str(night))
	game.sounds.stop_all()
	quit()
