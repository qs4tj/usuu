extends Node
const Sector=preload("res://game/sector.gd")
const Fighter=preload("res://game/fighter.gd")
const Overlay=preload("res://ui/instrument.gd")
const Modes=["BREACH","TEAM DEATHMATCH","CONTROL"]
const ArenaNames=["FROSTLINE","MERIDIAN","OUTPOST 07"]
const BRIEF=["Breach the reactor. Arm it or kill the signal.","First team to 20 eliminations wins.","Hold the reactor ring for 45 seconds."]
var brain=preload("res://game/tactics.gd").new()
var controls_io=preload("res://game/input.gd").new()
var sound=preload("res://game/foley.gd").new()
var hud
var map
var stage
var lobby_camera
var hero
var guest
var portrait
var views=[]
var units=[]
var players=[]
var state="menu"
var row=0
var mode=0
var arena=2
var night=false
var local_count=1
var team_size=4
var choice=[0,4,1,5]
var menu_player=0
var selected_player=0
var settings=false
var sensitivity=1.
var assist=true
var music=60
var fx=75
var quality=true
var profile=ConfigFile.new()
var xp=0
var records=0
var clock=0.
var intro=0.
var elapsed=0.
var elapsed_end=0.
var frags=[0,0]
var hold=[0.,0.]
var latest=""
var feed_time=0.
var breached=false
var hacking=[0.,0.]
var activation=[0.,0.]
var console=Vector3.ZERO
var victory=-1
var ending=""
var detonated=false
var last_hit
var fallen
var stick_latch=Vector2.ZERO
var world_parent
var effects=[]
var no_save=false
var is_testing=false
var next_tick=[0.,0.]

func _ready():
	controls_io.game=self
	add_child(sound)
	profile.load("user://afterlight.cfg")
	for k in ["sensitivity","assist","quality","music","fx","xp","records","night","arena","mode","team_size"]:
		set(k,profile.get_value("profile",k,get(k)))
	apply_settings()
	world_parent=Control.new()
	add_child(world_parent)
	world_parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud=Overlay.new()
	hud.game=self
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(resize_views)
	home()

func apply_settings():
	sound.loops.volume_db=linear_to_db(music*.007) if music else -80.
	sound.mix_db=linear_to_db(fx*.009) if fx else -80.
	if map:map.solar.shadow_enabled=quality
	for v in views:v.msaa_3d=Viewport.MSAA_2X if quality and local_count==1 else Viewport.MSAA_DISABLED

func save():
	apply_settings()
	if no_save:return
	for k in ["sensitivity","assist","quality","music","fx","xp","records","night","arena","mode","team_size"]:
		profile.set_value("profile",k,get(k))
	profile.save("user://afterlight.cfg")

func clean():
	for child in world_parent.get_children():
		world_parent.remove_child(child)
		child.queue_free()
	if stage:
		remove_child(stage)
		stage.queue_free()
	views.clear()
	units.clear()
	players.clear()
	effects.clear()
	map=null
	hero=null
	guest=null
	last_hit=null
	fallen=null
	stage=Node3D.new()
	add_child(stage)
	map=Sector.new()
	stage.add_child(map)

func home():
	clean()
	state="menu"
	row=0
	settings=false
	menu_player=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	map.setup(arena,true,true)
	lobby_camera=Camera3D.new()
	stage.add_child(lobby_camera)
	lobby_camera.fov=39.
	lobby_camera.current=true
	map.env.fog_density=.056
	map.env.fog_light_color=Color("2a3643")
	map.env.ambient_light_energy=.39
	map.solar.light_energy=1.28
	map.light(Vector3(1.48,1.31,9.43),Color("ff8e43"),3.6,4.7)
	map.light(Vector3(4.09,2.52,6.37),Color("8cdfff"),3.8,4.3)
	map.light(Vector3(2,.4,5.25),Color("ff5014"),5.8,4.1)
	map.instance("freight",Vector3(-3.94,0,3.8),.22)
	map.instance("cache",Vector3(5,0,5),.72)
	map.instance("gateway",Vector3(1,0,1.5))
	show_operator()
	apply_settings()
	menu_camera()

