extends SceneTree
# Staged footage. The same menus, shaders, controls and ending run in the build.
var boot
var g
var elapsed := 0.
var age := 0.
var step := 0
func _initialize():
	boot = load("res://scenes/ui/Opening.tscn").instantiate()
	root.add_child(boot)

func advance():
	age = 0.
	step += 1

func _process(dt):
	elapsed += dt
	age += dt
	match step:
		0:
			if age>2.65:
				var e = InputEventJoypadButton.new()
				e.button_index = JOY_BUTTON_A
				e.pressed = true
				Input.parse_input_event(e)
				advance()
		1:
			if not boot.has_node("Film"):
				g = boot.game
				g.set_physics_process(false)
				g.settings.graphics = 0
				g.apply_settings()
				g.ui.selected = 2
				advance()
		2:
			if age>1.3:
				g.ui.confirm()
				advance()
		3:
			g.backdrop.turn += dt*.5
			if age>1.1:
				g.seats[0] = 4
				g.backdrop.inspect_operator(4,g.career)
				g.audio("groan",null,-10)
				advance()
		4:
			g.backdrop.turn += dt*.54
			if age>1.47:
				g.ui.back()
				advance()
		5:
			if age>1.62:
				g.map_index = 1
				g.ui.show_page("arena")
				advance()
		6:
			if age>1.21:
				g.start(1)
				var v = g.views[0]
				v.device = 14
				v.actor.position = Vector3(-12,.01,5.91)
				v.actor.look_at(Vector3(4,.01,.6))
				v.actor.pitch = -.077
				v.update(.53)
				g.soldier_line(g.soldiers[1])
				advance()
		7:
			var v = g.views[0]
			v.actor.position.x += dt
			v.actor.animate(dt)
			v.update(dt)
			if age>2.18:
				g.open_door()
				v.actor.position = g.Arena.CORE
				v.actor.hold = true
				g.objective(v.actor,3.05)
				advance()
		8:
			if g.state=="end": advance()
		9:
			if age>1.64:
				g.sounds.stop_all()
				advance()
		10:
			if age>.32: return true
	return elapsed>31.
