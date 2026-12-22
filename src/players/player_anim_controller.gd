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
const Arms = preload("res://src/players/first_person_arms.gd")
var stride_weight := 0.
var lean := 0.
var running := 0.
var burst := 0.
var footfall := false
var land := 0.
var last_y := 0.
var aid := 0.
var kneel := 0.
var sight := 0.
var crouch_height := 0.
var roll := 0.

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
	var h = minf(dt,.04)
	spring_velocity += (-sway*164.-spring_velocity*21.)*h
	sway = (sway+spring_velocity*h).limit_length(.042)
	var rig = a.rig
	var zombie = a.infected
	var planar = Vector3(a.velocity.x,0,a.velocity.z)
	var local = a.basis.inverse()*planar
	var movement = clampf(planar.length()/R.SPEED[a.id],0.,1.)
	if a.hp<=0 or a.slide>0 or a.vault>0 or absf(a.velocity.y)>.65: movement = 0.
	var blend = 1.-exp(-dt*13.) if dt>0. else 1.
	stride_weight = lerpf(stride_weight,movement,blend)
	lean = lerpf(lean,clampf(local.x/R.SPEED[a.id],-1.,1.),blend)
	running = lerpf(running,float(a.sprinting),blend)
	burst = lerpf(burst,float(a.rush>0.),blend)
	kneel = lerpf(kneel,float(a.saving>0),blend)
	var lift = smoothstep(.49,1.,a.rescuer.saving/a.rescuer.rescue_duration()) if a.aided() else 0.
	aid = lerpf(aid,lift,blend)
	land = move_toward(land,0.,dt*.39)
	if last_y< -2. and a.is_on_floor(): land = minf(.065,-last_y*.008)
	last_y = a.velocity.y
	var gait = stride_weight
	var rate = (7.4+3.1*gait+3.55*running+2.7*burst)*minf(1.,gait*1.65)
	var last_phase = floori(a.walk/PI)
	a.walk += rate*dt*(-1 if local.z>.15 else 1)
	footfall = last_phase!=floori(a.walk/PI) and gait>.23
	var step = sin(a.walk)*gait
	var breathing = sin(2.4*time+a.id)
	var rise = smoothstep(0.,.56,a.rise)
	var fall = smoothstep(0.,.68,age)*(1.-.52*aid) if state==State.DOWN else .48*rise
	var crouch = maxf(float(a.low and a.hp>0),kneel)
	var stride = preload("res://src/players/locomotion.gd").sample(a.walk,a.low,a.sprinting,gait)
	# The procedural rig is rooted at the soles. Keep the hip above the floor.
	rig[0].position = Vector3(.74*fall+step*.021,.115*fall-.52*crouch-.18*rise,0.)
	rig[0].rotation.x = -.13*sin(fall*PI)
	rig[0].rotation.y = .33*fall
	if a.patient and kneel>.01:
		var facing = a.to_local(a.patient.rig[1].global_position)
		rig[0].rotation.y = atan2(-facing.x,-facing.z)*kneel
	rig[0].rotation.z = 1.47*fall
	rig[0].visible = not a.hidden()
	var action = clampf(a.active/R.DURATION[a.id],0,1)
	rig[1].position.y = 1.+absf(step)*.026+breathing*.005
	rig[1].rotation.x = (-.23 if zombie else -.046)-(.18 if a.sprinting else 0.)+a.hit*.38
	rig[1].rotation.z = .045*step-.061*lean
	rig[1].rotation.y = -.068*step
	rig[1].rotation.x -= kneel*(.62+.095*sin(a.saving*13.))+.16*burst+.18*rise
	if not rig[0].head_attachment: rig[2].rotation.x = -.11*a.pitch+.028*breathing+.39*action
	var l = reload_pose(a)
	var sw = sin(a.switch_time/.52*PI)
	rig[7].visible = kneel<.27 and fall<.33
	rig[7].rotation = Vector3(.6*l+kick+.05*step,.13-.28*l,-.63*l+step*.069)
	if not rig[0].grip_attachment: rig[7].position.y = .337-.16*sw-.082*running
	for i in 2:
		var s = i*2-1
		rig[3][i].rotation.x = s*step*(.85 if a.sprinting else .58)+.13*gait
		rig[5][i].rotation.x = -maxf(0.,cos(a.walk)*s)*gait*.88-.087
		var swing = -s*step
		rig[3][i].rotation.z = lean*.31*swing
		rig[3][i].rotation.y = -lean*.32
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
		if state!=State.DOWN:
			rig[3][i].rotation.x = lerpf(rig[3][i].rotation.x,stride[i*2],gait*.83)
			rig[5][i].rotation.x = lerpf(rig[5][i].rotation.x,stride[i*2+1],gait*.83)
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
		if kneel>.03:
			rig[3][i].rotation.x = lerpf(rig[3][i].rotation.x,.32 if i else 1.52,kneel)
			rig[5][i].rotation.x = lerpf(rig[5][i].rotation.x,-1.91 if i else -1.67,kneel)
		if fall>0:
			rig[4][i].rotation.x *= 1.-fall
			rig[3][i].rotation.x += .34*s*fall
			rig[5][i].rotation.x -= .45*fall

	if state==State.REVIVE and a.patient:
		var goal = a.patient.rig[1].global_position+Vector3.UP*.14
		for i in 2:
			var push = .061*sin(a.saving*13.+i*.47)
			rig[0].reach(rig,i,rig[1].to_local(goal)+Vector3((i-.5)*.17,push,0))
	elif a.aided():
		var reach = rig[1].to_local(a.rescuer.eye()-Vector3.UP*.61)
		rig[0].reach(rig,1,reach)
		rig[3][0].rotation.x += .87*aid
		rig[5][0].rotation.x -= .88*aid
	elif not zombie and state not in [State.HACK,State.REVIVE,State.DOWN,State.VAULT]:
		rig[0].grip(rig,l)
	elif not zombie:
		for i in 2:
			rig[4][i].rotation.y = 0.
			rig[6][i].rotation.y = 0.

