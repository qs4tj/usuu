extends Node3D
const R = preload("res://src/roster.gd")
const Arena = preload("res://src/arena.gd")
const Actor = preload("res://src/actor.gd")
const View = preload("res://src/players/local_view.gd")
const Hit = preload("res://src/combat/hitbox.gd")
var models = preload("res://src/rig.gd").new()
@onready var environment = $WorldEnvironment.environment
@onready var loading = $Screen/Deployment
@onready var damage = $DamageSystem
@onready var ui = $Screen/MainMenu
@onready var sounds = get_node("/root/AudioManager")
var career = preload("res://src/systems/career.gd").new()
var mobility = preload("res://src/systems/mobility.gd").new()
var feedback = preload("res://src/systems/feedback.gd").new()
var trophies = preload("res://src/systems/trophies.gd").new()
var recordings
var squad
var effects
var captions = ""
var caption_time = 0.
var next_line = 0
var radio_wait = 0.
const LINES = ["My people,","after our country had observed","strict neutrality for all these months,","with no other intention","than to maintain that stance firmly and consistently,","last night","the German armed forces,","without the slightest warning,","launched a sudden attack on our territory."]
var world
var camera
var sun_light
var backdrop
var arena
var soldiers = []
var views = []
var map_index := 0
var state := "menu"
var elapsed := 0.
var clock := 0.
var scan := 0.
var door_open := false
var notice := ""
var notice_time := 0.
var won := false
var winner := false
var cause := ""
var fx = []
var versus := false
var deathmatch = preload("res://src/systems/deathmatch.gd").new()
var party_size := 2

func active_map():
	return deathmatch.map_id if versus else map_index

var seats = [0,4,1,5]
var settings = {"graphics":1,"fov":75,"volume":7,"ambience":6,"sensitivity":5,"invert":0,"shake":1,"rumble":1,"triggers":0,"music":6,"voice":8,"subtitles":1,"deadzone":16,"ads":38,"assist":60,"contrast":0,"flash":1,"size":100}
var headshots = 0
var config = ConfigFile.new()
var panels
var strike
var director
var ending_time := 0.
var bots_only := false

func _ready():
	config.load("user://profile.cfg")
	for key in settings:
		settings[key] = int(config.get_value("settings",key,settings[key]))
	headshots = config.get_value("daily",Time.get_date_string_from_system(),0)
	career.setup(config)
	var display = preload("res://src/ui/trophy_display.gd").new()
	$Screen.add_child(display)
	display.setup(trophies)
	trophies.restore()
	ui.archive.setup(trophies)
	models.career = career
	feedback.settings = settings
	damage.damaged.connect(on_hit)
	damage.eliminated.connect(on_kill)
	damage.headshot_triggered.connect(on_headshot)
	ui.game = self
	menu()

func apply_settings():
	sounds.levels(settings.volume,settings.ambience)
	sounds.mix_levels(settings)
	var high = settings.graphics==1
	if backdrop: backdrop.lighting(high)
	for viewport in get_tree().get_nodes_in_group("player_screen")+[get_viewport()]:
		viewport.use_occlusion_culling = true
		viewport.msaa_3d = Viewport.MSAA_2X if high and views.size()<3 else Viewport.MSAA_DISABLED
		if viewport!=get_viewport():
			viewport.scaling_3d_scale = (1. if high else .83) if views.size()==2 else (.83 if high else .67)
	if arena:
		if is_instance_valid(sun_light):
			sun_light.directional_shadow_max_distance = 58. if high and views.size()<=2 else 30.
			sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if high and views.size()<=2 else DirectionalLight3D.SHADOW_ORTHOGONAL
		var forward = RenderingServer.get_current_rendering_method()=="forward_plus"
		environment.sdfgi_enabled = high and forward and views.size()==1
		environment.volumetric_fog_enabled = high and forward and views.size()==1
		environment.volumetric_fog_density = .008
	for v in views:
		v.actor.animator.shake = settings.shake
		v.actor.animator.view_fov = settings.fov
	for key in settings: config.set_value("settings",key,settings[key])
	config.save("user://profile.cfg")

