extends RefCounted
## Contact poses in actor-local metres. Increasing local Z points behind the actor.
const Steps = preload("res://src/players/stride_data.gd")
var direction := Vector3.FORWARD
var fast := 0.
var angle_bias := 0.
var crouch := 0.
var slide := 0.
var vault := 0.
var air := 0.
var brace := 0.
var aim := 0.
var turn := 0.
var last_yaw := NAN
var impact := 0.
var phase := 0.
var aid_t := 0.
var push := 0.
var collapse := 0.
var weight := 0.
var weapon_offset := Vector3.ZERO
var weapon_angles := Vector3.ZERO
var aid_yaw := 0.
var jog := 0.
var stowed := 0.
var slide_side := 1.
var shoulder := Vector2.ZERO

func update(c,a,dt,local,blend):
	var standing = a.hp>0
	var running = c.running
	phase = a.walk
	weight = c.stride_weight
	if local.length()>.12:
		direction = direction.lerp(local.normalized(),blend)
	fast = lerpf(fast,smoothstep(2.32,5.48,local.length()) if not a.low else 0.,blend)
	if not is_nan(last_yaw) and dt>0.:
		turn = lerpf(turn,clampf(angle_difference(last_yaw,a.rotation.y)/dt,-3.,3.),blend)
	last_yaw = a.rotation.y
	aim = lerpf(aim,float(a.zoom and standing),blend)
	jog = lerpf(jog,smoothstep(.55,.95,local.length()/a.R.SPEED[a.id]),blend)
	var t = 1.-clampf(a.slide/.68,0.,1.)
	if a.slide>0. and slide<.05: slide_side = -1. if a.glide.dot(a.basis.x)<-.1 else 1.
	var slip = smoothstep(0.,.21,t)*(1.-smoothstep(.72,1.,t))
	slide = slip if a.slide>0 else move_toward(slide,0.,dt*8.)
	crouch = lerpf(crouch,float(standing and a.low and a.slide<=0),blend)
	vault = sin(PI*clampf(a.vault/.46,0.,1.))
	air = lerpf(air,float(standing and absf(a.velocity.y)>1.05 and a.vault<=0),blend)
	brace = lerpf(brace,float(standing and (a.hacking or a.progress>0)),blend)
	if a.saving>0. or a.rise>0.24:
		stowed = move_toward(stowed,1.,dt*7.5 if dt>0. else 1.)
	else:
		stowed = move_toward(stowed,0.,dt*2.05)
	aid_t = clampf(a.saving/a.rescue_duration(),0.,1.)
	push = (1.-cos(PI*6.*smoothstep(.13,.74,aid_t)))*.5
	if a.patient and a.saving>0.:
		var goal = a.to_local(a.patient.global_position)
		aid_yaw = atan2(-goal.x,-goal.z)
	var pickup = smoothstep(0.,.56,a.rise)
	collapse = smoothstep(.015,.64,c.age)*(1.-.49*c.aid) if not standing else .51*pickup
	impact = c.impact/.12
	var stride = weight*(1.-slide)*(1.-collapse)
	var wave = sin(phase-.14)*stride
	var contact = cos(phase*2.-.31)*stride
	var breathe = sin(2.42*c.time+a.id)
	var lead = cos(phase-.22)*stride*clampf(-direction.z,-1.,1.)
	var momentum = 1.+.24*jog+.55*running+.28*c.burst
	var steady = 1.-.83*aim
	var arm_load = stride*(1.-aim*.68)
	var recoil = c.kick
	var shift = sin(phase-.38)*arm_load
	shoulder = Vector2(.022*shift*momentum,.008*contact*steady)
	weapon_offset = Vector3(.021*shift,-.014*contact+.005*breathe,.018*lead)*momentum*steady
	weapon_offset += Vector3(-.052,-.066,.045)*running+Vector3(.034,-.04,.054)*c.burst
	weapon_offset += Vector3(-.026,.041,-.015)*aim+Vector3(.014,-.033,.027)*slide
	weapon_offset += Vector3(.021*turn,-c.land*.87-.036*impact,recoil*.58)
	weapon_angles = Vector3(-.021*contact+.006*breathe,.042*wave,.032*lead)*momentum*steady
	weapon_angles += Vector3(-.29,.6,-.33)*running+Vector3(.49,-.28,-.38)*c.burst
	weapon_angles += Vector3(-.28,-.16,-.38*slide_side)*slide
	weapon_angles += Vector3(recoil-.7*vault-.28*air,-.046*turn,-.055*turn)
	var drop = (.036+.054*fast)*stride+(.025+.009*fast)*contact+.009*absf(c.lean)
	drop += .48*crouch+.684*slide+.088*vault+.063*air+c.land*.84
	# Rotate about the hips instead of the soles while falling and sitting up.
	var rig = a.rig
	var root = rig[0]
	var hip = Vector3(-.026*wave+.024*c.lean,.926-drop,.029*crouch+.08*slide)
	var kneel = c.kneel
	hip = hip.lerp(Vector3(.047,.483-.048*push+.091*smoothstep(.69,1.,aid_t),.047),kneel)
	var tilt = collapse*1.49
	var sit = c.aid if not standing else pickup
	angle_bias = lerpf(angle_bias,-.32*direction.x*stride*(1.-kneel),blend)
	var fall_dir = Vector3(-.125*collapse,aid_yaw*kneel+.24*collapse+angle_bias,tilt)
	# Lower the pelvis through the braking phase. The heel bears weight first.
	hip.y = lerpf(hip.y,.102+.032*smoothstep(.55,.8,t),slide)
	if a.patient and a.saving>0:
		var offset = a.to_local(a.patient.global_position).slide(Vector3.UP)
		hip += offset.normalized()*clampf(offset.length()-.87,-.12,.33)*kneel
	root.rotation = fall_dir
	hip = hip.lerp(Vector3(.19,.247,.044),collapse)
	root.position = hip-root.basis.y*.926
	root.visible = not a.hidden()
	var spine = rig[1]
	var yaw = -.085*lead*(1.+running*.38)*steady-.023*turn-angle_bias*.92
	var roll = .03*wave-.056*c.lean+.075*impact-.19*slide*slide_side
	var pitch = (-.23 if a.infected else -.064)-.097*fast*weight-.108*running-.125*c.burst
	pitch += .335*slide-.29*crouch-.38*vault-.11*air+.23*impact-.25*brace
	pitch = lerpf(pitch,-.62-.142*push+.31*smoothstep(.69,.98,aid_t),kneel)
	pitch = lerpf(pitch,-.29-.21*sit,collapse)
	if a.infected:
		yaw *= 1.65
		roll += .052*sin(3.7*c.time+a.id)+.07*lead
		pitch -= .086*contact
	spine.rotation = Vector3(pitch,yaw+slide*.22*slide_side,roll)
	spine.position.y = 1.+.004*breathe-.013*contact
	if not root.head_attachment:
		rig[2].rotation = Vector3(-.63*pitch+.38*a.pitch+.035*impact+.014*breathe-.49*kneel,
			-.8*yaw+.063*turn,-.67*roll-.28*collapse)
	for i in 2:
		var side = i*2.-1.
		leg(c,a,i,side,hip.y)
		# The clavicle drives the arm origin before the two-bone grip solve.
		var pedal = shoulder.x*side*(1.55 if a.infected else 1.)
		var rise = .012*wave*side+shoulder.y+.016*recoil+.013*aim+.022*kneel
		var forward = pedal+.019*aim+.023*kneel+.013*brace
		var span = sqrt(maxf(.001,.166*.166-rise*rise-forward*forward))
		rig[4][i].position = Vector3(side*(.04+span),.42+rise,-forward)

