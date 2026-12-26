extends Control
const R = preload("res://src/roster.gd")
const F = preload("res://art/Rajdhani-SemiBold.ttf")
const BOLD = preload("res://art/Rajdhani-Bold.ttf")
const WHITE = Color("effaff")
const DIM = Color("acc1d0")
var ORANGE = Color("ff812a")
var FIRE = Color("fd5515")
const INK = Color("0a0c0e")
const PAGES = {"home":["MULTIPLAYER","ZOMBIES","SETTINGS","TROPHIES"],
	"multiplayer":["ONLINE","LOCAL","BACK"],
	"menu":["SOLO GAME","LOCAL SPLIT SCREEN","OPERATOR","ARENA","FIELD MANUAL","SETTINGS","TROPHIES"],
	"pause":["RESUME","CHANGE CHARACTER","RESTART MATCH","SETTINGS","MAIN MENU"],
	"end":["PLAY AGAIN","MAIN MENU"],
	"settings":["GRAPHICS","FOV","MASTER VOLUME","AMBIENCE","SENSITIVITY","INVERT Y","CAMERA SHAKE","SOUND & ACCESS","CONTROLLER","BACK"],
	"access":["MUSIC","RADIO","SUBTITLES","HUD SCALE","BRIGHT RETICLE","STRIKE FLASH","BACK"],
	"pad":["RUMBLE","ADAPTIVE BRIDGE","STICK DEADZONE","ADS SPEED","AIM ASSIST","BACK"],
	"operator":["OPERATOR","UNIFORM","WEAPON FINISH","ROTATE","EQUIP"],
	"arena":["LOCATION","TIME OF DAY","CONFIRM MAP"],
	"help":["BACK"],"challenge":["BACK"]}
# Hold only the most recent map thumbnails for this time of day.
var map_stills = {}
var preview_night := -1
const EXTRA = {"access":[["music",0,10,1],["voice",0,10,1],["subtitles",0,1,1],["size",85,115,5],["contrast",0,1,1],["flash",0,1,1]],
	"pad":[["rumble",0,1,1],["triggers",0,1,1],["deadzone",6,30,2],["ads",20,80,2],["assist",0,100,10]]}
const SETTINGS = ["graphics","fov","volume","ambience","sensitivity","invert","shake"]
const TITLES = {"roster":"CHANGE CHARACTER","menu":"ZOMBIES","settings":"SETTINGS","pause":"PAUSED","local":"LOCAL PARTY","help":"FIELD MANUAL","challenge":"FEATURED","operator":"ARMORY","arena":"ARENA","pad":"CONTROLLER","access":"SOUND & ACCESS"}
const LIMITS = [[0,1,1],[60,100,5],[0,10,1],[0,10,1],[1,10,1],[0,1,1],[0,1,1]]
var game
var role_preview
var roster_base := 0
var page = "menu"
var previous = "menu"
var selected = 0
var time = 0.
var cursor = 0.
var repeat = 0.
var hint = ""
var hint_time = 0.

var archive = preload("res://src/ui/trophy_archive.gd").new()

func _ready():
	add_child(archive)

func rows():
	if page=="roster": return R.CALL.slice(roster_base,roster_base+4)
	if page=="mp_local":
		var entries = ["START MATCH","PLAYERS","TEAM SIZE","ARENA"]
		for i in game.deathmatch.count: entries.append("PLAYER 0"+str(i+1))
		entries.append("TIME OF DAY")
		entries.append("BACK")
		return entries
	if page=="operator" and game.seats[0]>=4: return ["OPERATOR","UNIFORM","ROTATE","EQUIP"]
	if page=="local":
		var list = ["START MATCH","PLAYERS"]
		for i in game.party_size: list.append("PLAYER 0"+str(i+1))
		list.append("BACK")
		return list
	return PAGES.get(page,[])

func show_page(to):
	if role_preview:
		role_preview.free()
		role_preview=null
	page = to
	hint_time = 0
	if to in ["home","menu"]: game.versus = false
	if game and game.backdrop and (to=="operator" or game.backdrop.preview_id>=0):
		game.backdrop.inspect_operator(game.seats[0] if to=="operator" else -1,game.career)
	selected = 1 if page=="multiplayer" else 0
	if page=="roster":
		var v=game.views[game.paused_seat]
		roster_base=4 if v.actor.id>=4 else 0
		selected=(v.pending if v.pending>=0 else v.actor.id)-roster_base
		role_preview=preload("res://src/ui/role_preview.gd").new()
		add_child(role_preview)
		update_role()
	cursor = selected
	if page in ["multiplayer","mp_local"] and game.backdrop:
		game.backdrop.inspect_operator(game.deathmatch.roles[0],game.career)
	visible = true
	repeat = 0
	queue_redraw()

