extends Node3D
## Weapon space drives both palms. Sleeves solve backwards to camera-space elbows.
var gun
var magazine
var mag_home: Vector3
var support
var trigger
var sleeves = []
var sockets = []
var weapon_id: int
var bolt

func build(models,id):
	weapon_id = id
	gun = $Firearm
	magazine = gun.get_node("Magazine")
	mag_home = magazine.position
	support = models.pivot(self)
	support.name = "SupportArm"
	trigger = models.pivot(self)
	trigger.name = "TriggerArm"
	for i in 2:
		var arm = trigger if i else support
		models.kit(arm,"TriggerGlove" if i else "SupportGlove",id)
		sockets.append(models.pivot(arm,Vector3(.046 if i else -.046,-.016,.052)))
		var sleeve = models.pivot(self)
		sleeves.append(sleeve)
		models.kit(sleeve,"Cuff",id)
		if not i: models.kit(sleeve,"Chrono",id)
		var forearm = models.kit(sleeve,"Fore",id)
		forearm.rotation.x = PI/2.
		forearm.scale = Vector3(1.,2.29,1.)
		forearm.position.z = .686
	if id<4:
		bolt = models.pivot(gun,Vector3(-.04,.008,.047))
		models.rod(bolt,Vector3.ZERO,Vector3(-.029,.008,.011),.013,models.PLATE)
		models.part(bolt,Vector3(-.029,.008,.011),Vector3(.021,.017,.041),models.DARK,"r")
	pose(0.,0.,0.,0.)

# A two-stage exchange, then a short pull on the charging handle.
static func reload_angles(t:float) -> Vector3:
	var lift = smoothstep(.0,.13,t)-smoothstep(.59,.75,t)
	var rack = smoothstep(.59,.715,t)-smoothstep(.84,.99,t)
	return Vector3(.45*lift+.37*rack, .075*lift+.19*rack, -1.02*lift+.61*rack)

func pose(t:float,kick:float,mend:float,push:float,motion=null,clock=0.):
	var sidearm = weapon_id>=8
	var pump = weapon_id in [1,3]
	var reach = smoothstep(.012,.175,t)-smoothstep(.59,.71,t)
	var remove = smoothstep(.18,.355,t)-smoothstep(.435,.616,t)
	var seat = smoothstep(.54,.603,t)-smoothstep(.61,.65,t)
	var rack = smoothstep(.59,.715,t)-smoothstep(.824,.956,t)
	var pull = smoothstep(.71,.796,t)-smoothstep(.796,.855,t)
	var arc = sin(PI*remove)
	magazine.position = mag_home+Vector3(-.025*arc,-.384*remove-.12*pow(remove,6)+.013*seat,-.083*remove-.042*arc)
	# Dip below the lower edge during the exchange, independent of gun roll.
	var exchange = smoothstep(.275,.375,t)-smoothstep(.421,.54,t)
	magazine.position += basis.orthonormalized().inverse()*Vector3(.0,-.55,.18)*exchange
	magazine.rotation.x = -.21*arc
	if bolt: bolt.position.z = .047+.105*pull+minf(kick*.47,.041)
	trigger.position = gun.get_node("Grip").position
	trigger.rotation = Vector3(-.21,0.,0.)
	var contact = gun.get_node("Support").position
	var angle = Vector3.ZERO
	if pump:
		contact = Vector3(-.016,-.035,-.23)
		angle.z = 1.24
	elif sidearm:
		contact = Vector3(-.029,-.118,.164)
		angle.x = -.19
	else:
		contact.x = -.006
	var offset = -.013 if sidearm else [-.023,.069,.0,.033][weapon_id]
	var pinch = magazine.position+Vector3(-.021,offset,-.006)
	var grasp = Vector3(-.063,.01,.05+.104*pull) if not sidearm else Vector3(-.034,.024,.15+.04*pull)
	support.position = contact.lerp(pinch,reach).lerp(grasp,rack)
	support.position.x -= .074*sin(reach*PI)+.085*sin(rack*PI)
	support.rotation = angle.lerp(Vector3(-.14,-.23,.09),reach).lerp(Vector3(-.3,.16,-1.26),rack)
	# Free both hands when the weapon is slung for first aid.
	gun.visible = not motion or maxf(motion.stowed,motion.brace)<.48
	for i in 2:
		var arm = trigger if i else support
		var side = 2.*i-1.
		if motion:
			var plant = motion.vault if not i else 0.
			var key = motion.brace
			var extension = maxf(plant,key)
			if extension>.0:
				var palm = Vector3(side*.12,-.07-.11*plant+.031*sin(clock*10.+i),-.5-.11*key+.044*cos(clock*9.+i))
				arm.position = arm.position.lerp(transform.affine_inverse()*(scale.x*palm),extension)
				arm.rotation = arm.rotation.lerp(Vector3(-.25,side*.2,-side*.91)-rotation,extension)
		if mend>0.:
			var target = scale.x*Vector3(side*(.079-.024*push),-.212-.063*push+.033*i,-.542-.051*push+.057*i)
			if motion:
				var pull_up = smoothstep(.67,.97,motion.aid_t)
				target += scale.x*Vector3(.041*side,.152,.181)*pull_up
			arm.position = arm.position.lerp(transform.affine_inverse()*target,mend)
			arm.rotation = arm.rotation.lerp(Vector3(.13,side*.4,-side*1.12)-rotation,mend)
		var wrist = transform*(arm.transform*sockets[i].position)
		var elbow = scale.x*Vector3(side*(.535 if i else .431),-.396,-.085)
		if motion:
			elbow += scale.x*Vector3(.44*motion.shoulder.x,side*motion.shoulder.x+motion.shoulder.y,-side*motion.shoulder.x-.054*mend)
		var along = wrist.direction_to(elbow)
		var normal = Vector3(-side*.19,1.,.51)
		var lateral = normal.cross(along).normalized()
		var frame = Basis(lateral,along.cross(lateral),along)
		sleeves[i].transform = transform.affine_inverse()*Transform3D(frame.scaled(scale),wrist)