func leg(c,a,i,side,height):
	var rig = a.rig
	var p = fposmod(phase/TAU+i*.5,1.)
	var stride = weight*(1.-slide)*(1.-collapse)*(1.-c.kneel)
	var forward = Steps.sample(Steps.WALK,p).lerp(Steps.sample(Steps.RUN,p),fast)
	var reverse = Steps.sample(Steps.BACK,p)
	var across = Steps.sample(Steps.SIDE,p)
	var travel = direction.rotated(Vector3.UP,-angle_bias)
	var gait = forward.lerp(reverse,smoothstep(.02,.7,travel.z))
	var side_weight = smoothstep(.26,.99,absf(travel.x))
	var cycle = gait.lerp(across,side_weight)
	var foot = travel*cycle.x*stride*(1.-.29*crouch)
	# Keep the trailing foot on its own side of the centre line.
	foot.x = side*(maxf(-.043,foot.x*side)+.022+.075*crouch+.086*side_weight*stride)
	foot.z -= .118*crouch+.071*side*side_weight*stride
	var lift = cycle.y*stride*(1.-.34*crouch)
	var lead = side*slide_side<0
	rig[0].sole_angles[i] = cycle.z*stride*(1.-vault)*(1.-air)
	var bend_height = height-.081-lift
	var reach = Vector3(foot.x,maxf(.01,bend_height),-foot.z)
	if slide>0.:
		reach.z = lerpf(reach.z,.827 if lead else .548,slide)
		reach.y = lerpf(reach.y,maxf(.01,height-.102),slide)
	# Solve thigh and calf lengths. Lateral lean follows the travel vector.
	var dist = clampf(reach.length(),.094,.84598)
	var shin = -acos(clampf((dist*dist-.417*.417-.429*.429)/(2.*.417*.429),-1.,1.))
	var thigh = atan2(reach.z,Vector2(reach.x,reach.y).length())+acos(clampf((.417*.417+dist*dist-.429*.429)/(.834*dist),-1.,1.))
	var lateral = atan2(reach.x,maxf(.23,reach.y))
	var raised = maxf(air,vault)
	thigh = lerpf(thigh,1.31 if i else .62,raised)
	shin = lerpf(shin,-1.48 if i else -1.91,raised)
	lateral = lerpf(lateral,.055*side,slide)
	thigh = lerpf(thigh,.23 if i else 1.53,c.kneel)
	shin = lerpf(shin,-1.94 if i else -1.61,c.kneel)
	lateral = lerpf(lateral,side*.18,c.kneel)
	thigh = lerpf(thigh,.37 if i else 1.03,collapse)
	shin = lerpf(shin,-.64 if i else -1.39,collapse)
	rig[3][i].basis = Basis(Vector3.BACK,lateral)*Basis(Vector3.RIGHT,thigh)
	rig[5][i].rotation = Vector3(shin,0.,0.)

