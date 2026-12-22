extends SceneTree
var g
var fails = 0
var checks = 0
var dt = 1./60.
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()
func check(ok,note):
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL ",note)
func button(key,down=true):
	var e = InputEventJoypadButton.new()
	e.button_index = key
	e.device = 14
	e.pressed = down
	g._input(e)
func frames(n):
	for i in n:
		await physics_frame
		g._physics_process(dt)
func freeze_bots():
	for b in g.soldiers:
		if not b.human: b.stop_time = 90.
func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.ui.selected = 2
	g.ui.confirm()
	check(g.ui.page=="operator","armory")
	for id in 8:
		check(g.backdrop.preview_id==id and g.backdrop.preview[0].visible,"model selection "+str(id))
		check(g.ui.rows().has("WEAPON FINISH")==(id<4),"cosmetic rows")
		g.ui.change(1)
	g.ui.selected = 1
	var previous = g.career.outfits[0]
	g.ui.change(1)
	check(g.career.outfits[0]!=previous,"uniform")
	g.ui.selected = 2
	var original_wrap = g.career.wraps[0]
	g.ui.change(1)
	check(g.career.wraps[0]!=original_wrap,"gun finish")
	g.ui.selected = 3
	var yaw = g.backdrop.turn
	g.ui.change(-1)
	check(g.backdrop.turn!=yaw,"manual rotation")
	g.ui.back()
	check(g.backdrop.preview_id==-1,"exit armory")
	g.ui.selected = 3
	g.ui.confirm()
	check(g.ui.page=="arena","map screen")
	g.ui.change(1)
	check(g.map_index==1,"change location")
	g.ui.back()
	for tab in ["access","pad"]:
		g.ui.show_page(tab)
		for i in g.ui.EXTRA[tab].size():
			g.ui.selected = i
			var v = g.ui.value(i)
			g.ui.change(1)
			check(g.ui.value(i)!=v,tab+" toggle "+str(i))
			g.ui.change(-1)
	g.ui.show_page("menu")
	for map in 2:
		g.map_index = map
		g.seats = [0,1,2,3]
		g.start(4)
		freeze_bots()
		await frames(4)
		for z in g.arena.lane_z:
			var route = g.arena.grid.get_id_path(g.arena.cell(Vector3(-29,0,z)),g.arena.cell(Vector3(29,0,z)))
			check(not route.is_empty(),"traversable lane "+str(z))
			for point in route:
				if absf(point.y-z)>6.:
					check(false,"lane blocked "+str(z)+" at "+str(point))
					break
		for side in [-1,1]:
			var x = side*20.
			check(g.ray_line(Vector3(x,1.,-9),Vector3(x,1.,1)).is_empty(),"north/south interior")
			check(g.ray_line(Vector3(x-5.,1.,-4.),Vector3(x+5.,1.,-4.)).is_empty(),"east/west interior")
		for v in g.views:
			var a = v.actor
			var id = a.id
			v.device = 14+id
			a.switch_time = .52
			a.switch_pending = true
			for j in 33: a.animate(dt)
			v.update(dt)
			check(a.weapon_id()==8+id and a.ammo==g.R.MAG[8+id],"unique secondary "+str(id))
			check(v.hand.has_node("Firearm/Magazine"),"viewmodel magazine")
			g.attack(a,Vector3.UP)
			check(a.ammo==g.R.MAG[8+id]-1 and a.animator.kick>0,"recoil and fire")
			g.reload_gun(a)
			for j in 122: a.animate(dt)
			check(a.ammo==g.R.MAG[8+id],"secondary reload")
		var a = g.soldiers[0]
		a.position = Vector3(-29,.02,1.8)
		a.rotation.y = 0.
		await frames(8)
		button(JOY_BUTTON_B)
		await frames(3)
		check(a.low and a.hull.shape.height<1.5 and a.eye().y<1.3,"crouch and hit volumes")
		button(JOY_BUTTON_B)
		check(not a.low,"stand")
		g.views[0].pad_axes[1] = -1.
		button(JOY_BUTTON_LEFT_STICK)
		await frames(3)
		button(JOY_BUTTON_B)
		check(a.slide>0 and a.low,"sprint slide")
		g.views[0].pad_axes[1] = 0
		await frames(44)
		check(not a.low and a.slide==0.,"slide release")
		a.position = Vector3(-14.,.03,4.22)
		await frames(6)
		button(JOY_BUTTON_A)
		check(a.vault>0,"vault initiated")
		await frames(32)
		check(a.position.y>1.04 and a.is_on_floor(),"vault completed "+str(a.position))
		a.position = Vector3(0,.02,3.95) if map==0 else Vector3(25.62,.03,.76)
		a.rotation.y = 0
		await frames(8)
		g.views[0].pad_axes[1] = 1. if map==0 else -1.
		await frames(102)
		g.views[0].pad_axes[1] = 0
		check(a.position.y>3.1,"walkable elevated route "+str(a.position))
		a.position = Vector3(-29,.01,0)
		var b = g.soldiers[1]
		b.position = Vector3(-28,.01,0)
		var foe = g.soldiers[5]
		g.damage.apply(foe,b,1000.)
		await frames(3)
		check(b.bleed>0 and b.hp==0 and a.patient==b,"revivable")
		button(JOY_BUTTON_X)
		await frames(78)
		check(a.saving>1.1 and b.hp==0,"rescue hold")
		button(JOY_BUTTON_X,false)
		await frames(2)
		check(a.saving==0.,"rescue interrupted")
		button(JOY_BUTTON_X)
		await frames(147)
		check(a.saves==1 and b.hp>0 and b.revived and b.body_box.collision_layer==8,"revive and collision")
		check(not g.views[1].watching and g.views[1].hand.visible,"control restored")
		b.protect = 0.
		g.damage.apply(foe,b,1000.)
		check(b.bleed==0,"no repeated farming")
		var old = g.career.xp
		g.finish(false,"TEAM ELIMINATION")
		while g.state=="ending": g._process(.05)
		check(g.career.xp>old and g.career.ranks.size()==8,"XP and scoreboard")
		check(g.career.ranks[0]==foe,"MVP")
		var cfg = ConfigFile.new()
		cfg.load("user://profile.cfg")
		check(cfg.get_value("career","xp",0)==g.career.xp,"saved profile")
		check(cfg.get_value("gear","0",-1)==g.career.outfits[0],"saved uniform")
	print(checks," field checks, ",fails," failures")
	quit(1 if fails else 0)