func audio(key,at=null,db=-5.):
	sounds.cue(key,at,db)

func soldier_line(a):
	if versus: return
	if a.infected or a.hp<=0 or radio_wait>0 or caption_time>0 or settings.voice==0: return
	caption_time = sounds.transmit(next_line)
	radio_wait = caption_time+2.8
	captions = R.CALL[a.id]+"    /    "+LINES[next_line]
	next_line = (next_line+1)%LINES.size()

func radio(key):
	sounds.speak(key)
	captions = {"deploy":"Squad in position. Secure Shelter 09.","hunt":"Containment lost. Do not let them reach the core.","breach":"Door open. Move to the core.","save":"Back on your feet.","countdown":"Strike confirmed. Get inside.","close":"Core locked down.","help":"I need a hand over here."}[key]
	caption_time = 2.85

func buzz(a,strength,duration=.105):
	for v in views:
		if v.actor==a: feedback.pulse(v.device,strength,duration)

func reset_world():
	if is_instance_valid(director): director.free()
	director = null
	career.ranks.clear()
	caption_time = 0.
	radio_wait = 0.
	effects = null
	squad = null
	recordings = null
	if is_instance_valid(panels): panels.free()
	if is_instance_valid(world): world.free()
	backdrop = null
	strike = null
	arena = null
	soldiers.clear()
	views.clear()
	fx.clear()
	sounds.stop_all()
	world = Node3D.new()
	add_child(world)
	panels = Control.new()
	$Screen.add_child(panels)
	$Screen.move_child(panels,0)
	panels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	environment = Environment.new()
	$WorldEnvironment.environment = environment
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 5.
	camera = Camera3D.new()
	world.add_child(camera)
	camera.near = .025
	camera.far = 180.
	camera.current = true
	ending_time = 0

func menu():
	if career.check_day(): headshots = config.get_value("daily",career.day,0)
	reset_world()
	state = "menu"
	backdrop = preload("res://src/world/standoff.gd").new()
	backdrop.setup(world,camera,environment,settings.graphics==1)
	sounds.bed("embers")
	apply_settings()
	menu_return()

func menu_return():
	if state!="menu": transition_to(0)
	else:
		ui.show_page("mp_local" if versus else "menu")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# Destinations are a seat count or zero for the lobby.
func transition_to(to:int):
	if to<0 or state in ["loading","strike","ending"]: return
	var ids = seats.slice(0,maxi(1,to))
	if to<=0 and not views.is_empty():
		ids.clear()
		for v in views: ids.append(v.actor.id)
	state = "loading"
	ui.hide()
	panels.hide()
	world.hide()
	sounds.stop_all()
	audio("travel")
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if versus: ids = deathmatch.roles.slice(0,deathmatch.count)
	loading.begin(to,active_map(),ids,deathmatch.team_size if versus else 0)

func advance_loading(dt):
	var complete = loading.tick(dt)
	if not loading.prepared and loading.seconds>=.26:
		loading.prepared = true
		if loading.destination>0: start(loading.destination,true)
		elif loading.destination==0: menu()
		# Keep the simulation frozen while the bar finishes.
		state = "loading"
		ui.hide()
		panels.hide()
		world.hide()
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if not complete: return
	loading.hide()
	world.show()
	panels.show()
	if loading.destination>0: director.begin()
	else:
		state = "menu"
		menu_return()

func devices(count):
	var ids = Input.get_connected_joypads()
	var result = []
	# Use pads first. With one pad and two players the keyboard remains P1.
	if ids.size()<count: result.append(-1)
	for id in ids:
		if result.size()<count: result.append(id)
	if result.size()<count: result.append(-2)
	while result.size()<count: result.append(-3)
	return result