func top():
	if page=="mp_local": return 210
	if page in ["home","multiplayer"]: return 327
	return 335 if page=="menu" else 302

func clock_row():
	if page=="mp_local": return 4+game.deathmatch.count
	return 1 if page=="arena" else -1

func value(i):
	if i>=0 and i==clock_row(): return "NIGHT" if game.settings.night else "SUNNY"
	if page=="mp_local":
		var d = game.deathmatch
		if i==1: return str(d.count)+" LOCAL"
		if i==2: return "%d  VS  %d"%[d.team_size,d.team_size]
		if i==3: return R.MAPS[d.map_id].to_upper()
		if i>=4 and i<4+d.count: return d.TEAMS[d.sides[i-4]]+"   /   "+R.CALL[d.roles[i-4]]
	if page=="operator":
		var id = game.seats[0]
		match rows()[i]:
			"OPERATOR": return R.CALL[id]
			"UNIFORM": return game.career.UNIFORM[game.career.outfits[id]]
			"WEAPON FINISH": return game.career.WRAPS[game.career.wraps[id]]
			"ROTATE": return "TURN"
	if page=="arena" and i==0: return R.MAPS[game.map_index].to_upper()
	if page in EXTRA and i<EXTRA[page].size():
		var row = EXTRA[page][i]
		var val = game.settings[row[0]]
		if row[0]=="flash": return "FULL" if val else "REDUCED"
		if row[2]==1: return "ON" if val else "OFF"
		return str(val)+("%" if row[2]>10 else "")

	if page=="menu":
		if i==2: return R.CALL[game.seats[0]]
		if i==3: return R.MAPS[game.map_index].to_upper()
	if page=="settings" and i<7:
		var v = game.settings[SETTINGS[i]]
		if i==0: return ["PERFORMANCE","QUALITY"][v]
		if i>=5: return ["OFF","ON"][v]
		return str(v)
	if page=="local":
		if i==1: return str(game.party_size)
		if i>=2 and i<game.party_size+2: return R.CALL[game.seats[i-2]]
	return ""

func change(dir):
	if page=="roster":
		nav(dir)
		return
	if selected==clock_row():
		game.settings.night = 1-game.settings.night
		game.apply_settings()
		game.audio("tick")
		queue_redraw()
		return
	if page=="mp_local":
		game.deathmatch.adjust(selected,dir)
		preview_seat()
	if page=="arena" and selected==0: game.map_index = 1-game.map_index
	if page=="operator":
		match rows()[selected]:
			"OPERATOR": game.cycle_seat(0,dir,1)
			"ROTATE": game.backdrop.turn += dir*.48
			"UNIFORM","WEAPON FINISH": game.career.change(game.seats[0],selected==2,dir)
		game.backdrop.inspect_operator(game.seats[0],game.career)
	if page in EXTRA and selected<EXTRA[page].size():
		var row = EXTRA[page][selected]
		game.settings[row[0]] = wrapi(game.settings[row[0]]+dir*row[3],row[1],row[2]+row[3])
		game.apply_settings()

	if page=="menu" and selected==2: game.cycle_seat(0,dir,1)
	if page=="menu" and selected==3: game.map_index = 1-game.map_index
	if page=="settings" and selected<7:
		var l = LIMITS[selected]
		var k = SETTINGS[selected]
		var v = game.settings[k]+dir*l[2]
		game.settings[k] = wrapi(v,l[0],l[1]+l[2])
		game.apply_settings()
	if page=="local":
		if selected==1: game.party_size = wrapi(game.party_size+dir,2,5)
		elif selected>=2 and selected<game.party_size+2: game.cycle_seat(selected-2,dir,game.party_size)
		game.unique_seats()
	game.audio("tick")

func back():
	if page=="roster":
		show_page("pause")
		selected=1
		cursor=1
		return
	if page in EXTRA: show_page("settings")
	elif page=="pause": game.resume_match()
	elif page=="settings": show_page(previous)
	elif page=="menu" or page=="multiplayer": show_page("home")
	elif page=="home": return
	elif page=="mp_local": show_page("multiplayer")
	else: game.menu_return()
	game.audio("tick")

func local():
	game.unique_seats()
	show_page("local")

