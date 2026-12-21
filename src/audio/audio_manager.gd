extends Node
# Replace the matching WAV in res://audio or override a stream at runtime.
const BANK = ["tick","accept","fail","lock","hit","shot0","shot1","shot2","shot3",
	"reload","step","wind","end","pulse","claw","groan","blast","head","alarm","swap","embers","shutter","descent","shock","travel",
	"shot8","shot9","shot10","shot11","perimeter","gravel","mend",
	"radio_deploy","radio_hunt","radio_save","radio_breach","radio_countdown","radio_close","radio_help"]
var streams = {}
var atmosphere:AudioStreamPlayer
var music = AudioStreamPlayer.new()
var speech = AudioStreamPlayer.new()

func _ready():
	for key in BANK: streams[key] = load("res://audio/"+key+".wav")
	streams.groan = preload("res://media/growl.wav")
	streams.claw = preload("res://media/snarl.wav")
	for i in 9: streams["archive"+str(i)] = load("res://media/transmission%d.wav"%i)
	for bus in ["World","Interface","Ambience","Score","Voice"]:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	atmosphere = AudioStreamPlayer.new()
	atmosphere.bus = "Ambience"
	add_child(atmosphere)
	music.bus = "Score"
	speech.bus = "Voice"
	add_child(music)
	add_child(speech)
	music.stream = preload("res://media/soundtrack.ogg")
	music.stream.loop = true

func mix_levels(s):
	for pair in [["Score",s.music],["Voice",s.voice]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]),linear_to_db(pair[1]*.1))

func transmit(index):
	var stream = streams["archive"+str(index)]
	if DisplayServer.get_name()!="headless":
		speech.stream = stream
		speech.volume_db = -4
		speech.play()
	return stream.get_length()

func speak(key):
	if DisplayServer.get_name()=="headless": return
	speech.stream = streams["radio_"+key]
	speech.volume_db = -6.
	speech.play()

func levels(master,ambience):
	AudioServer.set_bus_volume_db(0,linear_to_db(master*.093))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"),linear_to_db(ambience*.1))

func bed(key):
	atmosphere.stop()
	if DisplayServer.get_name()=="headless": return
	var source = streams[key].duplicate()
	source.loop_mode = AudioStreamWAV.LOOP_FORWARD
	source.loop_end = int(source.get_length()*source.mix_rate)
	atmosphere.stream = source
	atmosphere.volume_db = -11
	atmosphere.play()
	music.volume_db = -4 if key=="embers" else -10
	music.play()

func cue(key,at=null,db=-5.):
	if DisplayServer.get_name()=="headless": return
	var channel = AudioStreamPlayer.new() if at==null else AudioStreamPlayer3D.new()
	add_child(channel)
	channel.bus = "Interface" if key in ["tick","accept","fail","lock"] else "World"
	if at!=null:
		channel.global_position = at
		channel.unit_size = 5.
		channel.max_distance = 44.
	channel.stream = streams[key]
	channel.volume_db = db
	channel.finished.connect(channel.queue_free)
	channel.play()

func stop_all():
	for channel in get_children():
		channel.stop()
		if channel not in [atmosphere,music,speech]: channel.queue_free()
