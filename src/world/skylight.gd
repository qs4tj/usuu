extends RefCounted
## Angles are measured from east (+X) towards south (+Z). Each HDR sun's
## elevation is measured in the source panorama, before tone mapping.
const DAY = preload("res://src/world/daylight.gdshader")
const NIGHT = preload("res://src/world/moonlight.gdshader")
const AZIMUTHS = [-32., 31., -26., -38.]
const NIGHT_ELEVATIONS = [27., 30., 22., 29.]
const NIGHT_FOG = [.008,.006,.005,.004]
const DAY_FOG = [.007,.0045,.0036,.004]

static func setup(parent, env, map_id, night):
	var low_sun = map_id==2
	var altitude = deg_to_rad(NIGHT_ELEVATIONS[map_id] if night else (29.18 if low_sun else 47.99))
	var heading = deg_to_rad(-24. if night else AZIMUTHS[map_id])
	var axis = Vector3(cos(heading)*cos(altitude),sin(altitude),sin(heading)*cos(altitude))
	var key = DirectionalLight3D.new()
	key.name = "Moon" if night else "Sun"
	parent.add_child(key)
	key.look_at(-axis,Vector3.UP)
	key.light_color = Color("9abfff") if night else Color("ffdfb8" if low_sun else "ffedcf")
	key.light_energy = .57 if night else (1.79 if map_id==0 else 2.18)
	key.light_specular = .54 if night else .8
	key.shadow_enabled = true
	key.shadow_bias = .027
	key.shadow_normal_bias = .78
	key.directional_shadow_split_1 = .13
	key.directional_shadow_split_2 = .32
	key.directional_shadow_split_3 = .59
	var mat = ShaderMaterial.new()
	if night:
		mat.shader = NIGHT
		mat.set_shader_parameter("compatibility",RenderingServer.get_current_rendering_method()=="gl_compatibility")
		mat.set_shader_parameter("density",load("res://art/field/celestial.png"))
		mat.set_shader_parameter("lunar_map",load("res://art/field/lroc_color_poles_1k.jpg"))
		mat.set_shader_parameter("to_moon",axis)
		mat.set_shader_parameter("horizon_color",Vector3(.025,.043,.075) if map_id==0 else Vector3(.041,.033,.06))
		mat.set_shader_parameter("haze",1.17 if map_id==0 else .94)
		night_lamps(parent,map_id)
	else:
		mat.shader = DAY
		var file = "autumn_field_puresky" if low_sun else "kloofendal_48d_partly_cloudy_puresky"
		mat.set_shader_parameter("panorama",load("res://art/field/"+file+".hdr"))
		mat.set_shader_parameter("to_sun",axis)
		mat.set_shader_parameter("solar_u",.60059 if low_sun else .59473)
		mat.set_shader_parameter("exposure",.84 if low_sun else .79)
		mat.set_shader_parameter("air",.42 if map_id==0 else .24)
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = .16 if night else .48
	env.ambient_light_color = Color("93acda") if night else Color("bacfeb")
	env.ambient_light_energy = .65 if night else .79
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_exposure = .99 if night else .93
	env.adjustment_enabled = true
	env.adjustment_contrast = .965 if night else 1.02
	env.adjustment_saturation = .94 if night else .98
	env.glow_enabled = true
	env.glow_hdr_threshold = .94 if night else 1.45
	env.glow_intensity = .47 if night else .26
	env.fog_enabled = true
	env.fog_density = NIGHT_FOG[map_id] if night else DAY_FOG[map_id]
	env.fog_sky_affect = .018 if night else .055
	env.fog_light_color = Color("334970") if night else Color("cbdff3" if map_id==0 else "d1dfec")
	env.fog_sun_scatter = .026 if night else .19
	return key