func confirm():
	game.audio("accept")
	if page=="roster":
		game.views[game.paused_seat].choose_role(roster_base+selected)
		show_page("pause")
		game.resume_match()
		return
	var label = rows()[selected]
	if page=="mp_local" and label not in ["BACK","START MATCH"]:
		change(1)
		return
	match label:
		"MULTIPLAYER": show_page("multiplayer")
		"ZOMBIES": show_page("menu")
		"LOCAL": show_page("mp_local")
		"ONLINE":
			hint = "ONLINE PLAY IS COMING SOON"
			hint_time = 2.4
			game.audio("fail")
		"OPERATOR":
			if page=="menu": show_page("operator")
			else: change(1)
		"ARENA": show_page("arena")
		"CONFIRM MAP","EQUIP": back()
		"SOUND & ACCESS": show_page("access")
		"CONTROLLER": show_page("pad")
		"SOLO GAME": game.transition_to(1)
		"LOCAL SPLIT SCREEN": local()
		"START MATCH":
			var available = Input.get_connected_joypads().size()+2
			var count = game.deathmatch.count if page=="mp_local" else game.party_size
			if available<count:
				hint = "CONNECT "+str(count-available)+" MORE CONTROLLER(S)"
				hint_time = 3.
			else:
				game.versus = page=="mp_local"
				game.transition_to(count)
		"SETTINGS":
			previous = page
			show_page("settings")
		"TROPHIES": archive.show()
		"FIELD MANUAL": show_page("help")
		"BACK": back()
		"CHANGE CHARACTER": show_page("roster")
		"RESUME": game.resume_match()
		"RESTART MATCH","PLAY AGAIN": game.transition_to(game.views.size())
		"MAIN MENU": game.transition_to(0)
		_: change(1)

func update_role():
	if not role_preview: return
	var v=game.views[game.paused_seat]
	role_preview.show_role(game,roster_base+selected,v.actor.team if game.versus else -1)

func nav(by):
	selected = posmod(selected+by,rows().size())
	update_role()
	preview_seat()
	game.audio("tick")

func handle(e):
	if archive.visible:
		archive.handle(e)
		return
	var k = -1
	var b = -1
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var p = e.position
		var clicked = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
		if page=="operator" and clicked and game.seats[0]<4 and Rect2(752,668,432,64).has_point(p):
			game.backdrop.cycle_inspection()
			game.audio("swap")
			return
		if page=="arena" and clicked and p.x>=632 and p.x<1380 and p.y>506 and p.y<646:
			game.map_index = 0 if p.x<1008 else 1
			game.audio("tick")
			return
		if page in ["menu","local"] and clicked:
			if p.y<206 and p.x<430:
				show_page("challenge")
				return
			if p.x>944 and p.y<221:
				local()
				return
		var j = floori((p.y-top())/46.)
		if j>=0 and j<rows().size() and p.x>28 and p.x<(628 if page=="mp_local" else (470 if page in ["home","multiplayer"] else 548)):
			if selected!=j: game.audio("tick")
			selected = j
			update_role()
			preview_seat()
			if clicked:
				if not value(j).is_empty() and p.x<(315 if page=="mp_local" else 403): change(-1)
				else: confirm()
		return
	if e is InputEventKey and e.pressed and not e.echo: k = e.physical_keycode
	elif e is InputEventJoypadButton and e.pressed: b = e.button_index
	elif e is InputEventJoypadMotion and e.axis<2 and absf(e.axis_value)>.58 and repeat<=0:
		repeat = .22
		if e.axis==1: nav(int(signf(e.axis_value)))
		else: change(int(signf(e.axis_value)))
		return
	else: return
	if b==JOY_BUTTON_DPAD_DOWN or k in [KEY_S,KEY_DOWN]: nav(1)
	if b==JOY_BUTTON_DPAD_UP or k in [KEY_W,KEY_UP]: nav(-1)
	if b==JOY_BUTTON_DPAD_RIGHT or k in [KEY_D,KEY_RIGHT]: change(1)
	if b==JOY_BUTTON_DPAD_LEFT or k in [KEY_A,KEY_LEFT]: change(-1)
	if b==JOY_BUTTON_A or k in [KEY_ENTER,KEY_SPACE]: confirm()
	if b==JOY_BUTTON_B or k==KEY_ESCAPE or b==JOY_BUTTON_START and page=="pause": back()
	if page=="operator" and game.seats[0]<4 and (b==JOY_BUTTON_Y or k==KEY_TAB):
		game.backdrop.cycle_inspection()
		game.audio("swap")
	if page=="menu" and (b==JOY_BUTTON_Y or k==KEY_TAB): local()
	if page=="menu" and (b==JOY_BUTTON_X or k==KEY_C): show_page("challenge")

