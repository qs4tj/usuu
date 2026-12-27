extends Node
var bank={}
var loops
var mix_db=-5.
var players=[]
var counter=0

func _ready():
	loops=AudioStreamPlayer.new()
	loops.stream=preload("res://media/soundtrack.ogg")
	loops.stream.loop=true
	loops.volume_db=-12
	add_child(loops)
	if DisplayServer.get_name()!="headless":loops.play()
	for j in 10:
		var p=AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for key in ["tick","power","rack","down","fire","heavy","swipe","alarm","impact"]:
		bank[key]=synthesize(key)

func synthesize(key):
	var rate=22050
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=rate
	var bytes=PackedByteArray()
	var len_s={"tick":.06,"power":.31,"rack":.27,"down":.58,"fire":.29,"heavy":.46,"swipe":.29,"alarm":.32,"impact":1.66}[key]
	var count=roundi(len_s*rate)
	bytes.resize(count*2)
	var rnd=RandomNumberGenerator.new()
	rnd.seed=12093
	var low=0.
	for i in count:
		var t=float(i)/rate
		var hiss=rnd.randf_range(-1,1)
		low=lerpf(low,hiss,.14)
		var signal_value=0.
		match key:
			"tick":signal_value=sin(6100*t)*.34+hiss*.12
			"power":signal_value=sin(1100*t+10400*t*t)*.51
			"rack":signal_value=(hiss*.64+sin(5600*t)*.18)*exp(-abs(fmod(t+.05,.119)-.06)*103.)*(1+5*t)
			"down":signal_value=sin(720*t-520*t*t)*.48+low
			"swipe":signal_value=low*3.*sin(12*t)
			"fire","heavy":signal_value=(hiss*exp(-49*t)+low*1.47+sin(t*351+10.*sin(23*t))*.64)*1.66
			"alarm":signal_value=sin(3700*t)*.51
			"impact":signal_value=low*3.4+sin(t*201)*.54+hiss*.22
		bytes.encode_s16(i*2,int(tanh(signal_value*exp(-4.4*t/len_s))*31000))
	clip.data=bytes
	return clip

func _exit_tree():
	if loops:loops.stop()

func play_fx(key,attenuation=0.):
	var p=players[counter%players.size()]
	counter+=1
	p.stream=bank[key]
	p.volume_db=mix_db-attenuation
	if DisplayServer.get_name()!="headless":p.play()
