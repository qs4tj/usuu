extends "res://src/rig.gd"
var soldier_rig
var zombie_rig
var fire
var sparks = []
var root
var lens_camera
var env
var fire_pos = Vector3(.66,0,-.132)
var t = 0.

func lighting(high:bool):
	var forward = RenderingServer.get_current_rendering_method()=="forward_plus"
	env.volumetric_fog_enabled = high and forward
	env.sdfgi_enabled = high and forward
	if forward:
		env.volumetric_fog_density = .018
		env.volumetric_fog_albedo = Color("365677")
	if lens_camera.attributes is CameraAttributesPractical:
		lens_camera.attributes.dof_blur_far_enabled = high and forward

func setup(scene,cam,environment,high):
	root = scene
	lens_camera = cam
	env = environment
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a1726")
	env.ambient_light_color = Color("7e99b6")
	env.ambient_light_energy = .28
	env.fog_enabled = true
	env.fog_density = .082
	env.fog_light_color = Color("203949")
	env.fog_sky_affect = .75
	env.glow_enabled = true
	env.glow_intensity = .86
	env.glow_bloom = .07
	lens_camera.attributes = CameraAttributesPractical.new()
	lens_camera.attributes.dof_blur_far_distance = 5.3
	lens_camera.attributes.dof_blur_far_transition = 9.
	lens_camera.attributes.dof_blur_amount = .12
	lens_camera.fov = 36
	lighting(high)
	part(root,Vector3(0,-.14,0),Vector3(64,.25,66),"948b89:forest_ground_04:0.34")
	for j in 115:
		var x = 13*sin(j*32.57)
		var z = -3.5-fmod(j*3.941,21)
		if absf(x)<1.35 and z>-9: continue
		var r = .11+.31*(.5+.5*cos(j*.31))
		var start = Vector3(x,-.3,z)
		var tip = Vector3(x+sin(j)*1.16,14,z)
		rod(root,start,tip,r,"625a52:pine_bark:0.66")
		for k in 6:
			var b = start.lerp(tip,.19+k*.088)
			var e = b+Vector3(sin(k*22+j)*2,.54,cos(k*22+j))
			rod(root,b,e,.072,"352f28","t")
			rod(root,b.lerp(e,.52),e+Vector3(.49,.92,.34),.044,"292722","t")
	for j in 215:
		var x = sin(j*43.8)*6
		var z = -fmod(j*2.66,7)+1.9
		var size = .046+.21*absf(cos(j*.33))
		part(root,Vector3(x,-.009,z),Vector3(size,.043,size*.71),"524b46:forest_ground_04","o")
		if j%3==0:
			for k in 4:
				var p = Vector3(x+.041*k,.005,z)
				rod(root,p,p+Vector3(sin(j+k)*.12,.1+.136*sin(j),.073),.021,"6c653d","t")
	for j in 8:
		part(root,fire_pos+Vector3(.09*sin(j),.04+j*.014,.109*cos(j)),Vector3(.087,.71,.087),"382723:pine_bark","c",Vector3(77,j*34,0))
	for i in 8:
		var flame = MeshInstance3D.new()
		flame.mesh = QuadMesh.new()
		flame.mesh.size = Vector2(.31,.73+.26*cos(i))
		root.add_child(flame)
		flame.position = fire_pos+Vector3(.163*sin(i),.33,.142*cos(i))
		flame.rotation.y = i*.81
		var m = ShaderMaterial.new()
		m.shader = preload("res://src/world/flame.gdshader")
		m.set_shader_parameter("noise_tex",preload("res://art/skin.png"))
		m.set_shader_parameter("offset",i*2.)
		flame.material_override = m
	for i in 74:
		var spark = part(root,Vector3.ZERO,Vector3(.005,.023,.005),"ffa939:lit","o")
		sparks.append(spark)
	# Batch only static geometry. Sparks need separate transforms.
	for s in sparks: root.remove_child(s)
	batch(root)
	for s in sparks: root.add_child(s)
	soldier_rig = body(root,0)
	soldier_rig[0].position = Vector3(-.167,0,.078)
	soldier_rig[0].rotation.y = -1.62
	soldier_rig[2].rotation.y = -.39
	zombie_rig = body(root,4)
	zombie_rig[0].position = Vector3(1.56,0,-.26)
	zombie_rig[0].rotation.y = 1.53
	for rig in [soldier_rig,zombie_rig]:
		rig[3][0].rotation.x = .27
		rig[3][1].rotation.x = -.22
		rig[5][0].rotation.x = -.23
		rig[5][1].rotation.x = -.11
		rig[0].position.y = -.026
	fire = light(fire_pos+Vector3.UP*.53,"ff6e18",5.,4.)
	light(Vector3(-1.48,1.8,-1),"82bdff",5.,4.)
	light(Vector3(1.21,2.58,.83),"6ab7ec",.36,6.)
	light(Vector3(.69,1.56,-3.14),"3093ff",4.,10.)
	light(Vector3(2.55,.47,.45),"e96b28",.29,3.)
	var moon = DirectionalLight3D.new()
	root.add_child(moon)
	moon.rotation_degrees = Vector3(-36,-155,0)
	moon.light_color = Color("659ad3")
	moon.light_energy = .47
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 18
	advance(0)

