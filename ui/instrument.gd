extends Control
const BOLD=preload("res://ui/Rajdhani-Bold.ttf")
const TEXT=preload("res://ui/Rajdhani-SemiBold.ttf")
const AMBER=Color("ff9324")
const SNOW=Color("eaece6")
const SLATE=Color("a7b3b8")
const BLOOD=Color("f23b2b")
const ICE=Color("78e1ff")
const INK=Color("090e12")
var game
var W=1280.
var boxes=[]
var unit=1.
var shade
var edge

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade=GradientTexture2D.new()
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color("080e12ff"),Color("080d12e8"),Color("080d1200")])
	shade.gradient.offsets=PackedFloat32Array([0,.42,1])
	shade.width=512
	shade.height=8
	edge=GradientTexture2D.new()
	edge.gradient=Gradient.new()
	edge.gradient.colors=PackedColorArray([Color("080e1200"),Color("060c11ef")])
	edge.fill_to=Vector2.DOWN

func label(s,x,y,px=20,c=SNOW,align=0,font=BOLD,shadow=false):
	var width=font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var point=Vector2(x-width*align,y)
	if shadow:draw_string_outline(font,point,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(0,0,0,.62))
	draw_string(font,point,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func bar(x,y,w,h,tint):
	draw_rect(Rect2(x,y,w,h),tint)

func stripe(x,y,w,h,tint):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w-9,y+h),Vector2(x-9,y+h)]),tint)

func point(pos,tap):
	var v=pos/unit
	if v.y>653 and tap:
		if v.x<W*.47:game.menu_action("tab")
		else:game.menu_action("back")
		return
	for i in boxes.size():
		if boxes[i].has_point(v):
			if i!=game.row:game.sound.play_fx("tick")
			game.row=i
			if tap:game.menu_action("left" if v.x<boxes[i].position.x+boxes[i].size.x*.52 and game.rows()[i][1]!="" else "enter")
			break

func mark(x,y,s,c):
	for i in 3:stripe(x+i*.39*s,y,.23*s,s,c)

func panel(x,y,gap=44.):
	boxes.clear()
	var lines=game.rows()
	for n in lines.size():
		var on=game.row==n
		var b=y+n*gap
		var a=x+(7. if on else 0.)
		var h=gap-4
		var col=AMBER if on else SNOW
		boxes.append(Rect2(x-10,b,440,h))
		if on:
			stripe(a,b,409,h,AMBER)
			stripe(a+413,b,6,h,Color("ffbf5b"))
			draw_colored_polygon([Vector2(a-22,b+10),Vector2(a-13,b+h*.5),Vector2(a-22,b+h-10)],AMBER)
		else:bar(x,b+h,399,1,Color("ffffff19"))
		label(lines[n][0],a+13,b+h*.5+8,23,INK if on else col)
		var value=lines[n][1]
		if value!="":
			label(value,a+365,b+h*.5+7,20,INK if on else SLATE,1)
			label("›",a+381,b+h*.5+9,26,INK if on else AMBER,1)
		elif on:label("»",a+379,b+h*.5+10,32,INK,1)

func footer():
	bar(0,661,W,59,Color("050a0eef"))
	bar(0,660,W,1,Color("888b8d70"))
	if game.controls_io.touch_mode:
		label("CHANGE PLAYER",53,698,18,AMBER)
		label("BACK",W-52,698,19,SNOW,1)
	else:
		label("X   SELECT      /      D-PAD   ADJUST      /      TRIANGLE   PLAYER",53,698,17,SLATE)
		label("ENTER   CONFIRM     /     ESC   BACK",W-52,698,17,SNOW,1)

