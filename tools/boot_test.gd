extends SceneTree
var boot
var at = 0.
var audio_windows = {}
var saw_fade = false
var args = OS.get_cmdline_user_args()
func _initialize():
	boot = load("res://scenes/ui/Opening.tscn").instantiate()
	root.add_child(boot)

func _process(dt):
	at += dt
	if not boot.closing:
		if at < 1.9 and (boot.fade.color.a < 1 or boot.dialogue.playing or boot.movie.is_playing()):
			printerr("Expected black and silence")
			quit(1)
		if boot.started and boot.fade.color.a > 0 and boot.fade.color.a < 1:
			saw_fade = true
		if "fallback" in args and boot.started and boot.movie.finished.is_connected(boot.on_end):
			boot.movie.finished.disconnect(boot.on_end)
		if "audio" in args and boot.started and AudioServer.get_bus_peak_volume_left_db(0,0) > -70:
			audio_windows[int(boot.elapsed)] = true
	var skip_at = 4.0 if "late" in args else 0.4
	if at > skip_at and not boot.closing and "full" not in args:
		var e = InputEventJoypadButton.new()
		e.pressed = true
		e.button_index = JOY_BUTTON_A
		Input.parse_input_event(e)
	if boot.game and not boot.has_node("Film"):
		if "audio" in args and not audio_windows.has_all(range(39)):
			printerr("Missing sound. Audible seconds: ", audio_windows.keys())
			quit(1)
		elif "full" in args and (not boot.ended or not saw_fade or at < 41 or at > 44):
			printerr("Movie did not reach natural end")
			quit(1)
		elif boot.game.state!="menu" or not boot.game.ui.visible or boot.game.ui.page!="home":
			printerr("Unexpected initial page")
			quit(1)
		else:
			print("Menu reached after ",at," s")
			boot.game.sounds.stop_all()
			quit(0)
	if at>65:
		printerr("Intro timeout")
		quit(1)
	return false