func show_operator():
	for p in [hero,guest]:
		if p:
			p.hide()
			p.queue_free()
	var infected=choice[selected_player]>=4
	hero=map.instance("hollow" if infected else "vanguard",Vector3(2.49,0,7.36),-.52,true)
	guest=map.instance("vanguard" if infected else "hollow",Vector3(1.67,0,5.53),.86,true)
	map.equip(hero,choice[selected_player])
	map.equip(guest,0)
	var order=choice[selected_player]%4
	hero.scale=Vector3.ONE*[1.,.959,1.011,1.056][order]
	for mesh in hero.find_children("*","MeshInstance3D",true,false):
		for j in mesh.mesh.get_surface_count():
			var base=mesh.mesh.surface_get_material(j)
			if base.resource_name in ["canvas","skin","khaki"]:
				var tint=base.duplicate()
				tint.albedo_color=Color(["a69167","49747b","687080","ad6139"][order]).darkened(.23 if base.resource_name=="canvas" else .05)
				mesh.set_surface_override_material(j,tint)
	for p in [hero,guest]:
		var anim=p.find_child("AnimationPlayer",true,false)
		if anim:
			var id=anim.get_animation_list()[0]
			anim.play(id)
			anim.seek(.2,true)
			anim.pause()
	portrait=hero.find_child("Spine",true,false)

func menu_camera():
	lobby_camera.position=Vector3(1.53+sin(clock*.18)*.235,1.499,9.845+cos(clock*.24)*.081)
	lobby_camera.look_at(Vector3(1.638,1.218,7.22))
	portrait.rotation.z=.013*sin(clock*.83)
	portrait.rotation.x=.033+.019*sin(clock*1.86)
	hero.rotation.y=-.87+sin(clock*.4)*.078
	guest.rotation.y=.72+.12*cos(clock*.5)
	guest.position.y=.018*cos(clock*2.7)

func rows():
	if settings:return [["LOOK SPEED","%3d%%"%roundi(sensitivity*100)],["AIM ASSIST","ON" if assist else "OFF"],["SHADOWS","HIGH" if quality else "OFF"],["MUSIC",str(music)],["EFFECTS",str(fx)],["RETURN",""]]
	if state=="results":return [["PLAY AGAIN",""],["HEADQUARTERS",""]]
	if state=="pause":
		var who=players[menu_player]
		return [["RESUME",""],["OPERATOR",Fighter.ARCHETYPES[who.next_role]],["SETTINGS",""],["LEAVE MATCH",""]]
	return [["DEPLOY",""],["MODE",Modes[mode]],["OPERATOR  %d"%(selected_player+1),Fighter.ARCHETYPES[choice[selected_player]]],["SECTOR",ArenaNames[arena]],["LIGHT","NIGHT" if night else "DAY"],["LOCAL PLAYERS",str(local_count)],["TEAM SIZE","%d V %d"%[team_size,team_size]],["SETTINGS",""]]

func adjust(direction:int):
	if settings:
		match row:
			0:sensitivity=clampf(sensitivity+direction*.1,.3,2.)
			1:assist=not assist
			2:quality=not quality
			3:music=clampi(music+direction*5,0,100)
			4:fx=clampi(fx+direction*5,0,100)
			5:settings=false;row=0
		save()
	elif state=="pause":
		match row:
			0:resume()
			1:
				var p=players[menu_player]
				p.next_role=p.team*4+posmod(p.next_role+direction,4)
				choice[menu_player]=p.next_role
				if intro>0:p.reset_spawn()
			2:settings=true;row=0
			3:home()
	elif state=="results":
		if row==0:deploy()
		else:home()
	else:
		match row:
			0:deploy()
			1:mode=posmod(mode+direction,3)
			2:
				choice[selected_player]=posmod(choice[selected_player]+direction,8)
				show_operator()
			3:
				arena=posmod(arena+direction,3)
				var keep=row
				home()
				row=keep
			4:night=not night
			5:
				local_count=1+posmod(local_count-1+direction,4)
				selected_player=local_count-1
				show_operator()
			6:team_size=1+posmod(team_size-1+direction,8)
			7:settings=true;row=0
		var party=0
		for i in local_count:party+=int(choice[i]<4)
		team_size=maxi(team_size,maxi(party,local_count-party))

