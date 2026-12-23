extends Control
const F = preload("res://art/Rajdhani-Bold.ttf")
const R = preload("res://src/roster.gd")
const RED = Color("ef2632")
const BRIGHT = Color("ffb13a")
const WHITE = Color("fffcf3")
const BLACK = Color("09070af4")
@onready var skull:TextureRect = $CrackedSkull
var view
var skull_tween

func headshot(fatal):
	if skull_tween: skull_tween.kill()
	var s = minf(1.,size.y/610.)
	skull.position = size*.5-skull.size*.5
	skull.visible = true
	skull.scale = Vector2.ONE*s*.41
	skull.modulate.a = 1.
	skull_tween = create_tween()
	skull_tween.tween_property(skull,"scale",Vector2.ONE*s*(1.32 if fatal else 1.07),.069).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	skull_tween.tween_property(skull,"scale",Vector2.ONE*s*.88,.087)
	skull_tween.tween_property(skull,"modulate:a",0.,.31).set_delay(.065)
	skull_tween.tween_callback(skull.hide)

func _process(_dt):
	if view and has_node("InfectedVision"): $InfectedVision.visible = view.game.state!="intro"
	queue_redraw()

func text(at,value,font_size,col=WHITE,align=0):
	var txt = str(value)
	var w = F.get_string_size(txt,0,-1,font_size).x
	var pos = at-Vector2(w*align*.5,0)
	draw_string_outline(F,pos,txt,0,-1,font_size,4,BLACK)
	draw_string(F,pos,txt,0,-1,font_size,col)

func line(p,q,c,w):
	draw_line(p,q,BLACK,w+2,true)
	draw_line(p,q,c,w,true)

func tally(p):
	for i in 4:
		var u = p+Vector2(i*12,-i*3)
		var vertices = PackedVector2Array([u+Vector2(-5,-52),u+Vector2(2,-43),u+Vector2(4,-9),u+Vector2(3,10),u-Vector2(2,0)])
		draw_colored_polygon(vertices,Color("a7091c"))
		draw_line(u+Vector2(-3,-51),u,RED,1.6,true)
	line(p+Vector2(-11,-6),p+Vector2(52,-48),RED,3.8)

func weapon_icon(p,short,active):
	var c = WHITE if active else Color("827c79")
	var l = 23 if short else 59
	line(p,p+Vector2(l,0),c,7)
	line(p+Vector2(l*.8,1),p+Vector2(l*.8+4,13),c,5)
	if not short:
		line(p,p-Vector2(16,0),c,2)
		line(p+Vector2(26,0),p+Vector2(23,12),c,6)
		line(p+Vector2(35,-7),p+Vector2(45,-7),c,3)

