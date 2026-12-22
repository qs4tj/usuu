extends RefCounted
# One physical input source, one viewport, one first-person weapon.
const R = preload("res://src/roster.gd")
var game
var actor
var cam
var hand
var hud
var device := -1
var index := 0
var held := {}
var mouse := false
var tapped := false
var pad_axes = [0.,0.,0.,0.,0.,0.]
var shown_slot := -1
var spectating
var watching := false
var assist = preload("res://src/players/aim_assist.gd").new()
var pending := -1
var role_hint := 0.
var last_click := -10.

func layers(n,mask):
	if n is GeometryInstance3D: n.layers = mask
	for child in n.get_children(): layers(child,mask)

func setup(match_node,unit,camera,display,pad,seat):
	game = match_node
	actor = unit
	cam = camera
	hud = display
	device = pad
	index = seat
	hud.view = self
	hud.configure_sight(actor.infected)
	actor.human = true
	spectating = actor
	cam.environment = game.environment
	cam.near = .018
	cam.far = 180
	cam.current = true
	isolate_body()
	refresh_model()
	actor.animator.camera_pose(actor,cam,hand,1.)

func isolate_body():
	var seat = index
	layers(actor.rig[0],2<<seat)
	# Only hide the upper body in first person. Lower limbs use the world layer
	# and the same hip, knee and boot geometry in all players' cameras.
	for thigh in actor.rig[3]: layers(thigh,1)
	for leg in actor.rig[0].leg_meshes: leg.layers = 1
	cam.cull_mask = (31 & ~(2<<seat)) | (32<<seat)

func role_keys():
	if device==-3: return "CONNECT A CONTROLLER"
	if device>=0: return "D-PAD LEFT / RIGHT"
	return "[ / ]" if device==-2 else "Z / X"

func select_role(e):
	var direction = 0
	if e is InputEventJoypadButton and e.pressed and e.device==device:
		direction = int(e.button_index==JOY_BUTTON_DPAD_RIGHT)-int(e.button_index==JOY_BUTTON_DPAD_LEFT)
	elif device in [-1,-2] and e is InputEventKey and e.pressed and not e.echo:
		direction = int(e.physical_keycode==(KEY_X if device==-1 else KEY_BRACKETRIGHT))-int(e.physical_keycode==(KEY_Z if device==-1 else KEY_BRACKETLEFT))
	if not direction: return
	var base = 4 if actor.infected else 0
	var choice = pending if pending>=0 else actor.id
	choice = base+posmod(choice+direction,4)
	choose_role(choice)

func choose_role(choice):
	if choice<0 or choice>7 or (choice>=4)!=actor.infected: return
	pending = choice if choice!=actor.id else -1
	if game.versus: game.deathmatch.roles[index] = choice
	else: game.seats[index] = choice
	role_hint = 2.5
	if game.state=="intro" or game.state=="pause" and game.pause_origin=="intro": apply_role()
	game.audio("tick")

func apply_role():
	if pending<0: return
	if (game.state=="intro" or game.state=="pause" and game.pause_origin=="intro") and not game.versus:
		for bot in game.soldiers:
			if bot.id==pending and not bot.human:
				bot.equip_role(actor.id)
				break
	actor.equip_role(pending)
	pending = -1
	isolate_body()
	refresh_model()
	assist.tracked = null

func refresh_model():
	if is_instance_valid(hand): hand.free()
	shown_slot = actor.slot
	hand = game.models.viewmodel(cam,actor.weapon_id())
	hand.position = Vector3(0,-.46,-.55)*.34
	layers(hand,32<<index)
	if not actor.infected:
		var socket = actor.rig[7]
		for child in socket.get_children(): child.free()
		game.models.weapon(socket,actor.weapon_id()).scale *= .77
		actor.rig[3][1].get_node("Holstered").visible = actor.weapon_id()<8
		layers(socket,2<<index)

func clear_inputs():
	mouse = false
	tapped = false
	held.clear()
	pad_axes.fill(0.)
	actor.sprinting = false
	actor.rush = 0.
	last_click = -10.
	actor.hold = false
	actor.interact_time = 0.

func turn(delta):
	var factor = game.settings.ads*.01 if actor.zoom else 1.
	actor.rotation.y -= delta.x*factor
	actor.pitch = clampf(actor.pitch-delta.y*factor*(-1 if game.settings.invert else 1),-1.4,1.4)
	actor.animator.aim_motion(delta)

