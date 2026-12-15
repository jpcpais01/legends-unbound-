extends RefCounted

# A peal belongs to a physical tower. The clapper and sound both use
# elapsed game time so a slow frame can't skip a strike or play it twice.
const World = preload("res://exploration.gd")
const SHEET = preload("res://art/bells.png")
const REST = 0
const OFFSET = Vector2(40,7)
const SIZE = Vector2(80,80)
const PULL = 16./48.
const ANSWER = .82
const SETTLE = 133./48.
var towers = {}
var now = 0.
var next = 0.
var last_peal = {}
var active = null
var victory = false

func reset(w):
	towers.clear()
	last_peal.clear()
	active = null
	now = 0.
	next = 1.6
	if w.area not in [w.PROLOGUE,w.RILL]: return
	for prop in w.data.props:
		if prop[0] not in ["lantern1","priory"]: continue
		var p = w.PLANE*Vector2(prop[1],prop[2])
		var pair = prop[0]=="priory"
		var bells = []
		for x in ([-108,108] if pair else [0]):
			var pivot = World.EAST*x-Vector2(0,300 if pair else 229)
			# One lower bourdon and a smaller answering bell.
			var small = x>0 or (not pair and prop[2]<200)
			bells.append({"pivot":pivot,"source":p+World.EAST*x*prop[3],
				"small":small,"at":INF,"struck":false})
		towers[p] = bells

static func cell(frame:int,small:bool):
	return Rect2(Vector2(frame%25,floori(frame/25.)+(6 if small else 0))*SIZE,SIZE)

static func swing(elapsed:float):
	if elapsed<=-PULL or elapsed>=SETTLE: return REST
	return roundi((elapsed+PULL)*48.)

# Frame the lower gallery as the player comes to its steps. Use position
# alone so a strike or change of facing never gives the camera a kick.
func framing(hero):
	var lift = 0.
	for p in towers:
		var d = hero-p
		if d.length_squared()>355.*355.: continue
		var share = 1.-smoothstep(74.,355.,d.length())
		var height = 134. if towers[p].size()==2 else 117.
		lift = maxf(lift,share*clampf(height+d.y-26.,0.,height))
	return lift

func ring(p,celebrate=false):
	active = towers[p]
	victory = celebrate
	last_peal[p] = now
	next = now+7.
	for i in active.size():
		active[i].at = now+PULL+i*ANSWER
		active[i].struck = false

func nearest_to(hero):
	var nearest = Vector2.INF
	var distance = 515.
	for p in towers:
		var d = p.distance_to(hero)
		if d<distance:
			nearest = p
			distance = d
	return nearest

func celebrate(s,p):
	# The chapter court has its own bell. Carry the note to the hero
	# even when the fight ended on the opposite edge of the arena.
	var tower = nearest_to(p)
	if tower.is_finite(): ring(tower,true)
	else: s.emit_at("wild/bell",p,-5.,1.,.25,2,"",&"Effects",1)

func advance(a,s,dt):
	if towers.is_empty() or a.on_title or a.screen!="": return
	now += dt
	if now>=next:
		next = now+.36
		if s.threat==0. and s.pressure<.12 and s.cue_hold==0. and s.track==s.EXPLORATION[a.area]:
			var nearest = nearest_to(a.hero)
			if nearest.is_finite() and now-last_peal.get(nearest,-INF)>=30.: ring(nearest)
	if active==null: return
	for b in active:
		if b.struck or now<b.at: continue
		b.struck = true
		if victory:
			var source = a.hero+(b.source-a.hero).limit_length(263.)
			s.emit_at("wild/bell",source,-4.,1.,.25,2,"victory_bell",&"Effects",1)
		elif now-b.at<.5 and s.quiet(a):
			s.emit_at("wild/bell",b.source,-10. if b.small else -9.,1.,.25,0,"",&"Ambience",0 if b.small else 1)
	if now>active.back().at+SETTLE: active = null

func paint(a,m,frame,measure,opacity):
	for b in towers[m.p]:
		var elapsed = now-b.at
		var pose = REST if a.gear.reduced_motion else swing(elapsed)
		var src = cell(pose,b.small)
		var dest = Rect2(b.pivot-OFFSET,SIZE)
		var glint = exp(-7.*elapsed) if elapsed>=0. and elapsed<.8 else 0.
		# The vertex shader projects this patch around the same foot
		# as the surrounding stone. Reuse it for the hero visibility mask.
		var tag = Color(194./255.,glint,0.,opacity)
		a.draw_texture_rect_region(SHEET,dest,src,tag)
		if measure: a.cover.panel(frame,SHEET,dest,src,tag)