func menu_action(key:String):
	sound.play_fx("tick")
	match key:
		"up":row=posmod(row-1,rows().size())
		"down":row=posmod(row+1,rows().size())
		"left":adjust(-1)
		"right","enter":adjust(1)
		"tab":
			if state=="menu" and not settings:
				selected_player=(selected_player+1)%local_count
				row=2
				show_operator()
		"back":
			if settings:settings=false;row=0
			elif state=="pause":resume()
			elif state=="results":home()

func pause_for(id:int):
	if state not in ["intro","live"]:return
	menu_player=clampi(id,0,local_count-1)
	state="pause"
	row=0
	settings=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func resume():
	state="intro" if intro>0 else "live"
	row=0
	controls_io.bind_pads()
	if not controls_io.touch_mode:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _input(e):
	if e is InputEventScreenTouch:controls_io.touch_mode=true
	if state in ["live","intro"]:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:pause_for(0)
		elif e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:pause_for(controls_io.devices.find(e.device))
		elif state=="live" or e is InputEventScreenTouch:controls_io.handle(e)
		return
	if state not in ["menu","pause","results"]:return
	if e is InputEventKey and e.pressed and not e.echo:
		var action={KEY_UP:"up",KEY_DOWN:"down",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_ENTER:"enter",KEY_SPACE:"enter",KEY_ESCAPE:"back",KEY_TAB:"tab"}
		if action.has(e.keycode):menu_action(action[e.keycode])
	elif e is InputEventJoypadButton and e.pressed:
		var action={JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_A:"enter",JOY_BUTTON_B:"back",JOY_BUTTON_START:"back",JOY_BUTTON_Y:"tab"}
		if action.has(e.button_index):menu_action(action[e.button_index])
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var ax=e.axis
		if absf(e.axis_value)<.35:stick_latch[ax]=0.
		elif absf(e.axis_value)>.69 and stick_latch[ax]==0:
			stick_latch[ax]=signf(e.axis_value)
			menu_action([["left","right"],["up","down"]][ax][int(e.axis_value>0)])
	elif e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventScreenTouch:
		var tap=e is InputEventScreenTouch or e is InputEventMouseButton
		if tap and not e.pressed:return
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		hud.point(e.position,tap)

func resize_views():
	for i in views.size():
		var rect=pane(i)
		var parent=views[i].get_parent()
		parent.position=rect.position
		parent.size=rect.size
		parent.stretch_shrink=2 if OS.has_feature("mobile") and rect.size.x>1550 else 1

func pane(i):
	var size=world_parent.size
	if local_count==1:return Rect2(Vector2.ZERO,size)
	if local_count==2:return Rect2(0,size.y*i*.5,size.x,size.y*.5)
	return Rect2(size.x*(i%2)*.5,size.y*floorf(i*.5)*.5,size.x*.5,size.y*.5)

func spawn_point(team,idx):
	var side=1 if team else -1
	var lane=[0,2,-2,4,-4,6,-6,8][idx%8]
	return Vector3(side*(30.7-(idx%2)*1.59),.075,lane*1.01)

func deploy():
	save()
	clean()
	map.setup(arena,night)
	controls_io.bind_pads()
	clock=0
	intro=5.0
	elapsed=0
	ending=""
	next_tick=[0.,0.]
	state="intro"
	frags=[0,0]
	hold=[0.,0.]
	hacking=[0.,0.]
	activation=[0.,0.]
	breached=false
	console=Vector3.ZERO
	victory=-1
	detonated=false
	feed_time=0.
	row=0
	sound.play_fx("power")
	for j in 3:map.logs[j].visible=(records&(1<<(3*arena+j)))==0
	players.resize(local_count)
	for team in 2:
		var seats=[]
		for j in local_count:
			if int(choice[j]>=4)==team:seats.append(j)
		for j in team_size:
			var id=seats[j] if j<seats.size() else -1
			var pawn=Fighter.new()
			stage.add_child(pawn)
			pawn.setup(self,j+team*8,team,choice[id] if id>=0 else team*4+j%4,id)
			units.append(pawn)
			if id>=0:players[id]=pawn
	for p in players:
		var container=SubViewportContainer.new()
		world_parent.add_child(container)
		container.stretch=true
		var view=SubViewport.new()
		view.world_3d=get_viewport().world_3d
		container.add_child(view)
		views.append(view)
		p.camera=Camera3D.new()
		view.add_child(p.camera)
		p.camera.current=true
		p.mount()
		p.animate(.016)
	resize_views()
	apply_settings()
	if not controls_io.touch_mode:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state in ["intro","live"] and players.size()>0 and not no_save:
		pause_for(0)

