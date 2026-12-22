extends SceneTree
## Real physics, two independent local controllers and both game modes.
var g
var checks=0
var failures=0
const DT=1./60.

func _initialize():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func tap(key,device=31):
	var e=InputEventJoypadButton.new()
	e.device=device
	e.pressed=true
	e.button_index=key
	g._input(e)
	e.pressed=false
	g._input(e)

func roster():
	tap(JOY_BUTTON_START)
	check(g.state=="pause" and g.paused_seat==1,"pause owner")
	tap(JOY_BUTTON_DPAD_DOWN,30)
	check(g.ui.selected==0,"ignore other controller")
	tap(JOY_BUTTON_DPAD_DOWN)
	tap(JOY_BUTTON_A)
	check(g.ui.page=="roster" and g.ui.role_preview!=null,"open role display")
	tap(JOY_BUTTON_DPAD_DOWN)
	check(g.ui.role_preview.slot==g.ui.roster_base+g.ui.selected,"3D preview follows selection")
	check(g.ui.role_preview.subject.rig[0].skeleton.get_bone_count()>=40,"Sentinel preview")
	var choice=g.ui.role_preview.slot
	tap(JOY_BUTTON_A)
	check(g.ui.role_preview==null and not g.ui.visible,"close preview")
	return choice

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.versus=true
	g.deathmatch.team_size=2
	g.deathmatch.map_id=2
	g.start(2)
	for v in g.views: v.device=30+v.index
	var v=g.views[1]
	var a=v.actor
	var b=g.views[0].actor
	var before=a.id
	var next=roster()
	check(g.state=="play" and v.pending==next and before==a.id and before!=next,"queued life")
	check(g.views[0].pending==-1,"player one unchanged")
	a.position=Vector3(-16,.025,0)
	a.rotation.y=-PI*.5
	b.position=Vector3(-9,.025,0)
	a.protect=0.
	await physics_frame
	await physics_frame
	g.damage.apply(b,a,5000.)
	check(a.hp<=0 and a.fall_rig and a.fall_rig.bodies.size()==11,"articulated body")
	var rag=a.fall_rig
	var start=rag.joint_point("Head").y
	for i in 130:
		await physics_frame
		a.animate(DT)
		v.update(DT)
		if i==6:
			check(v.death_view and not v.hand.visible and v.cam.cull_mask==31,"visible body without arms")
			check((v.cam.position-a.position).dot(a.basis.z)>1.,"behind character")
			tap(JOY_BUTTON_START)
			await physics_frame
			var pause_pos=rag.focus()
			for j in 5: await physics_frame
			check(rag.focus().distance_to(pause_pos)<.005,"pause stops falling")
			tap(JOY_BUTTON_START)
			check(not rag.frozen,"resume physics")
	var end=rag.joint_point("Head").y
	print("Head height ",start," -> ",end)
	check(end>-.15 and end<.55 and start-end>.92,"head settles on ground")
	check(v.cam.position.is_finite() and v.cam.position.y>.4,"safe camera height")
	var film=g.director.replay
	check(film.fall_samples.size()>30 and film.fall_samples.size()<47,"bounded physical replay")
	var replay_body=g.models.body(g.world,a.id)[0]
	var center=film.replay_fall(replay_body,1.32)
	check(center.y<.6 and replay_body.skeleton.get_bone_pose(0).is_finite(),"recorded collapse")
	replay_body.free()
	g.deathmatch.redeploy(g,a)
	v.update(DT)
	check(a.id==next and not a.fall_rig and v.pending==-1,"equip on respawn")
	check(not v.death_view and not (v.cam.cull_mask & 4) and v.hand.visible,"restore FPS")
	g.director.begin()
	var immediate=roster()
	check(g.state=="intro" and a.id==immediate and v.pending==-1,"intro immediate equip")
	g.versus=false
	g.seats=[0,4,1,5]
	g.start(2)
	for view in g.views: view.device=30+view.index
	v=g.views[1]
	a=v.actor
	next=roster()
	check(next>=4 and v.pending==next and a.infected,"infected selection")
	a.protect=0.
	g.damage.apply(g.soldiers[0],a,5000.)
	check(a.fall_rig and a.bleed>0,"infected fall")
	var helper=g.soldiers[7]
	helper.position=a.position+Vector3.RIGHT
	helper.patient=a
	helper.hold=true
	for i in 40:
		await physics_frame
		a.animate(DT)
	check(g.squad.rescue(g,helper,.12),"start rescue")
	a.animate(DT)
	check(not a.fall_rig and a.rig[0].recovery_time>0,"transition to rescue")
	check(g.squad.rescue(g,helper,3.),"finish rescue")
	check(a.hp>0 and a.id==next and v.pending==-1,"equip on revive")
	print(checks," stride checks, ",failures," failures")
	g.sounds.stop_all()
	quit(int(failures!=0))