func _draw():
	if not view or not is_instance_valid(view.actor): return
	var a = view.actor
	var g = view.game
	var ratio = minf(size.x/1200.,size.y/675.)
	if size.x>size.y*2.5: ratio *= 1.26
	ratio *= g.settings.size*.01
	var span = size/ratio
	var mid = span*.5
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*ratio)
	if g.state=="intro":
		deployment(g,a,span)
		return
	if a.rush_wait>0 and a.hp>0:
		var sprint = a.rush>0
		var amount = a.rush/a.RUSH_DURATION if sprint else 1.-a.rush_wait/a.RUSH_COOLDOWN
		var bottom = Vector2(32,span.y-135)
		text(bottom,"FAST SPRINT" if sprint else "RECOVERING",16,BRIGHT if sprint else WHITE)
		draw_rect(Rect2(bottom+Vector2(0,5),Vector2(104,4)),BLACK)
		draw_rect(Rect2(bottom+Vector2(0,5),Vector2(104*amount,4)),BRIGHT if sprint else WHITE)
	if view.pending>=0 or view.role_hint>0. or a.hp<=0:
		var title = "NEXT LIFE" if g.versus or a.hp>0 or a.bleed>0 else "NEXT ROUND"
		var id = view.pending if view.pending>=0 else a.id
		var prefix = title if view.pending>=0 else "OPERATOR"
		text(Vector2(mid.x,span.y-13),prefix+"    /    "+R.CALL[id]+"    +    "+R.KIT[id]+"       "+view.role_keys(),18,BRIGHT,1)
	if a.hp>0 and a.zoom and a.weapon_id()==3:
		draw_arc(mid,span.x,0,TAU,128,BLACK,(span.x-span.y*.41)*2)
		line(mid-Vector2(264,0),mid+Vector2(264,0),BLACK,2)
		line(mid-Vector2(0,264),mid+Vector2(0,264),BLACK,2)
	if a.hit>0 or a.fatigue>0:
		for i in 12:
			var col = RED if a.hit>0 else Color("8ff893")
			col.a = (1.-i/12.)*.36
			draw_rect(Rect2(Vector2.ONE*i*5,span-Vector2.ONE*10*i),col,false,6)
	if g.settings.subtitles and g.caption_time>0 and not a.hacking:
		text(mid+Vector2(0,span.y*.5-99),g.captions,20,WHITE,1)
	if g.versus:
		team_hud(g,a,span,ratio)
		if a.hp<=0: return
	elif a.infected:
		infected_hud(a,span)
	else:
		var left = Vector2(38,span.y-37)
		var right = span-Vector2(37,39)
		tally(left)
		text(left+Vector2(66,-17),ceili(a.hp),41,RED if a.hp<30 else WHITE)
		var factor = clampf(a.hp/R.HP[a.id],0.,1.)
		draw_rect(Rect2(left+Vector2(66,-10),Vector2(147,6)),BLACK)
		draw_rect(Rect2(left+Vector2(66,-10),Vector2(147*factor,6)),RED)
		text(left+Vector2(66,15),"P%d   %s   /   %d KILLS"%[view.index+1,R.CALL[a.id],a.kills],16)
		var icon = left+Vector2(266,-23)
		draw_circle(icon,24,Color("150910ca"))
		draw_arc(icon,22,-PI/2,-PI/2+TAU*(1.-a.cooldown/R.COOL[a.id]),42,RED,3,true)
		text(icon+Vector2(0,7),"L1" if a.cooldown<=0 else str(ceili(a.cooldown)),21,WHITE,1)
		text(icon+Vector2(0,42),R.SKILL[a.id],16,WHITE,1)
		var live = g.counts()
		text(right+Vector2(-6,-114),"S   %02d"%live[0],20,WHITE,2)
		text(right+Vector2(-6,-93),"Z   %02d"%live[1],20,Color("ff6974"),2)
		var badge = right+Vector2(-23,-30)
		for k in 7:
			var v = Vector2.from_angle(k*1.67)
			draw_circle(badge+v*13,12,Color("960817b9"))
		draw_arc(badge,12,0,TAU,12,WHITE,2.,true)
		for k in 3:
			var v = Vector2.from_angle(k*TAU/3.-PI/2)
			draw_line(badge+v*4,badge+v*15,WHITE,5)
		if not a.infected:
			var clip = "%02d"%a.ammo
			text(right-Vector2(146,16),clip,53,RED if a.ammo<3 else WHITE,2)
			text(right-Vector2(65,16),"/%03d"%a.reserve[a.slot],34,WHITE,2)
			weapon_icon(right+Vector2(-184,-80),false,a.slot==0)
			weapon_icon(right+Vector2(-99,-80),true,a.slot==1)
			draw_polyline(PackedVector2Array([right+Vector2(-58,-88),right+Vector2(-66,-74),right+Vector2(-50,-74),right+Vector2(-58,-88)]),Color("54ecb5"),2,true)
		text(right+Vector2(-64,9),R.KIT[a.weapon_id()] if a.reload_left<=0 else "RELOADING",20,WHITE,2)
	if a.hp<=0:
		if a.aided():
			var medic = a.rescuer
			var done = clampf(medic.saving/medic.rescue_duration(),0.,1.)
			text(mid+Vector2(0,99),"BEING REVIVED   /   "+R.CALL[medic.id],24,WHITE,1)
			draw_rect(Rect2(mid+Vector2(-120,112),Vector2(240,6)),BLACK)
			draw_rect(Rect2(mid+Vector2(-120,112),Vector2(240*done,6)),BRIGHT)
			return
		if view.death_view: mid.y=span.y-200.
		if a.bleed>0:
			text(mid+Vector2(0,141),"REVIVE WINDOW   /   %ds"%ceili(a.bleed),21,BRIGHT,1)
		text(mid+Vector2(0,112),"SPECTATING   "+R.CALL[view.spectating.id] if view.watching else "DOWN",26,WHITE,1)
		return
	if a.hacking:
		draw_rect(Rect2(mid+Vector2(-200,59),Vector2(400,84)),Color("05090ceb"))
		text(mid+Vector2(0,87),"BYPASS   %d / 3     TAP %s ON AMBER"%[a.locks,"SQUARE" if view.device>=0 else ("ENTER" if view.device==-2 else "E")],20,WHITE,1)
		var p = mid+Vector2(-175,99)
		draw_rect(Rect2(p,Vector2(350,14)),Color("444852"))
		draw_rect(Rect2(p+Vector2((g.sweet(a)-.127)*350,0),Vector2(89,14)),BRIGHT)
		draw_rect(Rect2(p+Vector2(350*pingpong(a.phase,1.),-6),Vector2(4,26)),WHITE)
		for i in a.locks: draw_rect(Rect2(p+Vector2(i*118,26),Vector2(111,4)),RED)
		return
	if a.patient and a.patient.bleed>0:
		var key = "SQUARE" if view.device>=0 else ("ENTER" if view.device==-2 else "E")
		text(mid+Vector2(0,83),"HOLD "+key+"    /    REVIVE "+R.CALL[a.patient.id],22,BRIGHT,1)
		if a.saving>0: text(mid+Vector2(0,111),"%d%%"%floori(100*a.saving/a.rescue_duration()),22,WHITE,1)
	elif g.near_goal(a):
		var label = "BYPASS DOOR" if not g.door_open else ("DISABLE CORE" if a.infected else "ARM CORE")
		text(mid+Vector2(0,84),("HOLD SQUARE   " if view.device>=0 else ("HOLD ENTER   " if view.device==-2 else "HOLD E   "))+label,22,WHITE,1)
		if a.progress>0: text(mid+Vector2(0,110),"%.1f s"%maxf(0,3.-a.progress),20,BRIGHT,1)
	elif g.notice_time>0:
		text(Vector2(mid.x,span.y-47),g.notice,19,WHITE,1)
	var gap = 5.+a.animator.kick*106.+minf(10.,a.velocity.length()*1.15)
	for i in 4:
		var d = Vector2.from_angle(i*PI/2.)
		if not a.zoom: line(mid+d*gap,mid+d*(gap+9),Color.YELLOW if g.settings.contrast else WHITE,3. if g.settings.contrast else 1.65)
		if a.marker>0:
			d = d.rotated(PI*.25)
			line(mid+d*8,mid+d*17,RED,2.25)
	draw_circle(mid,2.35 if a.zoom else 1.6,Color("ff4b26") if a.zoom and a.weapon_id()<3 else WHITE)