func source_label(source):
	if source==-1: return "WASD + MOUSE"
	if source==-2: return "ARROWS + IJKL"
	if source==-3: return "CONNECT CONTROLLER"
	return "CONTROLLER "+str(source+1)

func cycle_seat(index,dir,count):
	var other = seats.slice(0,count)
	other.remove_at(index)
	seats[index] = posmod(seats[index]+dir,8)
	while seats[index] in other: seats[index] = posmod(seats[index]+dir,8)

func unique_seats():
	for i in party_size:
		if seats[i] in seats.slice(0,i): cycle_seat(i,1,party_size)

func setup_screens(count):
	var controls = devices(count)
	var taken = []
	if count>1:
		camera.current = false
		var black = ColorRect.new()
		black.color = Color.BLACK
		black.size = Vector2(1440,810)
		panels.add_child(black)
	for i in count:
		var rect = Rect2(0,0,1440,810)
		var cam = camera
		if count>1:
			rect = Rect2(0,i*405,1440,404) if count==2 else Rect2(i%2*720,i/2*405,719,404)
			if count==3 and i==2: rect.position.x = 360
			var container = SubViewportContainer.new()
			panels.add_child(container)
			container.position = rect.position
			container.size = rect.size
			container.stretch = true
			var screen = SubViewport.new()
			screen.world_3d = get_world_3d()
			screen.size = Vector2i(rect.size)
			screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			container.add_child(screen)
			screen.add_to_group("player_screen")
			screen.audio_listener_enable_3d = i==0
			cam = Camera3D.new()
			screen.add_child(cam)
		var region = Control.new()
		panels.add_child(region)
		region.clip_contents = true
		region.position = rect.position
		region.size = rect.size
		var hud = preload("res://scenes/ui/HUD.tscn").instantiate()
		region.add_child(hud)
		var view = View.new()
		views.append(view)
		var a = soldiers[i if versus else seats[i]]
		if not versus and a in taken:
			# Two seats can queue the same class. Use an unclaimed bot on that side.
			for other in soldiers:
				if other.team==a.team and other not in taken and other.id not in seats.slice(i+1,count):
					a = other
					a.equip_role(seats[i])
					break
		taken.append(a)
		var entry = Vector3(-13 if a.id<4 else 13,0,[2.,-12.,5.,18.][a.id%4])
		if a.id%4==1 or a.id%4==3: entry.x = a.position.x*.92
		if versus: entry = Vector3(0,0,a.position.z)
		var approach = entry-a.position
		a.rotation.y = atan2(-approach.x,-approach.z)
		view.setup(self,a,cam,hud,controls[i],i)
		a.human = not bots_only
	apply_settings()

