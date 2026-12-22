extends SceneTree
var g
var fails = 0
var checks = 0

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func check(ok,note):
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL ",note)

func run():
	var u = g.ui
	var d = g.deathmatch
	u.show_page("home")
	check(u.rows().slice(0,2)==["MULTIPLAYER","ZOMBIES"],"mode order")
	u.confirm()
	u.nav(-1)
	u.confirm()
	check(u.page=="multiplayer" and u.hint_time>0 and g.state=="menu","online locked")
	u.nav(1)
	u.confirm()
	check(u.page=="mp_local","local page")
	u.selected = 1
	for i in 3: u.change(1)
	check(d.count==4,"max four")
	u.selected = 2
	u.change(1)
	check(d.team_size==2,"minimum two")
	u.selected = 4
	u.change(-1)
	check(d.minimum_size()==3 and d.team_size==3,"party fits on selected team")
	u.change(1)
	d.count = 2
	d.team_size = 1
	u.selected = 0
	u.confirm()
	while g.state in ["loading","intro"]: await process_frame
	check(g.versus and g.state=="play" and g.views.size()==2 and g.soldiers.size()==2,"two humans only")
	var a = g.soldiers[0]
	var b = g.soldiers[1]
	check(a.team!=b.team and not b.infected and not g.near_goal(b),"soldier opposition")
	g.damage.apply(a,b,5000)
	check(b.hp==0 and d.scores==[1,0] and a.kills==1,"kill scores")
	await physics_frame
	for i in 178: await physics_frame
	check(b.hp>0 and b.protect>0 and b.body_box.collision_layer==16 and not g.views[1].watching,"respawn")
	g.pause_match()
	g.ui.selected = g.ui.rows().find("RESTART MATCH")
	g.ui.confirm()
	while g.state in ["loading","intro"]: await process_frame
	check(d.scores==[0,0] and g.views.size()==2 and g.versus,"restart")
	g.bots_only = true
	d.team_size = 8
	for i in [2,1,0]:
		d.map_id = i
		g.start(4)
		check(g.soldiers.size()==16 and g.views.size()==4 and g.counts()==[8,8],"eight per team")
		var ally = g.soldiers[2]
		g.damage.apply(g.soldiers[0],ally,9000)
		check(ally.hp>0 and d.scores==[0,0],"friendly fire blocked")
		for v in g.views:
			check(v.cam.current and v.actor==g.soldiers[v.index],"distinct cameras")
		var coords = []
		for t in g.soldiers:
			check(t.position not in coords and not t.test_move(t.global_transform,Vector3.UP*.01),"valid spawn "+str(t.position))
			coords.append(t.position)
		for j in 1400:
			await physics_frame
			if g.state!="play": break
		print("Map ",i," time ",g.elapsed," score ",d.scores)
		check(d.scores[0]+d.scores[1]>0,"bots fight")
		if g.state=="play":
			g.elapsed = d.DURATION
			await physics_frame
		check(g.state=="ending","round completion")
		while g.state=="ending": await process_frame
		check(g.career.ranks.size()==16 and u.page=="end","results")
	g.transition_to(0)
	while g.state in ["loading","intro"]: await process_frame
	check(g.state=="menu" and u.page=="mp_local","return")
	u.back()
	u.back()
	u.nav(1)
	u.confirm()
	check(u.page=="menu" and not g.versus,"zombies menu")
	g.start(1)
	check(g.soldiers.size()==8 and g.soldiers[4].infected and g.recordings!=null,"bunker restored")
	g.sounds.stop_all()
	print(checks," multiplayer checks, ",fails," failures")
	quit(int(fails>0))
