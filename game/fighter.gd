extends CharacterBody3D
const ARCHETYPES=["RANGER","SCOUT","MARKSMAN","BREACHER","RAVAGER","STALKER","SIREN","BULWARK"]
const WEAPONS=["AR-42","KITE SMG","M7 PRECISION","CINDER 12","PX-9"]
const SKILLS=["MED FOAM","OVERDRIVE","FOCUS","ARMOR","POUNCE","FRENZY","SHRIEK","CARAPACE"]
const HEALTH=[112,92,98,141,245,219,253,325]
const SPEED=[5.65,6.45,5.24,5.18,7.44,8.05,7.18,6.62]
const CAPACITY=[30,39,7,8,15]
const CADENCE=[.108,.073,.64,.65,.195]
const DAMAGE=[25,17,85,84,29]
var match_node
var idx=0
var team=0
var role=0
var next_role=0
var zombie=false
var human=-1
var title=""
var camera:Camera3D
var kit
var rig
var body_shape
var cycle
var muzzle
var neck
var spine
var arm
var hp=100.0
var health=100
var speed=5.0
var kills=0
var deaths=0
var rescues=0
var points=0
var life=0
var bleed=0.0
var revive=0.0
var pitch=0.0
var ads=0.0
var fire_wait=0.0
var reloading=0.0
var switch_time=0.0
var weapon=0
var rounds=[0,15]
var reserve=[0,60]
var cooldown=0.0
var skill=0.0
var shield=0.0
var safe=0.0
var hurt=0.0
var marker=0.0
var headshot=false
var recoil=0.0
var clock=0.0
var stride=0.0
var moving=0.0
var sprint=false
var slide=0.0
var slide_ready=0.0
var crouch=false
var sneak=0.0
var interacting=false
var task=""
var progress=0.0
var blink=0.0
var target
var buddy
var decision=0.0
var path=[]
var waypoint=Vector3.ZERO
var stuck=0.0
var last_pos=Vector3.ZERO
var aim_delay=0.0
var forced=Vector3.ZERO
var status=""
var status_sec=0.0
var first_life=true
var gait=""
var copy_layer=1

func setup(game,number:int,side:int,cls:int,player:int):
	match_node=game
	idx=number
	team=side
	human=player
	next_role=cls
	title="PLAYER "+str(player+1) if player>=0 else ["FOX","HAWK","KILO","RAZOR","ZERO","ROOK","VIPER","HOUND"][number%8]+"-"+str(side+1)
	collision_layer=2
	collision_mask=1
	floor_snap_length=.29
	body_shape=CollisionShape3D.new()
	body_shape.shape=CapsuleShape3D.new()
	body_shape.shape.radius=.322
	add_child(body_shape)
	if human>=0:copy_layer=2<<human
	reset_spawn()

func model(name_id:String,parent:Node3D):
	var mesh=match_node.map.instance(name_id,Vector3.ZERO,0.,true)
	mesh.reparent(parent,false)
	return mesh