func _input(e):
	if not is_node_ready() or state=="loading": return
	if state in ["play","intro"] and e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
		for v in views:
			if v.device==e.device:
				pause_match(v.index)
				return
		pause_match()
		return
	if state=="intro":
		if e is InputEventKey and e.pressed and e.physical_keycode==KEY_ESCAPE:
			pause_match()
			return
		for v in views: v.select_role(e)
		return
	if state=="strike":
		strike.handle(e)
		return
	if state!="play":
		if state=="pause" and (e is InputEventJoypadButton or e is InputEventJoypadMotion) and views[paused_seat].device>=0 and e.device!=views[paused_seat].device: return
		if state!="ending": ui.handle(e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode==KEY_ESCAPE:
		for v in views:
			if v.actor.hacking:
				v.actor.hacking = false
				v.actor.hold = false
				return
		pause_match()
	else:
		for v in views: v.input(e)

var paused_seat := 0
var pause_origin := "play"
func pause_match(seat=0):
	paused_seat = clampi(seat,0,maxi(views.size()-1,0))
	pause_origin = state
	if pause_origin=="intro": director.hide()
	state = "pause"
	for unit in soldiers:
		if unit.fall_rig: unit.fall_rig.set_paused(true)
	for v in views: v.clear_inputs()
	ui.show_page("pause")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume_match():
	for unit in soldiers:
		if unit.fall_rig and unit.fall_rig.age<2.48: unit.fall_rig.set_paused(false)
	ui.hide()
	if state=="pause" and pause_origin=="intro":
		state="intro"
		director.show()
		return
	state = "play"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(dt):
	clock += dt
	feedback.update(views,state=="play")
	if state!="loading":
		caption_time = maxf(0.,caption_time-dt)
		radio_wait = maxf(0.,radio_wait-dt)
	if state=="loading":
		advance_loading(dt)
		return
	if state=="intro":
		director.intro(dt)
		return
	if state=="strike":
		strike.advance(dt)
		return
	if backdrop:
		backdrop.side(seats[0],career)
		backdrop.advance(dt)
	if state=="ending": director.ending(dt)

func lamp(at,tint,power,radius):
	var light = OmniLight3D.new()
	world.add_child(light)
	light.position = at
	light.light_color = Color(tint)
	light.light_energy = power
	light.omni_range = radius
	return light

func start(count=1,defer_deployment=false):
	reset_world()
	match active_map():
		2: arena = preload("res://src/world/relay.gd").new()
		3: arena = preload("res://src/world/outpost.gd").new()
		_: arena = Arena.new()
	squad = preload("res://src/systems/squad.gd").new()
	effects = preload("res://src/world/effects.gd").new()
	effects.setup(self)
	var stage = preload("res://scenes/maps/Arena.tscn").instantiate()
	world.add_child(stage)
	arena.setup(stage,active_map()==0)
	stage.mount(arena.root)
	if not versus:
		recordings = preload("res://src/world/recordings.gd").new()
		recordings.setup(stage,map_index,trophies)
	var snowy = active_map()==0
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("386695" if snowy else "52556c")
	sky.sky_horizon_color = Color("9eb6cb" if snowy else "e8ad82")
	sky.sky_curve = .5
	sky.ground_horizon_color = sky.sky_horizon_color
	environment.sky = Sky.new()
	var cloudscape = PanoramaSkyMaterial.new()
	cloudscape.panorama = preload("res://art/field/kloofendal_48d_partly_cloudy_puresky.hdr") if snowy else preload("res://art/field/autumn_field_puresky.hdr")
	cloudscape.energy_multiplier = .43 if snowy else .73
	environment.sky.sky_material = cloudscape
	environment.fog_sky_affect = .24
	environment.glow_enabled = true
	environment.glow_intensity = .52
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_energy = .67
	environment.tonemap_exposure = .91
	environment.ambient_light_color = Color("b8d1ed" if snowy else "b3bdd1")
	environment.fog_enabled = true
	environment.fog_density = .016 if snowy else .010
	environment.fog_light_color = sky.sky_horizon_color
	var sun = DirectionalLight3D.new()
	world.add_child(sun)
	sun_light = sun
	sun.rotation_degrees = Vector3(-39, -35 if snowy else 136,0)
	sun.light_color = Color("fff0db" if snowy else "ffcf9c")
	sun.light_energy = 1.13 if snowy else 1.61
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 68.
	sun.shadow_bias = .045
	if active_map()>=2:
		environment.ambient_light_color = Color("ced6de")
		environment.ambient_light_energy = .58
		environment.fog_light_color = Color("c9b9a5")
		environment.fog_density = .009
		environment.fog_sky_affect = .54
		environment.adjustment_enabled = true
		environment.adjustment_saturation = .78
		environment.adjustment_contrast = 1.09
		sun.light_color = Color("ffe5c3")
		sun.light_energy = 1.24
		sun.rotation_degrees = Vector3(-33,124,0)
	if active_map()==3:
		sun.rotation_degrees = Vector3(-55,-41,0)
		environment.adjustment_saturation = 1.
		environment.fog_density = .005
	if snowy: snowfall()
	if versus:
		deathmatch.populate(self,count)
	else:
		spawn_bunker_teams()
	door_open = false
	elapsed = 0.
	scan = 0.
	cause = ""
	setup_screens(count)
	director = preload("res://src/cinematics/round_director.gd").new()
	$Screen.add_child(director)
	director.setup(self)
	sounds.bed("wind")
	if not defer_deployment:
		resume_match()
		announce_match()

func announce_match():
	if versus:
		notify("TEAM DEATHMATCH    /    FIRST TO %d"%deathmatch.LIMIT,3.)
		return
	if views[0].actor.infected:
		audio("groan",null,-6.)
	else: soldier_line(views[0].actor)
	notify("ELIMINATE THE ENEMY OR CAPTURE BUNKER 09",3.5)

func spawn_bunker_teams():
	for id in 8:
		var a = Actor.new()
		world.add_child(a)
		a.game = self
		a.setup(id,Vector3(29 if id>=4 else -29,.02,[1.66,-3.2,7.8,11.][id%4]),models)
		soldiers.append(a)

func snowfall():
	var p = CPUParticles3D.new()
	world.add_child(p)
	p.position = Vector3(0,13,0)
	effects.flakes = p
	p.amount = 3400 if settings.graphics==1 else 1700
	p.lifetime = 9.
	p.preprocess = 8.
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(39,1,26)
	p.direction = Vector3(.6,-1,.16)
	p.spread = 14
	p.gravity = Vector3(.06,-.25,0)
	p.initial_velocity_min = 1.
	p.initial_velocity_max = 1.65
	p.mesh = QuadMesh.new()
	p.mesh.size = Vector2(.052,.052)
	var flake = StandardMaterial3D.new()
	flake.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	flake.distance_fade_min_distance = .5
	flake.distance_fade_max_distance = 1.85
	var falloff = GradientTexture2D.new()
	falloff.width = 16
	falloff.height = 16
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(.5,.5)
	falloff.fill_to = Vector2(.99,.5)
	falloff.gradient = Gradient.new()
	falloff.gradient.colors = PackedColorArray([Color("ffffffde"),Color("e6efff00")])
	flake.albedo_texture = falloff
	p.mesh.material = flake
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func notify(message,seconds=1.8):
	notice = message
	notice_time = seconds

func near_goal(a):
	if versus: return false
	return a.position.distance_to(Arena.CORE if door_open else Arena.DOOR)<(1.75 if door_open else 1.93)


func sweet(a):
	return [.73,.28,.61][a.locks]

func puzzle(a):
	if not a.hacking:
		a.hacking = true
		a.locks = 0
		a.phase = 0.
		audio("tick")
	elif absf(pingpong(a.phase,1.)-sweet(a))<.127:
		a.locks += 1
		a.phase = 0.
		audio("lock")
		if a.locks==3: open_door()
	else:
		a.locks = maxi(a.locks-1,0)
		audio("fail")
		a.phase = 0.

func open_door():
	door_open = true
	arena.unlock()
	for a in soldiers:
		a.progress = 0
		a.think = 0
		a.hacking = false
	audio("alarm",Arena.DOOR)
	radio("breach")
	notify("BUNKER OPEN   /   REACH THE CORE",3)

func finish(infected,reason):
	winner = infected
	won = views[0].actor.infected==winner
	cause = reason
	director.finish()

func objective(a,dt):
	if squad.rescue(self,a,dt): return
	if a.vault>0 or a.slide>0: return
	if not near_goal(a):
		a.progress = 0
		a.hacking = false
		return
	if a.human:
		if not door_open: return
		if not a.hold:
			a.progress = 0
			return
	elif a.id%4!=1 and is_instance_valid(a.target) and a.target.hp>0:
		a.progress = 0
		return
	if a.hidden(): a.active = 0
	a.progress += dt
	if not door_open and a.progress>=6.2: open_door()
	elif door_open and a.progress>=3.:
		a.objective_score += 550
		start_strike(a)

func start_strike(operator):
	if state=="play" and not bots_only:
		trophies.award("core_disabled" if operator.infected else "core_armed",operator)
	state = "strike"
	winner = operator.infected
	won = views[0].actor.infected==winner
	cause = "CORE DISABLED" if winner else "NUCLEAR STRIKE"
	for v in views:
		v.clear_inputs()
		v.hand.hide()
	panels.hide()
	ui.hide()
	for viewport in get_tree().get_nodes_in_group("player_screen"):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sounds.stop_all()
	var sequence = preload("res://scenes/cinematics/Overrun.tscn") if winner else preload("res://scenes/cinematics/Strike.tscn")
	strike = sequence.instantiate()
	world.add_child(strike)
	strike.setup(self,operator)
	radio("close" if winner else "countdown")

func strike_finished():
	director.finish()

func reload_gun(a):
	if a.infected or a.switch_time>0 or a.reload_left>0: return
	if a.ammo==R.MAG[a.weapon_id()] or a.reserve[a.slot]==0: return
	a.reload_left = a.reload_duration()
	soldier_line(a)
	audio("reload",null if a.human else a.eye(),-10)

func skill(a):
	if a.cooldown>0 or a.hp<=0: return
	a.cooldown = R.COOL[a.id]
	a.active = R.DURATION[a.id]
	if a.infected: audio("groan",a.eye(),-9)
	else: soldier_line(a)
	var aura = lamp(a.eye(),R.TRIM[a.id],2.3,3.4)
	fx.append([aura,.31])
	audio("pulse",null if a.human else a.eye(),-7)
	match a.id:
		2:
			for t in soldiers:
				if t.team==a.team and t.hp>0 and t.position.distance_to(a.position)<9:
					t.hp = minf(R.HP[t.id],t.hp+57.)
		3:
			if versus: deathmatch.recon[a.team] = elapsed+a.active
			else: scan = a.active
		4: a.dash = -a.basis.z
		6:
			for t in soldiers:
				if not t.infected and t.hp>0 and t.position.distance_to(a.position)<11 and clear(a,t):
					t.fatigue = 2.4
				t.sprinting = false
				t.recovery = maxf(.38,t.recovery)

func ray_line(start,end):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start,end,1))

