extends RefCounted
## Persistent, offline character progression. Existing chapter saves stay intact.
const PROFILE = "user://kayro_rpg.cfg"
const GEARS = ["gantelet", "armure", "reserve", "neox"]
const LABELS = ["Gantelet", "Armure", "Réserve d’endurance", "Module de Néox"]
var profile_path = PROFILE
const MAX_LEVEL = 1000
var unlocked = 0
var resume = 0
var level: int = 1
var archive = {}
# Retain the former level bonuses once, without stacking two progression curves.
var legacy_rank: int = 0
var xp: int = 0
var credits: int = 0
var cores: int = 0
var kills: int = 0
var claimed: Array = []
var gear: Dictionary = {"gantelet":0,"armure":0,"reserve":0,"neox":0}
var journeys: Dictionary = {}
var regions: Dictionary = {}
var environment: Dictionary = {}
var artifacts: Array = []
var last_save_ok = true

func load_profile(previous_unlocked: int = 0) -> void:
	var cfg = ConfigFile.new()
	if cfg.load(profile_path) != OK:
		# A fresh game starts at level one. Legacy saves keep the earned chapters.
		level = clampi(previous_unlocked*100+1,1,901)
		return
	level = clampi(int(cfg.get_value("rpg","level",1)),1,MAX_LEVEL)
	unlocked = clampi(int(cfg.get_value("rpg","unlocked",0)),0,9)
	resume = clampi(int(cfg.get_value("rpg","resume",unlocked)),0,unlocked)
	xp = 0
	grant_xp(clampi(int(cfg.get_value("rpg","xp",0)),0,900))
	credits = maxi(0,int(cfg.get_value("rpg","credits",0)))
	cores = maxi(0,int(cfg.get_value("rpg","cores",0)))
	kills = maxi(0,int(cfg.get_value("rpg","kills",0)))
	var stored_claimed = cfg.get_value("rpg","claimed",[])
	claimed = stored_claimed if stored_claimed is Array else []
	var map_state = cfg.get_value("rpg","regions",{})
	if map_state is Dictionary: regions=map_state
	var surroundings = cfg.get_value("rpg","environment",{})
	if surroundings is Dictionary: environment = surroundings
	var chapters = cfg.get_value("rpg","journeys",{})
	if chapters is Dictionary: journeys = chapters
	# Previous orbital checkpoints have no equivalent on these new maps.
	var saved_history = cfg.get_value("rpg","archive",{})
	if saved_history is Dictionary: archive = saved_history
	var version = int(cfg.get_value("rpg","version",1))
	legacy_rank = clampi(int(cfg.get_value("rpg","legacy_rank",0)),0,500)
	if version==3 and archive.has("journeys") and not cfg.has_section_key("rpg","legacy_rank"):
		# This save already went through 0.1.21. Apply the same minimum once.
		legacy_rank = mini(level,500)
	if version<3:
		legacy_rank = clampi(int(cfg.get_value("rpg","level",0)),0,500)
		archive={"journeys":journeys,"regions":regions}
		regions={}
		journeys={}
	var items = cfg.get_value("rpg","artifacts",[])
	if items is Array:
		for id in items:
			if id is int and id>=0 and id<10 and not artifacts.has(id): artifacts.append(id)
	var stored_gear = cfg.get_value("rpg","gear",{})
	if stored_gear is Dictionary:
		for key in GEARS:
			gear[key] = clampi(int(stored_gear.get(key,0)),0,10)

func save_profile() -> bool:
	var cfg = ConfigFile.new()
	cfg.set_value("rpg","version",4)
	for key in ["unlocked","resume","level","xp","credits","cores","kills","claimed","gear","journeys","artifacts","regions","environment","archive","legacy_rank"]:
		cfg.set_value("rpg",key,get(key))
	# Write a complete new file first; do not erase the existing save on failure.
	var tmp = profile_path+".tmp"
	var result = cfg.save(tmp)
	if result == OK:
		result = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(profile_path))
	last_save_ok = result == OK
	return last_save_ok

func xp_goal() -> int:
	return 100

func grant_xp(amount: int) -> void:
	xp += maxi(0,amount)
	while xp >= xp_goal() and level < MAX_LEVEL:
		xp -= xp_goal()
		level += 1
	xp = mini(xp,xp_goal()-1) if level<MAX_LEVEL else 0