func deployment(g,a,span):
	var center = Vector2(span.x*.5,span.y*.32)
	var count = g.director.countdown
	var phase = fposmod(g.director.intro_time-g.director.FLY,1.)
	draw_circle(center,45,Color("06090b99"),true,-1.,true)
	draw_arc(center,48,0,TAU,64,Color("f7f8f955"),2.,true)
	draw_arc(center,48,-PI*.5,TAU*(1.-phase)-PI*.5,72,BRIGHT,4.,true)
	text(center+Vector2(0,22),count,69+roundi(10.*exp(-phase*13.)),WHITE,1)
	text(center-Vector2(0,68),"MATCH BEGINS IN",19,WHITE,1)
	var p = Vector2(span.x*.5,span.y-114)
	draw_rect(Rect2(p-Vector2(207,34),Vector2(414,83)),Color("070c10d9"))
	draw_rect(Rect2(p-Vector2(207,34),Vector2(4,83)),BRIGHT)
	text(p,"P%d    /    %s    +    %s"%[view.index+1,R.CALL[a.id],R.KIT[a.id]],27,WHITE,1)
	text(p+Vector2(0,30),view.role_keys()+"     CHANGE OPERATOR",18,BRIGHT,1)

func configure_sight(infected):
	if not infected: return
	var mist = ColorRect.new()
	mist.name = "InfectedVision"
	mist.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(mist)
	mist.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mist.show_behind_parent = true
	var filter = ShaderMaterial.new()
	filter.shader = preload("res://src/ui/infected.gdshader")
	mist.material = filter