func ray(a,point,mask):
	var q = PhysicsRayQueryParameters3D.create(a.eye(),point,mask,[a.get_rid()])
	q.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(q)

func clear(a,t):
	return ray(a,t.eye(),1).is_empty()

func on_hit(a,t,amount):
	a.score += roundi(amount)
	a.landed += 1
	buzz(t,.53,.14)
	if a.human:
		a.marker = .19
		audio("hit",null,-14)
	t.animator.flinch()

func on_headshot(a,_victim,fatal):
	a.hits_head += 1
	if not a.human: return
	a.stop_time = .065
	a.animator.impact = .11
	if career.check_day(): headshots = 0
	headshots += 1
	config.set_value("daily",Time.get_date_string_from_system(),headshots)
	config.save("user://profile.cfg")
	for v in views:
		if v.actor==a: v.hud.headshot(fatal)
	audio("head",null,-7.)

func on_kill(a,t):
	if state=="play": director.replay.mark(self,a,t)
	if state=="play" and not bots_only and a.infected!=t.infected:
		trophies.award("zombie_kill" if a.infected else "soldier_kill",a)
	t.hacking = false
	t.zoom = false
	t.rescuer = null
	t.reload_left = 0.
	t.switch_time = 0.
	t.switch_pending = false
	t.sprinting = false
	t.fall_from(a.global_position)
	if state=="play" and t.fall_rig: director.replay.fall_samples=t.fall_rig.recording
	t.rush = 0.
	t.velocity = Vector3.ZERO
	t.recovery = 0.
	t.stop_time = 0.
	for v in views:
		if v.actor==t: v.clear_inputs()
	t.active = 0
	t.deaths += 1
	t.saving = 0.
	t.slide = 0.
	t.vault = 0.
	t.patient = null
	t.progress = 0.
	if versus:
		deathmatch.kill(self,a,t)
		return
	t.bleed = 0. if t.revived else 12.
	if t.human and t.bleed>0:
		if t.infected: audio("groan")
		else: radio("help")
	notify(R.CALL[a.id]+"   /   ELIMINATED   "+R.CALL[t.id])