static func tune(env, key, high, players):
	var forward = RenderingServer.get_current_rendering_method()=="forward_plus"
	var cascades = high and players<=2
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if cascades and players==1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	key.directional_shadow_max_distance = 65. if cascades else 38.
	key.directional_shadow_blend_splits = cascades
	key.directional_shadow_fade_start = .82
	key.directional_shadow_split_1 = .13 if cascades and players==1 else .30
	key.shadow_blur = 1.38 if cascades else 1.
	key.light_angular_distance = .53 if high and players==1 and forward else 0.
	env.sdfgi_enabled = high and forward and players==1
	env.ssao_enabled = env.sdfgi_enabled
	env.ssao_radius = .68
	env.ssao_intensity = 1.15
	env.volumetric_fog_enabled = env.sdfgi_enabled
	env.volumetric_fog_density = .0023
	env.volumetric_fog_length = 52.

static func pool(parent,at,aim,tint,energy,reach,cone):
	var lamp = SpotLight3D.new()
	lamp.light_color = Color(tint)
	lamp.light_energy = energy
	lamp.spot_range = reach
	lamp.spot_angle = cone
	lamp.spot_attenuation = .72
	lamp.spot_angle_attenuation = 1.48
	lamp.light_specular = .49
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 29.
	lamp.distance_fade_length = 12.
	parent.add_child(lamp)
	lamp.look_at_from_position(at,aim,Vector3.FORWARD)

static func night_lamps(parent,map_id):
	var lamps = Node3D.new()
	lamps.name = "NightFixtures"
	parent.add_child(lamps)
	for side in [-1,1]:
		if map_id==0:
			pool(lamps,Vector3(-2.91,1.04,2.18+.84*side),Vector3(-6,0,2.18+side),"ffb469",4.1,7.,32.)
		if map_id==1:
			pool(lamps,Vector3(1.09,1.04,6.6+.84*side),Vector3(-3.,0,6.6+side),"ffb469",4.,7.,32.)
			pool(lamps,Vector3(-6.37,.77,2.4+.57*side),Vector3(-9.,0,2.4+side),"ff6134",2.5,4.,43.)
		if map_id<2:
			for row in [-1,1]:
				var z = 2+7.85*row
				pool(lamps,Vector3(23*side,5.4,z),Vector3(21*side,0,z),"ffbe72",9.,10.,49.)
			pool(lamps,Vector3(1.73*side,2.7,-13.55),Vector3(2.4*side,0,-10.6),"ff9239",3.8,6.,54.)
		elif map_id==2:
			pool(lamps,Vector3(2.62*side,2.79,-3.16),Vector3(4.5*side,0,-2.85),"ffbf77",4.7,7.5,58.)
			for z in [-13,0,13]:
				pool(lamps,Vector3(18.56*side,2.88,z),Vector3(16.4*side,0,z),"7bc9ff" if side<0 else "ffad68",4.,7.,55.)
		else:
			for row in [-1,1]:
				pool(lamps,Vector3(28.1*side,8.54,18.6*row),Vector3(20*side,0,16.*row),"ffe1b0",12.,19.,42.)
			pool(lamps,Vector3(15.9,2.28,1.58*side),Vector3(15.9,0,.38*side),"ffd289",3.5,5.5,50.)
			pool(lamps,Vector3(2.72,2.75,27+.83*side),Vector3(2.72,0,27.),"ffbd6a",4.2,6.,58.)
	if map_id==3:
		for x in [-17.88,-12.94]:
			pool(lamps,Vector3(x,4.95,19.46),Vector3(x,0,18.95),"ffbf7e",5.,9.,48.)
		pool(lamps,Vector3(-7.51,4.32,0),Vector3(-3.1,0,.2),"ffca83",6.,10.,54.)
		pool(lamps,Vector3(12.3,2.75,0),Vector3(7.1,0,-.7),"afdcff",4.8,8.,48.)
		pool(lamps,Vector3(-.49,5.63,-23.63),Vector3(3.,2.5,-17.),"ffd493",5.3,13.,45.)
