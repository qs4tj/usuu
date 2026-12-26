extends SceneTree
## Run from outside the checkout so missing resources cannot resolve from source.

func _initialize():
	var paths = [
		"main.tscn", "scenes/ui/Opening.tscn", "scenes/cinematics/Strike.tscn",
		"scenes/cinematics/Overrun.tscn", "art/taskforce/personnel.glb",
		"art/taskforce/fieldkit.glb", "media/opening.ogv", "media/opening_audio.wav",
		"media/soundtrack.ogg", "media/growl.wav", "src/world/relay.gd",
		"src/players/fall_rig.gd", "src/ui/role_preview.gd",
		"src/world/outpost.gd", "art/outpost/outpost.glb", "art/previews/outpost.png",
		"src/world/snowfield.gd", "art/field/snow_03_nr.png", "art/field/forest_ground_04_nr.png",
		"art/field/forest_ground_04.jpg", "art/field/snow_03.jpg",
		"src/world/daylight.gdshader", "src/world/moonlight.gdshader", "src/world/skylight.gd",
		"art/field/celestial.png", "art/field/lroc_color_poles_1k.jpg",
	]
	for period in ["sunny","night"]:
		for i in 4: paths.append("art/previews/sky/%s%d.webp" % [period,i])
	for prop in ["drawer_cabinet","modular_industrial_pipes_01","old_military_compressor","vintage_radio_transceiver","wall_clock"]:
		paths.append("art/relay/%s/%s.gltf" % [prop,prop])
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
