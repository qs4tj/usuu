extends RefCounted
## Local publisher prototype. Consumers can map the stable IDs to their platform IDs.
signal unlocked(id: String, actor_id: int)
signal save_failed

const SAVE_PATH = "user://trophies.cfg"
const PLATINUM = "full_archive"
const LOGS = {
	"sami_01": [0,Vector3(-20,0,-4),"West Frost Lodge, inside","VIDEO","Ground Zero","The original emergency recording. Dr. Sami's first warning survived the nuclear disaster."],
	"sami_02": [0,Vector3(-6,0,2),"West of the central truck","AUDIO","Black Snow","The snow came down black the morning after the flash. This is Dr. Sami. If you can hear me, stay on this channel."],
	"sami_03": [0,Vector3(0,0,17),"Behind the watchtower","AUDIO","Nine Lights","I counted nine lights from the watchtower last night. Eight went out. The last one blinked my daughter's name in Morse code."],
	"sami_04": [0,Vector3(0,0,-11),"Outside the shelter doors","VIDEO","Three Pulses","The signal's coming from Shelter Nine. Listen. Three short pulses, then silence. Someone is still down there."],
	"sami_05": [0,Vector3(20,0,-4),"East Frost Lodge, inside","AUDIO","Lullaby","One of the infected stopped outside my window. She was humming a lullaby. I used to sing it to her."],
	"sami_06": [1,Vector3(-19,0,5),"Below the west evacuation sign","AUDIO","Red Scarf","I found the evacuation bus. Empty seats, coats still on the hooks. A little red scarf was tied to the wheel."],
	"sami_07": [1,Vector3(20,0,-4),"Inside the east triage building","VIDEO","Vital Signs","The heart monitor started again. A minute ago she was one of them. Now she's asking for water."],
	"sami_08": [1,Vector3(9,0,-11),"East approach to the shelter","AUDIO","Last Warning","They're going to launch another strike. If the shelter goes, every copy of my research goes with it."],
	"sami_09": [1,Vector3(-4,0,17),"Market lane, west of central cover","VIDEO","The Cure","She opened her eyes and called me Dad. The cure works. Take these recordings to the survivors. Tell them we have time."]
}
const TIERS = {"SILVER":Color("c0d4e1"),"GOLD":Color("ffbc49"),"PLATINUM":Color("77f3ff")}
var catalog = {
	"soldier_kill":["SILVER","Hold the Line","Eliminate a zombie as a soldier."],
	"zombie_kill":["SILVER","First Bite","Eliminate a soldier as a zombie."]
}
var earned := {}
var file := ConfigFile.new()
var save_path: String

func _init(path: String = SAVE_PATH):
	save_path = path
	for id in LOGS:
		var entry = LOGS[id]
		catalog[id] = ["GOLD",entry[4],"Recover Dr. Sami's recording "+id.right(2)+"."]
	catalog["core_disabled"] = ["GOLD","Blackout","Disable the nuclear strike as a zombie."]
	catalog["core_armed"] = ["GOLD","Launch Authority","Activate the nuclear strike as a soldier."]
	catalog[PLATINUM] = ["PLATINUM","Outbreak Complete","Earn all 13 silver and gold trophies."]

func restore():
	earned.clear()
	file.clear()
	var result = file.load(save_path)
	if result != OK and result != ERR_FILE_NOT_FOUND:
		push_error("Could not load trophies: "+error_string(result))
		save_failed.emit()
		return
	for id in catalog:
		if id != PLATINUM and file.get_value("earned",id,false) == true:
			earned[id] = true
	if earned.size() == catalog.size()-1:
		earned[PLATINUM] = true

func award(id: String, actor) -> bool:
	if not actor.human or not catalog.has(id) or id == PLATINUM or earned.has(id):
		return false
	var complete = earned.size() == catalog.size()-2
	file.set_value("earned",id,true)
	if complete: file.set_value("earned",PLATINUM,true)
	var result = file.save(save_path)
	if result != OK:
		file.erase_section_key("earned",id)
		if complete: file.erase_section_key("earned",PLATINUM)
		push_error("Could not save trophies: "+error_string(result))
		save_failed.emit()
		return false
	earned[id] = true
	if complete: earned[PLATINUM] = true
	unlocked.emit(id,actor.id)
	if complete: unlocked.emit(PLATINUM,actor.id)
	return true

func recovered() -> int:
	var count = 0
	for id in LOGS:
		if earned.has(id): count += 1
	return count

func audio_path(id):
	return "res://media/opening_audio.wav" if id=="sami_01" else "res://media/sami/"+id.right(2)+".ogg"

func video_path(id):
	return "res://media/opening.ogv" if id=="sami_01" else "res://media/sami/"+id.right(2)+".ogv"
