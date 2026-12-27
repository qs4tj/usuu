extends SceneTree
var g
var passed=0
var failed=0
func check(ok,msg):
	if ok:passed+=1
	else:
		failed+=1
		print("FAIL ",msg)
func _initialize():call_deferred("run")
func run():
	seed(12588)
	g=load("res://game/command.tscn").instantiate()
	root.add_child(g)
	g.no_save=true
	g.sound.loops.stop()
	g.records=0
	g.choice=[0,4,1,6]
	check(g.state=="menu" and g.hero!=null,"lobby")
	# Complete the lobby frame before swapping skins and the active world.
	RenderingServer.force_draw(false)
	await process_frame
	await process_frame
	g.choice[0]=4
	g.show_operator()
	await process_frame
	await process_frame
	check(g.hero.role==4 and g.hero.gun==null,"infected selection")
	g.choice[0]=0
	for person in g.Performer.ROSTER:
		check(ResourceLoader.exists("res://art/people/"+person+".glb"),person)
	for id in ["bay","solid","gate","lintel","tall","wire","blaster","blaster-repeater","tank","fieldcase","compressor","chest","platform","race/decoration-forest","race/decoration-tents","race/vehicle-truck-green"]:
		check(ResourceLoader.exists("res://art/stock/"+id+".glb"),id)
	for old in ["hollow","vanguard","kit0","kit1","kit2","kit3","kit4","talons","freight","gateway","cache","uplink","spruce","ruin","lodge","hangar","reactor"]:
		check(not ResourceLoader.exists("res://art/"+old+".glb"),"retired asset "+old)
	for clip in ["B/Zombie_Idle","B/Zombie_Walk_Fwd","B/Zombie_Scratch","B/Slide","A/Pistol_Aim_Neutral","A/Fixing_Kneeling","A/Death01","A/Sprint","A/Pistol_Reload","A/Pistol_Shoot"]:
		check(g.hero.player.has_animation(clip),clip)
	for arena in 3:
		for mode in 3:
			g.arena=arena
			g.mode=mode
			g.local_count=1+(arena+mode)%4
			g.team_size=8 if mode>0 else 4
			g.night=mode%2==1
			g.deploy()
			check(g.players.size()==g.local_count and g.units.size()==2*g.team_size,"party")
			for u in g.units:
				check(u.gait!="" and u.cycle.get_animation(u.gait).get_track_count()>=8,"rig "+str(u.idx))
				check(u.rig.skeleton.get_bone_count()==55 and u.rig.skeleton.find_bone("RightHand")>=0,"retargeted MPFB skeleton")
				check(u.zombie==(u.rig.gun==null),"faction equipment")
				check(u.rig.body.scene_file_path=="res://art/people/"+u.ARCHETYPES[u.role].to_lower()+".glb","correct roster")
				var path=g.map.route(u.position,Vector3(0,0,3))
				check(path.size()>0,"route from "+str(u.idx))
				for r in g.map.blockers:check(not r.grow(.35).has_point(Vector2(u.position.x,u.position.z)),"open spawn "+str([u.idx,arena]))
			for z in [-17,0,17]:
				check(g.map.route(Vector3(-32,0,z),Vector3(32,0,z)).size()>0,"lane")
			for p in g.players:
				check(p.kit!=null and p.camera.current and p.camera.cull_mask&p.copy_layer==0,"camera visibility")
				var visible_skin=false
				for item in p.kit.body.find_children("*","MeshInstance3D",true,false):
					if not item.visible or (p.kit.gun and p.kit.gun.is_ancestor_of(item)):continue
					var key=p.kit.ROSTER[p.role]+"/"+str(item.name)
					check(p.kit.arm_cache.get(key)==item.mesh,"only masked sleeves and arms visible")
					visible_skin=visible_skin or ("body" in String(item.name) and item.mesh.get_surface_count()>0)
				check(visible_skin,"MPFB hands visible")
			g.intro=.01
			await physics_frame
			await physics_frame
			for i in 6:await physics_frame
			check(g.state=="live","intro")
			g.pause_for(0)
			g.row=1
			var prev=g.players[0].role
			g.adjust(1)
			check(g.players[0].role==prev and g.players[0].next_role!=prev,"pending")
			g.resume()
			if mode==0:
				var p=g.players[0]
				p.position=Vector3(-3,0,0)
				var mate=g.units[1]
				mate.position=Vector3(-3,0,1.3)
				mate.safe=0.
				mate.receive(g.units[4],1000,false)
				check(mate.life==1,"downed")
				for j in 121:g.interact(p,true,1./60)
				check(mate.life==0 and mate.hp>0 and p.rescues==1,"revive")
				for j in 465:
					g.elapsed+=1./60
					g.interact(p,true,1./60)
				check(g.state=="end" and g.victory==0 and g.detonated,"arm")
			elif mode==1:
				g.frags[1]=20
				g.evaluate(.02)
				check(g.victory==1,"deathmatch")
			else:
				g.players[0].position=Vector3(-3,0,1)
				g.hold[0]=44.99
				g.evaluate(.02)
				check(g.victory==0,"control")
			g.elapsed_end=3.33
			await process_frame
			await process_frame
			check(g.state=="results","results")
	g.local_count=1
	g.team_size=4
	g.choice[0]=0
	g.mode=0
	g.deploy()
	g.intro=.001
	await physics_frame
	await physics_frame
	var p=g.players[0]
	p.safe=0.
	p.rounds[0]=12
	p.reload_mag()
	p.step(1.5)
	check(p.rounds[0]==30 and p.reserve[0]==132,"magazine")
	g.controls_io.press(0,"swap",true)
	p.step(.01)
	p.step(.34)
	check(p.weapon==1,"secondary")
	p.position=g.map.logs[0].position-Vector3.UP*.89
	g.interact(p,false,.01)
	check(not g.map.logs[0].visible and g.records!=0,"record")
	var z=g.units[4]
	z.position=Vector3(3,0,0)
	for j in 460:
		g.elapsed+=1./60
		g.interact(z,true,1./60)
	check(g.victory==1 and g.detonated,"sabotage")
	g.home()
	check(g.state=="menu" and g.players.size()==0,"return home")
	print("AFTERLIGHT ",passed+failed," checks, ",failed," failures")
	g.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed>0 else 0)