func input(e):
	select_role(e)
	if actor.hp<=0 or actor.vault>0: return
	var k = -1
	var b = -1
	var alt = device==-2
	if e is InputEventJoypadMotion or e is InputEventJoypadButton:
		if e.device!=device: return
		if e is InputEventJoypadMotion:
			if e.axis<6: pad_axes[e.axis] = e.axis_value
			return
		b = e.button_index
	else:
		if device>=0: return
		if e is InputEventMouseMotion:
			if not alt and not actor.hacking: turn(e.relative*.00045*game.settings.sensitivity)
			return
		if e is InputEventMouseButton and not alt:
			if e.button_index==MOUSE_BUTTON_LEFT:
				mouse = e.pressed
				tapped = tapped or mouse
			if e.button_index==MOUSE_BUTTON_RIGHT: held["aim"] = e.pressed
			return
		if not e is InputEventKey or e.echo: return
		k = e.physical_keycode
		held[k] = e.pressed
	var interact = b==JOY_BUTTON_X or k==(KEY_ENTER if alt else KEY_E)
	if interact:
		actor.hold = e.pressed
		if e.pressed:
			actor.interact_time = 0
			if actor.hacking: game.puzzle(actor)
			elif not game.near_goal(actor) and not actor.patient: game.reload_gun(actor)
		elif actor.interact_time<.34 and not actor.hacking and not actor.patient: game.reload_gun(actor)
	if not e.pressed or actor.saving>0: return
	if actor.hacking:
		if b==JOY_BUTTON_B or k==KEY_ESCAPE: actor.hacking = false
		return
	if k==KEY_R and not alt: game.reload_gun(actor)
	if b==JOY_BUTTON_Y or k==(KEY_O if alt else KEY_F):
		if not actor.infected and actor.switch_time<=0:
			actor.switch_time = .52
			actor.switch_pending = true
			actor.reload_left = 0
			game.audio("swap")
	if b==JOY_BUTTON_LEFT_STICK or k==(KEY_U if alt else KEY_SHIFT):
		if game.elapsed-last_click<.36 and actor.rush_wait<=0. and not actor.low and actor.fatigue<=0. and actor.reload_left<=0. and not actor.zoom:
			actor.rush = actor.RUSH_DURATION
		actor.sprinting = true
		last_click = game.elapsed
	if b==JOY_BUTTON_LEFT_SHOULDER or k==(KEY_P if alt else KEY_Q): game.skill(actor)
	if b==JOY_BUTTON_B or k==(KEY_M if alt else KEY_CTRL): game.mobility.duck(actor)
	if b==JOY_BUTTON_A or k==(KEY_Y if alt else KEY_SPACE): game.mobility.jump(actor)

func stick(offset):
	var v = Vector2(pad_axes[offset],pad_axes[offset+1])
	var dead = game.settings.deadzone*.01
	return v.normalized()*pow(clampf((v.length()-dead)/(1.-dead),0,1),1.42)

func keys(left,right,up,down):
	return Vector2(int(held.get(right,false))-int(held.get(left,false)),int(held.get(down,false))-int(held.get(up,false)))

func control(dt):
	var a = actor
	var v = stick(0)
	var look = stick(2)
	var shoot = mouse or tapped or pad_axes[5]>.32
	if device==-1: v = keys(KEY_A,KEY_D,KEY_W,KEY_S)
	if device==-2:
		v = keys(KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN)
		look = keys(KEY_J,KEY_L,KEY_I,KEY_K)
		shoot = held.get(KEY_H,false)
	var selected_patient = game.squad.rescue_target(game,a,2.35)
	if selected_patient!=a.patient: a.saving = 0.
	a.patient = selected_patient
	if a.hold and a.patient:
		shoot = false
		v = Vector2.ZERO
	if a.hold:
		a.interact_time += dt
		if not a.patient and game.near_goal(a) and not game.door_open and not a.hacking and a.interact_time>.34:
			game.puzzle(a)
	a.zoom = not (a.hold and a.patient) and not a.hacking and not a.infected and a.switch_time<=0 and a.reload_left<=0 and (pad_axes[4]>.32 or held.get("aim",false) or device==-2 and held.get(KEY_N,false))
	if a.low or v.length()<.13 or a.zoom or shoot or a.hacking or a.reload_left>0 or a.fatigue>0 or a.vault>0 or a.switch_time>0:
		a.sprinting = false
	if not a.sprinting or v.y>-.36: a.rush = 0.
	if a.rush>0 and a.rush_wait<=0: a.rush_wait = a.RUSH_COOLDOWN
	look = assist.apply(self,look,v,dt)
	if not a.hacking and a.saving<=0.: turn(look*dt*(1.4+.36*game.settings.sensitivity))
	var dir = a.basis*Vector3(v.x,0,v.y).limit_length()
	game.move_actor(a,Vector3.ZERO if a.hacking else dir*(1.96 if a.rush>0 else (1.55 if a.sprinting else (.67 if a.zoom else 1.))),dt)
	if a.vault<=0 and not a.hacking and not (game.door_open and game.near_goal(a) and a.hold) and shoot:
		game.attack(a,-(a.basis*Basis(Vector3.RIGHT,a.pitch)).z)
	tapped = false
	if a.hacking: a.phase += dt*(.63+a.locks*.093)
	if a.animator.footfall and a.is_on_floor() and a.slide<=0:
		game.audio("step",null,-13)

