extends RefCounted
const CALL = ["FALCON","BASTION","SPARK","GHOST","FANG","CRAG","WAILER","WRAITH"]
const KIT = ["AR-41","K-12","VX-9","M-77","CLAWS","FISTS","TALONS","CLAWS","P-12","R-6","MP-20","S-9"]
const SKILL = ["FOCUS","BULWARK","FIRST AID","RECON","LUNGE","STONE SKIN","HOWL","VEIL"]
const INFO = ["Increase fire rate and accuracy.","Absorb incoming damage.","Heal allies within nine meters.","Mark the infected through walls.","Dash forward and hit the first enemy.","Reduce incoming damage. Move slower.","Stagger visible soldiers within 11 m.","Vanish, move faster and ambush."]
const HP = [125,165,110,100,335,475,365,310]
const SPEED = [5.7,4.8,6.4,5.25,7.45,5.5,6.35,7.1]
const MAG = [30,7,42,5,0,0,0,0,12,6,20,9]
const DELAY = [.114,.86,.075,1.16,.46,.79,.57,.48,.216,.46,.087,.235]
const DAMAGE = [27,16,18,148,38,60,43,39,31,71,19,42]
const COOL = [13,14,15,12,8,13,11,13]
const DURATION = [3.,4.,.45,5.,.34,4.,.6,3.]
const CLOTH = ["747568:camo","495369:camo","887664:camo","a7acaa:camo","a5897d:skin","797674:skin","818477:skin","7e6976:skin"]
const TRIM = ["ff9b13","f2b649","3ad9c9","c8efff","e5ff53","ff5131","3dffad","cb78ff"]

const WEAPON_TYPE = ["Assault rifle", "Shotgun", "Submachine gun", "Sniper rifle", "Claws", "Fists", "Talons", "Claws"]
const STYLE = ["Mobile assault", "Frontline defense", "Combat medic", "Long-range recon", "Rush & ambush", "Armored brawler", "Crowd control", "Stealth hunter"]
const MAPS = ["Snow Village","Urban District","Relay Rooftop","Operation: Outpost 7"]

static func faction(id:int):
	return "SOLDIER" if id < 4 else "ZOMBIE"

static func weapon_label(id:int):
	return KIT[id]+"  /  "+WEAPON_TYPE[id] if id < 4 else WEAPON_TYPE[id]+"  /  Melee"
