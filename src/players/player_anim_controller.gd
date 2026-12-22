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
var motion = preload("res://src/players/body_motion.gd").new()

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
	var moving = smoothstep(.07,R.SPEED[a.id]*.57,planar.length())
	if a.hp<=0 or a.slide>0 or a.vault>0 or absf(a.velocity.y)>.65 or a.saving>0: moving=0.
	var blend = 1.-exp(-dt*13.) if dt>0. else 1.
	stride_weight = lerpf(stride_weight,moving,blend)
	lean = lerpf(lean,clampf(local.x/R.SPEED[a.id],-1.,1.),blend)
	running = lerpf(running,float(a.sprinting and moving>0),blend)
	burst = lerpf(burst,float(a.rush>0. and moving>0),blend)
	kneel = lerpf(kneel,float(a.saving>0),blend)
	var lift = smoothstep(.49,1.,a.rescuer.saving/a.rescuer.rescue_duration()) if a.aided() else 0.
	aid = lerpf(aid,lift,blend)
	land = move_toward(land,0.,dt*.39)
	if last_y< -2. and a.is_on_floor(): land = minf(.065,-last_y*.008)
	last_y = a.velocity.y
	var last_phase = floori(a.walk/PI)
	# Match support time to distance at walking speed, then blend to a
	# shorter ground contact interval and a flight phase at full speed.
	var speed = planar.length()
	var rate = clampf(steps_per_second(speed)*PI,2.4,15.6)+.82*burst
	a.walk += rate*dt*stride_weight
	footfall = last_phase!=floori(a.walk/PI) and stride_weight>.27 and moving>.1
	motion.update(self,a,dt,local,blend)
	var r = motion
	var socket = rig[7]
	var stow = maxf(r.stowed,r.brace)
	var l = reload_pose(a)
	var sw = sin(a.switch_time/.52*PI)
	var down = r.collapse
	var travel = clampf(1.-a.reload_left/a.reload_duration(),0.,1.)
	if not rig[0].grip_attachment:
		socket.position = Vector3(.091,.337,-.407)+r.weapon_offset
		socket.position += Vector3(.061,-.27,.1)*sw+Vector3(.054,-.031,.066)*l
		socket.position += Vector3(.063,-.343,.206)*stow
		socket.rotation = Vector3(.036,.13,.0)+r.weapon_angles
		socket.rotation += Arms.reload_angles(travel)*.73+Vector3(-1.,.53,-.42)*sw
		socket.rotation += Vector3(-.84,.62,-.54)*stow
		if not zombie and socket.get_child_count():
			var mag = socket.get_child(0).get_node_or_null("Magazine")
			if mag:
				if not mag.has_meta("rest"): mag.set_meta("rest",mag.position)
				var extraction = smoothstep(.18,.37,travel)-smoothstep(.45,.62,travel)
				mag.position = mag.get_meta("rest")+Vector3(-.03,-.254,.038)*extraction
				mag.rotation.x = -.21*extraction
	socket.visible = stow<.48 and down<.31 and r.vault<.72
	var attack = sin(PI*clampf(a.recovery/R.DELAY[a.id],0.,1.))
	var power = sin(PI*clampf((R.DURATION[a.id]-a.active)/minf(.59,R.DURATION[a.id]),0.,1.))
	if not zombie:
		rig[0].grip(rig,smoothstep(.02,.18,travel)-smoothstep(.52,.72,travel))
	else:
		rig[1].rotation.y += .44*attack
		rig[1].rotation.x += [-.49,.12,.43,-.19][a.id-4]*power
	for i in 2:
		var s = i*2.-1.
		var arm = rig[4][i]
		var fore = rig[6][i]
		if zombie:
			var swing = s*cos(a.walk-.34)*stride_weight
			arm.rotation = Vector3(.48+.48*swing+attack*(1.17 if i else .45)+.64*power,
				-.12*s+.23*attack,s*(.17+.13*swing+power*[.45,.31,1.27,.93][a.id-4]))
			fore.rotation = Vector3(.69-.46*attack-.24*swing+.31*running,.11*s,0)
		if down>.0:
			arm.quaternion = arm.quaternion.slerp(Quaternion.from_euler(Vector3(.64 if i else .22,-.2*s,.24*s)),down)
			fore.quaternion = fore.quaternion.slerp(Quaternion(Vector3.RIGHT,.63 if i else 1.),down)
		if r.brace>.01:
			rig[0].reach(rig,i,Vector3(s*.142,.46+.044*sin(time*11.+i),-.47+.042*sin(time*12.-i)),r.brace)
		if r.vault>.0:
			rig[0].reach(rig,i,Vector3(s*.213,-.013,-.37+.24*(1.-a.vault/.46)),r.vault)
		if kneel>.01:
			var hand = Vector3(.053*s,.019-r.push*.041,-.42)
			if a.patient:
				var chest = a.patient.rig[1].to_global(Vector3(0,.154,-.075))
				hand = rig[1].to_local(chest+Vector3.UP*(.108-r.push*.05))
				hand.x += .048*s
				var draw = smoothstep(.66,.93,r.aid_t)
				hand = hand.lerp(Vector3(.13*s,.21,-.37),draw)
			rig[0].reach(rig,i,hand,kneel)
	if a.aided():
		var elbow = a.rescuer.rig[1].to_global(Vector3(.12,.22,-.18))
		rig[0].reach(rig,1,rig[1].to_local(elbow),smoothstep(.0,.46,a.rescuer.saving))


