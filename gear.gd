extends RefCounted

# Append new IDs within each slot. Old saves and the illustration table use
# these same indices, independently of rarity or the order in the vault.
const SLOTS = ["Weapon","Armor","Cape","Boots","Crown"]
const NAMES = [
	["Sunsteel","Frostbrand","Sky Pike","Rift Axe","Star Rod","Windbow",
	"Nightglass","Emberfang","Stormspire","Starfall","Winterbloom","Dawnstring",
	"Orchard Saber","Abbey Maul"],
	["Scout Tunic","Moon Plate","Drake Mail","Ashen Guard","Dusk Carapace","Copper Brigandine"],
	["Dawn Mantle","Tide Cloak","Void Silk","Briar Shroud","Eclipse Veil"],
	["Trail Boots","Silver Greaves","Ember Striders","Gale Spurs","Millrace Boots"],
	["Sun Circlet","Winged Helm","Lion Crown","Dusk Diadem"]
]
const SKILLS = ["Flame Rush","Ice Cleave","Piercing Rush","Cyclone","Star Volley","Arrow Fan",
	"Blood Moon","Aftershock","Chain Lightning","Gravity Well","Glacial Seed","Sun Lance",
	"Blossom Cut","Vespers"]
const SUPERS = ["Solar Flare","Tidal Heal","Void Storm","Wild Bind","Night Ward"]
const SKILL_TEXT = [
	"Dash through enemies in a trail of fire.",
	"Raise a circle of ice and slow nearby enemies for 2.4 seconds.",
	"Drive through a line of enemies in a flash of lightning.",
	"Sweep a ring of flame around you.",
	"Scatter five bolts of starlight.",
	"Release seven arrows in a wide fan.",
	"Recover 7 HP per enemy caught in the arc, up to 28 HP.",
	"Strike a group, then erupt beneath them a moment later.",
	"Jump between up to five enemies. Each jump deals less damage.",
	"Pull nearby enemies into a well, then detonate it.",
	"Shatter a crystal on impact and slow nearby enemies for 3.2 seconds.",
	"Send three rays through enemies in their path.",
	"Slash ahead. Each foe hit cuts 1.5s off your cape cooldown, up to 3s.",
	"Ring the abbey bell to repel nearby foes and clear their shots."
]
const SUPER_TEXT = [
	"Burn nearby enemies and knock them away.",
	"Recover 45 HP and drive enemies back with a wave.",
	"Call down lightning, then pulse damage around you for 3 seconds.",
	"Slow nearby enemies for 4.5 seconds.",
	"Dispel nearby enemy projectiles and gain 2.45 seconds of protection."
]
const RARITY = ["Common","Rare","Epic","Legendary"]
const COLORS = [Color("dad6c8"),Color("67d6ff"),Color("d89bff"),Color("ffc35e")]
const TIERS = [[0,1,1,1,1,0,2,2,3,3,2,3,1,2],[0,1,2,2,3,1],[0,1,2,2,3],[0,1,2,3,1],[0,1,2,3]]
# The new pieces come from Rillhaven. Leave all older treasure pools intact.
const RANDOM_POOL = [12,5,5,4,4]
# Successive pages share basic attack families with the first.
enum Weapon { SUNSTEEL, FROSTBRAND, PIKE, AXE, ROD, BOW, NIGHTGLASS, EMBERFANG, STORMSPIRE, STARFALL, WINTERBLOOM, DAWNSTRING, POMMEL, BELL }
const FAMILIES = 6
const PAGE_SIZE = 6
const WEAPON_PAGES = ["Arsenal","Relics","Rillhaven"]
const TAB_WIDTH = 118.
const MILLRACE = 4
const BLOSSOM = Color("ff86ac")
const COPPER = Color("ffa65c")
const PATH = "user://relics.cfg"
var equipped = [0,0,0,0,0]
var ranks = []
var cycle = 0
var journey = {}
const ROAD = [4,5,0]
const PLAIN = ["Worn Sword","Linen Tunic","Wool Cloak","Leather Boots","Cloth Band"]
# New journeys carry a per-region journal. Legacy saves keep their old
# equipment models and can still complete the original six-map circuit.
var traveler := true
var coins := 4
var chapter := 0
var visits := {}
var discoveries := {}
var journal := {}
# An updated installation can keep its original circuit and a new character.
# Only hero data travels between slots. Audio, controls and graphics are shared.
const HERO_FIELDS = ["traveler","equipped","ranks","cycle","journey","coins","chapter","visits",
		"discoveries","journal","kills","potions","selected_potion","taken_potions"]
var alternate := {}
const UNSTARTED = {"chapter":0,"journey":{},"journal":{}}

func atlas_progress():
	if traveler: return self
	return alternate if alternate else UNSTARTED

func other_hero():
	var other = get_script().new()
	copy_settings(other)
	for field in HERO_FIELDS:
		if alternate.has(field): other.set(field,alternate[field])
		other.alternate[field] = get(field)
	return other