func _process(dt):
	if not visible: return
	time += dt
	repeat -= dt
	hint_time -= dt
	cursor = lerpf(cursor,float(selected),1.-exp(-dt*28))
	queue_redraw()

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func line(a,b,c,width=1.):
	draw_line(a,b,c,width,true)

func text(x,y,v,s=24,c=WHITE,bold=false,right=false):
	var f = BOLD if bold else F
	if right: x -= f.get_string_size(str(v),0,-1,s).x
	draw_string(f,Vector2(x,y),str(v),0,-1,s,c)

func button(at,key):
	var col = [Color("62c8ff"),Color("ff585b"),Color("e679eb"),Color("41e8b0")][key]
	draw_circle(at,13,INK)
	draw_arc(at,12,0,TAU,32,Color("596671"),1.2,true)
	if key==0:
		for i in [-1,1]: line(at+Vector2(-5,5*i),at+Vector2(5,-5*i),col,2.)
	if key==1: draw_arc(at,6,0,TAU,24,col,2.,true)
	if key==2: draw_rect(Rect2(at-Vector2(5,5),Vector2(10,10)),col,false,2)
	if key==3:
		draw_polyline(PackedVector2Array([at+Vector2(0,-7),at+Vector2(7,5),at+Vector2(-7,5),at+Vector2(0,-7)]),col,1.8,true)

func featured():
	draw_set_transform(Vector2(54,48),.037)
	box(0,0,352,123,Color("090f15db"))
	draw_rect(Rect2(0,0,352,123),Color("6e777a"),false,1.)
	box(0,-14,126,27,WHITE)
	text(10,7,"F E A T U R E D",18,INK,true)
	var progress = mini(10,game.career.daily_zombies*2 if game.seats[0]>=4 else game.headshots)
	draw_arc(Vector2(49,55),31,0,TAU,48,Color("344047"),3,true)
	draw_arc(Vector2(49,55),31,-PI*.5,-PI*.5+TAU*progress/10.,48,Color("dacc56"),3,true)
	text(30,62,str(progress*10)+"%",20,WHITE,true)
	text(103,55,"The Hunt" if game.seats[0]>=4 else "Dead Center",26,WHITE,true)
	text(104,80,"Complete" if progress==10 else ("5 kills as infected" if game.seats[0]>=4 else "Land 10 headshots"),18,DIM)
	line(Vector2(3,92),Vector2(348,92),Color("4a4f55"))
	text(10,116,"Daily Challenge",19)
	button(Vector2(31,143),2)
	text(52,150,"Details",19)
	draw_set_transform(Vector2.ZERO)

func focused_seat():
	if page=="local" and selected>=2 and selected<game.party_size+2:
		return selected-2
	return 0

