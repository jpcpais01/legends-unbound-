extends RefCounted

const SLOTS = ["Weapon","Armor","Cape","Boots","Crown"]
const NAMES = [
	["Sunsteel","Frostbrand","Sky Pike","Rift Axe","Star Rod","Windbow"],
	["Scout Tunic","Moon Plate","Drake Mail"],
	["Dawn Mantle","Tide Cloak","Void Silk"],
	["Trail Boots","Silver Greaves","Ember Striders"],
	["Sun Circlet","Winged Helm"]
]
const SKILLS = ["Flame Rush","Ice Cleave","Piercing Rush","Cyclone","Star Volley","Arrow Fan"]
const SUPERS = ["Solar Flare","Tidal Heal","Void Storm"]
const PATH = "user://relics.cfg"
var equipped = [0,0,0,0,0]
var ranks = [[1,0,0,0,0,0],[1,0,0],[1,0,0],[1,0,0],[1,0]]
var cycle = 0
var kills = 0
var muted = false

func restore():
	var file = ConfigFile.new()
	if file.load(PATH) == OK:
		equipped = file.get_value("hero","slots",equipped)
		ranks = file.get_value("hero","ranks",ranks)
		cycle = file.get_value("hero","cycle",0)
		kills = file.get_value("hero","kills",0)
		muted = file.get_value("hero","muted",false)

func save():
	var file = ConfigFile.new()
	file.set_value("hero","slots",equipped)
	file.set_value("hero","ranks",ranks)
	file.set_value("hero","cycle",cycle)
	file.set_value("hero","kills",kills)
	file.set_value("hero","muted",muted)
	file.save(PATH)

func rank_at(s):
	return ranks[s][equipped[s]]

func stats(s,i):
	var r = ranks[s][i]
	return ["%d power" % (r*3+12),"+%d HP" % (r*8+i*12),"+%d blast" % (r*5),"+%d speed" % (min(r,10)*3+i*8),"+%d%% crit" % (min(r,15)*2+i*6)][s]

func max_hp():
	return 112 + rank_at(1)*8 + equipped[1]*12

func drop(slot, boss):
	var choices = []
	for i in ranks[slot].size():
		if ranks[slot][i] == 0:
			choices.append(i)
	var index = choices.pick_random() if choices else randi()%ranks[slot].size()
	ranks[slot][index] += 2 if boss else 1
	save()
	return NAMES[slot][index] + "  +" + str(ranks[slot][index])
