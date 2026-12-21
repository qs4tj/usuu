extends SceneTree
# Periodic turbulence for the cinematic's displaced fire and smoke.
func _initialize():
	var noise = FastNoiseLite.new()
	noise.seed = 914
	noise.frequency = .012
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves = 7
	noise.fractal_gain = .57
	var tex = noise.get_seamless_image(512,512,false,false,.22)
	tex.save_png("res://art/turbulence.png")
	quit()