func swipe(a,forward):
	var best = null
	var dist = 2.49
	for t in soldiers:
		if t.infected or t.hp<=0: continue
		var v = t.eye()-a.eye()
		if v.length()<dist and v.normalized().dot(forward)>.45 and clear(a,t):
			best = t
			dist = v.length()
	if best: damage.apply(a,best,R.DAMAGE[a.id]*(1. if a.human else .52))
	if a.id==7 and a.active>0 and best: damage.apply(a,best,18.)
	if a.id in [4,7]: a.active = 0
	audio("claw",null if a.human else a.eye())

func attack(a,forward):
	if a.switch_time>0 or a.recovery>0 or a.reload_left>0: return
	var id = a.weapon_id()
	if a.vault>0 or a.saving>0: return
	a.recovery = R.DELAY[id]*(.5 if id==0 and a.active>0 else 1.)
	if a.infected:
		buzz(a,.4)
		swipe(a,forward)
		return
	var human = a.human
	if a.ammo<=0:
		reload_gun(a)
		return
	a.ammo -= 1
	if versus:
		a.ping_until = elapsed+1.1
		a.protect = 0.
	a.shots += 1
	if a.human or a.shots%6==1: soldier_line(a)
	if a.ammo==0: reload_gun(a)
	var spread = [.013,.083,.023,.004,0.,0.,0.,0.,.018,.011,.03,.009][id]
	var kick = [.044,.111,.026,.132,0.,0.,0.,0.,.076,.128,.031,.047][id]
	a.animator.shot(kick)
	if human:
		a.pitch = clampf(a.pitch+kick*(.15 if a.zoom else .29),-1.4,1.4)
		a.rotation.y += a.rng.randf_range(-.08,.08)*kick
		buzz(a,minf(.95,.18+kick*6.),minf(a.recovery,.16))
		if a.low: spread *= .74
		if a.velocity.length()>5.: spread *= 1.48
		if a.zoom: spread *= .3
		if id==0 and a.active>0: spread = .001
	else:
		spread += .028
		a.recovery *= 1.38
	audio("shot"+str(id),null if human else a.eye(),-5 if human else -9)
	var muzzle = a.eye()+forward*.96+a.basis.x*.171-Vector3.UP*.169
	var flash = lamp(muzzle,"ffaf43",2.7,2.4)
	fx.append([flash,.055])
	for i in (9 if id==1 else 1):
		var deviation = Vector3(a.rng.randfn(),a.rng.randfn(),a.rng.randfn())*spread
		var end = a.eye()+(forward+deviation).normalized()*75
		var result = ray(a,end,1 | (8<<(1-a.team)))
		if result:
			end = result.position
			var t = result.collider
			if t is Hit:
				damage.hit(a,t,R.DAMAGE[id]*(1. if human else .40))
				if state!="play": return
			elif i==0 and muzzle.distance_to(end)<32:
				effects.spray(end,result.normal,true)
				if human: effects.spray(end,result.normal)
		if i==0 and muzzle.distance_to(end)>.35:
			var line = models.rod(world,muzzle,end,.009,"ffd578:lit","b")
			fx.append([line,.049])