func party():
	var seat = focused_seat()
	var id = game.seats[seat]
	var count = game.party_size if page=="local" else 1
	draw_set_transform(Vector2(945,46),-.028)
	box(0,0,435,31,Color("bedaeb"))
	text(12,23,"PLAYER  0%d   /   %s"%[seat+1,R.CALL[id]],21,INK,true)
	text(421,23,"%d / 4   LOCAL"%count,18,INK,true,true)
	box(0,32,435,112,Color("070d14e8"))
	box(0,32,4,112,ORANGE)
	for i in 3:
		var y = 60+i*35
		text(18,y,["UNIT","WEAPON","PLAYSTYLE"][i],17,DIM,true)
		text(420,y,[R.faction(id),R.weapon_label(id),R.STYLE[id]][i],22,ORANGE if i==0 else WHITE,true,true)
		if i<2: line(Vector2(15,y+10),Vector2(421,y+10),Color("25313a"))
	text(4,171,"Add Controller For Split Screen" if page=="menu" else R.SKILL[id]+"    /    "+str(R.HP[id])+" HP",20,WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if not game: return
	var infected = not game.versus and page not in ["home","multiplayer","mp_local"] and game.seats[focused_seat()]>=4
	if page=="roster": infected=roster_base==4
	ORANGE = Color("adf04b") if infected else Color("ff812a")
	FIRE = Color("60cda8") if infected else Color("fd5515")
	for i in 94:
		box(i*7,0,7,810,Color(.008,.018,.026,.83*pow(1.-i/94.,1.3)))
		box(0,760-i*3,1440,3.1,Color(.012,.02,.024,.59*pow(1.-i/94.,2.)))
	if page in ["home","multiplayer","mp_local"]:
		front()
		return
	if page not in ["menu","local","operator"]: box(0,0,1440,810,Color("02060aba"))
	if page=="roster": draw_roster()
	if page=="operator": armory()
	if page=="arena": map_selection()
	if page in EXTRA: controls_note()
	if page=="end": scoreboard()
	if page in ["menu","local"]:
		featured()
		party()
	var title = TITLES.get(page,"MATCH OVER")
	if infected and page=="menu": title = "INFECTED"
	if page=="end":
		title = "VICTORY" if game.won else "DEFEAT"
		if game.versus:
			if game.deathmatch.scores[0]==game.deathmatch.scores[1]: title = "DRAW"
			elif game.views.size()>1: title = game.deathmatch.TEAMS[int(game.winner)]+" WIN"
		elif game.views.size()>1: title = "INFECTED WIN" if game.winner else "SOLDIERS WIN"
	box(34,231,5,58,ORANGE if infected else Color("8fc7f2"))
	box(49,231,1,58,Color("6392a2"))
	text(67,278,title,62,WHITE,true)
	if page=="menu": text(69,308,"S O L D I E R S   V S   Z O M B I E S",17,DIM,true)
	var y = top()+cursor*46
	box(35,y,336,40,Color("165f48d0") if infected else Color("a20c06d0"))
	for n in 65:
		var a = n/65.
		box(36+n*5,y+1,5.1,38,FIRE.lerp(Color("c3fa48") if infected else Color("ffa340"),sin(PI*a)*.65))
		box(36+n*5,y+39,5.1,2,Color(.52,1,.29,.88) if infected else Color(1,.15,.01,.74))
	draw_colored_polygon(PackedVector2Array([Vector2(17,y+13),Vector2(26,y+20),Vector2(17,y+27)]),ORANGE)
	for i in rows().size():
		var focus = selected==i
		var b = top()+i*46+30
		text(54,b,rows()[i],28,INK if focus else WHITE,focus)
		if not value(i).is_empty():
			box(374,b-29,208,38,Color("0c1119c8"))
			text(389,b-3,"<    "+value(i)+"    >",21,ORANGE if focus else WHITE,true)
	if page=="help" or page=="challenge":
		var lines = ["MOVE   L     /     LOOK   R     /     SPRINT   L3","R2   FIRE       L2   AIM       L1   ABILITY","SQUARE   RELOAD        TRIANGLE   SWAP","Hold Square near the door, then tap on yellow.","Hold Square at the core for three seconds.","CIRCLE   CROUCH    /    SLIDE WHILE SPRINTING","CROSS   JUMP OR VAULT    /    HOLD SQUARE   REVIVE","DOUBLE L3   FAST SPRINT     /     D-PAD LEFT OR RIGHT   OPERATOR","PC    WASD   SHIFT   LMB   RMB   Q   R   F   E   CTRL   SPACE   Z/X"] if page=="help" else ["DAILY    /    REWARD ON MATCH COMPLETION","DEAD CENTER     %d / 10 HEADSHOTS     +150 XP"%mini(10,game.headshots),"SECOND WIND     %d / 2 REVIVES     +100 XP"%mini(2,game.career.daily_rescues),"THE HUNT     %d / 5 KILLS AS INFECTED     +125 XP"%mini(5,game.career.daily_zombies),"CAREER   /   %d WINS     %d MATCHES     %d REVIVES"%[game.career.wins,game.career.matches,game.career.rescues],"Level up to unlock uniforms and weapon finishes."]
		for i in lines.size(): text(462,333+i*47,lines[i],26,WHITE if i>0 else ORANGE,true)
	if page=="local":
		var devices = game.devices(game.party_size)
		for i in game.party_size:
			text(610,423+i*46,game.source_label(devices[i]),20,WHITE,true)
		text(56,699,"Two keyboard seats available on desktop. Add pads for more players.",20)
	elif page=="menu":
		text(54,707,"LEVEL %02d    /    %03d XP   TO NEXT RANK"%[game.career.level(),300-game.career.xp%300],19,WHITE,true)
		text(54,730,"Party Privacy: Local",19,DIM)
		var i = game.seats[0]
		text(1384,702,R.CALL[i]+"    /    "+R.SKILL[i],22,WHITE,true,true)
		text(1384,728,R.INFO[i],19,DIM,false,true)
	elif page=="end":
		text(56,478,game.cause,28,ORANGE,true)
		if game.versus:
			text(56,433,"FROST   %02d      /      EMBER   %02d"%game.deathmatch.scores,22,WHITE,true)
		text(56,526,"LEVEL %02d    /    +%d XP"%[game.career.level(),game.career.gained],25,WHITE,true)
		box(56,544,305,5,Color("505358"))
		box(56,544,305*(game.career.xp%300)/300.,5,ORANGE)
		if game.career.daily_bonus: text(56,633,"DAILY BONUS    +%d XP"%game.career.daily_bonus,21,ORANGE,true)
		if game.career.new_item: text(56,592,"NEW FINISH UNLOCKED",20,ORANGE,true)
	if hint_time>0: text(55,666,hint,22,ORANGE,true)
	box(0,758,1440,52,Color("070a0df4"))
	box(0,758,1440,1,Color("455054"))
	button(Vector2(64,784),0)
	text(86,792,"Select",21)
	button(Vector2(190,784),1)
	text(212,792,"Modes" if page=="menu" else "Back",21)
	if page=="menu":
		button(Vector2(1248,784),3)
		text(1270,792,"Split Screen",21)
	else: text(1387,792,"LEFT / RIGHT   CHANGE",18,DIM,true,true)

func armory():
	var id = game.seats[0]
	var c = game.career
	box(36,50,490,119,Color("061019c7"))
	box(36,50,4,119,ORANGE)
	text(55,84,"LEVEL %02d   /   %02d OF 05 FINISHES"%[c.level(),c.limit()],22,ORANGE,true)
	text(55,118,"NEXT   /   "+c.UNIFORM[c.limit()]+"   +   "+c.WRAPS[c.limit()] if c.limit()<5 else "ALL FINISHES EARNED",22,WHITE,true)
	box(55,142,429,6,Color("50545b"))
	box(55,142,429.*(c.xp%300)/300.,6,ORANGE)
	box(36,562,558,175,Color("080d13df"))
	text(55,600,R.faction(id)+"   /   "+R.STYLE[id].to_upper()+"   /   %d HP"%R.HP[id],24,WHITE,true)
	text(55,637,R.KIT[id]+"    +    "+R.KIT[id+8] if id<4 else "MELEE    /    "+R.KIT[id],25,ORANGE,true)
	text(55,686,"L1    /    "+R.SKILL[id]+"   /   %d SEC"%R.COOL[id],21,DIM,true)
	text(55,714,R.INFO[id],22)
	if id<4:
		var focus = game.backdrop.inspection
		button(Vector2(784,700),3)
		text(809,707,"TAB    /    "+["INSPECT PRIMARY","INSPECT SECONDARY","VIEW OPERATOR"][focus],21,WHITE,true)
		if focus: text(1380,91,R.KIT[id+8*(focus-1)],46,WHITE,true,true)
	text(1382,706,"%02d   /   08"%(id+1),31,WHITE,true,true)

func arena_still(id):
	if preview_night!=game.settings.night:
		map_stills.clear()
		preview_night=game.settings.night
	if not map_stills.has(id):
		var light = "night" if preview_night else "sunny"
		map_stills[id] = load("res://art/previews/sky/%s%d.webp" % [light,id])
	return map_stills[id]

func map_selection():
	var id = game.map_index
	draw_texture_rect(arena_still(id),Rect2(0,0,1440,810),false)
	for i in 95:
		box(i*11,0,11,810,Color(.009,.021,.035,.96*(1.-smoothstep(17,95,i))))
		box(0,758-i*4,1440,4,Color(.006,.014,.025,.94*(1.-smoothstep(11,95,i))))
	text(55,164,"BUNKER   09     /     LOCAL    4 V 4",22,ORANGE,true)
	text(54,529,R.MAPS[id].to_upper(),54,WHITE,true)
	text(56,568,["Frozen lodges, a watchtower and snow trails.","Damaged streets, triage stations and rooftops."][id],24)
	text(56,617,"NORTH   /   SHELTER    •    MID   /   CROSSING",20,DIM,true)
	text(56,649,"SOUTH   /   "+["LOOKOUT","MARKET"][id],20,DIM,true)
	for j in 2:
		var x = 636+j*377
		draw_texture_rect_region(arena_still(j),Rect2(x,506,362,140),Rect2(0,112,1280,495))
		draw_rect(Rect2(x,506,362,140),ORANGE if j==id else DIM,false,3 if j==id else 1)
		text(x,679,"0"+str(j+1)+"    /    "+R.MAPS[j].to_upper(),22,ORANGE if j==id else WHITE,true)

func draw_roster():
	var v=game.views[game.paused_seat]
	var id=roster_base+selected
	box(0,0,1440,757,Color("090f18bc"))
	box(52,121,266,4,ORANGE)
	text(54,164,"PLAYER  0%d     /     %s"%[v.index+1,R.faction(id).to_upper()],24,ORANGE,true)
	text(54,203,"ACTIVE    "+R.CALL[v.actor.id]+"      /      QUEUED    "+(R.CALL[v.pending] if v.pending>=0 else "NONE"),20,DIM,true)
	box(420,302,340,181,Color("070d15ee"))
	box(420,302,340,3,ORANGE)
	text(439,347,R.STYLE[id].to_upper(),26,WHITE,true)
	text(439,389,R.weapon_label(id),24,DIM)
	text(439,429,R.SKILL[id],22,ORANGE,true)
	text(439,461,"%d HP"%R.HP[id],21,WHITE,true)
	var note = "EQUIP BEFORE DEPLOYMENT" if game.pause_origin=="intro" else ("EQUIP ON RESPAWN" if game.versus else "EQUIP ON REVIVE OR NEXT ROUND")
	if id==v.actor.id: note="KEEP CURRENT CHARACTER"
	text(54,557,note,24,ORANGE,true)
	text(54,601,R.INFO[id],23,WHITE)
	line(Vector2(814,704),Vector2(1308,704),Color("728395"),1.)
	text(818,738,"0%d    /    04"%(selected+1),21,ORANGE,true)
	text(1305,738,R.CALL[id],26,WHITE,true,true)

func scoreboard():
	var c = game.career
	if c.ranks.is_empty(): return
	var mvp = c.ranks[0]
	box(499,127,874,558,Color("070d14ca"))
	box(499,127,874,4,ORANGE)
	text(531,182,"MVP    /    "+mvp.tag,37,ORANGE,true)
	text(1340,181,R.MAPS[game.active_map()].to_upper(),23,DIM,true,true)
	text(531,238,"OPERATOR",20,DIM,true)
	var x_positions = [925,1033,1148,1243,1343]
	for i in 5: text(x_positions[i],238,["KILLS","DEATHS" if game.versus else "DOWNS","HEADS" if game.versus else "REVIVES","DMG","SCORE"][i],18,DIM,true,true)
	for i in c.ranks.size():
		var a = c.ranks[i]
		var step = mini(50,416/c.ranks.size())
		var y = 271+step*i
		var team = Color("fb6453") if a.team==1 else Color("9ddaff")
		box(530,y-20,812,step-2,Color("39455765") if a.human else Color("131c26cc"))
		box(530,y-20,4,step-2,team)
		var tag = "BOT"
		for v in game.views:
			if v.actor==a: tag = "P%d"%(v.index+1)
		text(551,y,tag,19,team,true)
		text(616,y,a.tag,22,team,true)
		var vals = [a.kills,a.deaths,a.hits_head if game.versus else a.saves,a.score,c.points(a)]
		for j in 5: text(x_positions[j],y,str(vals[j]),22,ORANGE if j==4 else WHITE,true,true)

func controls_note():
	var tips = ["Adjust the score and radio separately.","Use subtitles for spoken calls.","Reduce the white flash during the strike."] if page=="access" else ["Double-tap L3 or Shift for a burst of speed.","D-pad left / right or Z / X changes operator.","Aim assist slows the stick near visible enemies.","Set it to 0% to turn it off.","The optional trigger bridge needs one DualSense","and the desktop companion. See README."]
	for i in tips.size(): text(646,336+i*39,tips[i],24,WHITE if i<2 else DIM)

func showing_map():
	return page=="mp_local" and selected==3

func preview_seat():
	if page!="mp_local" or not game.backdrop: return
	var d = game.deathmatch
	var id = d.roles[selected-4] if selected>=4 and selected<4+d.count else d.roles[0]
	if game.backdrop.preview_id!=id: game.backdrop.inspect_operator(id,game.career)
	game.backdrop.present_operator(not showing_map())

func front():
	var local_setup = page=="mp_local"
	var home = page=="home"
	var d = game.deathmatch
	var labels = rows()
	var accent = Color("ff9132")
	var x = 58
	box(0,0,1440,5,Color("080d12"))
	box(x,57,49,5,accent)
	text(x+63,66,"S O L D I E R S    V S    Z O M B I E S",18,WHITE,true)
	text(1383,65,"LVL  %02d     /     %03d XP"%[game.career.level(),game.career.xp%300],22,WHITE,true,true)
	if local_setup:
		text(x-3,145,"LOCAL MATCH",66,WHITE,true)
		text(x,180,"MULTIPLAYER     /     TEAM DEATHMATCH",21,accent,true)
	else:
		text(x-4,241,"PLAY" if home else "MULTIPLAYER",86,WHITE,true)
		text(x,280,"SELECT MODE" if home else "SELECT CONNECTION",24,DIM,true)
	var y = top()+cursor*46
	var w = 563 if local_setup else 408
	for i in labels.size(): box(x,top()+46*i,w,42,Color("0a1019bc"))
	for i in 80:
		box(x+w*i/80.,y,w/80.+.5,42,Color("ffad3d").lerp(Color("ea4514"),i/80.))
	box(x-8,y,4,42,WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(31,y+13),Vector2(41,y+21),Vector2(31,y+29)]),accent)
	var pads = game.devices(d.count)
	for i in labels.size():
		var focus = i==selected
		var ink = INK if focus else WHITE
		var b = top()+i*46+30
		if labels[i]=="ONLINE":
			text(x+16,b,"ONLINE",27,INK if focus else DIM,true)
			box(x+223,b-15,14,12,ink)
			draw_arc(Vector2(x+230,b-15),5,PI,TAU,16,ink,2.,true)
			text(x+247,b-2,"COMING SOON",20,ink,true)
			continue
		text(x+16,b,labels[i],27,ink,true)
		if not value(i).is_empty():
			text(x+242,b-2,"<",24,ink,true)
			text(x+531,b-2,">",24,ink,true)
			text(x+272,b-3,value(i),22,ink,true)
		if local_setup and not showing_map() and i>=4 and i<4+d.count:
			box(x+w+6,b-30,241,42,Color("090f15cf"))
			box(x+w+6,b-30,4,42,d.COLORS[d.sides[i-4]])
			text(x+w+21,b-3,game.source_label(pads[i-4]),18,WHITE,true)
	if home:
		text(x,596,["TEAM DEATHMATCH","BUNKER 09","OPTIONS","TROPHY ARCHIVE"][selected],27,accent,true)
		text(x,627,["Two squads. Up to 8 per side. Local split screen and bots.","Fight for the bunker as a survivor or one of the infected.","Adjust graphics, audio and controls.","Track your progress and Dr. Sami recordings."][selected],21,WHITE)
	elif local_setup:
		if showing_map():
			box(755,169,623,404,Color("070c12eb"))
			draw_texture_rect(arena_still(d.map_id),Rect2(760,174,613,345),false)
			box(760,520,613,2,accent)
			text(779,556,R.MAPS[d.map_id].to_upper(),28,WHITE,true)
			text(1350,556,"%02d   /   %02d"%[d.map_id+1,R.MAPS.size()],22,DIM,true,true)
		text(x,699,"%d LOCAL     /     %d BOTS     /     FIRST TO %d     /     06:00"%[d.count,2*d.team_size-d.count,d.LIMIT],23,accent,true)
		var tip = "Change each player's team and operator with Left or Right."
		if showing_map(): tip = "Left or Right to choose an arena."
		if selected==clock_row(): tip = "Choose sunlight or moonlight for all players."
		text(x,729,hint if hint_time>0 else tip,21,WHITE)
		if not showing_map():
			var seat = selected-4 if selected>=4 and selected<4+d.count else 0
			var role = d.roles[seat]
			text(1380,666,R.CALL[role],46,WHITE,true,true)
			text(1380,697,R.KIT[role]+"   /   "+R.KIT[role+8]+"    +    "+R.SKILL[role],22,accent,true,true)
			text(1380,723,R.STYLE[role],20,DIM,true,true)
		else:
			text(1380,672,"NIGHT    /    MOONLIGHT" if game.settings.night else "DAY    /    CLEAR SUN",25,accent,true,true)
			text(1380,706,"TEAM DEATHMATCH",21,DIM,true,true)
	else:
		text(x,555,hint if hint_time>0 else ["ONLINE PLAY IS COMING SOON","LOCAL TEAM DEATHMATCH","RETURN TO MODE SELECT"][selected],24,accent,true)
		if selected==1: text(x,591,"1–4 players on this device. Bots fill the open seats.",21,WHITE)
	box(0,758,1440,52,Color("070a0df4"))
	box(0,758,1440,1,Color("455054"))
	button(Vector2(64,784),0)
	text(86,792,"Select",21)
	if not home:
		button(Vector2(190,784),1)
		text(212,792,"Back",21)
	text(1383,792,"LEFT / RIGHT    CHANGE" if local_setup else "UP / DOWN    NAVIGATE",18,DIM,true,true)
