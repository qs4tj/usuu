extends SceneTree
# Deterministic seat inputs, live collision queries and the real presentation clock.
var g
var checks := 0
var failures := 0
const DT = 1./60.

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func check(ok,note):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",note)

func tap(view,button):
	var e = InputEventJoypadButton.new()
	e.device = view.device
	e.button_index = button
	e.pressed = true
	g._input(e)
	e.pressed = false
	g._input(e)

func run():
	g.set_physics_process(false)
	g.set_process(false)
	g.bots_only = false
	g.versus = true
	g.deathmatch.team_size = 2
	g.deathmatch.map_id = 2
	g.start(4)
	for v in g.views: v.device = 31+v.index
	var v = g.views[0]
	var a = v.actor
	var b = g.soldiers[1]
	var d = g.director
	var pre_intro_saturation = g.environment.adjustment_saturation
	d.begin()
	g._process(.57)
	check(v.cam.position.y>15. and not v.hand.visible,"high establishing shot")
	g._physics_process(.25)
	check(g.elapsed==0. and g.deathmatch.scores==[0,0],"no simulation in fly-in")
	g._process(d.FLY-.57+.01)
	var value = 0.
	for count in [5,4,3,2,1]:
		check(d.countdown==count and v.hand.visible and g.state=="intro","count %d"%count)
		check(g.environment.adjustment_saturation>=value,"return to map color")
		value = g.environment.adjustment_saturation
		if count==5:
			check(value<.001,"gray start")
			tap(v,JOY_BUTTON_DPAD_RIGHT)
			check(a.id==1 and a.hp==g.R.HP[1] and v.hand.gun.has_node("Upper1"),"immediate loadout")
			check(a.head_box.get_parent()==a.rig[2] and a.head_box.unit==a,"updated head hitbox")
			check(b.id==1 and g.views[1].pending==-1 and g.views[2].actor.id==2,"seat isolation")
			tap(v,JOY_BUTTON_Y)
			check(not a.switch_pending,"weapon input suppressed")
		g._physics_process(.4)
		check(g.elapsed==0.,"waiting time excluded")
		g._process(1.)
	check(g.state=="play" and is_equal_approx(g.environment.adjustment_saturation,pre_intro_saturation),"restore tuned saturation")
	tap(v,JOY_BUTTON_DPAD_LEFT)
	check(a.id==1 and v.pending==0,"queue role, keep current character")
	tap(v,JOY_BUTTON_DPAD_RIGHT)
	check(v.pending<0 and a.id==1,"cancel queued role")
	tap(v,JOY_BUTTON_DPAD_RIGHT)
	a.kills = 4
	g.damage.apply(b,a,500.)
	check(a.id==1 and a.respawn>0. and v.pending==2,"death countdown")
	g.deathmatch.tick(g,2.81)
	check(a.id==2 and v.pending<0 and a.kills==4 and a.deaths==1 and a.team==0,"respawn with preserved stats")
	check(a.hp==g.R.HP[2] and a.ammo==g.R.MAG[2] and a.tag=="SPARK-01","correct kit and callsign")
	check(a.body_box.collision_layer==8 and a.head_box.collision_layer==8 and v.hand.gun.has_node("Upper2"),"new role collisions and viewmodel")
	check(v.cam.cull_mask & a.rig[0].skeleton.get_node("Mask").layers==0,"body hidden after swap")
	a.position = Vector3(-16,.02,0)
	a.rotation.y = -PI*.5
	b.position = Vector3(-8,.02,-.35)
	g.soldiers[2].position = Vector3(-11,.02,0)
	g.soldiers[3].position = Vector3(30,.02,13.)
	await physics_frame
	await physics_frame
	a.zoom = true
	g.settings.assist = 100
	var original = a.rotation.y
	var stick = Vector2(.31,0)
	var slowed = v.assist.apply(v,stick,Vector2.ZERO,DT)
	check(v.assist.tracked==b and slowed.length()<stick.length(),"visible enemy friction over friendly")
	check(a.rotation.y>original and a.rotation.y-original<.01 and a.pitch<0 and a.pitch>-.01,"bounded ADS correction")
	var heading = a.rotation.y
	v.assist.apply(v,Vector2.ZERO,Vector2.ZERO,DT)
	check(a.rotation.y==heading,"no idle auto-aim")
	g.settings.assist = 0
	check(v.assist.apply(v,stick,Vector2.ZERO,DT)==stick and a.rotation.y==heading,"zero strength")
	g.settings.assist = 100
	b.protect = 1.
	v.assist.apply(v,stick,Vector2.ZERO,DT)
	check(not v.assist.tracked,"protected targets excluded")
	b.protect = 0.
	var wall = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(.3,4.,4.)
	wall.add_child(shape)
	g.world.add_child(wall)
	wall.position = Vector3(-12,1.,0.)
	await physics_frame
	await physics_frame
	check(not g.clear(a,b),"wall in sightline")
	check(v.assist.apply(v,stick,Vector2.ZERO,DT)==stick and not v.assist.tracked,"wall prevents assist")
	wall.free()
	a.zoom = false
	a.rotation.y = -PI*.5
	v.pad_axes[1] = -1.
	tap(v,JOY_BUTTON_LEFT_STICK)
	v.control(DT)
	var run_speed = a.velocity.length()
	g.elapsed += .15
	tap(v,JOY_BUTTON_LEFT_STICK)
	v.control(DT)
	check(a.rush>0 and a.velocity.length()>run_speed*1.17,"double click fast sprint")
	for i in 12:
		a.animate(DT)
		v.update(DT)
	check(v.cam.fov>g.settings.fov+8 and a.animator.burst>.8,"burst camera")
	v.pad_axes[4] = 1.
	v.control(DT)
	check(a.rush==0 and a.zoom and not a.sprinting,"ADS cancels burst")
	v.pad_axes[4] = 0.
	for i in 2: tap(v,JOY_BUTTON_LEFT_STICK)
	v.control(DT)
	check(a.rush==0 and a.sprinting,"recovery prevents chaining")
	v.clear_inputs()
	var poses = []
	for fraction in [.0,.2,.4,.6,.77,.99]:
		a.reload_left = (1.-fraction)*a.reload_duration()
		v.update(.15)
		poses.append(v.hand.support.position)
		check(v.hand.trigger.position.is_equal_approx(v.hand.gun.get_node("Grip").position),"trigger anchored")
		for i in 2:
			check(v.hand.sockets[i].global_position.is_equal_approx(v.hand.sleeves[i].global_position),"wrist contact")
	check(poses[0].distance_to(poses[2])>.44 and poses[2].distance_to(poses[4])>.4 and poses[5].distance_to(poses[0])<.001,"support hand exchange")
	g.versus = false
	g.seats = [2,0,4,7]
	g.start(4)
	for seat in g.views: seat.device = 31+seat.index
	v = g.views[0]
	a = v.actor
	b = g.views[1].actor
	var z = g.views[2].actor
	a.position = Vector3(-29,.01,0)
	b.position = Vector3(-28,.01,0)
	z.position = Vector3(-27,.01,0)
	await physics_frame
	await physics_frame
	tap(g.views[2],JOY_BUTTON_DPAD_LEFT)
	check(z.id==4 and g.views[2].pending==7,"infected only")
	tap(g.views[1],JOY_BUTTON_DPAD_RIGHT)
	g.damage.apply(z,b,5000.)
	a.hold = true
	a.patient = b
	for i in 66:
		g.squad.rescue(g,a,DT)
		b.animate(DT)
		a.animate(DT)
		for seat in g.views: seat.update(DT)
	check(b.aided() and b.animator.aid>.15 and not g.views[1].watching,"patient raises head")
	check(a.animator.kneel>.95 and not v.hand.gun.visible and a.animator.state==a.animator.State.REVIVE,"rescuer kneels and stows weapon")
	a.hold = false
	g.squad.rescue(g,a,DT)
	check(not b.aided() and a.saving==0 and b.id==0,"release cancels without changing kit")
	a.hold = true
	g.squad.rescue(g,a,1.42)
	check(b.id==1 and b.hp==ceil(g.R.HP[1]*.45) and b.revived and b.rise>0,"new kit at revival")
	check(b.head_box.unit==b and b.body_box.collision_layer==8 and a.saves==1,"restored hitboxes and rescue credit")
	for i in 160:
		g.elapsed += DT
		z.position.x = -28.+.014*i
		g.director.replay.sample(g)
	check(g.director.replay.history.size()<=42,"bounded recording")
	z.protect = 0.
	g.damage.apply(a,z,900.)
	g.finish(false,"TEAM ELIMINATION")
	var kills = a.kills
	var clock = g.elapsed
	var pos = z.position
	g._process(1.07)
	g._physics_process(.7)
	check(g.state=="ending" and g.elapsed==clock and g.environment.adjustment_saturation==0,"combat frozen in grayscale")
	g._process(.5)
	check(g.director.fade==1. and g.director.replay_time<0.,"blackout before replay")
	g._process(.61)
	var film = g.director.replay
	check(film.camera.current and film.target==4 and film.attacker==2 and not g.ui.visible,"latest kill before results")
	var previous = film.ghosts[4][0].position
	g._process(.6)
	check(previous.distance_to(film.ghosts[4][0].position)>.15 and z.position==pos,"playback moves ghosts only")
	g._process(1.12)
	check(film.played and a.kills==kills and z.hp==0,"no duplicate elimination")
	g._process(2.)
	check(g.ui.page=="end" and g.state=="end","results after replay")
	g.start(1)
	g.finish(true,"TEAM ELIMINATION")
	g._process(1.73)
	check(g.state=="end" and not g.director.replay.stage,"no stale replay when no kill")
	g.sounds.stop_all()
	print(checks," movement checks, ",failures," failures")
	quit(int(failures>0))