func infected_hud(a,span):
	var toxin = Color("b1f559")
	var cold = Color("64f0c4")
	var p = Vector2(44,span.y-45)
	for j in 3:
		var b = p+Vector2(j*12,0)
		var marks = PackedVector2Array([b-Vector2(7,-7),b+Vector2(2,-32),b+Vector2(21,-61),b+Vector2(9,-29)])
		draw_colored_polygon(marks,toxin)
	text(p+Vector2(69,-22),str(ceili(a.hp))+" HP",33,toxin)
	var hp = a.hp/R.HP[a.id]
	for i in 12:
		var cell = p+Vector2(69+i*15,-11)
		draw_rect(Rect2(cell,Vector2(14,11)),BLACK)
		draw_rect(Rect2(cell+Vector2.ONE,Vector2(12*clampf(hp*12-i,0,1),9)),toxin)
	text(p+Vector2(69,23),"P%d   %s    /    %d KILLS"%[view.index+1,R.CALL[a.id],a.kills],17)
	var r = span-Vector2(78,75)
	var ready = 1.-clampf(a.cooldown/R.COOL[a.id],0.,1.)
	draw_circle(r,39,BLACK)
	draw_arc(r,35,-PI/2,-PI/2+TAU*ready,48,cold if a.active>0 else toxin,4,true)
	text(r+Vector2(0,9),str(ceili(a.cooldown)) if ready<1. else ("L1" if view.device>=0 else ("P" if view.device==-2 else "Q")),26,WHITE,1)
	text(r-Vector2(54,4),R.SKILL[a.id],30,cold if a.active>0 else toxin,2)
	text(r-Vector2(54,-19),R.KIT[a.id]+"    /    MELEE",16,WHITE,2)
	var live = view.game.counts()
	text(r-Vector2(54,45),"%d SOLDIERS    /    %d INFECTED"%[live[0],live[1]],16,WHITE,2)
	if a.active>0:
		draw_rect(Rect2(r-Vector2(210,-29),Vector2(156*a.active/R.DURATION[a.id],4)),cold)

