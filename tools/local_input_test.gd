extends SceneTree
var g
var failures = 0
var checks = 0

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func check(ok,item):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",item)

func run():
	var d = g.deathmatch
	g.versus = true
	d.team_size = 2
	g.start(4)
	for i in 4: g.views[i].device = 10+i
	for i in 4:
		var e = InputEventJoypadMotion.new()
		e.device = 10+i
		e.axis = JOY_AXIS_RIGHT_X
		e.axis_value = .55
		g._input(e)
		var click = InputEventJoypadButton.new()
		click.device = 10+i
		click.pressed = true
		click.button_index = JOY_BUTTON_Y
		g._input(click)
		for j in 4:
			check((g.views[j].pad_axes[2]>.5)==(j==i),"stick route")
			check(g.views[j].actor.switch_pending==(i==j),"button route")
		g.views[i].clear_inputs()
		for frame in 36: await physics_frame
		check(g.soldiers[i].slot==1,"swap")
	d.scores = [39,22]
	g.damage.apply(g.soldiers[0],g.soldiers[1],5000.)
	check(g.state=="ending" and g.won and d.scores==[40,22],"score cap")
	g.bots_only = true
	while g.state=="ending": await process_frame
	check(g.ui.page=="end" and g.cause=="SCORE LIMIT","results")
	d.team_size = 8
	g.start(3)
	check(g.views.size()==3 and g.soldiers.size()==16,"three local seats")
	g.sounds.stop_all()
	print(checks," controller checks, ",failures," failures")
	quit(int(failures>0))