func light(at,color,power,reach):
	var l = OmniLight3D.new()
	root.add_child(l)
	l.position = at
	l.light_color = Color(color)
	l.light_energy = power
	l.omni_range = reach
	return l

func advance(dt):
	t += dt
	var motion = sin(.27*t)
	lens_camera.position = Vector3(.38+.49*motion,1.16+.04*cos(t*.42),4.19+.14*sin(.31*t))
	lens_camera.look_at(Vector3(-.17,1.22,-.03))
	fire.light_energy = 2.1+.36*sin(15*t)+.18*sin(38*t)
	soldier_rig[1].position.y = 1.+sin(t*2.1)*.008
	soldier_rig[2].rotation.x = -.08+.065*sin(t*1.38)
	soldier_rig[1].rotation.y = .03*sin(t)
	zombie_rig[1].rotation.x = -.41+.06*sin(t*1.64)
	zombie_rig[2].rotation = Vector3(.5+.1*sin(t*2.13),.34+.09*cos(t*.81),.05*sin(t*4))
	zombie_rig[4][0].rotation.x = .64+.17*sin(t*2.2)
	zombie_rig[4][1].rotation.x = .18+.13*sin(t*1.9)
	if held_id>=4: grapple()
	else:
		soldier_rig[1].rotation.x = 0.
		soldier_rig[0].grip(soldier_rig)
	if preview_id>=0: showcase()
	for i in sparks.size():
		var a = fposmod(t*(.36+.13*cos(i))+i*.137,1.)
		sparks[i].position = fire_pos+Vector3((.123+.54*a)*sin(i*2.7+a*3),a*1.46+.12,.24*cos(i*45))
		sparks[i].scale.y = .021*(1.-a)

var preview = []
var preview_id = -1
var turn = 0.
var preview_key = ""
var key_light
var display_gun
var inspection := 0

func cycle_inspection():
	inspection = (inspection+1)%3
	inspect_operator(preview_id,career)

func inspect_operator(id,profile):
	career = profile
	soldier_rig[0].visible = id<0
	zombie_rig[0].visible = id<0
	if not key_light: key_light = light(Vector3(1.43,1.86,1.16),"ffdcc2",1.33,2.6)
	key_light.visible = id>=0
	key_light.light_energy = 2.4
	if is_instance_valid(display_gun):
		display_gun.free()
	if id<0 or id>=4: inspection = 0
	if id<0:
		if preview: preview[0].hide()
		preview_id = -1
		return
	var key = str([id,profile.outfits[id],profile.wraps[id%4]])
	if key!=preview_key:
		if preview: preview[0].free()
		preview = body(root,id)
		preview_key = key
		turn = -.42
		preview[0].position = Vector3(1.19,0.,.088)
	preview_id = id
	preview[0].visible = inspection==0
	if inspection:
		display_gun = weapon(root,id+8*(inspection-1))
		display_gun.scale *= [1.53,1.34,1.8,1.16][id] if inspection==1 else [3.7,3.25,3.65,2.83][id]

