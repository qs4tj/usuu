extends SceneTree
## Run from outside the checkout so missing resources cannot resolve from source.

func _initialize():
	var paths = [
		"main.tscn", "scenes/ui/Opening.tscn", "scenes/cinematics/Strike.tscn",
		"scenes/cinematics/Overrun.tscn", "art/taskforce/personnel.glb",
		"art/taskforce/fieldkit.glb", "media/opening.ogv", "media/opening_audio.wav",
		"media/soundtrack.ogg", "media/growl.wav", "src/world/relay.gd",
		"src/players/fall_rig.gd", "src/ui/role_preview.gd",
	]
	for number in range(2, 10):
		paths.append("media/sami/%02d.ogg" % number)
	for number in [4, 7, 9]:
		paths.append("media/sami/%02d.ogv" % number)
	var missing = 0
	for path in paths:
		if ResourceLoader.load("res://" + path) == null:
			printerr("Missing or unreadable resource: ", path)
			missing += 1
	print(paths.size(), " iOS resource checks, ", missing, " failures")
	quit(int(missing > 0))
