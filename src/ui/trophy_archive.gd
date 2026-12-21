extends Control
const FONT = preload("res://art/Rajdhani-Bold.ttf")
const BODY = preload("res://art/Rajdhani-SemiBold.ttf")
const R = preload("res://src/roster.gd")
const WHITE = Color("f3f7fb")
const FADED = Color("a5bac5")
const ACCENT = Color("ff992c")
const INK = Color("070f15")
var ledger
var ids: Array
var selected := 0
var repeat := 0.0
var movie := VideoStreamPlayer.new()
var voice := AudioStreamPlayer.new()
var playing := false
var elapsed := 0.0
var old_volume := 0.0

func setup(trophies):
	ledger = trophies
	ids = ledger.catalog.keys()
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1440,810)
	movie.position = Vector2(715,238)
	movie.size = Vector2(608,342)
	movie.expand = true
	movie.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(movie)
	movie.hide()
	voice.bus = "Voice"
	add_child(voice)
	voice.finished.connect(stop)
	hide()

func stop():
	if playing: AudioManager.music.volume_db = old_volume
	playing = false
	voice.stop()
	movie.stop()
	movie.hide()
	movie.stream = null
	voice.stream = null
	queue_redraw()

func play_selected():
	var id = ids[selected]
	if playing:
		stop()
		return
	if not ledger.LOGS.has(id) or not ledger.earned.has(id):
		AudioManager.cue("fail")
		return
	var entry = ledger.LOGS[id]
	old_volume = AudioManager.music.volume_db
	AudioManager.music.volume_db = old_volume-16
	elapsed = 0
	playing = true
	if entry[3]=="VIDEO":
		movie.stream = load(ledger.video_path(id))
		movie.show()
		movie.play()
	voice.stream = load(ledger.audio_path(id))
	voice.play()

func select_index(index):
	if selected == index: return
	stop()
	selected = index
	AudioManager.cue("tick")

func handle(e):
	var key = -1
	var button = -1
	if e is InputEventKey and e.pressed and not e.echo: key = e.physical_keycode
	elif e is InputEventJoypadButton and e.pressed: button = e.button_index
	elif e is InputEventJoypadMotion and e.axis==JOY_AXIS_LEFT_Y and absf(e.axis_value)>.6 and repeat<=0:
		repeat = .21
		select_index(posmod(selected+int(signf(e.axis_value)),ids.size()))
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT: close()
		if e.button_index==MOUSE_BUTTON_LEFT:
			var index = floori((e.position.y-133)/42.)
			if e.position.y>750 and e.position.x<270: close()
			elif e.position.x>=60 and e.position.x<642 and index>=0 and index<ids.size():
				select_index(index)
			elif e.position.x>670 or e.position.y>750: play_selected()
	if key in [KEY_UP,KEY_W] or button==JOY_BUTTON_DPAD_UP: select_index(posmod(selected-1,ids.size()))
	if key in [KEY_DOWN,KEY_S] or button==JOY_BUTTON_DPAD_DOWN: select_index((selected+1)%ids.size())
	if key in [KEY_SPACE,KEY_ENTER] or button==JOY_BUTTON_A: play_selected()
	if key==KEY_ESCAPE or button==JOY_BUTTON_B: close()

func close():
	stop()
	hide()
	AudioManager.cue("tick")

func _process(dt):
	if not visible: return
	repeat -= dt
	if playing:
		elapsed += dt
		if elapsed>voice.stream.get_length()+.15: stop()
	queue_redraw()

func text(x,y,value,sz=24,tint=WHITE):
	draw_string(FONT,Vector2(x,y),value,0,-1,sz,tint)

func paragraph(y,value):
	draw_multiline_string(BODY,Vector2(715,y),value,HORIZONTAL_ALIGNMENT_LEFT,608,23,4,WHITE)

func _draw():
	draw_rect(Rect2(0,0,1440,810),Color("040a10fa"))
	text(61,52,"SOLDIERS VS ZOMBIES     /     LOCAL PROFILE",19,ACCENT)
	text(59,105,"TROPHIES",54)
	text(406,101,"%02d    /    14   EARNED"%ledger.earned.size(),24,FADED)
	text(949,99,"DR. SAMI    /    %02d OF 09 RECOVERED"%ledger.recovered(),27,ACCENT)
	for i in ids.size():
		var id = ids[i]
		var data = ledger.catalog[id]
		var y = 133+i*42
		var focus = i==selected
		var col = ledger.TIERS[data[0]]
		draw_rect(Rect2(60,y,580,39),ACCENT if focus else Color("101b23"))
		draw_rect(Rect2(60,y,5,39),col)
		text(77,y+26,data[0],18,INK if focus else col)
		var prefix = id.right(2)+"   " if ledger.LOGS.has(id) else ""
		text(177,y+28,prefix+data[1],24,INK if focus else WHITE)
		text(540,y+26,"EARNED" if ledger.earned.has(id) else "LOCKED",18,INK if focus else FADED)
	var id = ids[selected]
	var data = ledger.catalog[id]
	var tint = ledger.TIERS[data[0]]
	var earned = ledger.earned.has(id)
	draw_rect(Rect2(678,133,680,585),Color("101b23"))
	draw_rect(Rect2(678,133,680,3),tint)
	text(715,191,data[1].to_upper(),40)
	text(715,221,data[2],22,FADED)
	var action = ""
	if ledger.LOGS.has(id):
		var entry = ledger.LOGS[id]
		if not movie.visible:
			draw_rect(Rect2(715,238,608,342),INK)
			text(741,278,"DR. SAMI     /     "+entry[3]+"    "+id.right(2),21,ACCENT)
			for j in 87:
				var phase = elapsed*6 if playing else 0.
				var h = 4+absf(sin(j*.45+phase)*cos(j*.23-phase*.35))*76
				draw_rect(Rect2(742+j*6.4,394-h,4,2*h),tint if earned else Color("2a4651"))
			text(741,511,R.MAPS[entry[0]].to_upper(),28)
			text(741,546,entry[2],23,FADED)
		if earned:
			paragraph(617,entry[5])
			action = "STOP" if playing else "PLAY "+entry[3]
			if playing: draw_rect(Rect2(715,578,608*clampf(elapsed/voice.stream.get_length(),0,1),4),tint)
		else:
			paragraph(624,"Walk up to the floating tape with either team. Recovered recordings stay in your archive across matches.")
	else:
		text(715,410,"EARNED" if earned else "LOCKED",64,tint if earned else FADED)
		if id==ledger.PLATINUM:
			text(715,458,"%02d   /   13   REQUIRED TROPHIES"%mini(13,ledger.earned.size()),24)
		else:
			paragraph(460,"Complete this action yourself in Solo or Local Split Screen. Bot actions do not count.")
	draw_rect(Rect2(0,750,1440,60),INK)
	text(60,789,"CIRCLE  /  ESC    BACK",22)
	text(361,789,"UP  /  DOWN    BROWSE",22,FADED)
	if action: text(1002,789,"CROSS  /  ENTER    "+action,22,ACCENT)
