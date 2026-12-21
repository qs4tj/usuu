extends Control
const FONT = preload("res://art/Rajdhani-Bold.ttf")
const R = preload("res://src/roster.gd")
var queue := []
var remaining := 0.0
var ledger

func setup(trophies):
	mouse_filter = MOUSE_FILTER_IGNORE
	ledger = trophies
	ledger.unlocked.connect(announce)
	ledger.save_failed.connect(save_error)

func save_error():
	if queue.is_empty(): queue.append(["PROFILE","Unable to save trophies",Color.ORANGE,"Check storage and try again."])

func announce(id,actor_id):
	var data = ledger.catalog[id]
	var note = R.CALL[actor_id]+"    /    "+str(ledger.earned.size())+" OF 14"
	if ledger.LOGS.has(id): note = "DR. SAMI    /    %d OF 9    /    REPLAY IN TROPHIES"%ledger.recovered()
	queue.append([data[0]+" TROPHY",data[1],ledger.TIERS[data[0]],note])

func _process(dt):
	if queue.is_empty(): return
	if remaining<=0:
		remaining = 2.95
		AudioManager.cue("lock",null,-10.)
	remaining -= dt
	if remaining<=0: queue.pop_front()
	queue_redraw()

func _draw():
	if queue.is_empty() or remaining<=0: return
	var item = queue[0]
	var tint = item[2]
	var slide = clampf(minf(2.95-remaining,remaining)/.21,0.,1.)
	draw_set_transform(Vector2(1450-446*slide,28))
	draw_rect(Rect2(0,0,408,101),Color("091014f6"))
	draw_rect(Rect2(0,0,4,101),tint)
	draw_rect(Rect2(0,99,408*remaining/2.95,2),tint)
	for x in [30,58]:
		draw_arc(Vector2(x,39),10,0,TAU,24,tint,3,true)
	draw_colored_polygon(PackedVector2Array([Vector2(28,24),Vector2(60,24),Vector2(54,51),Vector2(44,57),Vector2(34,51)]),tint)
	draw_line(Vector2(44,54),Vector2(44,69),tint,5)
	draw_line(Vector2(31,70),Vector2(57,70),tint,5)
	draw_string(FONT,Vector2(85,25),item[0],0,-1,18,tint)
	draw_string(FONT,Vector2(85,58),item[1],0,-1,32,Color.WHITE)
	draw_string(FONT,Vector2(85,84),item[3],0,-1,16,Color("adc8d4"))