func move_actor(a,dir,dt):
	if mobility.move(a,dt): return
	var vel = dir*R.SPEED[a.id]*(.77 if not a.human else 1.)*(.46 if a.fatigue>0 else 1.)
	if a.low: vel *= .52
	if a.slide>0: vel = a.glide*(3.6+10.*a.slide)
	if a.infected and not a.human: vel *= 1.11
	if a.id==7 and a.active>0: vel *= 1.11
	if a.id==5 and a.active>0: vel *= .89
	if a.id==4 and a.active>0:
		vel = a.dash*22
		for t in soldiers:
			if not t.infected and t.hp>0 and t.position.distance_to(a.position)<1.64 and clear(a,t):
				damage.apply(a,t,60 if a.human else 36)
				a.active = 0
				break
	for t in soldiers:
		if t==a or t.hp<=0: continue
		var away = a.position-t.position
		away.y = 0
		if away.length()<.79: vel += away.normalized()*(.79-away.length())*10
	a.velocity.x = vel.x
	a.velocity.z = vel.z
	a.velocity.y -= dt*18
	a.move_and_slide()
	a.footprint -= dt
	effects.step(a)

func bot(a,dt):
	a.think -= dt
	var goal = Arena.CORE if door_open else Arena.DOOR
	if a.think<=0:
		var plan = deathmatch.think(self,a) if versus else squad.think(self,a,goal)
		a.destination = arena.next_point(a.position,plan[0])
		if plan[1]!=a.patient: a.saving = 0.
		a.patient = plan[1]
	if a.patient and a.position.distance_to(a.patient.position)<2.25:
		move_actor(a,Vector3.ZERO,dt)
		return
	var v = a.destination-a.position
	v.y = 0
	var dir = v.normalized() if v.length()>.175 else Vector3.ZERO
	if near_goal(a): dir = Vector3.ZERO
	var face = dir
	if is_instance_valid(a.target) and a.target.hp>0:
		var delta = a.target.eye()-a.eye()
		if not a.infected:
			# Bots aim at the torso with only occasional precision shots.
			delta.y -= .16 if a.id!=3 else .07
		face = delta.normalized()
		if a.infected and delta.length()>1.72 and clear(a,a.target) and delta.length()<4:
			dir = Vector3(face.x,0,face.z).normalized()
		if (not a.infected or delta.length()<2.28) and clear(a,a.target) and (not a.target.hidden() or scan>0):
			if a.progress==0 or a.id%4!=1: attack(a,face)
			if state!="play": return
			if a.infected: dir = Vector3.ZERO
	if face.length()>.01:
		var goal_yaw = atan2(-face.x,-face.z)
		a.rotation.y = rotate_toward(a.rotation.y,goal_yaw,dt*(10. if a.target else 6.8))
	move_actor(a,dir,dt)