func menu():
	var g=game
	draw_texture_rect(shade,Rect2(0,0,W*.654,720),false)
	draw_texture_rect(edge,Rect2(0,453,W,212),false)
	for i in range(90):
		var seedf=float(i)
		var x=W*(.39+fposmod(seedf*71.56+sin(g.clock*.49+i)*.04,.63))
		var y=650.-fposmod(i*43.+g.clock*(17.+i%27),624.)
		draw_line(Vector2(x,y),Vector2(x+1.6,y-2.7),Color(1,.517,.123,.45+.37*sin(g.clock*2+i)),1.5,true)
	mark(65,40,18,AMBER)
	label("A F T E R L I G H T    /    0 7",99,56,18,AMBER)
	if not g.settings:
		label("SOLDIERS",53,132,88)
		label("VS",59,192,48,AMBER)
		label("ZOMBIES",122,194,81)
		bar(59,214,44,3,AMBER)
		label("AFTER THE FALLOUT",115,222,17,SLATE)
		panel(58,249,45.)
		label(g.BRIEF[g.mode],59,639,19,SNOW,0,TEXT)
	else:
		label("SETTINGS",53,153,79)
		panel(58,206,56.)
		label("Changes are saved automatically.",59,610,20,SLATE)
	var amount=0
	for i in 9:amount+=int(bool(g.records&(1<<i)))
	label("FIELD RECORDS    %02d / 09"%amount,W-54,54,18,SNOW,1,BOLD,true)
	label("LEVEL  %02d     /     %d XP"%[1+int(g.xp/1000.),g.xp],W-54,79,18,AMBER,1,BOLD,true)
	var who=g.choice[g.selected_player]
	var faction="INFECTED" if who>=4 else "SURVIVOR"
	var tint=BLOOD if who>=4 else AMBER
	var x=W-53
	label("P%d    /    "%(g.selected_player+1)+faction,x,547,20,tint,1,BOLD,true)
	label(g.Fighter.ARCHETYPES[who],x,594,57,SNOW,1,BOLD,true)
	var loadout="TALONS" if who>=4 else g.Fighter.WEAPONS[who]
	label(loadout+"   /   "+g.Fighter.SKILLS[who],x,619,20,SNOW,1,TEXT,true)
	bar(x-164,633,164,3,tint)
	footer()

