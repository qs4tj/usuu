extends SceneTree
## Deterministic movie capture. Prep the match at the open core, then use
## the real objective, cinematic, results and transitions.
var g
var elapsed := 0.
var stage := 0
var timer := 0.

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)

func _process(dt):
	elapsed += dt
	timer += dt
	match stage:
		0:
			g.set_physics_process(false)
			g.headshots = 0
			g.settings.graphics = 0
			g.apply_settings()
			g.ui.selected = 2
			g.ui.cursor = 2
			g.map_index = 1
			stage = 1
			if "pickup" in OS.get_cmdline_user_args():
				g.start(1)
				stage = 2
			elif "snow" in OS.get_cmdline_user_args():
				g.map_index = 0
				g.seats[0] = 4
				stage = 7
		1:
			if timer>1.12 and timer<2.25: g.seats[0] = 4
			if timer>=2.25:
				g.seats[0] = 0
				g.ui.selected = 0
			if timer>2.85:
				g.ui.confirm()
				stage = 2
		2:
			if g.state=="play":
				g.open_door()
				g.arena.gate.position.y = 4.6
				var a = g.views[0].actor
				a.position = g.Arena.CORE+Vector3(0,0,.72)
				a.rotation = Vector3.ZERO
				a.pitch = -.098
				g.views[0].device = 7
				a.hold = true
				g.views[0].update(dt)
				stage = 3
		3:
			var a = g.views[0].actor
			a.animate(dt)
			g.views[0].update(dt)
			g.objective(a,dt)
			if g.state=="strike":
				if "pickup" in OS.get_cmdline_user_args(): return true
				stage = 4
		4:
			if g.state=="end":
				stage = 5
				timer = 0
		5:
			if timer>1.04:
				g.ui.selected = 1
				g.ui.confirm()
				stage = 6
				timer = 0
		6:
			if timer>2.3: finish_capture()
		7:
			if timer>1.5: g.ui.selected = 0
			if timer>1.86:
				g.ui.confirm()
				stage = 8
		8:
			if g.state=="play":
				timer = 0
				stage = 9
		9:
			var v = g.views[0]
			v.actor.animate(dt)
			v.update(dt)
			if timer>1.16:
				g.pause_match()
				g.ui.selected = 3
				timer = 0
				stage = 10
		10:
			if timer>.7:
				g.ui.confirm()
				stage = 11
		11:
			if g.state=="menu": finish_capture()
		12:
			if timer>.26: return true
	return elapsed>29.


func finish_capture():
	g.sounds.stop_all()
	timer = 0.
	stage = 12
