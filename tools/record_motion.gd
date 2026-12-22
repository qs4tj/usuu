extends SceneTree
var g
func _initialize():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()
func run():
	g.set_physics_process(false)
	g.set_process(false)
	g.career.outfits.fill(0)
	g.career.wraps.fill(0)
	var env
	g.ui.hide()
	g.reset_world()
	env = g.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("505254")
	env.ambient_light_color = Color("f5f7ff")
	env.ambient_light_energy = .54
	var sun = DirectionalLight3D.new()
	g.world.add_child(sun)
	sun.rotation_degrees = Vector3(-35,32,0)
	sun.shadow_enabled = true
	sun.light_energy = 1.18
	var rim = DirectionalLight3D.new()
	g.world.add_child(rim)
	rim.rotation_degrees = Vector3(-39,201,0)
	rim.light_energy = 1.41
	var args=OS.get_cmdline_user_args()
	var folder=ProjectSettings.globalize_path("user://Motion/") if args.is_empty() else args[0].path_join("")
	if not folder.ends_with("/"): folder+="/"
	DirAccess.make_dir_recursive_absolute(folder)
	var movie=args.size()>1 and args[1]=="movie"
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var ground=MeshInstance3D.new()
	ground.mesh=PlaneMesh.new()
	ground.mesh.size=Vector2(60,60)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("26282c")
	mat.roughness=1.
	mat.metallic_specular=0.
	ground.material_override=mat
	g.world.add_child(ground)
	for i in range(-4,5):
		var line=MeshInstance3D.new()
		line.mesh=PlaneMesh.new()
		line.mesh.size=Vector2(.013,36)
		var paint=mat.duplicate()
		paint.albedo_color=Color("967c4d") if abs(i)==1 else Color("363b43")
		line.material_override=paint
		line.position=Vector3(i*1.8,.001,0)
		g.world.add_child(line)
		var stripe=line.duplicate()
		stripe.rotation.y=PI/2
		stripe.position=Vector3(0,.001,i*1.8)
		g.world.add_child(stripe)
	var actors=[]
	for i in [0,4,2]:
		var a=load("res://src/actor.gd").new()
		g.world.add_child(a)
		a.game=g
		a.setup(i,Vector3.ZERO,g.models)
		actors.append(a)
	var soldier=actors[0]
	var z=actors[1]
	var medic=actors[2]
	var trace=[]
	var cam=g.camera
	var fp=Camera3D.new()
	g.world.add_child(fp)
	fp.near=.01
	var item=g.models.viewmodel(fp,0)
	var stamps=[0,12,25,44,55,66,72,78,87,96,109,124,138,150,165,184,197,208,218,230,242]
	for frame in 245:
		var t=frame*.05
		var help=t>=7. and t<9.5
		var pov=t>=9.5 and t<11.5
		var duo=t>=1.8 and t<3.2
		medic.visible=help
		z.visible=duo
		soldier.visible=not pov
		soldier.position=Vector3(-.72 if duo else 0.,0.,0.)
		z.position=Vector3(.72,0,0)
		medic.position=Vector3(.05,0,-.96)
		soldier.rotation.y=0
		z.rotation.y=0
		medic.rotation.y=PI
		for j in 3:
			var u=t+j/60.
			for a in [soldier,z]:
				a.sprinting=(u>=1.8 and u<3.2) or (u>=10.3 and u<11.15)
				a.rush=float(u>=2.6 and u<3.2)
				a.slide=.68-(u-3.2) if u>=3.2 and u<3.88 else 0.
				a.low=a.slide>0 or u>=4.18 and u<4.64
				a.vault=.46-(u-4.8) if u>=4.8 and u<5.26 else 0.
				var speed=3.55 if u>=.36 and u<1.8 or u>=9.5 and u<10.3 else 0.
				if a.sprinting: speed=8.5
				a.velocity=Vector3(0,0,-speed)
				a.reload_left=(6.92-u) if u>=5.5 and u<6.92 else 0.
				a.zoom=u>11.15 and u<11.5
				if frame in [107,110,226,229] and j==0: a.animator.shot(.066)
				if u>=7. and u<9. and a==soldier:
					a.hp=0
					a.bleed=8.
					a.rescuer=medic
					medic.patient=a
					medic.saving=maxf(0.,u-7.6)
				else:
					a.hp=125
					a.bleed=0.
				a.rise=9.56-u if a==soldier and u>=9. and u<9.56 else 0.
				if u>=9.:
					medic.patient=null
					medic.saving=0.
				a.animator.update(a,1./60.)
			medic.animator.update(medic,1./60.)
			soldier.animator.camera_pose(soldier,fp,item,1./60.)
		for a in actors: a.rig[0].update_skin()
		if not movie:
			var entry=[]
			for actor in actors: entry.append(record(actor))
			trace.append(entry)
		fp.current=pov
		cam.current=not pov
		item.visible=pov
		cam.set_orthogonal(2.27 if not duo else (3.25 if not movie else 2.45),.02,40.)
		var eye=Vector3(0,.93,0)
		var angle=.48+.79*sin(t*1.14)
		if duo: angle=.58
		if t>=3.2 and t<4.: angle=-1.149
		if help:
			angle=-1.14
			eye=Vector3(0,.78,-.31)
			cam.set_orthogonal(2.58,.02,40.)
		if t>11.49: angle=-.49
		cam.look_at_from_position(eye+Vector3(sin(angle)*5,1.22 if help else .56,-cos(angle)*5),eye)
		if movie or frame in stamps:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(folder+str(frame)+".jpg",.96)
	if not movie:
		var file=FileAccess.open(folder+"take.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(trace))
		file.close()
	g.sounds.stop_all()
	quit()

func vector(v):
	return [v.x,-v.z,v.y]
func quat(q):
	return [q.w,q.x,-q.z,q.y]
func record(a):
	var skin=a.rig[0]
	var sk=skin.skeleton
	var channels={}
	for i in sk.get_bone_count():
		var axis=skin.rest_axes[i]
		var rest=sk.get_bone_rest(i).basis.get_rotation_quaternion()
		channels[sk.get_bone_name(i)]=quat(axis*rest.inverse()*sk.get_bone_pose_rotation(i)*axis.inverse())
	var gun=skin.global_transform.affine_inverse()*a.rig[7].global_transform
	var mag=Vector3.ZERO
	if not a.infected:
		mag=a.rig[7].get_child(0).get_node("Magazine").position-Vector3(0,-.14,-.012)
	return [vector(skin.global_position),quat(skin.global_basis.get_rotation_quaternion()),channels,
		a.rig[1].position.y-1.,vector(gun.origin),quat(gun.basis.get_rotation_quaternion()),a.rig[7].visible,vector(mag)]
