extends Node3D
## Alternate ending. Each living soldier is assigned to a surviving attacker.
const LENGTH = 7.8
var g
var pack = []
var targets = []
var held = false
var hold_time = 0.
var age = 0.
var red
var green
@onready var frame = $Cinema/Frame

func setup(game,operator):
	g = game
	pack.append(operator)
	for a in g.soldiers:
		a.hide()
		if a.hp<=0: continue
		if not a.infected: targets.append(a)
		elif a!=operator: pack.append(a)
		a.active = 0.
		a.progress = 0.
		a.recovery = 0.
		a.saving = 0.
		a.hit = 0.
		a.pitch = 0.
		a.vault = 0.
		a.slide = 0.
		a.reload_left = 0.
		a.switch_time = 0.
		a.hacking = false
		a.low = false
		a.zoom = false
		a.sprinting = false
		a.animator.update(a,0.)
		a.show()
	for item in g.fx: item[0].hide()
	g.arena.gate.position.y = 4.6
	for c in $Rig.get_children():
		c.near = .025
		c.cull_mask = 31
	red = g.lamp(Vector3(-1,2.4,-19.42),"ff431c",2.5,5.2)
	green = g.lamp(Vector3(.85,2.64,-15.86),"64ffc8",2.,6.)
	g.environment.ambient_light_energy = .31
	g.environment.fog_density = .018
	var screen = g.models.pivot(self,Vector3(0,1.52,-20.47),Vector3(-16,0,0))
	g.models.part(screen,Vector3.ZERO,Vector3(2.03,.69,.038),"132925:steel")
	var label = Label3D.new()
	label.text = "CORE   /   OFFLINE"
	label.font = preload("res://art/Rajdhani-Bold.ttf")
	label.font_size = 100
	label.pixel_size = .00246
	label.outline_size = 0
	label.modulate = Color("82ffb1")
	label.position.z = .04
	screen.add_child(label)
	pose(0.)

func handle(e):
	if e is InputEventKey and not e.echo and e.physical_keycode==KEY_ESCAPE: held = e.pressed
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_START: held = e.pressed

func advance(dt):
	hold_time = hold_time+dt if held else 0.
	frame.skip = minf(1.,hold_time/.75)
	var before = age
	age += dt
	if before<1.17 and age>=1.17: g.audio("groan",null,-5)
	if before<6.12 and age>=6.12: g.audio("groan",null,-7)
	for i in targets.size():
		if before<beat(i) and age>=beat(i):
			g.audio("claw",null,-6)
			g.audio("hit",null,-7)
			g.buzz(targets[i],.7,.19)
	var done = age>=LENGTH or hold_time>=.75
	pose(LENGTH if done else age)
	if done:
		$Cinema.hide()
		g.strike_finished()

func beat(i):
	return 3.42+i*.77

func lane(i):
	return (i-(targets.size()-1)*.5)*1.51

func pose(t):
	green.light_energy = 1.85+1.6*smoothstep(1.,2.,t)
	red.light_energy = 1.14+1.36*(.5+.5*sin(t*12.3))
	var shake = 0.
	for i in targets.size():
		var a = targets[i]
		var d = t-beat(i)
		var recoil = smoothstep(-.05,.32,d)
		a.visible = t>=1.19
		a.position = Vector3(lane(i),.01,-17.84-recoil*.54)
		a.rotation.y = PI-.22+.27*recoil
		a.velocity = Vector3.ZERO
		if d>=0:
			if a.hp>0:
				a.deaths += 1
				a.hp = 0
				pack[i%pack.size()].kills += 1
			a.animator.update(a,0.)
			a.animator.age = d
			a.animator.update(a,0.)
			shake = maxf(shake,exp(-8.*d))
		else:
			a.animator.update(a,0.)
			a.rig[1].rotation.x = -.07+.17*sin(t*3+i)
	for j in pack.size():
		var a = pack[j]
		a.visible = t>=1.19 or j==0
		a.rotation.y = 0.
		var pos = lane(j) if j<targets.size() else (j-1.6)*1.54
		var target = j
		for i in range(j+pack.size(),targets.size(),pack.size()):
			var f = smoothstep(beat(i)-.61,beat(i)-.15,t)
			pos = lerpf(pos,lane(i),f)
			if f>.5: target = i
		var run = clampf((t-1.14)/1.93,0.,1.)
		var d = t-beat(target)
		var clash = smoothstep(-.44,0.,d)*(1.-smoothstep(.15,.83,d))
		var z = -12.06-4.9*run-.425*clash
		if j>=targets.size(): z += 1.17
		a.position = Vector3(lerpf((j-(pack.size()-1)*.5)*.51,pos,smoothstep(.55,1.,run)),0,z)
		a.velocity = Vector3.FORWARD*(4.4 if run<1 else 0.)
		a.sprinting = run<1.
		a.walk = t*15+j
		a.animator.time = t
		a.animator.update(a,0.)
		a.rig[1].rotation.x = -.27-.29*clash+.08*sin(t*4.8+j)
		a.rig[2].rotation.x = .27+.29*clash
		if t<1.19:
			a.position = Vector3(.38,0,-19.59)
			a.rig[4][0].rotation.x = 1.5+.42*sin(t*3.)
			a.rig[6][0].rotation.x = .28
		elif j<targets.size():
			var b = targets[target]
			var wind = smoothstep(-.67,-.29,d)*(1.-smoothstep(-.24,.05,d))
			for k in 2:
				var s = k*2-1
				var at = a.position+Vector3(s*(.29+wind*.18),.94+wind*.91,-.36+.44*wind)
				var reach = b.position+Vector3(.171*s,1.33-.56*smoothstep(.02,.4,d),.146)
				a.rig[0].reach(a.rig,k,a.rig[1].to_local(at.lerp(reach,clash)))
		if t>=6.1:
			a.rotation.y = 1.07*smoothstep(6.1,7.63,t)
			a.rig[2].rotation.x = .19+.37*sin((t-6.1)*2.1)
	shot(t,shake*float(g.settings.shake))
	frame.fade = 1.-smoothstep(0.,.19,t)
	frame.caption = "Core locked down." if t<1.63 and g.settings.subtitles else ""
	frame.queue_redraw()

func shot(t,shake):
	var cam
	var center = lane(0) if targets.size()>0 else 0.
	if t<1.19:
		cam = $Rig/Blackout
		cam.fov = 46.
		cam.look_at_from_position(Vector3(-.9+t*.15,1.75,-19.04),Vector3(.05,1.5,-20.39))
	elif t<2.92:
		cam = $Rig/Pursuit
		cam.fov = 61.
		cam.look_at_from_position(Vector3(.05,.81,-16.28-.82*(t-1.2)),Vector3(center*.19,1.22,-13.-(t-1.2)*1.48))
	elif t<6.12:
		cam = $Rig/Ambush
		cam.fov = 48.
		var x = 0.
		for i in targets.size():
			if i==0: x = lane(i)
			else: x = lerpf(x,lane(i),smoothstep(beat(i)-.51,beat(i)-.12,t))
		cam.look_at_from_position(Vector3(x-2.24,1.52+.21*sin(t*1.6),-18.54),Vector3(x,1.06+shake*.08,-17.57))
		cam.rotate_object_local(Vector3.BACK,shake*.077*sin(t*75.))
	else:
		cam = $Rig/Aftermath
		cam.fov = 57.
		cam.look_at_from_position(Vector3(-3.58,1.95,-20.47),Vector3(center*.28,.69,-17.35))
	if not cam.current: cam.make_current()
