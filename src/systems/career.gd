extends RefCounted
const R = preload("res://src/roster.gd")
const UNIFORM = ["ISSUE","ARCTIC","CHARCOAL","SANDSTORM","EMBER"]
const WRAPS = ["STEEL","DESERT","BLUE OXIDE","BRASS","OBSIDIAN"]
const DYES = ["","dce8ee","484e5c","d1af78","a84029"]
const FINISH = ["","b0936f","3d677c","cda75a","23232b"]
var outfits = [0,0,0,0,0,0,0,0]
var wraps = [0,0,0,0]
var xp := 0
var gained := 0
var matches := 0
var rescues := 0
var daily_rescues := 0
var daily_zombies := 0
var daily_bonus := 0
var day = ""
var wins := 0
var new_item := false
var ranks = []
var config

func setup(c):
	config = c
	check_day()
	xp = maxi(0,config.get_value("career","xp",0))
	matches = config.get_value("career","matches",0)
	wins = config.get_value("career","wins",0)
	rescues = config.get_value("career","rescues",0)
	for id in 8:
		outfits[id] = clampi(config.get_value("gear",str(id),0),0,limit()-1)
		if id<4: wraps[id] = clampi(config.get_value("wrap",str(id),0),0,limit()-1)

func check_day():
	var today = Time.get_date_string_from_system()
	if day==today: return false
	day = today
	daily_rescues = config.get_value("rescues",day,0)
	daily_zombies = config.get_value("horde",day,0)
	return true

func limit():
	return mini(5,level()+1)

func level():
	return 1+floori(xp/300.)

func change(id,weapon,dir):
	var list = wraps if weapon else outfits
	list[id] = posmod(list[id]+dir,limit())
	config.set_value("wrap" if weapon else "gear",str(id),list[id])
	config.save("user://profile.cfg")

func tally(game):
	ranks = game.soldiers.duplicate()
	ranks.sort_custom(func(a,b):return points(a)>points(b))
	var a = game.views[0].actor
	var old = limit()
	if game.bots_only:
		gained = 0
		return
	if check_day(): game.headshots = config.get_value("daily",day,0)
	var daily = day
	var bonus = 0
	if game.headshots>=10 and config.get_value("career","challenge","")!=daily:
		bonus = 150
		config.set_value("career","challenge",daily)
	daily_rescues += a.saves
	daily_zombies += a.kills if a.infected else 0
	config.set_value("rescues",day,daily_rescues)
	config.set_value("horde",day,daily_zombies)
	for task in [["rescue_day",daily_rescues,2,100],["horde_day",daily_zombies,5,125]]:
		if task[1]>=task[2] and config.get_value("career",task[0],"")!=day:
			bonus += task[3]
			config.set_value("career",task[0],day)
	daily_bonus = bonus
	var victor = int(game.won)
	gained = 45+victor*65+a.kills*18+a.saves*30+a.hits_head*4+bonus
	xp += gained
	matches += 1
	wins += victor
	rescues += a.saves
	new_item = limit()>old
	for key in ["xp","matches","wins","rescues"]: config.set_value("career",key,get(key))
	config.save("user://profile.cfg")

func points(a):
	return a.kills*150+a.saves*175+a.score+a.objective_score
