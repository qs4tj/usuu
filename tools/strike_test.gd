extends SceneTree
## Integration checks using the same objective and movie clock as the game.
var g
var failures := 0
var total := 0

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func verify(ok,what):
	total += 1
	if ok: return
	failures += 1
	printerr("FAILED ",what)

func option(down):
	var e = InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_START
	e.pressed = down
	g._input(e)

func load_match(map_id,seats,side):
	g.seats = seats.duplicate()
	g.map_index = map_id
	g.transition_to(seats.size())
	verify(g.loading.visible and g.loading.map_id==map_id and g.loading.side==side,"art selection")
	verify(g.loading.roster==seats and g.loading.progress==0,"loading roster and progress")
	g._process(.32)
	g._physics_process(.4)
	verify(g.elapsed==0. and g.state=="loading" and not g.panels.visible,"match frozen behind the bar")
	verify(g.views.size()==seats.size() and g.loading.prepared,"correct seat count")
	option(true)
	verify(g.state=="loading","pause blocked while loading")
	option(false)
	var p = 0.
	for i in 25:
		g._process(.1)
		verify(g.loading.progress>=p and g.loading.progress<=1.,"monotonic progress")
		p = g.loading.progress
		if g.state!="loading": break
	verify(g.state=="intro","deployment camera")
	while g.state=="intro": g._process(.05)
	verify(g.state=="play" and g.world.visible and not g.loading.visible and g.panels.visible,"match revealed")

func activate(id):
	g.open_door()
	var a = g.soldiers[id]
	a.position = g.Arena.CORE
	a.hold = true
	g.objective(a,2.96)
	verify(g.state=="play","hold still incomplete")
	g.objective(a,.05)

func camera_is(label):
	var cam = root.get_camera_3d()
	verify(cam!=null and cam.name==label,"camera "+label)

func play_full():
	var s = g.strike
	verify(g.state=="strike" and not g.panels.visible and not g.ui.visible,"isolated cinema")
	verify(s.survivors.size()==3 and not g.soldiers[3].visible,"no fallen actors in lineup")
	verify(s.witness!=null and s.witness.hp>0 and s.witness.infected,"living witness")
	if g.views.size()>1:
		verify(s.witness.human,"local witness preferred")
		for viewport in get_nodes_in_group("player_screen"):
			verify(viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"split cameras suspended")
	verify(g.won==not g.views[0].actor.infected,"P1 outcome")
	var initial = g.counts()
	var time = g.elapsed
	camera_is("Trigger")
	for i in range(1,141):
		g._process(.1)
		g._physics_process(.1)
		match i:
			17:
				camera_is("Approach")
				verify(s.survivors[0].position.z>-14,"approach")
			33:
				camera_is("Vault")
				for a in s.survivors:
					verify(a.position.z < -15.5,"inside before gates move")
				verify(g.arena.gate.position.y>4.5,"gate open")
			41:
				verify(is_equal_approx(g.arena.gate.position.y,1.5),"outer door down")
				verify(is_equal_approx(s.props.leaves[1].position.x,.75),"inner doors sealed")
			48:
				camera_is("Reaction")
				verify(s.witness.visible,"losing side on screen")
			65:
				camera_is("LastLook")
				verify(s.props.bomb.visible and s.hands.visible,"POV, falling object")
				verify(root.get_camera_3d().is_position_in_frustum(s.props.bomb.position),"fall in shot")
			86:
				camera_is("Aerial")
				verify(s.props.bomb.position.y<18 and s.props.bomb.position.y>0,"descending")
			92: verify(g.counts()==initial and not s.detonated,"no early damage")
			93: verify(s.detonated and s.cloud.visible and s.frame.flash>.8,"shock and flash")
			102:
				verify(g.counts()==[3,0] and not s.props.bomb.visible,"only infected eliminated")
				verify(s.cloud.lobes[0].position.y>5.,"ascending cloud")
	verify(g.elapsed==time,"combat paused")
	while g.state=="ending": g._process(.05)
	verify(g.state=="end" and g.ui.page=="end" and not s.get_node("Cinema").visible,"results")
	verify(not g.winner and g.cause=="NUCLEAR STRIKE","winning side and reason")

