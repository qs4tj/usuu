extends Node3D
## The AnimationPlayer clock drives the cameras, character poses and effects together.
const IMPACT = 9.25
const TARGET = Vector3(0,0,-6.9)
const SOUNDS = [[.46,"lock",-5],[.61,"alarm",-9],[1.19,"step",-6],[1.59,"step",-6],
	[2.06,"step",-6],[2.48,"step",-7],[2.87,"step",-6],[3.35,"shutter",-2],
	[4.49,"groan",-8],[5.42,"descent",-3],[IMPACT,"shock",-2],[IMPACT+.18,"blast",-8]]
var g
var playhead := 0.
var survivors = []
var witness
var hands
var detonated := false
var held := false
var skip_time := 0.
var props = preload("res://src/cinematics/strike_props.gd").new()
var cloud = preload("res://src/cinematics/fireball.gd").new()
@onready var frame = $Cinema/Frame
@onready var timeline = $Timeline

func setup(game,operator):
	g = game
	for cam in $Shots.get_children():
		cam.near = .026
		cam.far = 235.
		cam.cull_mask = 31
	# Cast from living units, preferring a human witness in split screen.
	for a in g.soldiers:
		a.hide()
		if a.hp<=0: continue
		a.active = 0.
		a.saving = 0.
		a.low = false
		a.slide = 0.
		a.vault = 0.
		a.progress = 0.
		a.hacking = false
		a.reload_left = 0.
		a.switch_time = 0.
		a.recovery = 0.
		a.hit = 0.
		a.pitch = 0.
		a.zoom = false
		if not a.infected: survivors.append(a)
		elif witness==null or a.human: witness = a
	for item in g.fx:
		if is_instance_valid(item[0]): item[0].hide()
	add_child(props)
	props.build(g,operator.id)
	add_child(cloud)
	cloud.position = TARGET
	cloud.build(g.models)
	if witness: hands = g.models.viewmodel($Shots/LastLook,witness.id)
	var sky = PanoramaSkyMaterial.new()
	sky.panorama = preload("res://art/field/kloofendal_48d_partly_cloudy_puresky.hdr")
	sky.energy_multiplier = .56
	g.environment.sky.sky_material = sky
	g.environment.fog_density = .0036
	g.environment.fog_sky_affect = .15
	timeline.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	timeline.play("detonate")
	timeline.advance(0)
	pose(0.)

func handle(event):
	if event is InputEventKey and event.physical_keycode==KEY_ESCAPE and not event.echo:
		held = event.pressed
	elif event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START:
		held = event.pressed

func advance(dt):
	var previous = playhead
	timeline.advance(dt)
	for cue in SOUNDS:
		if previous<cue[0] and playhead>=cue[0]: g.audio(cue[1],null,cue[2])
	skip_time = skip_time+dt if held else 0.
	frame.skip = clampf(skip_time/.75,0.,1.)
	pose(playhead)
	if not timeline.is_playing() or skip_time>=.75:
		if skip_time>=.75: pose(13.2)
		$Cinema.hide()
		g.strike_finished()

func pose(t:float):
	props.close_gate(g,t)
	props.fall(t,IMPACT)
	actors(t)
	if t>=IMPACT and not detonated:
		detonated = true
		for a in g.soldiers:
			if a.infected: a.hp = 0
	cloud.pose(t-IMPACT)
	direct(t)
	frame.flash = 1.-smoothstep(IMPACT+.056,IMPACT+.41,t) if t>=IMPACT else 0.
	if not g.settings.flash: frame.flash *= .13
	frame.caption = g.captions if (g.settings.subtitles and t<2.4) else ""
	frame.fade = 1.-smoothstep(0.,.14,t)
	frame.queue_redraw()