func reload_pose(a):
	return sin(PI*clampf(a.reload_left/a.reload_duration(),0,1))

func camera_pose(a,view,item,dt):
	var blend = 1.-exp(-dt*17.)
	var m = motion
	sight = lerpf(sight,float(a.zoom),blend)
	crouch_height = lerpf(crouch_height,float(a.low),blend)
	roll = m.slide*m.slide_side
	var fallen = smoothstep(0.,.68,age) if a.hp<=0 else smoothstep(0.,.56,a.rise)*.67
	var stride = stride_weight*(1.-sight*.79)
	var weight = stride*(1.+.54*running+.28*burst)
	var foot = sin(a.walk)
	var step = cos(2.*a.walk)
	var pulse = m.push*2.-1.
	var noise = sin(time*179.)*impact*shake
	var follow = sin(a.walk-.44)
	var bounce = cos(a.walk*2.-.6)
	var bob = Vector3(.023*follow,-.016*bounce,.014*cos(a.walk-.16))*weight
	bob += Vector3(.005*m.turn,-.027*m.air-.039*m.vault,.024*m.air)*(1.-sight)
	bob *= (1.-m.slide)*(1.-.6*kneel)
	var height = 1.57-.56*maxf(crouch_height,kneel)-.99*fallen-.128*m.slide-.036*m.vault
	view.position = a.global_position+Vector3.UP*(height+(bob.y*.64-land)*shake)+a.basis.x*bob.x*.6*shake
	var tilt = (-.008*foot*weight-.018*lean+noise*.21)*shake
	view.rotation = Vector3(a.pitch+kick*.43+noise*.11-.63*kneel-land*.43*shake,a.rotation.y,
		tilt+fallen*1.06-.118*roll*shake+sin(time*14.)*.029*float(a.fatigue>0))
	if a.patient and kneel>.01:
		var facing = a.patient.rig[1].global_position-a.position
		view.rotation.y = lerp_angle(view.rotation.y,atan2(-facing.x,-facing.z),kneel)
		view.rotation.x = lerpf(view.rotation.x,atan2(facing.y+.19-height,maxf(.45,Vector2(facing.x,facing.z).length()))+.012*pulse,kneel)
	var target_fov = (27. if a.weapon_id()==3 else 52.) if a.zoom else view_fov+7.*running+6.*burst+3.*m.slide+2.*m.vault
	view.fov = lerpf(view.fov,target_fov+kick*26.,1.-exp(-dt*14.))
	item.visible = a.hp>0 and not (a.zoom and a.weapon_id()==3)
	var sidearm = a.slot==1
	var pos = Vector3(.129,-.143,-.646) if sidearm else Vector3(.194,-.181,-.635)
	var rot = Vector3(kick*.79,.09,kick*.24)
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
			limb.rotation.x = 2.3+.23*side*follow*weight+.53*kneel-.31*arc
			limb.rotation.y = side*(.42+.17*arc-.16*kneel)+.058*follow*weight
			limb.rotation.z = side*(.26+.17*running+.31*m.vault)
			limb.position.z += .052*side*follow*weight-.092*arc*side-.085*m.vault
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
	rot += Vector3(.029*bounce,.051*foot,-.044*follow)*weight*(1.-sight)
	rot += Vector3(-.19*m.air,-.018*m.turn,-.064*m.turn)*(1.-sight)
	rot.z -= .39*roll*(1.-sight)
	pos += Vector3(-.025*roll,.035*m.slide,.039*m.slide)*(1.-sight)
	if a.vault>0: rot.x -= 1.12*sin(PI*a.vault/.46)
	if m.brace>0.:
		pos.y -= .19*m.brace
		rot.x -= (.36+.085*sin(time*12))*m.brace
	pos += Vector3(.16,-.37,.1)*m.stowed
	pos.x -= .041*sw
	pos += Vector3(sway.x,-sway.y+sin(time*2.4)*.003-.39*sw-land*.68-.26*fallen,kick*.76)+bob
	rot += Vector3(-sw*.93+step*weight*.012,-.018*foot*weight,noise*.26-.045*lean-.021*weight*foot)
	# Scale the complete first-person rig into the near plane to avoid clipping in cover.
	const SCALE = .34
	item.scale = Vector3.ONE*SCALE
	item.position = item.position.lerp(pos*SCALE,1.-exp(-dt*27.))
	item.rotation = item.rotation.lerp(rot,1.-exp(-dt*28.))
	if not a.infected: item.pose(reload_t,kick,kneel,pulse,m,time)

func steps_per_second(speed:float) -> float:
	if speed<1.6: return speed*1.59
	if speed<4.4: return 2.544+(speed-1.6)*.28
	return 3.328+(speed-4.4)*.25
