extends SceneTree
## Staged walkthrough. No scripted scores, no simulation of controller hardware.
var g
var t := 0.
var step := -1
var v
var teammate

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)

func _process(dt):
	t += dt
	if step<0:
		g.set_physics_process(false)
		g.settings.graphics = 0
		g.apply_settings()
		g.ui.selected = 2
		g.ui.cursor = 2.
		step = 0
	if step==0 and t>1.05:
		g.ui.confirm()
		step = 1
	if step in [1,2,3]:
		g.backdrop.turn += dt*.68
		if step==1 and t>2.65:
			g.seats[0] = 3
			g.backdrop.inspect_operator(3,g.career)
			g.audio("tick")
			step = 2
		if step==2 and t>4.18:
			g.seats[0] = 5
			g.backdrop.inspect_operator(5,g.career)
			g.audio("tick")
			step = 3
		if step==3 and t>5.68:
			g.ui.back()
			g.ui.show_page("arena")
			step = 4
	if step==4 and t>6.85:
		g.ui.change(1)
		step = 5
	if step==5 and t>8.18:
		g.seats[0] = 2
		g.map_index = 0
		g.start(1)
		v = g.views[0]
		v.device = 14
		v.actor.position = Vector3(0,.01,9.18)
		v.actor.rotation.y = 0.
		v.actor.position.y = 2.73
		v.actor.pitch = -.18
		v.update(.5)
		step = 6
	if step==6:
		v.actor.position.z += dt*1.5
		v.actor.position.y = minf(3.19,(v.actor.position.z-4.55)*.57)
		v.actor.rotation.y -= dt*.28
		v.actor.animate(dt)
		v.update(dt)
		if t>10.5:
			g.map_index = 1
			g.start(1)
			v = g.views[0]
			v.device = 14
			v.actor.position = Vector3(-12,.01,5.76)
			v.actor.look_at(Vector3(4,.01,0))
			v.actor.pitch = -.13
			v.update(.5)
			step = 7
	if step==7:
		v.actor.position.x += dt*1.2
		v.actor.animate(dt)
		if t>11.27 and v.actor.slot==0 and not v.actor.switch_pending:
			var event = InputEventJoypadButton.new()
			event.device = 14
			event.button_index = JOY_BUTTON_Y
			event.pressed = true
			v.input(event)
		v.update(dt)
		if t>13.42:
			g.sounds.stop_all()
			step = 8
	return t>13.8