func actors(t):
	for i in survivors.size():
		var a = survivors[i]
		a.visible = t>=.96 and t<4.31
		if not a.visible: continue
		var side = (i%2)*2-1
		var local = t-.96-float(i/2)*.36
		var out = smoothstep(1.22,2.58,local)
		a.position = Vector3(side*((.79 if i<2 else .36)+out*(3.18-i*.33)),.015,-9.42-4.38*minf(local,1.82)-out*.52)
		a.rotation.y = -side*(out*1.65)
		a.sprinting = true
		a.velocity = -a.basis.z*4.7
		a.walk = local*17.+i*2.5
		a.animator.time = t
		a.animator.update(a,0.)
	if witness:
		witness.visible = t>=4.31 and t<5.48
		if witness.visible:
			witness.position = Vector3(.09,.01,-11.65)
			witness.rotation.y = PI+.21
			witness.velocity = Vector3.ZERO
			witness.sprinting = false
			witness.animator.update(witness,0.)
			var up = smoothstep(4.62,5.67,t)
			witness.rig[1].rotation.x = -.25+.46*up
			witness.rig[2].rotation.x = .15+.64*up
			witness.rig[2].rotation.y = .1*sin((t-4.9)*6.)
		hands.visible = t>=5.48 and t<7.68
		hands.position = Vector3(0,-.37+.123*smoothstep(5.83,7.4,t),-.43)
		hands.rotation.z = .04*sin(t*9.)

func shot(cam,eye,focus,fov,roll=0.,up=Vector3.UP):
	cam.look_at_from_position(eye,focus,up)
	cam.rotate_object_local(Vector3.BACK,roll)
	cam.fov = fov
	if not cam.current: cam.make_current()

func direct(t):
	var shake = float(g.settings.shake)
	if t<.96:
		shot($Shots/Trigger,Vector3(-.32+.16*t,1.53,-19.6-.15*t),Vector3(0,1.325,-20.29),65.-7.*t,-.035)
	elif t<2.14:
		var u = t-.96
		shot($Shots/Approach,Vector3(2.03-u*.74,.94+.18*u,-7.58-u*2.06),Vector3(-.15,1.79,-13.1-u),57.,-.045+.032*u)
	elif t<4.31:
		var slam = exp(-maxf(0,t-4.)*10.)*shake if t>=4. else 0.
		var u = t-2.14
		shot($Shots/Vault,Vector3(.08,1.23+.047*sin(t*117.)*slam,-18.31-.68*u),Vector3(0,1.41,-14.56),51.-u*4.2,slam*.025*sin(t*66.))
	elif t<5.48:
		var u = t-4.31
		shot($Shots/Reaction,Vector3(-.42+.53*u,1.44-.24*u,-10.11-.47*u),Vector3(.09,1.42+.188*u,-11.5),43.-u*4.,.026)
	elif t<7.68:
		var eye = Vector3(.09,1.58,-11.65)
		var u = smoothstep(5.48,6.25,t)
		var aim = (props.bomb.position-eye).normalized()
		aim = Vector3(0,.34,1.).normalized().lerp(aim,u)
		shot($Shots/LastLook,eye,eye+aim,70.-21.*u,.071*sin(t*3.9))
	else:
		aerial(t,shake)

func aerial(t,shake):
	var cam = $Shots/Aerial
	if t<IMPACT:
		var u = smoothstep(7.68,8.98,t)
		var focus = props.bomb.position.lerp(TARGET,u*.84)
		var offset = Vector3(9.*(1.-u),3.+u*53.,6.*(1.-u))
		shot(cam,focus+offset,focus,47.+u*8.,(1.-u)*1.94,Vector3.FORWARD)
	else:
		var age = t-IMPACT
		var u = smoothstep(0.,2.34,age)
		var angle = u*1.24
		var radius = 56.+u*9.+age*2.6
		var orbit = Vector3(sin(.122*age),0,cos(.122*age))
		var eye = TARGET+(orbit*sin(angle)+Vector3.UP*cos(angle))*radius+Vector3.UP*(u*17.)
		var point = TARGET+Vector3.UP*(u*10.+age*4.2)
		var rumble = shake*(exp(-age*1.6)+.05)
		point += Vector3(sin(t*85.),cos(t*106.),cos(t*92.))*rumble*1.26
		shot(cam,eye,point,55.-u*9.,rumble*.038*sin(t*88.),Vector3.UP*sin(angle)-orbit*cos(angle))
