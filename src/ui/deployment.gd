extends Control
## Short illustrated transition. Its timer is independent of resource I/O.
const R = preload("res://src/roster.gd")
const ATLAS = preload("res://art/briefings.png")
const HEAVY = preload("res://art/Rajdhani-Bold.ttf")
const LIGHT = preload("res://art/Rajdhani-SemiBold.ttf")
const INK = Color("050910")
const ORANGE = Color("ff9f30")
const WHITE = Color("f6f5ed")
const ASH = Color("bfccdb")
var destination := 0
var map_id := 0
var roster := []
var side := 0
var duration := 0.
var seconds := 0.
var prepared := false
var progress := 0.

var side_count := 0

func begin(to:int,arena:int,players:Array,team_size=0):
	side_count = team_size
	destination = to
	map_id = arena
	roster = players.duplicate()
	side = 1 if roster[0]>=4 else 0
	for id in roster:
		if (id>=4)!=(side==1): side = 2
	duration = 2.55 if to>0 else 1.75
	seconds = 0.
	progress = 0.
	prepared = false
	visible = true
	queue_redraw()

func tick(dt):
	seconds += dt
	var t = clampf(seconds/duration,0.,1.)
	# The brief hold at 100% makes the end of the bar visible.
	progress = clampf(t*1.09+.039*sin(t*TAU*2.),0.,1.)
	queue_redraw()
	return t>=1.

func label(p,txt,font_size,color,right=false,bold=true):
	var font = HEAVY if bold else LIGHT
	if right: p.x -= font.get_string_size(txt,0,-1,font_size).x
	draw_string(font,p,txt,0,-1,font_size,color)

func _draw():
	if roster.is_empty(): return
	var tile = ATLAS.get_size()*.5
	if side_count:
		var art = [preload("res://art/previews/village.png"),preload("res://art/previews/district.png"),preload("res://art/previews/relay.png"),preload("res://art/previews/outpost.png")][map_id]
		draw_texture_rect(art,Rect2(Vector2.ZERO,size),false)
		draw_rect(Rect2(Vector2.ZERO,size),Color("11172733"))
	elif side==2:
		# Join the attacking sides at an angled split when local seats differ.
		for i in 2:
			var pts = PackedVector2Array([Vector2(0,0),Vector2(768,0),Vector2(667,810),Vector2(0,810)]) if i==0 else PackedVector2Array([Vector2(768,0),Vector2(1440,0),Vector2(1440,810),Vector2(667,810)])
			var uvs = PackedVector2Array()
			for p in pts:
				uvs.append((Vector2(i,map_id)*tile+Vector2.ONE*3+(p/size)*(tile-Vector2.ONE*6))/ATLAS.get_size())
			draw_colored_polygon(pts,Color.WHITE,uvs,ATLAS)
		draw_line(Vector2(768,0),Vector2(667,810),INK,6)
		draw_line(Vector2(771,0),Vector2(670,810),ORANGE,2)
	else:
		var crop = Rect2(Vector2(side,map_id)*tile,tile).grow(-3)
		draw_texture_rect_region(ATLAS,Rect2(Vector2.ZERO,size),crop)
	# Pixel snow or embers follow the selected arena.
	for i in 66:
		var u = floorf(fposmod(i*157.+seconds*(9.+i%31),1440.)/3.)*3.
		var v = floorf(fposmod(i*29.4+seconds*(34.+i%39)*(1. if map_id==0 else -1.),810.)/3.)*3.
		var c = WHITE if map_id==0 else ORANGE
		draw_rect(Rect2(u,v,3+i%2*2,3+i%2*2),Color(c,.33+.25*sin(seconds*4.+i)))
	for j in 100:
		draw_rect(Rect2(0,410+j*4,1440,4.3),Color(INK,smoothstep(0,80,j)*.96))
	draw_rect(Rect2(62,50,332 if side_count else 212,37),Color("070b12ed"))
	draw_rect(Rect2(62,50,5,37),ORANGE)
	label(Vector2(81,76),"TEAM DEATHMATCH   /   %d V %d"%[side_count,side_count] if side_count else "BUNKER   09    /    4 V 4",21,WHITE)
	var prefix = "DEPLOYING" if destination>0 else "RETURNING TO LOBBY"
	label(Vector2(66,605),prefix+"    /    "+("MULTIPLAYER" if side_count else ["SOLDIERS","ZOMBIES","LOCAL VERSUS"][side]),23,ORANGE)
	label(Vector2(62,670),R.MAPS[map_id].to_upper(),74,WHITE)
	if side_count and roster.size()==1:
		label(Vector2(1374,631),"FROST    /    EMBER",28,WHITE,true)
		label(Vector2(1374,664),"First to 40 eliminations or the lead at six minutes.",24,ASH,true,false)
	elif roster.size()==1:
		var id = roster[0]
		label(Vector2(1374,631),R.CALL[id]+"   /   "+R.STYLE[id].to_upper(),28,WHITE,true)
		label(Vector2(1374,664),"Mark enemies on the radar." if side_count and id==3 else R.INFO[id],24,ASH,true,false)
	else:
		for i in roster.size():
			var id = roster[i]
			var pos = Vector2(1374,663-(roster.size()-1-i)*29)
			label(pos,"P%d    %s   /   %s"%[i+1,R.CALL[id],R.STYLE[id].to_upper()],23,WHITE,true)
	draw_rect(Rect2(66,704,1308,10),Color("374255"))
	draw_rect(Rect2(66,704,1308*progress,10),ORANGE)
	for i in range(1,48): draw_rect(Rect2(66+i*27.25,704,2,10),INK)
	label(Vector2(66,753),"LOADING"+".".repeat(1+int(seconds*5)%3),22,ASH)
	label(Vector2(1374,753),"%03d%%"%floori(progress*100),24,WHITE,true)
	var fade = maxf(1.-smoothstep(0.,.12,seconds),smoothstep(duration-.11,duration,seconds))
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,fade))
