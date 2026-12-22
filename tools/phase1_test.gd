extends SceneTree
var game
var checks = 0
var failures = 0
var head_events = []
var dt = 1./60.

func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	test.call_deferred()

func check(value,what):
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ",what)

func pad(id,key,pressed=true):
	var e = InputEventJoypadButton.new()
	e.device = id
	e.button_index = key
	e.pressed = pressed
	game._input(e)

func motion(id,axis,value):
	var e = InputEventJoypadMotion.new()
	e.device = id
	e.axis = axis
	e.axis_value = value
	game._input(e)

func advance(v,n):
	for j in n:
		v.actor.animate(dt)
		v.control(dt)
		v.update(dt)

func test():
	await physics_frame
	game.set_physics_process(false)
	check(game.ui.page=="menu","menu")
	pad(0,JOY_BUTTON_Y)
	check(game.ui.page=="local","party shortcut")
	pad(0,JOY_BUTTON_B)
	pad(0,JOY_BUTTON_X)
	check(game.ui.page=="challenge","featured details")
	pad(0,JOY_BUTTON_B)
	for j in 5: pad(0,JOY_BUTTON_DPAD_DOWN)
	pad(0,JOY_BUTTON_A)
	check(game.ui.page=="settings","settings")
	var old = game.settings.graphics
	pad(0,JOY_BUTTON_DPAD_LEFT)
	check(old!=game.settings.graphics,"graphics option")
	pad(0,JOY_BUTTON_DPAD_RIGHT)
	pad(0,JOY_BUTTON_B)
	pad(0,JOY_BUTTON_A)
	check(game.state=="loading","deploy transition")
	while game.state in ["loading","intro"]: await process_frame
	check(game.state=="play" and game.views.size()==1,"solo")
	pad(0,JOY_BUTTON_START)
	check(game.state=="pause","pause")
	pad(0,JOY_BUTTON_B)
	check(game.state=="play","resume")
	for count in range(1,5):
		game.map_index = count%2
		game.start(count)
		check(game.views.size()==count,"number of views")
		check(game.soldiers.filter(func(a):return a.human).size()==count,"humans and bots")
		for i in count:
			var v = game.views[i]
			v.device = 10+i
			check(v.actor==game.soldiers[game.seats[i]],"unique operator")
			check(v.cam.current and v.hud.view==v,"camera and HUD")
			check((v.cam.cull_mask & (2<<i))==0,"body hidden in local view")
			for j in count:
				check(bool(v.cam.cull_mask & (32<<j))==(i==j),"weapon visibility")
		for unit in game.soldiers:
			check(unit.head_box.unit==unit and unit.head_box.is_head,"head area")
			check(unit.body_box.unit==unit and not unit.body_box.is_head,"body area")
		await physics_frame
		await physics_frame
		var view = game.views[0]
		var a = view.actor
		motion(10,JOY_AXIS_LEFT_Y,-1)
		pad(10,JOY_BUTTON_LEFT_STICK)
		advance(view,4)
		check(a.sprinting and a.velocity.length()>game.R.SPEED[0],"sprint speed")
		check(a.animator.state==a.animator.State.SPRINT,"sprint pose")
		motion(10,JOY_AXIS_LEFT_Y,0)
		motion(10,JOY_AXIS_TRIGGER_LEFT,1)
		advance(view,14)
		check(a.zoom and not a.sprinting and view.cam.fov<60,"ADS")
		motion(10,JOY_AXIS_TRIGGER_LEFT,0)
		motion(10,JOY_AXIS_TRIGGER_RIGHT,1)
		advance(view,2)
		motion(10,JOY_AXIS_TRIGGER_RIGHT,0)
		check(a.ammo==29,"fire")
		pad(10,JOY_BUTTON_X)
		pad(10,JOY_BUTTON_X,false)
		advance(view,1)
		check(a.reload_left>0 and a.animator.state==a.animator.State.RELOAD,"square reload")
		advance(view,95)
		check(a.ammo==30 and a.reserve[0]==179,"ammo accounting")
		pad(10,JOY_BUTTON_Y)
		advance(view,2)
		check(a.animator.state==a.animator.State.SWAP,"triangle swap")
		advance(view,38)
		check(a.weapon_id()==8 and a.ammo==12 and view.shown_slot==1,"sidearm")
		motion(10,JOY_AXIS_TRIGGER_RIGHT,1)
		advance(view,2)
		motion(10,JOY_AXIS_TRIGGER_RIGHT,0)
		check(a.ammo==11,"sidearm fire")
		pad(10,JOY_BUTTON_Y)
		advance(view,36)
		check(a.ammo==30 and a.clips[1]==11,"retains both magazines")
		for i in range(1,count):
			check(not game.views[i].actor.sprinting and game.views[i].actor.slot==0,"independent devices")
			motion(10+i,JOY_AXIS_RIGHT_X,1.)
			var yaw = game.views[i].actor.rotation.y
			var original = a.rotation.y
			advance(game.views[i],2)
			check(yaw!=game.views[i].actor.rotation.y and original==a.rotation.y,"independent look")
		a.position = game.Arena.DOOR
		pad(10,JOY_BUTTON_X)
		advance(view,24)
		pad(10,JOY_BUTTON_X,false)
		check(a.hacking and a.animator.state==a.animator.State.HACK,"hold square to hack")
		for j in 3:
			a.phase = game.sweet(a)
			pad(10,JOY_BUTTON_X)
			pad(10,JOY_BUTTON_X,false)
		check(game.door_open and not a.hacking,"existing objective")
	game.damage.headshot_triggered.connect(func(_a,_t,fatal):head_events.append(fatal))
	var shooter = game.soldiers[0]
	var target = game.soldiers[4]
	shooter.position = Vector3(-2,0,-11.7)
	target.position = Vector3(1,0,-11.7)
	target.rotation.y = PI/2
	target.animate(dt)
	await physics_frame
	await physics_frame
	var h = game.ray(shooter,target.head_box.global_position,17)
	var b = game.ray(shooter,target.body_box.global_position,17)
	check(h.get("collider")==target.head_box,"physical ray head")
	check(b.get("collider")==target.body_box,"physical ray torso")
	var before = target.hp
	game.damage.hit(shooter,target.body_box,10)
	check(target.hp==before-10 and head_events.is_empty(),"body damage")
	game.damage.hit(shooter,target.head_box,10)
	check(target.hp==before-35 and head_events==[false],"2.5 multiplier")
	check(shooter.stop_time>0 and game.views[0].hud.skull.visible,"shooter feedback")
	check(not game.views[1].hud.skull.visible,"skull isolated")
	target.animate(dt)
	check(target.animator.state==target.animator.State.FLINCH,"flinch")
	game.damage.hit(shooter,target.head_box,500)
	target.animate(dt)
	check(head_events==[false,true] and target.animator.state==target.animator.State.DOWN,"fatal headshot")
	game.damage.hit(shooter,target.head_box,30)
	check(head_events.size()==2 and shooter.kills==1,"no duplicate kill")
	for i in 40: await process_frame
	check(not game.views[0].hud.skull.visible,"skull fades")
	game.bots_only = true
	game.set_physics_process(true)
	for m in 2:
		game.map_index = m
		game.start(1)
		for i in 3000:
			await physics_frame
			if game.state=="end": break
		check(game.state=="end","bot round completes")
		print("Map ",m," outcome ",game.cause," after ",game.elapsed)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