func reset_spawn():
	role=next_role
	zombie=role>=4
	health=HEALTH[role]
	hp=health
	speed=SPEED[role]
	life=0
	bleed=0
	revive=0
	safe=2.15
	hurt=0
	velocity=Vector3.ZERO
	forced=Vector3.ZERO
	position=match_node.spawn_point(team,idx)
	rotation=Vector3(0,PI*.5 if team==1 else -PI*.5,0)
	weapon=0
	rounds=[CAPACITY[role%4],15]
	reserve=[rounds[0]*5,60]
	reloading=0
	switch_time=0
	pitch=0
	cooldown=0
	skill=0
	recoil=0
	shield=0
	slide=0
	crouch=false
	sneak=0
	body_shape.shape.height=1.84
	body_shape.position.y=.92
	decision=.04*(idx%7)
	path=[]
	target=null
	buddy=null
	interacting=false
	task=""
	progress=0
	if rig:
		rig.visible=false
		rig.queue_free()
	rig=model("hollow" if zombie else "vanguard",self)
	rig.rotation.y=PI
	match_node.map.equip(rig,role)
	if role in [3,7]:rig.scale=Vector3(1.13,1.043,1.13)
	if role in [1,5]:rig.scale=Vector3(.917,.978,.917)
	neck=rig.find_child("Head",true,false)
	spine=rig.find_child("Spine",true,false)
	arm=rig.find_child("ArmR",true,false)
	for mesh in rig.find_children("*","MeshInstance3D",true,false):
		mesh.layers=copy_layer
		for i in mesh.mesh.get_surface_count():
			var base=mesh.mesh.surface_get_material(i)
			if base.resource_name in ["canvas","skin","khaki","ember","gold"]:
				var coat=base.duplicate()
				var tint=Color(["aa835a","447779","777a82","ad592f","827d69","5e8376","a1979c","928559"][role])
				if coat.emission_enabled:
					coat.emission=Color("76eaff" if team==0 else "ff5020")
					coat.emission_energy_multiplier=3.0
				else:coat.albedo_color=tint.darkened(.24 if base.resource_name=="canvas" else .05)
				mesh.set_surface_override_material(i,coat)
	cycle=rig.find_child("AnimationPlayer",true,false)
	if cycle and cycle.get_animation_list().size()>0:
		gait=cycle.get_animation_list()[0]
		cycle.get_animation(gait).loop_mode=Animation.LOOP_LINEAR
		cycle.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		cycle.play(gait)
		cycle.seek(idx*.087,true)
		cycle.speed_scale=0
	if camera:mount()

func gun():
	return role%4 if weapon==0 else 4

func mount():
	if kit:
		kit.visible=false
		kit.queue_free()
	kit=model("talons" if zombie else "kit"+str(gun()),camera)
	kit.rotation.y=PI
	for mesh in kit.find_children("*","MeshInstance3D",true,false):
		mesh.layers=32<<human
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.cull_mask=(31 ^ copy_layer) | (32<<human)
	camera.near=.038
	muzzle=OmniLight3D.new()
	kit.add_child(muzzle)
	muzzle.position=Vector3(0,.1,.76)
	muzzle.omni_range=3.5
	muzzle.light_color=Color("ffb050")
	muzzle.light_energy=0

func eyes():
	return position+Vector3.UP*(1.63-sneak*.54)

func tell(line:String):
	status=line
	status_sec=2.2

func reload_mag():
	if not zombie and reloading<=0 and switch_time<=0 and reserve[weapon]>0 and rounds[weapon]<CAPACITY[gun()]:
		reloading=1.42 if weapon==0 else 1.06
		if human>=0:match_node.sound.play_fx("rack")

func use_skill():
	if cooldown>0:return
	cooldown=[16,14,12,16,8,14,12,17][role]
	skill=4.2
	match role:
		0:
			for pawn in match_node.units:
				if pawn.team==team and pawn.life==0 and position.distance_to(pawn.position)<8:pawn.hp=minf(pawn.hp+52,pawn.health)
		2:fire_wait=0
		3,7:shield=74 if zombie else 54
		4:
			forced=-basis.z*17
			velocity.y=4.1
			skill=.51
		6:
			for pawn in match_node.units:
				if pawn.team!=team and position.distance_to(pawn.position)<8 and match_node.map.clear_line(eyes(),pawn.eyes()):
					pawn.receive(self,37,false)
					pawn.forced=(pawn.position-position).normalized()*9
	tell(SKILLS[role])
	if human>=0:match_node.sound.play_fx("power")

func receive(from,amount:float,critical:bool):
	if safe>0.0 or life!=0:return
	var value=amount*(2.35 if critical else 1.0)
	var armor=minf(shield,value)
	shield-=armor
	hp=maxf(0,hp-value+armor)
	hurt=.38
	if from:
		from.headshot=critical
		from.marker=.32 if critical else .17
		if human<0:target=from
	if hp>0:return
	life=1
	bleed=5.4
	interacting=false
	skill=0
	reloading=0
	switch_time=0
	crouch=false
	revive=0
	match_node.last_hit=from
	match_node.fallen=self
	if from:
		from.points+=50
		from.tell(("HEADSHOT" if critical else "DOWNED")+"   +50")
		killer=from
	if human>=0:match_node.sound.play_fx("down")