func team_hud(g,a,span,ratio):
	var d = g.deathmatch
	var friend = Color("71e1ef")
	var foe = Color("ff664c")
	var mid = span*.5
	var origin = Vector2(26,24)
	var center = origin+Vector2(99,70)
	var radar = Rect2(origin,Vector2(198,140))
	var scale_factor = 2.25 if g.active_map()==3 else 2.83
	draw_rect(radar,Color("071219c8"))
	draw_rect(radar,Color("add6e5ad"),false,1.4)
	for r in g.arena.obstacles:
		var rect = Rect2(center+r.position*scale_factor,r.size*scale_factor)
		if radar.intersects(rect): draw_rect(rect.intersection(radar),Color("657683b5"))
	if g.active_map()==3:
		for site in [g.arena.SITE_A,g.arena.SITE_B]:
			var pos = center+Vector2(site.x,site.z)*scale_factor
			draw_circle(pos,8.,Color("ac371b"))
			text(pos+Vector2(0,5),"A" if site==g.arena.SITE_A else "B",14,WHITE,1)
	for unit in g.soldiers:
		if unit.hp<=0: continue
		var ally = unit.team==a.team
		var mark = center+Vector2(unit.position.x,unit.position.z)*scale_factor
		if not ally:
			if unit.ping_until>g.elapsed or d.recon[a.team]>g.elapsed: draw_circle(mark,3.5,foe)
			continue
		var forward = Vector2(-unit.basis.z.x,-unit.basis.z.z)
		var c = BRIGHT if unit==a else friend
		var v = forward*(7. if unit==a else 5.)
		draw_colored_polygon(PackedVector2Array([mark+v,mark+v.rotated(2.35),mark-.27*v,mark+v.rotated(-2.35)]),c)
		if unit==a or unit==view.spectating or a.hp<=0: continue
		var at = unit.eye()+Vector3.UP*.49
		if view.cam.is_position_behind(at) or not g.clear(a,unit): continue
		var pos = view.cam.unproject_position(at)/ratio
		if pos.x<62 or pos.x>span.x-62 or pos.y<30 or pos.y>span.y-120 or radar.grow(17).has_point(pos): continue
		text(pos,unit.tag,16,friend,1)
		draw_rect(Rect2(pos+Vector2(-19,5),Vector2(38*unit.hp/R.HP[unit.id],2)),friend)
	text(origin+Vector2(0,159),R.MAPS[g.active_map()].to_upper(),15,WHITE)
	var remaining = maxi(0,ceili(d.DURATION-g.elapsed))
	var base = Vector2(30,span.y-90)
	text(base,"%d:%02d"%[remaining/60,remaining%60],27,WHITE)
	text(base+Vector2(75,-2),"FIRST TO %d"%d.LIMIT,17,WHITE)
	for i in 2:
		var team = a.team if i==0 else 1-a.team
		var c = friend if i==0 else foe
		var b = base+Vector2(0,12+26*i)
		draw_rect(Rect2(b,Vector2(172,22)),Color("080f17cf"))
		draw_rect(Rect2(b,Vector2(3.+169.*d.scores[team]/d.LIMIT,22)),Color(c,.54))
		text(b+Vector2(9,17),d.TEAMS[team],18,c)
		text(b+Vector2(166,18),"%02d"%d.scores[team],23,WHITE,2)
	for i in d.feed.size():
		var item = d.feed[i]
		if item[0]<=g.elapsed: continue
		var p = Vector2(span.x-135,41+i*21)
		var ally = item[1]==a.team
		text(p-Vector2(16,0),item[2],17,friend if ally else foe,2)
		text(p,">",18,WHITE,1)
		text(p+Vector2(16,0),item[3],17,foe if ally else friend)
	if a.hp<=0:
		mid.y=span.y-200.
		draw_rect(Rect2(mid+Vector2(-189,69),Vector2(378,76)),Color("060b10d8"))
		text(mid+Vector2(0,98),"KILLED BY    "+a.killer,21,foe,1)
		text(mid+Vector2(0,130),"RESPAWN IN   %.1f"%maxf(0.,a.respawn),26,WHITE,1)
		return
	if a.reward_until>g.elapsed: text(mid+Vector2(0,-73),a.reward,24,BRIGHT,1)
	var p = span-Vector2(32,33)
	text(p-Vector2(83,28),"%02d"%a.ammo,53,WHITE if a.ammo>3 else RED,2)
	text(p-Vector2(0,28),"/ %03d"%a.reserve[a.slot],30,WHITE,2)
	text(p-Vector2(0,2),"RELOADING" if a.reload_left>0 else R.KIT[a.weapon_id()],19,WHITE,2)
	text(p-Vector2(160,36),"%d HP"%ceili(a.hp),19,WHITE if a.hp>40 else foe,2)
	draw_rect(Rect2(p-Vector2(254,29),Vector2(94,5)),BLACK)
	draw_rect(Rect2(p-Vector2(254,29),Vector2(94.*a.hp/R.HP[a.id],5)),friend)
	var skill = R.SKILL[a.id]+"   "+(str(ceili(a.cooldown))+"s" if a.cooldown>0 else "READY")
	text(p-Vector2(160,2),skill,16,WHITE if a.cooldown>0 else BRIGHT,2)
	text(p-Vector2(0,85),"P%d    %s    /    %s"%[view.index+1,d.TEAMS[a.team],a.tag],16,friend,2)