func play(p,width,height):
	var g=game
	var tint=Color("a7f969") if p.zombie else AMBER
	var center=Vector2(width,height)*.5
	if p.zombie:bar(0,0,width,height,Color(.10,.32,.15,.105))
	if p.hurt>0:bar(0,0,width,height,Color(.92,.03,.01,p.hurt*.52))
	var key_y=height-39.
	label("%03d"%ceili(p.hp+p.shield),42,key_y,49,SNOW,0,BOLD,true)
	label(p.ARCHETYPES[p.role],131,key_y-16,19,tint,0,BOLD,true)
	for j in 10:
		stripe(51+j*19,key_y+9,16,10,(BLOOD if not p.zombie else tint) if p.hp/p.health*10>j else Color("161d20ac"))
	var skill=p.SKILLS[p.role]+("   %ds"%ceili(p.cooldown) if p.cooldown>0 else "   /   READY")
	label(skill,44,key_y-58,18,SLATE if p.cooldown else tint,0,BOLD,true)
	var right=width-41
	if g.controls_io.touch_mode:right=width-526
	if p.zombie:
		for j in 3:stripe(right-44+16*j,key_y-38,10,43-j*5,tint)
		label("TALONS",right-60,key_y,35,SNOW,1,BOLD,true)
	else:
		label("%02d"%p.rounds[p.weapon],right-78,key_y,58,BLOOD if p.rounds[p.weapon]<=4 else SNOW,1,BOLD,true)
		label("/ %03d"%p.reserve[p.weapon],right,key_y-4,27,SLATE,1,BOLD,true)
		label(p.WEAPONS[p.gun()]+"   /   SWAP",right,key_y+19,17,tint,1,BOLD,true)
	var scores=g.frags if g.mode!=2 else g.hold
	if g.mode==0:
		scores=[0,0]
		for u in g.units:scores[u.team]+=int(u.life==0)
	bar(center.x-84,16,168,34,Color("070c15b5"))
	label("%02d"%int(scores[0]),center.x-56,41,23,ICE,.5)
	label("%02d"%int(scores[1]),center.x+56,41,23,BLOOD,.5)
	var timer=maxi(0,ceili(240.-g.elapsed))
	label("%d:%02d"%[floori(timer/60.),timer%60],center.x,40,20,SNOW,.5)
	if g.feed_time>0:label(g.latest,37,44,18,SNOW,0,BOLD,true)
	if g.mode!=1:
		var obj=Vector3(0,4.35,0)
		if not p.camera.is_position_behind(obj):
			var coord=p.camera.unproject_position(obj)/Vector2(p.camera.get_viewport().size)*Vector2(width,height)
			var col=AMBER if not g.breached else BLOOD
			if coord.x>38 and coord.x<width-38 and coord.y>72:
				draw_polyline([coord+Vector2.UP*9,coord+Vector2.RIGHT*9,coord+Vector2.DOWN*9,coord+Vector2.LEFT*9,coord+Vector2.UP*9],col,2,true)
				label("%dm"%int(p.position.length()),coord.x,coord.y-17,17,SNOW,.5,BOLD,true)
	for u in g.units:
		if u==p or u.life==2 or u.team!=p.team:continue
		var top=u.position+Vector3.UP*(2.25 if u.life==0 else .82)
		if p.camera.is_position_behind(top):continue
		var coord=p.camera.unproject_position(top)/Vector2(p.camera.get_viewport().size)*Vector2(width,height)
		if coord.x>8 and coord.x<width-8 and coord.y>45:
			draw_circle(coord,3.8,ICE)
			if u.life==1:label("+ REVIVE",coord.x,coord.y-12,18,ICE,.5,BOLD,true)
	if p.life==0:
		if p.gun()==2 and p.ads>.83:
			var r=height*.451
			for i in 64:
				var a=i*TAU/64
				var b=a+TAU/64
				var outer_a=Vector2(cos(a),sin(a))
				var outer_b=Vector2(cos(b),sin(b))
				var u=center+outer_a*r
				var v=center+outer_b*r
				var max_a=minf(center.x/maxf(.001,absf(outer_a.x)),center.y/maxf(.001,absf(outer_a.y)))
				var max_b=minf(center.x/maxf(.001,absf(outer_b.x)),center.y/maxf(.001,absf(outer_b.y)))
				draw_colored_polygon([u,v,center+outer_b*max_b,center+outer_a*max_a],Color("040608f5"))
			draw_arc(center,r,0,TAU,90,INK,7,true)
			for axis in [Vector2.RIGHT,Vector2.DOWN]:
				draw_line(center-r*axis,center+r*axis,INK,2.)
		var gap=6.+p.recoil*11.+p.moving*5.-p.ads*4.
		draw_circle(center,3.8,INK)
		draw_circle(center,2.,AMBER if p.ads>.7 else SNOW)
		for s in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if p.ads<.7:
				draw_line(center+s*gap,center+s*(gap+7),INK,4.)
				draw_line(center+s*gap,center+s*(gap+7),SNOW,2.)
			if p.marker>0:
				var d=s.rotated(PI*.25)
				draw_line(center+d*7,center+d*16,BLOOD if p.headshot else SNOW,3.)
		if p.marker>0 and p.headshot:
			var a=center+Vector2(0,-41)
			draw_circle(a,13,BLOOD)
			bar(a.x-8,a.y+7,16,10,BLOOD)
			for s in [-1,1]:draw_circle(a+Vector2(s*5,2),3.7,INK)
			draw_polyline([a+Vector2(-2,-14),a+Vector2(3,-9),a+Vector2(-1,-6),a+Vector2(1,-2)],INK,2.)
		if p.task!="" or p.reloading>0:
			label(p.task if p.task!="" else "RELOADING",center.x,center.y+91,23,SNOW,.5,BOLD,true)
			if p.progress>0:bar(center.x-77,center.y+104,154*p.progress,5,tint)
		if p.status_sec>0:label(p.status,center.x,center.y-82,21,tint,.5,BOLD,true)
	else:
		bar(0,0,width,height,Color(.16,.007,.012,.22))
		var msg="AWAITING REVIVE" if p.life==1 else ("ELIMINATED" if g.mode==0 else "REDEPLOYING")
		label(msg,center.x,center.y,37,SNOW,.5,BOLD,true)
		if p.life==1 or g.mode!=0:label(str(ceili(p.bleed)),center.x,center.y+41,37,BLOOD,.5,BOLD,true)
		bar(center.x-122,center.y+53,244*p.revive,6,ICE)
	if g.state=="intro":
		bar(0,0,width,height,Color(.047,.064,.083,.32))
		label(g.ArenaNames[g.arena]+"    /    "+g.Modes[g.mode],center.x,center.y-81,29,SNOW,.5,BOLD,true)
		label(ceili(g.intro),center.x,center.y+29,109,AMBER,.5,BOLD,true)
		label(g.BRIEF[g.mode],center.x,center.y+84,23,SNOW,.5,BOLD,true)