func present_operator(enabled):
	# Suppress both the subject and its key light during map inspection.
	if preview_id<0: return
	preview[0].visible = enabled and inspection==0
	key_light.visible = enabled

func showcase():
	var rig = preview
	lens_camera.position = Vector3(.29,1.29,3.73)
	lens_camera.look_at(Vector3(.25,.99,0))
	if inspection>0:
		display_gun.position = Vector3(1.1,1.14,.28)
		display_gun.rotation = Vector3(-.13,1.48+turn+.17*sin(.71*t),-.07)
		var center = [-.015,-.057,-.005,-.172] if inspection==1 else [.071,.014,.055,-.03]
		display_gun.position -= display_gun.basis.z*center[preview_id]
		return
	rig[0].rotation.y = PI+turn+.095*sin(.77*t)
	if preview_id<4:
		rig[7].position = Vector3(-.058,.344,-.287)
		rig[7].rotation = Vector3(-.39,1.22,.04)
		rig[0].grip(rig)
	rig[1].position.y = 1.+.008*sin(2.42*t)
	rig[1].rotation.x = (-.21 if preview_id>=4 else -.043)+.03*sin(t*1.67)
	rig[2].rotation.x = .16 if preview_id>=4 else -.04
	rig[2].rotation.y = .11*sin(1.32*t)
	for i in 2:
		var s = i*2-1
		rig[3][i].rotation = Vector3(.16*s,0,.108*s)
		rig[5][i].rotation.x = -.126
		if preview_id>=4:
			rig[4][i].rotation.x = .42+.24*sin(t*2.47+i)
			rig[4][i].rotation.z = .26*s
			rig[6][i].rotation.x = .64+.18*cos(t*1.96+i)

var held_id = -1
var held_outfit = -1
func side(id,profile):
	if preview_id>=0: return
	var next = id if id>=4 else -1
	if next==held_id and (next<0 or profile.outfits[id]==held_outfit): return
	career = profile
	held_id = next
	held_outfit = profile.outfits[id]
	zombie_rig[0].free()
	zombie_rig = body(root,maxi(4,id))
	var victim = soldier_rig[0]
	if next<0:
		victim.position = Vector3(-.167,-.026,.078)
		victim.rotation.y = -1.62
		soldier_rig[2].rotation.y = -.39
		soldier_rig[7].show()
		zombie_rig[0].position = Vector3(1.56,-.026,-.26)
		zombie_rig[0].rotation.y = 1.53
		env.fog_light_color = Color("203949")
		fire.light_color = Color("ff6e18")
	else:
		victim.position = Vector3(.54,-.055,.34)
		victim.rotation.y = 2.45
		soldier_rig[7].hide()
		zombie_rig[0].position = Vector3(.99,-.015,-.037)
		zombie_rig[0].rotation.y = 2.26
		env.fog_light_color = Color("164438")
		fire.light_color = Color("a6ff51")

func grapple():
	var tension = sin(t*2.7)
	soldier_rig[1].rotation.x = -.35+.079*tension
	soldier_rig[2].rotation = Vector3(.12,-.84,.12*tension)
	zombie_rig[1].rotation.x = -.196+.068*tension
	zombie_rig[2].rotation = Vector3(-.12+.065*tension,.14,.13)
	for i in 2:
		var s = i*2-1
		var point = soldier_rig[1].to_global(Vector3(s*.183,.431,.02))
		zombie_rig[0].reach(zombie_rig,i,zombie_rig[1].to_local(point))
		soldier_rig[4][i].rotation = Vector3(.24+.27*tension,0,.38*s)
		soldier_rig[6][i].rotation = Vector3(.92+.19*tension,.28*s,0)
