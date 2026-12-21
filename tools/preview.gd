extends SceneTree
# Scripted demonstration of real render frames, camera poses and physical hits.
var g
var frame = 0
var view
var enemy
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
func button(key):
	var e = InputEventJoypadButton.new()
	e.device = 7
	e.button_index = key
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)
func _process(dt):
	frame += 1
	if frame==1:
		g.set_physics_process(false)
		g.headshots = 0
		g.settings.graphics = 0
		g.apply_settings()
	if frame==22 or frame==29: button(JOY_BUTTON_DPAD_DOWN)
	if frame==36 or frame==41: button(JOY_BUTTON_DPAD_UP)
	if frame==50:
		g.map_index = 1
		g.start(1)
		g.notice_time = 0.
		view = g.views[0]
		view.device = 7
		enemy = g.soldiers[4]
		enemy.position = view.actor.position-view.actor.basis.z*6.
		enemy.look_at(view.actor.position)
		for other in g.soldiers:
			if other!=view.actor and other!=enemy: other.hide()
	if frame>=50:
		var a = view.actor
		a.animate(dt)
		enemy.animate(dt)
		if frame<66:
			a.velocity = -a.basis.z*6.
			a.sprinting = true
			a.position += a.velocity*dt*.5
		else:
			a.sprinting = false
			a.velocity = Vector3.ZERO
		a.zoom = frame>=68 and frame<=83
		if frame>=73 and frame<=81 and a.recovery<=0:
			g.attack(a,(enemy.head_box.global_position-a.eye()).normalized())
		for j in range(g.fx.size()-1,-1,-1):
			g.fx[j][1] -= dt
			if g.fx[j][1]<=0:
				g.fx[j][0].free()
				g.fx.remove_at(j)
		if frame==88: button(JOY_BUTTON_X)
		if frame==122: button(JOY_BUTTON_Y)
		view.update(dt)
	if frame>=148:
		print("Preview end, headshot events: ",g.headshots)
		return true
	return false