func controls(p):
	return controls_io.get_command(p)

func assist_aim(p):
	var best=.987
	var dir=Vector3.ZERO
	var fwd=-Basis.from_euler(Vector3(p.pitch,p.rotation.y,0)).z
	for enemy in units:
		if enemy.team==p.team or enemy.life:continue
		var d=(enemy.eyes()-Vector3.UP*.27-p.eyes()).normalized()
		var alignment=d.dot(fwd)
		if alignment>best and map.clear_line(p.eyes(),enemy.eyes()):
			best=alignment
			dir=d
	if dir!=Vector3.ZERO:
		p.rotation.y=lerp_angle(p.rotation.y,atan2(-dir.x,-dir.z),.089)
		p.pitch=lerpf(p.pitch,asin(dir.y),.089)

func shoot(p):
	var origin=p.eyes()
	var dir=-Basis.from_euler(Vector3(p.pitch,p.rotation.y,0)).z
	if p.human<0:
		if not p.target:return
		var offset=Vector3(randf_range(-.29,.29),randf_range(-.9,.05),randf_range(-.25,.25))
		dir=(p.target.eyes()+offset-origin).normalized()
	var limit=(2.91 if p.zombie else (16. if p.gun()==3 else 82.))
	var query=PhysicsRayQueryParameters3D.create(origin,origin+dir*limit,1)
	var wall=map.get_world_3d().direct_space_state.intersect_ray(query)
	if wall:limit=origin.distance_to(wall.position)
	var victim
	var critical=false
	for u in units:
		if u.life!=0 or u.team==p.team:continue
		var d=u.eyes()-origin
		var t=d.dot(dir)
		if t<0 or t>limit:continue
		var point=origin+dir*t
		var head=(point-u.eyes()).length()<.208
		var chest=u.eyes()-Vector3.UP*clampf(u.eyes().y-point.y,.17,1.38-u.sneak*.52)
		var radius=.338+(.5 if p.zombie else (.32 if p.gun()==3 else 0.))
		if head or point.distance_to(chest)<radius:
			victim=u
			limit=t
			critical=head and not p.zombie
	if victim:
		var amount=[33.,28.,31.,46.][p.role%4] if p.zombie else float(Fighter.DAMAGE[p.gun()])
		if p.skill>0 and p.role in [2,5]:amount*=1.43
		if p.human<0:amount*=.71
		victim.receive(p,amount,critical)
	if not p.zombie:
		var start=origin+dir*.68-Vector3.UP*.24+p.basis.x*.16
		var end=origin+dir*limit
		if start.distance_to(end)>.05:
			var line=map.slab(start.lerp(end,.5),Vector3(.012,.012,start.distance_to(end)),Color("ffc373"))
			line.look_at(end)
			line.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			effects.append([line,.055])
	if p.human<0:
		var distance=p.position.distance_to(players[0].position)
		if distance<24:sound.play_fx("swipe" if p.zombie else "fire",8.+distance*.92)