func reload_pose(a):
	return sin(PI*clampf(a.reload_left/a.reload_duration(),0,1))

func camera_pose(a,view,item,dt):
	var blend = 1.-exp(-dt*17.)
	sight = lerpf(sight,float(a.zoom),blend)
	crouch_height = lerpf(crouch_height,float(a.low),blend)
	roll = lerpf(roll,float(a.slide>0),blend)
	var fallen = smoothstep(0.,.68,age) if a.hp<=0 else smoothstep(0.,.56,a.rise)*.67
	var stride = stride_weight*(1.-sight*.79)
	var weight = stride*(1.+.54*running+.28*burst)
	var foot = sin(a.walk)
	var step = cos(2.*a.walk)
	var pulse = sin(a.saving*13.)
	var noise = sin(time*179.)*impact*shake
	var bob = Vector3(.014*foot,-.011*step,.007*sin(a.walk*2.))*weight
	var height = 1.57-.56*maxf(crouch_height,kneel)-.99*fallen
	view.position = a.global_position+Vector3.UP*(height+(bob.y*.64-land)*shake)+a.basis.x*bob.x*.6*shake
	var tilt = (-.008*foot*weight-.018*lean+noise*.21)*shake
	view.rotation = Vector3(a.pitch+kick*.43+noise*.11-.63*kneel-land*.43*shake,a.rotation.y,
		tilt+fallen*1.06-.078*roll+sin(time*14.)*.029*float(a.fatigue>0))
	if a.patient and kneel>.01:
		var facing = a.patient.rig[1].global_position-a.position
		view.rotation.y = lerp_angle(view.rotation.y,atan2(-facing.x,-facing.z),kneel)
		view.rotation.x = lerpf(view.rotation.x,atan2(facing.y+.19-height,maxf(.45,Vector2(facing.x,facing.z).length()))+.019*pulse,kneel)
	var target_fov = (27. if a.weapon_id()==3 else 52.) if a.zoom else view_fov+7.*running+6.*burst
	view.fov = lerpf(view.fov,target_fov+kick*26.,1.-exp(-dt*14.))
	item.visible = a.hp>0 and not (a.zoom and a.weapon_id()==3)
	var sidearm = a.slot==1
	var pos = Vector3(.129,-.143,-.646) if sidearm else Vector3(.194,-.181,-.635)
	var rot = Vector3(kick*.79,.09,0.)
	var sw = sin(a.switch_time/.52*PI)
	var reload_t = 1.-clampf(a.reload_left/a.reload_duration(),0.,1.) if a.reload_left>0 else 0.
	if a.infected:
		var arc = sin(PI*clampf(a.recovery/R.DELAY[a.id],0,1))
		pos = Vector3(0,-.226+arc*.103,-.389-arc*.23)
		rot = Vector3(arc*.22,arc*.35,0.)
		for i in item.get_child_count():
			var limb = item.get_child(i)
			var side = i*2.-1.
			limb.position = Vector3(side*(.312-.199*kneel),.071+.05*side*foot*weight-.026*kneel*pulse,-.128+.069*side*foot*weight-.13*kneel)
			limb.rotation.x = 2.3+.16*side*foot*weight+.53*kneel
	else:
		pos = pos.lerp(Vector3(0,-.061 if sidearm else -.131,-.568),sight)
		rot.y *= 1.-sight
		rot += Arms.reload_angles(reload_t)
		var lifting = smoothstep(0.,.13,reload_t)-smoothstep(.59,.75,reload_t)
		var pull = smoothstep(.59,.715,reload_t)-smoothstep(.84,.99,reload_t)
		pos += Vector3(.077,.071,.06)*lifting+Vector3(-.052,.014,.078)*pull
		if sidearm: pos.x -= .075*lifting
		rot += Vector3(-.24,.56,.27)*running+Vector3(.88,-.36,-.61)*burst
		pos += Vector3(-.043,-.021,.028)*running+Vector3(.102,-.043,.031)*burst
	rot.z -= .34*roll
	if a.vault>0: rot.x -= 1.12*sin(PI*a.vault/.46)
	if state==State.HACK:
		pos.y -= .19
		rot.x -= .36+.085*sin(time*12)
	pos += Vector3(.16,-.37,.1)*kneel
	pos += Vector3(sway.x,-sway.y+sin(time*2.4)*.003-.39*sw-land*.68-.26*fallen,kick*.76)+bob
	rot += Vector3(-sw*.93+step*weight*.012,-.018*foot*weight,noise*.26-.045*lean-.021*weight*foot)
	# Scale the complete first-person rig into the near plane to avoid clipping in cover.
	const SCALE = .34
	item.scale = Vector3.ONE*SCALE
	item.position = item.position.lerp(pos*SCALE,1.-exp(-dt*27.))
	item.rotation = item.rotation.lerp(rot,1.-exp(-dt*28.))
	if not a.infected: item.pose(reload_t,kick,kneel,pulse)