func item_name(s: int,i: int) -> String:
	return PLAIN[s] if traveler and i==0 else NAMES[s][i]

func record(entry: Dictionary):
	journey = entry
	if entry.area in ROAD:
		chapter = maxi(chapter,ROAD.find(entry.area))
		journal[entry.area] = entry

# Map tests borrow the campaign loadout. Only preferences can cross back.
var campaign = null
var kills = 0
# Separate from equipment ranks. Visiting a practice map never spends
# campaign supplies or marks a campaign bottle as collected.
var potions = [2,1,1,1,1]
var selected_potion = 0
var taken_potions = {}
var muted = false
var reduced_motion = false
var still_title = false
# The original mix is unity. Keep it intact for returning players.
const CHANNELS = [&"Score",&"Effects",&"Ambience",&"Footsteps"]
var volumes = [100,100,100,100]
# Zero leaves presentation pacing to VSync on the current display.
const FRAME_LIMITS = [30,60,0]
var frame_cap = 60
var meter_mode = 0
var detail = true
var camera_shake = 2
var touch_layout = PackedVector2Array()

func apply_level(index,fade_db=0.):
	var bus = AudioServer.get_bus_index(CHANNELS[index])
	var gain = volumes[index]*.01
	var db = linear_to_db(maxf(.0001,gain*gain))+fade_db
	AudioServer.set_bus_volume_db(bus,db)
	AudioServer.set_bus_mute(bus,gain==0.)
	if index==1:
		var ui = AudioServer.get_bus_index(&"Interface")
		AudioServer.set_bus_volume_db(ui,db)
		AudioServer.set_bus_mute(ui,gain==0.)

func apply_settings():
	for index in CHANNELS.size(): apply_level(index)
	Engine.max_fps = frame_cap

func motion_mode():
	return 2 if still_title else int(reduced_motion)

func set_motion(mode):
	reduced_motion = mode!=0
	still_title = mode==2

func copy_settings(target):
	target.muted = muted
	target.set_motion(motion_mode())
	target.volumes = volumes.duplicate()
	target.frame_cap = frame_cap
	target.meter_mode = meter_mode
	target.detail = detail
	target.camera_shake = camera_shake
	target.touch_layout = touch_layout.duplicate()


func _init():
	for items in NAMES:
		var row = []
		row.resize(items.size())
		row.fill(0)
		row[0] = 1
		ranks.append(row)

func practice_copy(fresh=false):
	var copy = get_script().new()
	copy.campaign = self
	if not fresh:
		copy.ranks = ranks.duplicate(true)
		copy.equipped = equipped.duplicate()
		copy.traveler = traveler
		copy.coins = coins
		copy.chapter = chapter
		copy.visits = visits.duplicate(true)
		copy.discoveries = discoveries.duplicate(true)
		copy.kills = kills
		copy.cycle = cycle
		copy.potions = potions.duplicate()
		copy.selected_potion = selected_potion
	copy_settings(copy)
	return copy

func restore():
	var file = ConfigFile.new()
	var path = PATH
	# Desktop user:// is derived from the display name. Android uses the same
	# private app storage across updates, regardless of the launcher label.
	if OS.has_feature("pc") and not FileAccess.file_exists(PATH):
		path = OS.get_user_data_dir().get_base_dir().path_join("Legends Unbound/relics.cfg")
	if file.load(path) == OK:
		var old = file.get_value("hero","ranks",[])
		var slots = file.get_value("hero","slots",equipped)
		for s in mini(old.size(),ranks.size()):
			for i in mini(old[s].size(),ranks[s].size()):
				ranks[s][i] = maxi(ranks[s][i],old[s][i])
			if s<slots.size() and slots[s]>=0 and slots[s]<ranks[s].size() and ranks[s][slots[s]]>0:
				equipped[s] = slots[s]
		journey = file.get_value("hero","journey",{})
		traveler = file.get_value("road","traveler",journey.is_empty() and not file.get_value("hero","kills",0))
		alternate = file.get_value("road","alternate",{})
		coins = maxi(0,file.get_value("road","coins",4))
		visits = file.get_value("road","visits",{})
		discoveries = file.get_value("road","discoveries",{})
		journal = file.get_value("road","journal",{})
		chapter = clampi(file.get_value("road","chapter",0),0,3)
		if journey.has("area"): record(journey)
		cycle = file.get_value("hero","cycle",0)
		kills = file.get_value("hero","kills",0)
		var stock = file.get_value("potions","stock",potions)
		if stock is Array:
			for i in mini(stock.size(),potions.size()):
				if stock[i] is int: potions[i] = maxi(0,stock[i])
		selected_potion = clampi(file.get_value("potions","selected",0),0,potions.size()-1)
		taken_potions = file.get_value("potions","taken",{})
		muted = file.get_value("hero","muted",false)
		reduced_motion = file.get_value("hero","reduced_motion",false)
		still_title = reduced_motion and file.get_value("hero","still_title",false)

		for index in CHANNELS.size():
			volumes[index] = clampi(file.get_value("audio",CHANNELS[index],100),0,100)
		var limit = file.get_value("graphics","fps",60)
		frame_cap = limit if limit is int and limit in FRAME_LIMITS else 60
		meter_mode = clampi(file.get_value("graphics","meter",0),0,2)
		detail = file.get_value("graphics","detail",true)
		camera_shake = clampi(file.get_value("graphics","shake",2),0,2)
		var layout = file.get_value("controls","positions",PackedVector2Array())
		touch_layout = layout if layout is PackedVector2Array else PackedVector2Array()

