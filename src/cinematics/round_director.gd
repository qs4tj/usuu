extends Control
## Presentation time advances in _process while the game's physics stays stopped.
const FinalKill = preload("res://src/cinematics/final_kill.gd")
const FONT = preload("res://art/Rajdhani-Bold.ttf")
const AMBER = Color("ffa035")
const FLY = 2.85
const CUT = 1.53
const WAIT = 5.
const BLACK = 1.68
var g
var replay = FinalKill.new()
var intro_time := 0.
var countdown := 0
var fade := 0.
var normal_saturation := 1.
var original_environment
var replay_time := -1.
var has_replay := false

func setup(game):
	g = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	g.environment.adjustment_enabled = true
	normal_saturation = g.environment.adjustment_saturation
	original_environment = g.environment.duplicate()
	original_environment.sky = g.environment.sky.duplicate()
	hide()

func begin():
	g.state = "intro"
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	show()
	for v in g.views:
		v.clear_inputs()
		v.hud.hide()
		v.hand.hide()
		v.cam.cull_mask = 31
	intro(0.)

func intro(dt):
	intro_time += dt
	var t = clampf(intro_time/FLY,0.,1.)
	var p = smoothstep(0.,CUT+.3,intro_time)
	var seconds = intro_time-FLY
	var n = clampi(ceili(WAIT-seconds),0,5) if t>=1. else 0
	if n!=countdown:
		countdown = n
		g.audio("tick" if n else "accept",null,-8.)
	for a in g.soldiers: a.animator.update(a,dt)
	g.environment.adjustment_saturation = normal_saturation*(1.-smoothstep(.1,.98,t)+smoothstep(0.,WAIT,seconds))
	# Cut under the office roofs instead of passing the camera through a ceiling.
	fade = 1.-smoothstep(0.,.38,intro_time)+1.-smoothstep(0.,.18,absf(intro_time-CUT))
	for v in g.views:
		var a = v.actor
		if t<1.:
			var eye = Vector3(a.position.x*.22,36.,a.position.z*.47+8.5)
			var focus = Vector3.ZERO
			if intro_time<CUT:
				eye = eye.lerp(Vector3(a.position.x*.71,16.,a.position.z+4.5),p)
				focus = focus.lerp(a.position*.77,p)
				v.cam.fov = lerpf(65.,51.,p)
			else:
				var settle = smoothstep(CUT+.24,FLY,intro_time)
				var shoulder = a.eye()+a.basis.z*2.35+a.basis.x*.78+Vector3.UP*.62
				var wall = g.ray_line(a.eye(),shoulder)
				if wall: shoulder = wall.position.lerp(a.eye(),.17)
				eye = shoulder.lerp(a.eye(),settle)
				focus = a.eye().lerp(a.eye()-a.basis.z*4.,settle)-Vector3.UP*.29*(1.-settle)
				v.cam.fov = lerpf(53.,a.animator.view_fov,settle)
			v.cam.look_at_from_position(eye,focus)
			v.cam.cull_mask = 31 if eye.distance_to(a.eye())>.61 else 31 & ~(2<<v.index)
			v.hand.hide()
		else:
			v.cam.cull_mask = (31 & ~(2<<v.index)) | (32<<v.index)
			v.hud.show()
			v.update(dt)
			v.hand.position.y -= .43*minf(dt,.04)*(1.-smoothstep(.0,.32,seconds))
	if seconds>=WAIT:
		g.environment.adjustment_saturation = normal_saturation
		hide()
		g.resume_match()
		g.announce_match()
		replay.sample(g,true)
	queue_redraw()

func finish():
	g.state = "ending"
	g.ending_time = 0.
	g.sounds.stop_all()
	g.audio("end")
	for v in g.views:
		v.hud.hide()
		v.clear_inputs()
	for item in g.fx:
		if is_instance_valid(item[0]): item[0].hide()
	if g.effects.flakes: g.effects.flakes.speed_scale = 0.
	has_replay = not replay.clip.is_empty()
	show()
	fade = 0.
	queue_redraw()

func ending(dt):
	g.ending_time += dt
	var t = g.ending_time
	if t<BLACK:
		for unit in g.soldiers:
			if unit.fall_rig: unit.fall_rig.tick(dt)
		for v in g.views:
			if v.actor.fall_rig: v.show_fall(dt)
		g.environment.adjustment_saturation = normal_saturation*(1.-smoothstep(.05,1.,t))
		fade = smoothstep(.96,1.48,t)
	elif not has_replay:
		results()
		return
	else:
		if replay_time<0.:
			g.environment = original_environment
			g.get_node("WorldEnvironment").environment = original_environment
			replay.create(g)
		replay_time = t-BLACK
		replay.advance(g,replay_time)
		fade = 1.-smoothstep(.0,.34,replay_time)+smoothstep(FinalKill.DURATION-.4,FinalKill.DURATION,replay_time)
		if replay_time>=FinalKill.DURATION:
			results()
			return
	queue_redraw()

func results():
	hide()
	g.state = "end"
	g.career.tally(g)
	g.ui.show_page("end")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func label(at,value,px,color):
	draw_string_outline(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("06090cc8"))
	draw_string(FONT,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw():
	if g.state=="intro" and countdown==0:
		var h = 63.*(1.-smoothstep(FLY-.55,FLY,intro_time))
		for y in [0.,size.y-h]: draw_rect(Rect2(0,y,size.x,h),Color.BLACK)
		if h>30. and intro_time<CUT:
			draw_rect(Rect2(62,size.y-169,5,77),AMBER)
			label(Vector2(82,size.y-143),"TEAM DEATHMATCH" if g.versus else "BUNKER  09",22,AMBER)
			label(Vector2(80,size.y-94),g.R.MAPS[g.active_map()].to_upper(),51,Color.WHITE)
	elif g.state=="ending" and replay_time>=0.:
		for y in [0.,size.y-65]: draw_rect(Rect2(0,y,size.x,65),Color("050608ef"))
		draw_circle(Vector2(48,33),7.,Color("ff4937"))
		label(Vector2(69,43),"FINAL KILL",30,Color.WHITE)
		label(Vector2(39,size.y-23),replay.names,26,Color.WHITE)
		label(Vector2(size.x-253,41),"REPLAY   /   %04.1f s"%maxf(0.,FinalKill.DURATION-replay_time),22,AMBER)
		draw_rect(Rect2(0,size.y-67,size.x*replay_time/FinalKill.DURATION,3),AMBER)
	elif g.state=="ending":
		draw_string_outline(FONT,Vector2(0,size.y*.42),g.cause,HORIZONTAL_ALIGNMENT_CENTER,size.x,46,5,Color.BLACK)
		draw_string(FONT,Vector2(0,size.y*.42),g.cause,HORIZONTAL_ALIGNMENT_CENTER,size.x,46,Color.WHITE)
	if fade>0.: draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,fade))