func enemy_stats(chapter: int, wave: int, slot: int, boss: bool) -> Dictionary:
	var offset = [1,1,36,67][clampi(wave,0,3)]+slot*4
	var rank = (chapter+1)*100 if boss else chapter*100+mini(99,offset)
	var tier = int(rank/10.0)
	var elite: bool = not boss and wave == 3 and slot%4 == 3
	var health: int = 180+maxi(0,tier-10)*3 if boss else 35+roundi(tier*1.10)+(20 if elite else 0)
	return {"level":rank,"elite":elite,"max_hp":health,
		"damage":23+roundi(maxi(0,tier-10)*.81) if boss else 11+roundi(tier*.42)+(6 if elite else 0),
		"speed":2.5+minf(1.0,tier*.01) if boss else 3.12+minf(1.68,tier*.02)+(.28 if elite else 0.),
		"detect":10.5+minf(6.0,tier*.06),"slot":slot}

func award_kill(rank: int, elite: bool, boss: bool) -> Dictionary:
	# Every defeated enemy guarantees a level. Bosses / elites give bonus resources.
	level = mini(MAX_LEVEL,level+1)
	kills += 1
	var loot = 5+int(rank/100.0)+ (24 if boss else (9 if elite else 0))
	var rare = boss or elite or kills%5 == 0
	credits += int(loot)
	if rare: cores += 1
	grant_xp(10+mini(190,rank*3)+(70 if boss else (35 if elite else 0)))
	save_profile()
	return {"credits":int(loot),"core":rare}

func discover(key: String) -> bool:
	if claimed.has(key):
		return false
	claimed.append(key)
	credits += 4
	grant_xp(25)
	save_profile()
	return true

func strength(base: int) -> int:
	return base+bonus(0)*2+roundi(pow(maxf(mini(level,1000)*.20,mini(350,legacy_rank)),.72)*.90)+int(gear.gantelet)*3+(3 if level>=10 else 0)+(5 if level>=100 else 0)

func damage_taken(raw: int) -> int:
	var reduction = minf(.52,bonus(1)*.04+maxf(level*.00042,legacy_rank*.0015)+int(gear.armure)*.032)
	return maxi(1,roundi(raw*(1.0-reduction)))

func max_hp() -> int: return 100+bonus(2)*15+2*maxi(legacy_rank,ceili((level-1)*.18))+int(gear.armure)*12
func max_stamina() -> int: return 100+bonus(3)*10+maxi(mini(legacy_rank,100),mini(int(level*.2),160))+int(gear.reserve)*12
func neox_hp() -> int: return 60+maxi(legacy_rank,int(level*.25))+int(gear.neox)*12
func neox_damage(boss: bool) -> int:
	return bonus(4)*3+(6 if boss else 9)+mini(30,maxi(int(legacy_rank/8.0),int(level/31.0)))+int(gear.neox)*2+(3 if level>=75 else 0)

func cost(key: String) -> int:
	return 16+int(gear.get(key,0))*12

func upgrade(key: String) -> bool:
	if not GEARS.has(key) or gear[key]>=10 or credits<cost(key):
		return false
	var needs_core = gear[key]>=3
	if needs_core and cores<=0: return false
	credits -= cost(key)
	if needs_core: cores -= 1
	gear[key] += 1
	save_profile()
	return true

func talent_summary() -> String:
	var list: Array[String] = []
	if level>=10: list.append("10 · Force accrue")
	if level>=25: list.append("25 · Esquive économique")
	if level>=50: list.append("50 · Régénération en combat")
	if level>=75: list.append("75 · Défenseur Néox")
	if level>=100: list.append("100 · Maîtrise du gantelet")
	return "Prochain palier au niveau 10" if list.is_empty() else " • ".join(list)

const BONUSES = ["+2 force", "+4 % défense", "+15 PV", "+10 endurance", "+3 dégâts de Néox"]

func bonus(kind: int) -> int:
	var total = 0
	for id in artifacts:
		if id%5==kind: total+=1
	return total

func journey(c: int) -> Dictionary:
	var record = journeys.get(str(c),{})
	if not record is Dictionary: record = {}
	var index = clampi(int(record.get("index",0)),0,5)
	return {"index":index, "active":index<5 and bool(record.get("active",false)),
		"step":clampi(int(record.get("step",0)),0,3), "hits":clampi(int(record.get("hits",0)),0,9),
		"mask":clampi(int(record.get("mask",0)),0,7), "ending":bool(record.get("ending",false))}

func quest_xp(c: int, index: int) -> int:
	return 375+c*10+index*50

func reward_quest(c: int,index: int) -> bool:
	var key = "sols/%d/%d" % [c,index]
	if journey(c).index!=index or index<0 or index>4: return false
	if claimed.has(key):
		journeys[str(c)] = {"index":index+1}
		save_profile()
		return false
	claimed.append(key)
	grant_xp(quest_xp(c,index))
	credits += 12+index*3
	if index==4 and not artifacts.has(c):
		artifacts.append(c)
		cores += 1
	journeys[str(c)] = {"index":index+1}
	save_profile()
	return true

func repeat(c: int):
	journeys.erase(str(c))
	regions.erase(str(c))
	save_profile()