func save():
	if campaign:
		if (campaign.muted!=muted or campaign.motion_mode()!=motion_mode()
				or campaign.touch_layout!=touch_layout
				or campaign.volumes!=volumes or campaign.detail!=detail
				or campaign.meter_mode!=meter_mode or campaign.frame_cap!=frame_cap or campaign.camera_shake!=camera_shake):
			copy_settings(campaign)
			campaign.save()
		return
	var file = ConfigFile.new()
	file.set_value("hero","slots",equipped)
	file.set_value("hero","ranks",ranks)
	file.set_value("hero","cycle",cycle)
	file.set_value("hero","journey",journey)
	file.set_value("road","traveler",traveler)
	file.set_value("road","alternate",alternate)
	file.set_value("road","coins",coins)
	file.set_value("road","chapter",chapter)
	file.set_value("road","visits",visits)
	file.set_value("road","discoveries",discoveries)
	file.set_value("road","journal",journal)
	file.set_value("hero","kills",kills)
	file.set_value("potions","stock",potions)
	file.set_value("potions","selected",selected_potion)
	file.set_value("potions","taken",taken_potions)
	file.set_value("hero","muted",muted)
	file.set_value("hero","reduced_motion",reduced_motion)
	file.set_value("hero","still_title",still_title)
	for index in CHANNELS.size(): file.set_value("audio",CHANNELS[index],volumes[index])
	file.set_value("graphics","fps",frame_cap)
	file.set_value("graphics","meter",meter_mode)
	file.set_value("graphics","detail",detail)
	file.set_value("graphics","shake",camera_shake)
	file.set_value("controls","positions",touch_layout)
	file.save(PATH)

# The first twelve weapon signets and five cape signets occupy the
# original atlas cells. New weapon signets follow the capes.
static func emblem_index(slot,item):
	if slot==2: return 12+item
	return item if item<12 else item+SUPERS.size()

func rank_at(s):
	return ranks[s][equipped[s]]

func bonus(s,i):
	var r = maxi(1,ranks[s][i])
	var tier = TIERS[s][i]
	match s:
		0: return 12+3*r+[0,2,5,8][tier]
		1: return 8*r+[0,12,24,30,40,16][i]
		2: return 5*r+3*tier
		3: return mini(r,10)*3+8*tier
		_: return mini(r,15)*2+6*tier

func stats(s,i):
	return ["%d power","+%d HP","+%d blast","+%d speed","+%d%% crit"][s] % bonus(s,i)

func movement_speed(immersion):
	var drag = .095 if equipped[3]==MILLRACE else .19
	return (162+bonus(3,equipped[3]))*(1.-drag*immersion)

func max_hp():
	return 112+bonus(1,equipped[1])

func roll_drop(slot,pending,boss=false):
	# Prefer discoveries. A guardian or chest favors rarer uncollected items.
	var choices = []
	var weights = PackedFloat32Array()
	for i in RANDOM_POOL[slot]:
		if ranks[slot][i]==0 and not pending.any(func(d): return d.slot==slot and d.item==i):
			choices.append(i)
	if choices.is_empty(): choices = range(RANDOM_POOL[slot])
	var total = 0.
	for i in choices:
		total += ([1.,2.,4.,6.] if boss else [8.,5.,2.,1.])[TIERS[slot][i]]
		weights.append(total)
	var pick = randf()*total
	for j in choices.size():
		if pick<weights[j]: return choices[j]
	return choices.back()

func regent_drop(pending):
	# A complete sunrise always awards a legendary weapon. Prioritize a
	# missing design over ranks, including loot still on the ground.
	var pool = []
	var missing = []
	for i in TIERS[0].size():
		if TIERS[0][i]!=3: continue
		pool.append(i)
		if ranks[0][i]==0 and not pending.any(func(d): return d.slot==0 and d.item==i):
			missing.append(i)
	return pool.pick_random() if missing.is_empty() else missing.pick_random()

func drop(slot,index,boss):
	ranks[slot][index] += 2 if boss else 1
	save()
	return item_name(slot,index) + "  +" + str(ranks[slot][index])
