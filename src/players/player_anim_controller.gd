extends Node
class_name PlayerAnimController
const R = preload("res://src/roster.gd")
enum State { IDLE, WALK, SPRINT, ADS, FIRE, RELOAD, SWAP, HACK, FLINCH, DOWN, ABILITY, CROUCH, SLIDE, VAULT, REVIVE }
signal state_changed(previous:State,current:State)
var state := State.IDLE
var age := 0.
var time := 0.
var sway := Vector2.ZERO
var spring_velocity := Vector2.ZERO
var kick := 0.
var impact := 0.
var shoot_time := 0.
var view_fov := 76.
var shake := 1.
var invert := false

func aim_motion(rotation_delta):
	spring_velocity -= Vector2(rotation_delta).limit_length(.16)*4.7

func shot(force):
	kick = force
	shoot_time = .094

func flinch():
	impact = .12

func select_state(a):
	if a.hp<=0: return State.DOWN
	if a.vault>0: return State.VAULT
	if a.slide>0: return State.SLIDE
	if a.saving>0: return State.REVIVE
	if a.hit>.16: return State.FLINCH
	if a.hacking or a.progress>0: return State.HACK
	if a.switch_time>0: return State.SWAP
	if a.reload_left>0: return State.RELOAD
	if shoot_time>0 or a.recovery>0 and a.infected: return State.FIRE
	if a.active>R.DURATION[a.id]-.35: return State.ABILITY
	if a.zoom: return State.ADS
	if a.low: return State.CROUCH
	if Vector2(a.velocity.x,a.velocity.z).length()<.4: return State.IDLE
	return State.SPRINT if a.sprinting else State.WALK

func update(a,dt):
	var next = select_state(a)
	if next!=state:
		state_changed.emit(state,next)
		state = next
		a.rig[0].play_pose(State.keys()[state].to_lower())
		age = 0
	age += dt
	time += dt
	impact = maxf(0,impact-dt)
	kick = move_toward(kick,0,dt*.69)
	shoot_time = maxf(0,shoot_time-dt)
	spring_velocity += (-sway*164.-spring_velocity*21.)*dt
	sway += spring_velocity*dt
	var rig = a.rig
	var zombie = a.infected
	var gait = clampf(Vector2(a.velocity.x,a.velocity.z).length()/5.,0.,1.)
	a.walk += gait*dt*(17. if a.sprinting else 11.4)
	var step = sin(a.walk)*gait
	var breathing = sin(2.4*time+a.id)
	var fall = smoothstep(0.,.68,age) if state==State.DOWN else 0.
	var crouch = float(a.low and a.hp>0)
	var stride = preload("res://src/players/locomotion.gd").sample(a.walk,a.low,a.sprinting,gait)
	# The procedural rig is rooted at the soles. Keep the hip above the floor.
	rig[0].position = Vector3(.74*fall,.086*fall-.52*crouch,0.)
	rig[0].rotation.x = -.13*sin(fall*PI)
	rig[0].rotation.y = .33*fall
	rig[0].rotation.z = 1.47*fall
	rig[0].visible = not a.hidden()
	var action = clampf(a.active/R.DURATION[a.id],0,1)
	rig[1].position.y = 1.+absf(step)*.026+breathing*.005
	rig[1].rotation.x = (-.23 if zombie else -.046)-(.18 if a.sprinting else 0.)+a.hit*.38
	rig[1].rotation.z = .051*step
	if not rig[0].head_attachment: rig[2].rotation.x = -.11*a.pitch+.028*breathing+.39*action
	var l = reload_pose(a)
	var sw = sin(a.switch_time/.52*PI)
	rig[7].rotation = Vector3(.6*l+kick+.05*step,.13-.28*l,-.63*l+step*.069)
	if not rig[0].grip_attachment: rig[7].position.y = .337-.16*sw-.082*float(a.sprinting)
	for i in 2:
		var s = i*2-1
		rig[3][i].rotation.x = s*step*(.85 if a.sprinting else .58)+.13*gait
		rig[5][i].rotation.x = -maxf(0.,cos(a.walk)*s)*gait*.88-.087
		var swing = -s*step
		if zombie:
			var attack = sin(clampf(a.recovery/R.DELAY[a.id],0.,1.)*PI)
			rig[4][i].rotation.x = .43+.21*swing+attack*.96+action*.72
			rig[6][i].rotation.x = .72-.38*attack+.28*action
		else:
			rig[4][i].rotation.x = (.42 if i else 1.05)+.53*l-.62*sw+kick*.8
			rig[6][i].rotation.x = (1.52 if i else .73)+(.34*l if i else -.77*l)
		if state==State.HACK or state==State.REVIVE:
			rig[4][i].rotation.x = 1.11+.19*sin(9.*time+i)
			rig[6][i].rotation.x = .71+sin(time*7)*.27
		elif state==State.SPRINT:
			rig[4][i].rotation.x -= .32-.22*swing

		if crouch>0:
			rig[3][i].rotation.x = 1.23+.17*step*s
			rig[5][i].rotation.x = -2.22
		if not zombie and state!=State.DOWN:
			rig[3][i].rotation.x = lerpf(rig[3][i].rotation.x,stride[i*2],gait*.72)
			rig[5][i].rotation.x = lerpf(rig[5][i].rotation.x,stride[i*2+1],gait*.72)
		if state==State.SLIDE:
			rig[3][i].rotation.x = 1.16+.16*s
			rig[5][i].rotation.x = -.44
			rig[1].rotation.x = .31
		if state==State.VAULT:
			rig[3][i].rotation.x = .77+s*.38
			rig[5][i].rotation.x = -1.18
			rig[4][i].rotation.x = .92
		if state==State.ABILITY and zombie:
			var wind = sin(PI*minf(1.,age/.35))
			rig[4][i].rotation.z = s*wind*[.45,1.,1.38,.8][a.id-4]
			rig[1].rotation.x += .1*wind*(1 if a.id==6 else -1)
		elif zombie:
			rig[4][i].rotation.z = 0.
			rig[1].rotation.z += (.015+.008*(a.id-4))*sin(time*3.+a.id)
		if fall>0:
			rig[4][i].rotation.x *= 1.-fall
			rig[3][i].rotation.x += .34*s*fall
			rig[5][i].rotation.x -= .45*fall

	if not zombie and state not in [State.HACK,State.REVIVE,State.DOWN,State.VAULT]:
		rig[0].grip(rig,l)
	elif not zombie:
		for i in 2:
			rig[4][i].rotation.y = 0.
			rig[6][i].rotation.y = 0.

