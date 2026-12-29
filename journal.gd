extends RefCounted

# A checkpoint is a single transaction. Live settings can change without
# capturing a half-finished fight. Old Spire saves use the same section keys.
const PREFS=["muted","calm","music_level","effects_level","pad_scale","pad_points","left_hand","hints","soft_light","vibration","frame_times","high_refresh","safe_sprites","costume","sword"]
const FIELDS={
	"cleared":"cleared","checkpoint":"checkpoint","skills":"skills","ascension":"ascension",
	"posted":"posted","unspent":"unspent_blessings","shards":"loot_count","kills":"kills","seconds":"run_time","potions":"potions","xp":"xp",
	"level":"level","seen":"seen","rescued":"rescued","roost":"roost","feats":"feats"
}
var a
var cfg:=ConfigFile.new()
var can_write:=true

func _init(world):
	a=world

func load_file():
	var status=cfg.load(a.TRACK)
	if status==ERR_FILE_NOT_FOUND:return false
	if status!=OK:
		can_write=false
		push_warning("Could not open the Spire checkpoint. Keeping the original file.")
		return false
	for key in PREFS:
		var value=cfg.get_value("play",key,a.get(key))
		if typeof(value)==typeof(a.get(key)):a.set(key,value)
	a.music_level=clampf(a.music_level,.0,1.)
	a.effects_level=clampf(a.effects_level,.0,1.)
	if not a.THUMBS.legal(a.pad_points):a.pad_points=PackedVector2Array(a.THUMBS.HOME)
	if not is_finite(a.pad_scale):a.pad_scale=1.
	a.pad_scale=clampf(a.pad_scale,.82,1.22)
	var feats=cfg.get_value("play","records",{})
	if feats is Dictionary:a.records.merge(feats,true)
	restore()
	a.records.rescued=maxi(a.records.rescued,a.rescued.count(true))
	a.wardrobe.apply()
	return cfg.get_value("run","complete",false) and a.cleared[4]

func restore():
	if not cfg.has_section("run"):return false
	var clear=cfg.get_value("run","cleared",[])
	var spot=cfg.get_value("run","checkpoint",-1)
	# Original saves held a six-court survey. Extend it without renumbering
	# any checkpoint or moving the three companion seats.
	if typeof(clear)!=TYPE_ARRAY or clear.size() not in [6,a.centers.size()] or spot not in range(clear.size()):
		return false
	a.unspent_blessings=0
	a.posted=0
	for key in FIELDS:
		if not cfg.has_section_key("run",key):continue
		var field=FIELDS[key]
		var value=cfg.get_value("run",key)
		var prev=a.get(field)
		if typeof(value)!=typeof(prev):continue
		if key in ["cleared","seen"]:
			# Retry can start from an old in-memory survey too. Size both
			# arrays against the floor plan, never the previous run.
			if value.size() not in [6,a.centers.size()]:continue
			value=value.duplicate()
			while value.size()<a.centers.size():value.append(false)
		elif value is Array and value.size()!=prev.size():continue
		if value is Array or value is Dictionary:value=value.duplicate(true)
		a.set(field,value)
	if not a.feats.has("binds"):a.feats.binds=0
	a.posted&=7
	for i in 3:
		if not a.cleared[i]:a.posted&=~(1<<i)
	a.unspent_blessings=clampi(a.unspent_blessings,0,3)
	if not cfg.has_section_key("run","seen"):a.seen=a.cleared.duplicate()
	a.seen[0]=true
	a.remains=cfg.get_value("run","remains",[]).duplicate(true)
	a.survivors=cfg.get_value("run","survivors",{}).duplicate(true)
	if a.roost<0 or a.roost>=a.aeries.size() or not a.rescued[a.roost]:a.roost=-1
	return true

func checkpoint():
	if cfg.has_section("run"):cfg.erase_section("run")
	if a.cleared[0] or a.ascension>0:
		for i in [0,1,2,3,4,a.WRECK]:
			# An older survey has no encounter roster for the ship.
			if i>=a.cleared.size():continue
			if a.cleared[i]:
				a.survivors.erase(i)
				continue
			# A room restored in memory can be resting beyond the camera.
			# Preserve its earlier roster until that room is actually active.
			if not a.active[i]:continue
			var roster=[]
			for m in a.enemies:
				if m.hp<=0. or m.room!=i:continue
				roster.append([m.kind,m.home-a.centers[i],m.hp,m.enraged,m.vowed,m.get("buckler",false),m.get("inscribed",false)])
			if roster:a.survivors[i]=roster
			else:a.survivors.erase(i)
		var dropped=[]
		for it in a.items:
			if it.k!=2 and a.cleared[0]:dropped.append([it.home,it.k,it.grade])
		cfg.set_value("run","survivors",a.survivors.duplicate(true))
		cfg.set_value("run","remains",dropped)
		cfg.set_value("run","complete",a.panel in ["victory","dance"])
		for key in FIELDS:
			var value=a.get(FIELDS[key])
			if value is Array or value is Dictionary:value=value.duplicate(true)
			cfg.set_value("run",key,value)
	write()

func write():
	if not can_write:return
	for key in PREFS:cfg.set_value("play",key,a.get(key))
	cfg.set_value("play","records",a.records.duplicate())
	var staging=a.TRACK+".next"
	var status=cfg.save(staging)
	if status==OK:
		status=DirAccess.rename_absolute(ProjectSettings.globalize_path(staging),ProjectSettings.globalize_path(a.TRACK))
	if status!=OK:
		push_warning("Unable to write the Spire checkpoint. Error %d"%status)
		a.note("Could not save to this device")

func finish():
	var best=a.records
	best.wins+=1
	best.ascent=maxi(best.ascent,a.ascension+1)
	best.rescued=maxi(best.rescued,a.rescued.count(true))
	if best.fastest<=0. or best.fastest>a.run_time:best.fastest=a.run_time
	if a.rescued.count(true)==3:best.full+=1
