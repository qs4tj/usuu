extends RefCounted
var game
var held={}
var taps={}
var fingers={}
var touch_move=Vector2.ZERO
var touch_look=Vector2.ZERO
var mouse=Vector2.ZERO
var touch_mode=OS.has_feature("mobile")
const BUTTONS={"fire":Vector2(103,155),"aim":Vector2(226,177),"swap":Vector2(195,68),"use":Vector2(331,89),"jump":Vector2(86,287),"crouch":Vector2(329,205),"skill":Vector2(455,84),"pause":Vector2(55,49)}
const KEYS={KEY_R:"reload",KEY_F:"use",KEY_E:"use",KEY_SPACE:"jump",KEY_Q:"swap",KEY_C:"crouch",KEY_CTRL:"crouch",KEY_G:"skill",KEY_SHIFT:"run"}
const PAD={JOY_BUTTON_X:"use",JOY_BUTTON_A:"jump",JOY_BUTTON_Y:"swap",JOY_BUTTON_B:"crouch",JOY_BUTTON_LEFT_SHOULDER:"skill",JOY_BUTTON_RIGHT_SHOULDER:"skill",JOY_BUTTON_LEFT_STICK:"run"}
var running=[false,false,false,false]
var devices=[]

func bind_pads():
	devices=Input.get_connected_joypads()
	if devices.size()<game.local_count:devices.push_front(-1)
	while devices.size()<4:devices.append(-1)
	running=[false,false,false,false]
	taps.clear()
	held.clear()
	fingers.clear()
	touch_move=Vector2.ZERO
	touch_look=Vector2.ZERO
	mouse=Vector2.ZERO

func press(id:int,action:String,down:bool):
	var k=str(id)+action
	held[k]=down
	if down:
		taps[k]=true
		if action=="run":running[id]=true

func consume(id,action):
	var key=str(id)+action
	if taps.has(key):
		taps.erase(key)
		return true
	return false

func handle(e):
	if e is InputEventMouseMotion:mouse+=e.relative
	if e is InputEventKey and not e.echo and KEYS.has(e.keycode):
		press(0,KEYS[e.keycode],e.pressed)
	if e is InputEventJoypadButton and PAD.has(e.button_index):
		var id=devices.find(e.device)
		if id>=0 and id<4:
			press(id,PAD[e.button_index],e.pressed)
			if e.button_index==JOY_BUTTON_X:press(id,"reload",e.pressed)
	if e is InputEventScreenTouch:
		touch_mode=true
		var sz=game.hud.size
		var scale=sz.y/720.
		if e.pressed:
			for action in BUTTONS:
				var pos=Vector2(sz.x/scale,0)-Vector2(BUTTONS[action].x,-BUTTONS[action].y)
				if action!="pause":pos.y=720-pos.y
				if pos.distance_to(e.position/scale)<52:
					if action=="pause":
						game.pause_for(0)
						return
					fingers[e.index]=[action,e.position]
					press(0,action,true)
					if action=="use":press(0,"reload",true)
					return
			fingers[e.index]=["move" if e.position.x<sz.x*.43 else "look",e.position]
		elif fingers.has(e.index):
			var a=fingers[e.index][0]
			fingers.erase(e.index)
			if a=="move":touch_move=Vector2.ZERO
			else:press(0,a,false)
	if e is InputEventScreenDrag and fingers.has(e.index):
		var finger=fingers[e.index]
		if finger[0]=="move":touch_move=((e.position-finger[1])/(game.hud.size.y*.102)).limit_length(1.)
		elif finger[0]=="look":touch_look+=e.relative

func stick(d:int,axis:int):
	var xy=Vector2(Input.get_joy_axis(d,axis),Input.get_joy_axis(d,axis+1))
	return xy.normalized()*clampf((xy.length()-.16)/.84,0,1)

func get_command(p):
	var id=p.human
	var d=devices[id]
	var move=Vector2.ZERO
	var turn=Vector2.ZERO
	var aim=held.get(str(id)+"aim",false)
	var fire=held.get(str(id)+"fire",false)
	if id==0:
		move=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))+touch_move
		fire=fire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		aim=aim or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		turn=mouse*.0023+touch_look*.0053
		touch_look=Vector2.ZERO
		mouse=Vector2.ZERO
	if d>=0:
		move+=stick(d,JOY_AXIS_LEFT_X)
		turn+=stick(d,JOY_AXIS_RIGHT_X)*.052
		fire=fire or Input.get_joy_axis(d,JOY_AXIS_TRIGGER_RIGHT)>.31
		aim=aim or Input.get_joy_axis(d,JOY_AXIS_TRIGGER_LEFT)>.31
	move=move.limit_length()
	turn*=game.sensitivity*(1.-p.ads*.44)
	p.rotation.y-=turn.x
	p.pitch=clampf(p.pitch-turn.y,-1.34,1.34)
	if move.length()<.23:running[id]=false
	if game.assist and (d>=0 or touch_mode) and (aim or fire):game.assist_aim(p)
	return {move=move,aim=aim,fire=fire,run=running[id] or held.get(str(id)+"run",false) or (id==0 and touch_move.length()>.91),
		swap=consume(id,"swap"),crouch=consume(id,"crouch"),reload=consume(id,"reload"),skill=consume(id,"skill"),jump=consume(id,"jump"),use=held.get(str(id)+"use",false)}
