extends SceneTree
## Godot 4.7.2. Same 8v8 spawn stress in graphical and headless modes.
## Pass an existing absolute directory after -- to save screenshots.
var game
var failures := 0
var checks := 0

func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	run.call_deferred()

func check(test, message):
	checks += 1
	if not test:
		failures += 1
		printerr("FAIL ", message)

func length_m(points):
	if points.is_empty(): return -1.
	var length = 0.
	for i in range(1,points.size()): length += points[i].distance_to(points[i-1])
	return length

func clear_line(p,q):
	return game.ray_line(p,q).is_empty()

func sync_routes(rid):
	# Several physics ticks can run within one rendered frame. Allow the
	# navigation server to publish its new iteration before querying paths.
	for frame in 3:
		await process_frame
		await physics_frame
	NavigationServer3D.map_force_update(rid)

func run():
	game.set_physics_process(false)
	game.set_process(false)
	game.versus = true
	var live = DisplayServer.get_name()!="headless"
	for index in 4:
		var d = game.deathmatch
		d.map_id = index
		d.team_size = 8
		game.start(1)
		game.notice_time = 0.
		var arena = game.arena
		await physics_frame
		await physics_frame
		await physics_frame
		if index==0:
			var t = arena.terrain
			check(t!=null,"native terrain")
			if t:
				check(t.data.get_region_count()==4 and t.region_size==64,"regions")
				check(t.data.get_control_overlay_id(Vector3.ZERO)==1 and t.data.get_control_blend(Vector3(0,0,11))>.1,"splat")
				check(t.data.get_height(Vector3(34,0,24))==0. and t.data.get_height(Vector3(55,0,12))>1.,"plateau and bank")
		var bad = 0
		for a in game.soldiers:
			if a.test_move(a.transform,Vector3.UP*.1): bad += 1
		check(bad==0,"spawn clearance on map "+str(index))
		var spawn_los = 0
		var eyes = Vector3.UP*1.57
		for p in d.spawns[0]:
			for q in d.spawns[1]:
				if clear_line(p+eyes,q+eyes):
					spawn_los += 1
					print("SPAWN ",index," ",p,q)
		check(spawn_los==0,"protected spawns "+str(index))
		var lanes = []
		var hubs = []
		var start = arena.cell(d.spawns[0][0])
		var goal = arena.cell(d.spawns[1][0])
		for lane in arena.lane_z:
			var hub = arena.cell(Vector3(0,0,lane))
			hubs.append(hub)
			var left = length_m(arena.grid.get_point_path(start,hub))
			var right = length_m(arena.grid.get_point_path(hub,goal))
			check(left>0. and right>0.,"lane "+str(lane)+" on "+str(index))
			lanes.append(snappedf((left+right)/5.7,.1))
		var rotation_s = length_m(arena.grid.get_point_path(hubs.front(),hubs.back()))/5.7
		var rid = arena.navigation.get_navigation_map()
		await sync_routes(rid)
		var path = NavigationServer3D.map_get_path(rid,d.spawns[0][0],d.spawns[1][0],true)
		check(not path.is_empty() and path[-1].distance_to(d.spawns[1][0])<1.,"walkable navmesh across "+str(index))
		if index==3:
			for site in [arena.SITE_A, arena.SITE_B]:
				for side in 2:
					var route = NavigationServer3D.map_get_path(rid,d.spawns[side][0],site,true)
					check(not route.is_empty() and route[-1].distance_to(site)<1.,"retake navigation "+str(site))
		var samples = []
		for x in range(-28,29,4):
			for z in range(-20,21,4):
				if not arena.grid.is_point_solid(Vector2i(x,z)):
					var p = Vector3(x,2.5 if index==3 and z<=-13 and x>=-2 and x<=12 else 0.,z)
					var ground = NavigationServer3D.map_get_closest_point(rid,p)
					if Vector2(p.x-ground.x,p.z-ground.z).length()>.72: continue
					var floor_hit = game.ray_line(ground+Vector3.UP*.45,ground-Vector3.UP*.9)
					if floor_hit.is_empty() or floor_hit.normal.y<.78: continue
					var eye = floor_hit.position+eyes
					if clear_line(floor_hit.position+Vector3.UP*.1,eye): samples.append(eye)
		var longest = 0.
		var asym = 0
		var peeks = 0
		var pairs = 0
		for i in samples.size():
			var a = samples[i]
			for j in range(i):
				var b = samples[j]
				var vis = clear_line(a,b)
				pairs += 1
				if vis!=clear_line(b,a):
					if asym<3: print("RAY ",a,b,game.ray_line(a,b).get("position"),game.ray_line(b,a).get("position"))
					asym += 1
				if vis:
					longest = maxf(longest,a.distance_to(b))
					if not clear_line(a,b-Vector3.UP*.36) or not clear_line(b,a-Vector3.UP*.36): peeks += 1
		check(asym==0 and pairs>2000,"reciprocal samples on "+str(index))
		print("PLAY ",index," spawns ",bad," exposed ",spawn_los," lanes ",lanes," rotate ",snappedf(rotation_s,.1)," longest ",snappedf(longest,.1)," asym ",asym," peeks ",peeks," pairs ",pairs," cover ",arena.cover_nodes.size()," masks ",arena.masks.size()," nav ",arena.navigation.navigation_mesh.get_polygon_count()," path ",snappedf(length_m(path),.1))
		if live:
			var view = game.views[0]
			view.actor.rotation.y = -PI*.5
			for occlusion in [false,true]:
				root.use_occlusion_culling = occlusion
				for f in 5:
					view.update(.016)
					await process_frame
				await RenderingServer.frame_post_draw
				var begin = Time.get_ticks_usec()
				var draws = 0
				var tris = 0
				for f in 12:
					view.update(.016)
					await RenderingServer.frame_post_draw
					draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
					tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
				print("FRAME ",index," occlusion ",occlusion," fps ",snappedf(12000000./(Time.get_ticks_usec()-begin),.1)," calls ",roundi(draws/12.)," prim ",roundi(tris/12.))
				if occlusion and OS.get_cmdline_user_args().size()>0:
					root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/spawn"+str(index)+".png")
		if index<2:
			arena.unlock()
			await physics_frame
			await physics_frame
			await sync_routes(rid)
			var opened = NavigationServer3D.map_get_path(rid,arena.DOOR,arena.CORE,true)
			check(not opened.is_empty() and opened[-1].distance_to(arena.CORE)<1.,"bunker after unlock")
	print(checks," map checks, ",failures," failures")
	game.sounds.stop_all()
	quit(int(failures!=0))