func skill_direction(a,distance):
	if a.cooldown>0: return
	if a.id==4:
		if distance>10: return
		var v = a.target.position-a.position
		a.rotation.y = atan2(-v.x,-v.z)
	if a.id==6 and distance>10: return
	if a.id==7 and distance<3: return
	skill(a)

func _physics_process(dt):
	if state!="play": return
	elapsed += dt
	if not bots_only and not versus: recordings.update(elapsed,views)
	if effects.flakes:
		effects.flakes.gravity = Vector3(.24+.32*sin(elapsed*.48),-.25,.13)
		environment.fog_density = .016+.005*sin(elapsed*.42)
	notice_time -= dt
	scan -= dt
	if door_open: arena.gate.position.y = minf(4.6,arena.gate.position.y+dt*4.)
	for i in range(fx.size()-1,-1,-1):
		fx[i][1] -= dt
		if fx[i][1]<=0:
			fx[i][0].free()
			fx.remove_at(i)
	for a in soldiers:
		if a.stop_time>0:
			a.stop_time -= dt
			continue
		a.animate(dt)
		if a.hp<=0: continue
		if a.human:
			for v in views:
				if v.actor==a: v.control(dt)
		else: bot(a,dt)
		if not versus: objective(a,dt)
		if state!="play": return
	for v in views: v.update(dt)
	director.replay.sample(self)
	if versus:
		deathmatch.tick(self,dt)
		return
	var live = counts()
	if live[0]==0 or live[1]==0: finish(live[0]==0,"TEAM ELIMINATION")

func counts():
	var live = [0,0]
	for a in soldiers:
		if a.hp>0: live[a.team] += 1
	return live