func pads():
	var io=game.controls_io
	for action in io.BUTTONS:
		var p=io.BUTTONS[action]
		var at=Vector2(W-p.x,p.y if action=="pause" else 720-p.y)
		draw_circle(at,41,Color("050c1380"))
		draw_arc(at,41,0,TAU,32,AMBER if action=="fire" else Color("ffffff86"),2,true)
		label({"use":"USE / R","pause":"II"}.get(action,action.to_upper()),at.x,at.y+6,16,SNOW,.5)
	draw_arc(Vector2(148,512),85,0,TAU,48,Color("ffffff59"),3,true)
	draw_circle(Vector2(148,512)+io.touch_move*62,29,Color("ffffff54"))

func results():
	bar(0,0,W,720,Color("050a11f0"))
	var g=game
	label("AFTER ACTION   /   "+g.ending,57,65,21,AMBER)
	label("DRAW" if g.victory<0 else ("VICTORY" if g.victory==g.players[0].team else "DEFEAT"),51,153,88)
	var list=g.units.duplicate()
	list.sort_custom(func(a,b):return a.points>b.points)
	label("MVP   /   "+list[0].title,59,243,29,AMBER)
	label(str(list[0].points)+"  POINTS",59,277,25)
	label("LEVEL  %02d     /     %d XP"%[1+int(g.xp/1000.),g.xp],59,347,22,SLATE)
	panel(59,467,52)
	label("OPERATORS",maxf(470,W-630),95,21,SLATE)
	for j in 4:label(["K","D","R","SCORE"][j],W-309+j*81,95,20,SLATE,1)
	for i in list.size():
		var p=list[i]
		var y=135+i*31
		label(p.title,maxf(470,W-630),y,21,ICE if p.team==0 else BLOOD)
		for j in 4:label([p.kills,p.deaths,p.rescues,p.points][j],W-309+j*81,y,21,SNOW,1)
		bar(maxf(470,W-630),y+7,minf(563,W-520),1,Color("ffffff22"))
	footer()

func _draw():
	if not game or size.y<=0:return
	unit=size.y/720.
	W=size.x/unit
	if game.state in ["intro","live"]:
		for i in game.players.size():
			var rect=game.pane(i)
			var k=rect.size.y/720.
			draw_set_transform(rect.position,0,Vector2.ONE*k)
			play(game.players[i],rect.size.x/k,720)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
		if game.controls_io.touch_mode:pads()
		if game.local_count==3:
			bar(W*.5,360,W*.5,360,INK)
			label(game.Modes[game.mode],W*.75,514,34,AMBER,.5)
			label(game.BRIEF[game.mode],W*.75,551,20,SNOW,.5)
		return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
	match game.state:
		"menu":menu()
		"pause":
			bar(0,0,W,720,Color("070b10cf"))
			label("PAUSED  /  P%d"%(game.menu_player+1),52,161,82)
			panel(60,214,56)
			if not game.settings:label("Operator changes apply on deployment.",60,525,21,SLATE)
			footer()
		"end":
			var t=game.elapsed_end
			if game.detonated:bar(0,0,W,720,Color(1,.92,.78,smoothstep(.71,2.1,t)))
			bar(0,0,W,720,Color(0,0,0,smoothstep(1.7,3.2,t)))
			label(game.ending,W*.5,368,58,SNOW,.5,BOLD,true)
		"results":results()
