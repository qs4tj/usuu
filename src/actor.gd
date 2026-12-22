extends CharacterBody3D
const R = preload("res://src/roster.gd")
var game
var hull
var low := false
var slide := 0.
var slide_wait := 0.
var glide := Vector3.ZERO
var vault := 0.
var from := Vector3.ZERO
var to := Vector3.ZERO
var patient
var saving := 0.
var rescuer
var rise := 0.
var rush := 0.
var rush_wait := 0.
const RUSH_DURATION = 2.4
const RUSH_COOLDOWN = 5.4
var revived := false
var bleed := 0.
var protect := 0.
var saves := 0
var hits_head := 0
var deaths := 0
var objective_score := 0
var shots := 0
var landed := 0
var footprint := 0.
var id:int
var infected:bool
var hp:float
var ammo:int
var cooldown := 0.
var active := 0.
var reload_left := 0.
var fatigue := 0.
var recovery := 0.
var hit := 0.
var walk := 0.
var plan_time := -1.
var flank = 4.7
var think := 0.
var destination := Vector3.ZERO
var target
var rig
var kills := 0
var progress := 0.
var dash := Vector3.ZERO
var rng := RandomNumberGenerator.new()

var team := 0
var tag := ""
var respawn := 0.
var killer := ""
var reward := ""
var reward_until := 0.
var ping_until := 0.

func setup(index,spawn,models,side=-1):
	id = index
	infected = id>=4
	team = int(infected) if side<0 else side
	tag = R.CALL[id]
	hp = R.HP[id]
	ammo = R.MAG[id]
	collision_layer = 2<<team
	collision_mask = 1
	floor_snap_length = .3
	position = spawn
	var c = CollisionShape3D.new()
	add_child(c)
	hull = c
	c.shape = CapsuleShape3D.new()
	c.shape.radius = .355
	c.shape.height = 1.9
	c.position.y = .95
	rotation.y = PI*.5 if infected else -PI*.5
	models.team_style = side
	rig = models.body(self,id)
	models.team_style = -1
	clips[0] = ammo
	reserve[0] = ammo*6
	if not infected:
		clips[1] = R.MAG[id+8]
		reserve[1] = clips[1]*5
	animator = preload("res://src/players/player_anim_controller.gd").new()
	add_child(animator)
	head_box = preload("res://src/combat/hitbox.gd").new()
	rig[2].add_child(head_box)
	head_box.bind(self,true)
	body_box = preload("res://src/combat/hitbox.gd").new()
	add_child(body_box)
	body_box.bind(self,false)
	if game and not game.bots_only: rng.randomize()
	else: rng.seed = id*97+211
	think = id*.019

func rescue_duration():
	return 1.4 if id==2 else 2.35

func aided():
	return rescuer!=null and rescuer.patient==self and rescuer.hp>0 and rescuer.saving>0 and bleed>0

# Retain the player, team, statistics and collision objects when changing kit.
func equip_role(next_id):
	clear_fall()
	if next_id==id or (next_id>=4)!=infected: return
	var old = rig[0]
	id = next_id
	tag = R.CALL[id]+(tag.substr(tag.find("-")) if "-" in tag else "")
	game.models.team_style = team if game.versus else -1
	rig = game.models.body(self,id)
	game.models.team_style = -1
	head_box.reparent(rig[2],false)
	old.free()
	active = 0.
	cooldown = minf(cooldown,R.COOL[id])
	slot = 0
	ammo = R.MAG[id]
	clips = [ammo,0 if infected else R.MAG[8+id]]
	reserve = [ammo*6,clips[1]*5]
	switch_time = 0.
	switch_pending = false
	reload_left = 0.
	zoom = false
	if hp>0: hp = R.HP[id]
	animator.update(self,0.)

func eye():
	return global_position+Vector3.UP*(1.01 if low else 1.57)

func hidden():
	return id==7 and active>0

var head_box
var body_box
var animator
var slot := 0
var clips := [0,12]
var reserve := [0,60]
var switch_time := 0.
var switch_pending := false
var sprinting := false
var pitch := 0.
var zoom := false
var hacking := false
var locks := 0
var phase := 0.
var hold := false
var interact_time := 0.
var human := false
var marker := 0.
var stop_time := 0.
var score := 0

func weapon_id():
	return id if slot==0 else 8+id

func reload_duration():
	return [1.14,1.72,1.31,1.19][id] if slot else [1.42,1.94,1.29,1.82,1.,1.,1.,1.][id]

var fall_rig
func fall_from(source):
	clear_fall()
	if not rig[0].skeleton: return
	var rag = preload("res://src/players/fall_rig.gd").new()
	add_child(rag)
	rag.start(self,source)
	fall_rig = rag
	rig[0].physics_pose = rag
	animator.state = animator.State.DOWN
	animator.age = 0.

func clear_fall():
	if not is_instance_valid(fall_rig): return
	var host = rig[0]
	host.physics_pose = null
	if aided(): host.capture_recovery()
	host.skeleton.reset_bone_poses()
	fall_rig.free()
	fall_rig = null
	var holster = rig[3][1].get_node_or_null("Holstered")
	if holster: holster.visible = slot==0

func animate(dt):
	if fall_rig and (hp>0 or aided()): clear_fall()
	for key in [&"rush",&"rush_wait",&"rise",&"bleed",&"protect",&"cooldown",&"active",&"fatigue",&"recovery",&"hit",&"marker"]:
		set(key,maxf(0,get(key)-dt))
	if reload_left>0:
		reload_left = maxf(0,reload_left-dt)
		if reload_left<=0:
			var amount = mini(reserve[slot],R.MAG[weapon_id()]-ammo)
			ammo += amount
			reserve[slot] -= amount
	if switch_time>0:
		switch_time = maxf(0,switch_time-dt)
		if switch_pending and switch_time<.26:
			clips[slot] = ammo
			slot = 1-slot
			ammo = clips[slot]
			switch_pending = false
	if fall_rig:
		animator.age += dt
		fall_rig.tick(dt)
	else:
		animator.update(self,dt)