func interact(p,held,dt):
	for u in units:
		if u.team==p.team and u.life==1 and p.position.distance_to(u.position)<2.52 and map.clear_line(p.eyes(),u.position+Vector3.UP*.51):
			p.task="HOLD  /  REVIVE"
			if held:
				p.interacting=true
				u.revive_by(p,dt)
			return
	if p.human>=0:
		for i in 3:
			var chip=map.logs[i]
			if chip.visible and p.eyes().distance_to(chip.position)<2.21:
				records|=1<<(3*arena+i)
				chip.visible=false
				p.tell("DR. SAMI   /   FIELD LOG 0%d   +250"%[arena*3+i+1])
				p.points+=250
				sound.play_fx("power")
				save()
	if mode!=0 or p.position.distance_to(console)>4.12:return
	var action=("DISABLE" if p.zombie else "ARM") if breached else "BREACH"
	p.task="HOLD  /  "+action+" REACTOR"
	if not held:return
	p.interacting=true
	var track=activation if breached else hacking
	if next_tick[p.team]<=elapsed:
		next_tick[p.team]=elapsed+dt*.75
		track[p.team]=minf(1,track[p.team]+dt*(.24 if not breached else .34))
	p.progress=track[p.team]
	if p.progress>=1.:
		p.points+=200
		if not breached:
			breached=true
			sound.play_fx("alarm")
			map.sky_light.light_color=Color("ff581c")
			map.sky_light.light_energy=17.
		else:finish(p.team,"SIGNAL KILLED" if p.zombie else "REACTOR ARMED",true)

func finish(team:int,reason:String,nuke=false):
	if state!="live":return
	victory=team
	ending=reason
	detonated=nuke
	state="end"
	elapsed_end=0
	sound.play_fx("impact" if nuke else "down")
	xp+=players[0].points+(350 if players[0].team==team else 75)
	save()

func evaluate(dt):
	var alive=[0,0]
	var inside=[0,0]
	for p in units:
		if p.life==0:
			alive[p.team]+=1
			if p.position.length()<4.25:inside[p.team]+=1
	if mode==0:
		for i in 2:
			if alive[i]==0:
				if fallen and fallen.life==1:fallen.finish_life()
				finish(1-i,"SQUAD ELIMINATED")
				return
	elif mode==1:
		for i in 2:
			if frags[i]>=20:finish(i,"KILL LIMIT")
	else:
		for i in 2:
			if inside[i]>0 and inside[1-i]==0:
				hold[i]+=dt
				if hold[i]>=45:finish(i,"REACTOR SECURED")
	if elapsed>=240:
		var score=hold if mode==2 else frags
		finish(-1 if score[0]==score[1] else int(score[1]>score[0]),"TIME LIMIT")

func _physics_process(dt):
	if state=="live":
		elapsed+=dt
		feed_time-=dt
		for p in units:
			p.step(dt)
			if state!="live":break
		if state=="live":evaluate(dt)
	elif state=="intro":
		intro-=dt
		if intro<=0:
			state="live"
			controls_io.bind_pads()
			sound.play_fx("alarm")

func _process(dt):
	clock+=dt
	if state=="menu":menu_camera()
	if state in ["intro","live"]:
		for item in effects.duplicate():
			item[1]-=dt
			if item[1]<=0:
				item[0].queue_free()
				effects.erase(item)
		for u in units:u.animate(dt)
		for j in 3:
			map.logs[j].rotation.y=clock*2
			map.logs[j].position.y=.9+.15*sin(clock*3+j)
		if state=="intro":
			var t=smoothstep(.35,5.,intro)
			for p in players:
				var cam=p.camera
				var high=Vector3(p.position.x*.48,21.,p.position.z+5)
				var eye=p.eyes()
				cam.position=eye.lerp(high,t)
				cam.look_at((eye-p.basis.z*12).lerp(Vector3.ZERO,t))
				p.kit.visible=t<.02
				if t>.02:cam.cull_mask=31
	elif state=="end":
		elapsed_end+=dt
		var t=elapsed_end
		for p in players:
			p.kit.hide()
			p.camera.cull_mask=31
			var focus=Vector3(0,1.6,0)
			if last_hit and not detonated:focus=last_hit.eyes()
			p.camera.position=focus+Vector3(5*sin(t*.71),2.15+t*(7 if detonated else 1.),5*cos(t*.71))
			p.camera.look_at(focus)
		if detonated:
			map.sky_light.light_energy=18+pow(t,4)*38
			map.sky_light.omni_range=10+25*t
			map.sky_light.light_color=Color("ffb446" if victory==0 else "a4ff42")
		if t>3.32:
			state="results"
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()