var killer

func finish_life():
	life=2
	bleed=3.4
	deaths+=1
	if killer:
		killer.kills+=1
		killer.points+=100
		match_node.frags[killer.team]+=1
		killer.tell("ELIMINATION   +100")
		match_node.latest=killer.title+"    /    "+title
		match_node.feed_time=3.1
	killer=null

func revive_by(other,dt):
	if life!=1:return
	revive+=dt*.57
	other.task="REVIVING "+title
	other.progress=revive
	if revive>=1:
		life=0
		hp=health*.62
		safe=1.58
		revive=0
		killer=null
		other.points+=125
		other.rescues+=1
		other.tell("RESCUE   +125")
		other.interacting=false
		if human>=0 or other.human>=0:match_node.sound.play_fx("power")

func step(dt):
	clock+=dt
	marker=maxf(0,marker-dt)
	hurt=maxf(0,hurt-dt)
	fire_wait=maxf(0,fire_wait-dt)
	safe=maxf(0,safe-dt)
	status_sec=maxf(0,status_sec-dt)
	recoil=move_toward(recoil,0,dt*4.6)
	moving=0
	task=""
	progress=0
	interacting=false
	if life:
		bleed-=dt
		revive=maxf(0,revive-dt*.043)
		velocity=Vector3.DOWN*4
		move_and_slide()
		if bleed<=0:
			if life==1:finish_life()
			elif match_node.mode!=0:reset_spawn()
		return
	cooldown=maxf(0,cooldown-dt)
	skill=maxf(0,skill-dt)
	if skill<=0:shield=0
	if switch_time>0:
		switch_time-=dt
		if switch_time<=0:
			weapon=1-weapon
			if camera:mount()
	if reloading>0:
		reloading-=dt
		if reloading<=0:
			var take=mini(CAPACITY[gun()]-rounds[weapon],reserve[weapon])
			rounds[weapon]+=take
			reserve[weapon]-=take
	var c=match_node.controls(self) if human>=0 and not match_node.is_testing else match_node.brain.decide(self,dt)
	var move:Vector2=c.move
	if c.swap and not zombie and switch_time<=0:
		switch_time=.31
		reloading=0
		if human>=0:match_node.sound.play_fx("rack")
	if c.skill:use_skill()
	match_node.interact(self,c.use,dt)
	if c.reload and not interacting:reload_mag()
	slide_ready=maxf(0,slide_ready-dt)
	slide=maxf(0,slide-dt)
	if c.crouch:
		if sprint and slide_ready<=0:
			slide=.59
			slide_ready=1.52
			crouch=false
		else:crouch=not crouch
	if c.jump and is_on_floor():
		velocity.y=6.9
		crouch=false
		slide=0
	sneak=move_toward(sneak,1 if crouch or slide>0 else 0,dt*7)
	body_shape.shape.height=1.84-.58*sneak
	body_shape.position.y=body_shape.shape.height*.5
	ads=move_toward(ads,1 if c.aim and not zombie and reloading<=0 and not interacting else 0,dt*6.4)
	sprint=c.run and not crouch and not c.fire and ads<.2 and move.length()>.32 and not interacting
	var pace=speed*(1.42 if sprint else 1.)*(1.-sneak*.39)*(1.-ads*.31)
	if skill>0 and role in [1,5]:pace*=1.43
	var dir=(basis*Vector3(move.x,0,move.y)).limit_length(1.)
	if slide>0:dir=-basis.z*1.65
	var v=dir*pace*(.22 if interacting else 1.)+forced
	forced=forced.move_toward(Vector3.ZERO,dt*34)
	velocity.x=move_toward(velocity.x,v.x,dt*51)
	velocity.z=move_toward(velocity.z,v.z,dt*51)
	velocity.y-=dt*18
	move_and_slide()
	moving=clampf(Vector2(velocity.x,velocity.z).length()/speed,0.,1.5)
	stride+=dt*moving*10
	if c.fire and not interacting and fire_wait<=0 and reloading<=0 and switch_time<=0:
		if not zombie and rounds[weapon]<=0:
			if reserve[weapon]>0:reload_mag()
			elif rounds[1-weapon]+reserve[1-weapon]>0:switch_time=.27
		else:
			if not zombie:rounds[weapon]-=1
			fire_wait=(.43 if role!=7 else .615) if zombie else CADENCE[gun()]
			if human<0:fire_wait*=1.32
			recoil=1.
			match_node.shoot(self)
			if human>=0:match_node.sound.play_fx("swipe" if zombie else ("heavy" if gun() in [2,3] else "fire"))

