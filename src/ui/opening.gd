extends Node
## A small bootstrap scene lets the supplied film start before loading the arena.
@onready var movie = $Film/Movie
@onready var fade = $Film/Fade
@onready var hint = $Film/Skip
var closing = false
var game
const BLACK_SECONDS := 2.0
const REVEAL_SECONDS := 0.8
@onready var dialogue: AudioStreamPlayer = $Film/Dialogue
var elapsed := 0.0
var started := false
var ended = false

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var prefs = ConfigFile.new()
	prefs.load("user://profile.cfg")
	AudioManager.levels(prefs.get_value("settings","volume",7),6)
	hint.draw.connect(skip_prompt)
	hint.queue_redraw()
	movie.finished.connect(on_end)

func skip_prompt():
	hint.draw_rect(Rect2(7,3,242,52),Color("050608ca"))
	hint.draw_rect(Rect2(7,3,3,52),Color("ffa42f"))
	var c = Vector2(42,29)
	hint.draw_arc(c,16,0,TAU,32,Color("65bcf4"),1.7,true)
	for i in [-1,1]:
		hint.draw_line(c-Vector2(7,i*7),c+Vector2(7,i*7),Color("74ceff"),2.6,true)
	hint.draw_string(preload("res://art/Rajdhani-Bold.ttf"),Vector2(75,37),"SKIP INTRO",0,-1,24,Color.WHITE)

func _input(e):
	if closing: return
	var key = e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE,KEY_X]
	var cross = e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_A
	var click = e is InputEventMouseButton and e.pressed and hint.visible and hint.get_global_rect().has_point(e.position)
	if cross or key or click:
		get_viewport().set_input_as_handled()
		finish()

func _process(dt):
	if closing: return
	elapsed += dt
	if not started:
		if elapsed < BLACK_SECONDS: return
		started = true
		elapsed = 0.0
		movie.play()
		dialogue.play()
		hint.show()
		return
	fade.color.a = 1.0 - smoothstep(0.0, REVEAL_SECONDS, elapsed)
	# The independent PCM track supplies a deadline even if the decoder stalls.
	var duration := dialogue.stream.get_length()
	if elapsed >= duration + 0.1:
		on_end()
	elif not dialogue.playing and elapsed < duration - 0.2:
		dialogue.play(elapsed)

func on_end():
	if closing: return
	ended = true
	finish()

func finish():
	if closing: return
	closing = true
	hint.hide()
	var t = create_tween().set_parallel()
	t.tween_property(fade,"color:a",1.,.44)
	t.tween_property(dialogue,"volume_db",-65.,.42)
	await t.finished
	dialogue.stop()
	movie.stop()
	movie.hide()
	game = load("res://main.tscn").instantiate()
	add_child(game)
	game.ui.show_page("home")
	game.process_mode = Node.PROCESS_MODE_DISABLED
	get_node("Film/Fade").color.a = 1.
	await create_tween().tween_property(fade,"color:a",0.,.76).finished
	game.process_mode = Node.PROCESS_MODE_INHERIT
	$Film.queue_free()
	set_process_input(false)
	set_process(false)