func to_menu(side):
	g.menu_return()
	verify(g.loading.visible and g.loading.side==side and g.loading.destination==0,"return illustration")
	g._process(.53)
	g._process(1.32)
	verify(g.state=="menu" and g.strike==null and g.ui.visible and g.ui.page=="menu","return reset")

func real_input():
	g.seats = [2,5,6,7]
	g.start(1)
	g.open_door()
	g.views[0].device = 17
	var a = g.views[0].actor
	a.position = g.Arena.CORE
	for other in g.soldiers:
		if other!=a: other.stop_time = 20.
	var square = InputEventJoypadButton.new()
	square.device = 17
	square.button_index = JOY_BUTTON_X
	square.pressed = true
	g.set_physics_process(true)
	g.set_process(true)
	g._input(square)
	for i in 60: await physics_frame
	verify(g.state=="play" and a.progress>.9 and a.progress<1.1,"Square charges once per tick")
	square.pressed = false
	g._input(square)
	for i in 2: await physics_frame
	verify(a.progress==0.,"Square release interrupts arming")
	square.pressed = true
	g._input(square)
	for i in 184: await physics_frame
	verify(g.state=="strike","full hold starts the real timeline")
	if g.state=="strike":
		verify(g.strike.playhead>0. and g.strike.playhead<.2,"timeline runs on game clock")
	for i in 830: await physics_frame
	while g.state=="ending": g._process(.05)
	verify(g.state=="end" and g.counts()==[4,0],"live run through results")
	g.set_physics_process(false)
	g.set_process(false)
	to_menu(0)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.local()
	g.ui.selected = 3
	verify(g.ui.focused_seat()==1,"loadout follows seat")
	g.ui.back()
	for id in 8:
		verify(g.R.faction(id)==("SOLDIER" if id<4 else "ZOMBIE"),"role")
		verify(not g.R.weapon_label(id).is_empty() and not g.R.STYLE[id].is_empty(),"weapon and playstyle")
	for map_id in 2:
		var side = 0 if map_id==0 else 2
		load_match(map_id,[0] if map_id==0 else [6,0,4,1],side)
		g.soldiers[3].hp = 0
		g.soldiers[5].hp = 0
		activate(0)
		play_full()
		to_menu(side)
	load_match(1,[7],1)
	g.soldiers[0].hp = 0
	g.soldiers[1].hp = 0
	g.soldiers[2].hp = 0
	activate(3)
	verify(g.strike.survivors.size()==1 and not g.won,"single living winner")
	option(true)
	g._process(.44)
	option(false)
	g._process(.41)
	verify(g.state=="strike","early release cancels skip")
	option(true)
	g._process(.78)
	option(false)
	while g.state=="ending": g._process(.05)
	verify(g.state=="end" and g.counts()==[1,0],"skip resolves strike")
	to_menu(1)
	load_match(0,[5,6],1)
	activate(5)
	verify(g.strike!=null and g.state=="strike" and g.cause=="CORE DISABLED","infected victory timeline")
	verify(g.strike.targets.size()==4 and g.strike.pack.size()==4,"cast")
	g._process(2.)
	verify(g.counts()==[4,4],"no early kill")
	camera_is("Pursuit")
	g._process(1.7)
	verify(g.counts()==[3,4],"first ambush")
	camera_is("Ambush")
	g._process(2.6)
	verify(g.counts()==[0,4],"soldiers fall in sequence")
	camera_is("Aftermath")
	g._process(1.6)
	while g.state=="ending": g._process(.05)
	verify(g.state=="end" and g.winner and g.won,"infected results")
	to_menu(1)
	load_match(0,[3,7],2)
	g.pause_match()
	to_menu(2)
	await real_input()
	verify(g.ui.rows()==["SOLO GAME","LOCAL SPLIT SCREEN","OPERATOR","ARENA","FIELD MANUAL","SETTINGS","TROPHIES"],"console menu")
	load_match(1,[0],0)
	for id in [5,6,7]: g.soldiers[id].hp = 0
	activate(4)
	option(true)
	g._process(.9)
	option(false)
	while g.state=="ending": g._process(.05)
	verify(g.state=="end" and not g.won and g.counts()==[0,1],"one infected can finish on skip")
	to_menu(0)
	print(total," strike checks, ",failures," failures")
	quit(1 if failures else 0)