func reload_pose(a):
	return sin(PI*clampf(a.reload_left/a.reload_duration(),0,1))

func camera_pose(a,view,item,dt):
	var fallen = smoothstep(0.,.68,age) if a.hp<=0 else 0.
	var run = state==State.SPRINT
	var speed = minf(Vector2(a.velocity.x,a.velocity.z).length()/5.,1.)
	var bob = Vector3(.011*sin(a.walk),.009*cos(a.walk*2.),0)*speed*(2.15 if run else 1.)
	var noise = sin(time*179)*impact*shake
	view.position = a.eye()+Vector3.UP*(bob.y*.43-.99*fallen)
	view.rotation = Vector3(a.pitch+kick*.47+noise*.11,a.rotation.y,noise*.21+fallen*1.06+sin(time*14)*.029*float(a.fatigue>0))
	var fov = (27. if a.weapon_id()==3 else 52.) if a.zoom else view_fov+(9. if run else 0.)
	view.fov = lerpf(view.fov,fov+kick*28,1.-exp(-dt*14.))
	item.visible = a.hp>0 and not (a.zoom and a.weapon_id()==3)
	var pos = Vector3(.206,-.221,-.543)
	var rot = Vector3(kick,-.061,0)
	var sw = sin(a.switch_time/.52*PI)
	var l = reload_pose(a)
	if a.infected:
		var arc = sin(PI*clampf(a.recovery/R.DELAY[a.id],0,1))
		pos = Vector3(0,-.226+arc*.103,-.389-arc*.23)
		rot = Vector3(arc*.22,arc*.35,0.)
	else:
		if a.slot==1: pos = Vector3(.124,-.174,-.584)
		if a.zoom:
			pos = Vector3(0,-.131 if a.slot==0 else -.061,-.568)
			rot.y = 0.
		var gun = item.get_node("Firearm")
		gun.get_node("Magazine").position.y = (-.14 if a.slot==0 else -.181)-pow(l,3)*.314
		var hand = item.get_node("SupportArm")
		hand.position = gun.get_node("Support").position+Vector3(.018,-.29*l,.195*l)
		rot += Vector3(.26*l,-.35*l,-.85*l)
	if a.slide>0:
		view.rotation.z -= .09
		rot.z -= .39
	if a.vault>0:
		rot.x -= 1.12*sin(PI*a.vault/.46)
	if run: rot += Vector3(-.29,.68,.34)
	if state==State.HACK or state==State.REVIVE:
		pos += Vector3(0,-.19,-.04)
		rot.x -= .36+.085*sin(time*12)
	pos += Vector3(sway.x,-sway.y+sin(time*2.4)*.003-.39*sw,kick)+bob*(.14 if a.zoom else 1.)
	rot.x -= sw*.93
	rot.z += noise*.26
	var blend = 1.-exp(-dt*23)
	item.position = item.position.lerp(pos,blend)
	item.rotation = item.rotation.lerp(rot,blend)