var death_view := false
var death_target := Vector3.ZERO
var death_back := Vector3.BACK

func show_fall(dt):
	var rag = actor.fall_rig
	var t = rag.age
	if not death_view:
		death_view=true
		death_back=actor.global_basis.z.slide(Vector3.UP).normalized()
		death_target=rag.focus()
	watching=false
	spectating=actor
	hand.hide()
	cam.cull_mask=31
	death_target=death_target.lerp(rag.focus(),1.-exp(-dt*15.))
	var point=death_target+Vector3.UP*.1
	var rise=smoothstep(.0,.58,t)
	var offset=death_back*(1.94+rise*.32)+Vector3.UP*(.65+.63*rise)
	var eye=point+offset+actor.basis.x*(.39+.35*rise)
	# Leave clearance beside the lens when passing a doorway or container.
	var clearance=1.
	for lateral in [0.,.24,-.24]:
		var shift=actor.basis.x*lateral
		var wall=game.ray_line(point+shift,eye+shift)
		if wall: clearance=minf(clearance,(wall.position-shift).distance_to(point)/point.distance_to(eye))
	if clearance<1.:
		eye = point.lerp(eye,clearance*.91)
		if eye.distance_to(point)<1.24:
			var high=point+Vector3.UP*2.28+death_back*.38
			var ceiling=game.ray_line(point,high)
			if ceiling: high=ceiling.position.lerp(point,.1)
			if high.distance_to(point)>eye.distance_to(point): eye=high
	if eye.distance_to(point)>.035:
		cam.look_at_from_position(eye,point,Vector3.UP if absf(eye.direction_to(point).y)<.999 else death_back)
	cam.fov=lerpf(cam.fov,61.,1.-exp(-dt*12.))

func update(dt):
	role_hint = maxf(0.,role_hint-dt)
	if actor.slot!=shown_slot: refresh_model()
	if actor.hp<=0 and actor.fall_rig and not actor.aided() and (game.versus or actor.fall_rig.age<2.35 or not game.soldiers.any(func(unit): return unit.team==actor.team and unit.hp>0)):
		show_fall(dt)
		return
	if death_view:
		death_view=false
		cam.cull_mask=(31 & ~(2<<index)) | (32<<index)
	if actor.aided():
		watching = false
		spectating = actor
		hand.hide()
		var focus = actor.rescuer.rig[2].global_position
		var point = actor.position+Vector3.UP*(.43+.4*actor.animator.aid)
		var away = (actor.position-actor.rescuer.position).slide(Vector3.UP).normalized()
		var cushion = point+away*.52+away.cross(Vector3.UP)*.29
		var wall = game.ray_line(point,cushion)
		cam.position = wall.position.lerp(point,.15) if wall else cushion
		cam.fov = lerpf(cam.fov,78.,1.-exp(-dt*12.))
		cam.look_at(focus-Vector3.UP*.11)
		cam.rotate_object_local(Vector3.BACK,.36*(1.-actor.animator.aid))
		return
	if actor.hp<=0 and actor.animator.state==actor.animator.State.DOWN and actor.animator.age>.82:
		for a in game.soldiers:
			if a.team==actor.team and a.hp>0:
				spectating = a
				watching = true
				cam.position = a.eye()+a.basis.z*2.+Vector3.UP*.65
				cam.look_at(a.eye()-a.basis.z*4.)
				hand.visible = false
				return
	actor.animator.camera_pose(actor,cam,hand,dt)
