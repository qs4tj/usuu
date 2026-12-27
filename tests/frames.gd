extends SceneTree
var game
var prefix=""
func _initialize():
	call_deferred("run")

func capture(title):
	for i in 3:await RenderingServer.frame_post_draw
	var filename=prefix+title+".webp"
	root.get_texture().get_image().save_webp(filename,true,.94)
	print("SHOT ",filename)

func run():
	prefix=OS.get_environment("STILLS")+"/"
	game=load("res://game/command.tscn").instantiate()
	root.add_child(game)
	game.no_save=true
	await capture("menu")
	game.choice[0]=4
	game.show_operator()
	await capture("infected")
	game.choice[0]=0
	game.arena=2
	game.night=false
	game.deploy()
	game.intro=.03
	await physics_frame
	await physics_frame
	await capture("outpost")
	var p=game.players[0]
	p.position=Vector3(-6,0,-4)
	p.rotation.y=-2.08
	await capture("hub")
	game.choice[0]=5
	game.arena=0
	game.night=true
	game.deploy()
	game.intro=.01
	await physics_frame
	await capture("snow")
	game.local_count=4
	game.arena=1
	game.night=false
	game.deploy()
	game.intro=.01
	await physics_frame
	await capture("split")
	game.sound.loops.stop()
	for j in 8:await process_frame
	game.queue_free()
	await process_frame
	await process_frame
	quit()
