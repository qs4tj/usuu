extends SceneTree
var g
var passed = 0
var failed = 0

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	test.call_deferred()

func verify(ok,label):
	if not ok:
		failed += 1
		printerr("FAIL ",label)
	else: passed += 1

func test():
	g.set_process(false)
	g.set_physics_process(false)
	g.seats = [2,7,5,0]
	g.start(4)
	await physics_frame
	await physics_frame
	for i in 4:
		var v = g.views[i]
		verify(v.hud.has_node("InfectedVision")==v.actor.infected,"per-seat filter")
		verify(v.actor.rig[3][0].get_child_count()>0,"first-person thigh sockets")
		verify(v.hand.get_child_count()>0,"3D first-person model")
	var m = g.soldiers[2]
	var z = g.soldiers[7]
	var tank = g.soldiers[5]
	var victim = g.soldiers[0]
	m.position = Vector3(23.81,0,.7)
	victim.position = Vector3(23.81,0,-.8)
	z.position = Vector3(23.81,0,-2.)
	g.damage.apply(z,victim,500.)
	verify(not g.squad.rescue_target(g,m,2.4),"blocked rescue search")
	m.patient = victim
	m.hold = true
	verify(not g.squad.rescue(g,m,2.) and victim.hp==0,"wall stops held rescue")
	m.position = Vector3(23.81,0,-2.14)
	verify(g.squad.rescue_target(g,m,2.4)==victim,"clear rescue")
	verify(g.squad.rescue(g,m,1.42) and victim.hp>0,"medic rescue")
	var hp = victim.hp
	g.damage.apply(z,victim,100)
	verify(victim.hp==hp,"revival protection")
	g.skill(tank)
	var armor = tank.hp
	g.damage.apply(m,tank,100)
	verify(is_equal_approx(tank.hp,armor-26.),"stone skin")
	tank.animate(4.1)
	verify(tank.active==0. and tank.cooldown>0,"ability cooldown")
	g.skill(z)
	verify(z.hidden(),"veil")
	g.swipe(z,(m.eye()-z.eye()).normalized())
	verify(not z.hidden(),"veil breaks on attack")
	var howl = g.soldiers[6]
	howl.position = Vector3(23.81,0,.9)
	g.skill(howl)
	verify(m.fatigue==0,"stagger wall")
	howl.position = Vector3(23.81,0,-3.)
	howl.cooldown = 0.
	g.skill(howl)
	verify(m.fatigue>2. and m.recovery>0,"stagger")
	var fang = g.soldiers[4]
	fang.position = Vector3(23.81,0,-3.18)
	fang.look_at(m.position)
	g.skill(fang)
	var high = m.hp
	g.move_actor(fang,Vector3.ZERO,1./60.)
	verify(m.hp<high and fang.active==0.,"lunge connects once")
	for i in 9:
		var stream = g.sounds.streams["archive"+str(i)]
		verify(stream.get_length()>1. and stream.get_length()<5.,"radio phrase "+str(i))
	verify(g.sounds.streams.groan.get_length()>4.,"uploaded growl")
	verify(g.sounds.music.stream.loop and g.sounds.music.stream.get_length()>43.,"uploaded score")
	verify(g.LINES.size()==9,"all translations")
	g.radio_wait = 0
	g.caption_time = 0
	g.soldier_line(m)
	verify(g.captions.begins_with("SPARK") and g.caption_time>0,"speaker and captions")
	var c = g.career
	c.config = ConfigFile.new()
	c.daily_rescues = 0
	c.daily_zombies = 0
	c.xp = 285
	g.headshots = 10
	m.saves = 2
	g.won = true
	c.tally(g)
	verify(c.daily_bonus==250 and c.new_item,"two challenges and unlock")
	c.tally(g)
	verify(c.daily_bonus==0,"no duplicate reward")
	g.views[0].actor = z
	z.kills = 5
	c.tally(g)
	verify(c.daily_bonus==125,"horde reward")
	print(passed+failed," outbreak checks, ",failed," failures")
	quit(1 if failed else 0)