func animate(dt):
	var down=life!=0
	if cycle:
		cycle.speed_scale=0 if down else moving*1.51
		if not down and moving<.05:cycle.seek(.2 if idx%2 else .6,true)
	# Overlay one-shot actions after sampling the authored body cycle.
	var fallen=1.0-clampf((bleed-4.68)/.72,0.,1.) if life==1 else (1. if life==2 else 0.)
	var lean=sin(fallen*PI*.5)
	rig.rotation.x=lerpf(rig.rotation.x,lean*1.49+(0.47 if interacting else 0.)-slide*.47,1-exp(-dt*12))
	rig.rotation.z=lean*.23
	rig.position.y=lean*.21-sneak*.41*(1.-lean)+.008*sin(clock*2.7)
	rig.position.z=lean*.58
	if cycle and not down:
		cycle.advance(dt)
		spine.rotation.x+=(-pitch*.44 if not zombie else 0.)+.065*recoil+.108*hurt
		if zombie:arm.rotation.x+=recoil*1.15
		if interacting or reloading>0:arm.rotation.x+=.45+.32*sin(clock*8)
	if not camera:return
	camera.cull_mask=(31 if down else (31^copy_layer)) | (32<<human)
	kit.visible=not down and not (gun()==2 and ads>.83)
	if down:
		var focus=position+Vector3.UP*.66
		var goal=focus+basis.z*3.1+Vector3.UP*1.29+basis.x*.71
		var ray=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(focus,goal,1))
		if ray:goal=ray.position+ray.normal*.18
		camera.position=camera.position.lerp(goal,1.-exp(-dt*6))
		if focus.distance_to(camera.position)>.01:camera.look_at(focus)
		return
	camera.position=eyes()+Vector3.UP*.026*sin(stride*2)*moving
	camera.rotation=Vector3(pitch+recoil*.023+hurt*.042,rotation.y,-.034*slide+sin(stride)*moving*.008)
	camera.fov=lerpf(78,48 if gun()!=2 else 33,ads)+recoil*2.2+(7. if sprint else 0.)
	var lower=sin(PI*clampf(reloading/(1.42 if weapon==0 else 1.06),0,1))+sin(PI*clampf(switch_time/.31,0,1))
	var bob=Vector3(.021*sin(stride),-.017*cos(stride*2),.014*cos(stride))*moving
	var resting=Vector3(.192,-.233,-.426) if not zombie else Vector3(0,-.198,-.352)
	var attack=Vector3(-.14,.087,-.274)*sin(recoil*PI) if zombie else Vector3(0,.011,.041)*recoil
	var pose=resting.lerp(Vector3(0,-.151 if gun()!=4 else -.083,-.42),ads)+attack+bob*(1.-ads*.69)
	pose.y+=sin(clock*2.3)*.005-lower*.14-(.085 if sprint else 0.)-(.15 if interacting else 0.)
	kit.position=pose
	kit.rotation=Vector3(-.078*recoil-(.32 if sprint else 0.)-.33*lower,PI+lower*.63+(.42 if sprint else 0.),lower*.74+.062*slide+sin(stride)*.042*moving)
	if interacting:kit.rotation.z+=.51*sin(clock*6.)
	muzzle.light_energy=2.3 if recoil>.74 and not zombie else 0
