extends SceneTree
## Verify controller and pointer focus, both game modes, and render profiles.
var g
var checks := 0
var failures := 0

func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	var ui = g.ui
	var profile_night = g.settings.night
	var graphics = g.settings.graphics
	g.settings.night=0
	ui.show_page("home")
	ui.confirm()
	ui.confirm()
	for seats in range(1,5):
		g.deathmatch.count=seats
		ui.show_page("mp_local")
		check(not ui.showing_map() and g.backdrop.preview[0].visible,"operator on entry")
		for row in ui.rows().size():
			var wants_map = ui.rows()[row]=="ARENA"
			check(ui.showing_map()==wants_map and g.backdrop.preview[0].visible!=wants_map and g.backdrop.key_light.visible!=wants_map,"single preview on row "+str(row))
			ui.nav(1)
		var mouse = InputEventMouseMotion.new()
		for row in [3,4,2,3,0]:
			mouse.position = Vector2(355,ui.top()+row*46+20)
			ui.handle(mouse)
			check(ui.selected==row and ui.showing_map()==(row==3) and g.backdrop.preview[0].visible==(row!=3),"pointer preview "+str(row))
		ui.nav(ui.clock_row())
		var roles = g.deathmatch.roles.duplicate()
		ui.confirm()
		check(g.deathmatch.roles==roles and ui.value(ui.selected)=="NIGHT","time toggle keeps seat assignments")
		ui.change(-1)
		check(g.settings.night==0 and ui.value(ui.selected)=="SUNNY","sunny selection")
	ui.show_page("arena")
	ui.nav(1)
	ui.confirm()
	check(g.settings.night==1 and ui.value(1)=="NIGHT","bunker setup")
	var saved = ConfigFile.new()
	check(saved.load("user://profile.cfg")==OK and saved.get_value("settings","night")==1,"time saved")
	g.versus=true
	g.deathmatch.map_id=3
	g.deathmatch.count=1
	g.transition_to(1)
	check(g.loading.landscape.resource_path.ends_with("night3.webp"),"night loading preview")
	g.advance_loading(.35)
	g.advance_loading(3.)
	check(g.state=="intro" and g.sun_light.name=="Moon","night deployment")
	for id in 4:
		for night in [0,1]:
			g.settings.night=night
			g.versus=id>=2
			g.map_index=mini(id,1)
			g.deathmatch.map_id=id
			g.settings.graphics=1
			g.start(4 if night else 1,true)
			var expected = .94 if night else .98
			check(is_equal_approx(g.environment.adjustment_saturation,expected),"lighting grade")
			g.director.begin()
			g.director.intro(g.director.FLY)
			check(is_zero_approx(g.environment.adjustment_saturation),"intro grayscale")
			g.director.intro(g.director.WAIT+.02)
			check(g.state=="play" and is_equal_approx(g.environment.adjustment_saturation,expected),"post-countdown grade")
			var sky = g.environment.sky.sky_material
			var key = g.sun_light
			var dir = sky.get_shader_parameter("to_moon" if night else "to_sun")
			check(key.basis.z.dot(dir)>.9999 and key.shadow_enabled,"directional shadow alignment")
			check(g.world.has_node("NightFixtures")==bool(night),"night lamps")
			check(sky.get_shader_parameter("density" if night else "panorama")!=null,"sky texture")
			check(ui.arena_still(id).resource_path.ends_with(("night" if night else "sunny")+str(id)+".webp"),"arena and time match")
			for view in g.views:
				check(view.cam.environment==g.environment,"viewport lighting")
			g.settings.graphics=0
			g.apply_settings()
			check(key.directional_shadow_mode==DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,"performance cascade")
	g.settings.night=profile_night
	g.settings.graphics=graphics
	g.apply_settings()
	g.sounds.stop_all()
	print(checks," skylight checks, ",failures," failures")
	quit(int(failures!=0))
