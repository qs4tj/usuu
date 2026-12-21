extends Control
var flash := 0.
var fade := 0.
var caption := ""
var skip := 0.

func _draw():
	var h = size.y*.088
	draw_rect(Rect2(Vector2.ZERO,size),Color(1.,.98,.86,flash))
	for y in [0.,size.y-h]: draw_rect(Rect2(0,y,size.x,h),Color.BLACK)
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,fade))
	if not caption.is_empty():
		draw_string(preload("res://art/Rajdhani-Bold.ttf"),Vector2(0,size.y-28),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,23)
	if skip>0.:
		var at = size-Vector2(275,32)
		draw_string(preload("res://art/Rajdhani-Bold.ttf"),at,"HOLD OPTIONS / ESC TO SKIP",0,-1,18)
		draw_rect(Rect2(at+Vector2(0,9),Vector2(222*skip,3)),Color("ff9d2a"))
