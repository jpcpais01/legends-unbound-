extends RefCounted

# Prop order only locates a door. The resident's permanent ID is also the
# save key, so changes to the room, name or artwork won't repeat a reward.
const COTTAGES = ["bea","orin","nell","sorrel","pippa","linn","fen","bryn"]
const MILLS = ["willa","per","hester","lark"]
const CHAPELS = ["tomas","rosa","clem","opal","sol","maris","arden"]
const INNS = ["della","moss"]

enum { COTTAGE, SHOP, MILL, CHAPEL }
enum { HOST, TRADER, MILLER, BROTHER, HERBALIST, KEEPER }
# Name, trade, interior, appearance, greeting and conversation.
const PEOPLE = {
	"finn":["Brother Finn","Starfall Priory",CHAPEL,BROTHER,
		"Warm your hands here. Would you take a letter to my brother Noll at the beacon?",
		"We both took vows. Mine keep me here. His keep a lamp burning over the water, even on the longest night."],
	"noll":["Noll","Beacon keeper",SHOP,KEEPER,
		"Come up out of the spray. I keep a few dry things aside for people who walk the coast.",
		"That golden swallow sleeps in the hood of my oilskin. I hang it up very gently these days."],
	"bea":["Bea","Draper",SHOP,HOST,
		"Morning! Mind the pins. I’ve been hemming cloaks since the first cart rolled onto Cider Green.",
		"See those blue flecks in the weave? My sister dyes the yarn with berries she picks up on Foxglove Hill."],
	"orin":["Orin","Orchard keeper",COTTAGE,KEEPER,
		"That sweet smell is the last of the windfalls. Hold the basket while I turn the press?",
		"We name every tree here. You’re drinking the juice of Agnes, Little Will and a good bit of the Duchess."],
	"nell":["Nell","Baker",COTTAGE,MILLER,
		"Here, a warm loaf for the road. Could you spare room for one more? Bryn at Reed Market loves the heel.",
		"The miller lends me her flour, I lend her my oven, and somehow we both come out ahead."],
	"sorrel":["Sorrel","Herbalist",SHOP,HERBALIST,
		"Sit anywhere except on the drying rack. I’ve just bottled this morning’s batch.",
		"Try Wildleaf before a long walk. It works a little at a time, like a patch of sun moving across a wall."],
	"pippa":["Pippa","Granary steward",COTTAGE,MILLER,
		"If you’ve a moment, I could use another pair of hands. The sparrows have found the oats again.",
		"We keep one small sack open for the birds. A bad bargain, perhaps, but you should hear them at dawn."],
	"linn":["Linn","Dyer",SHOP,HERBALIST,
		"Let me move these skeins for you. You can see the whole valley from this end of the bench.",
		"My sister Bea makes cloaks on Cider Green. If you see a thread of sky in one, I put it there."],
	"fen":["Fen","Shepherd",COTTAGE,HOST,
		"Hush a moment. We’ve a lamb asleep under the table. Do you know how to turn a spindle?",
		"Listen to the flock moving through the long grass. Each little bell has its own note."],
	"bryn":["Bryn","River trader",SHOP,TRADER,
		"Welcome to Reed Market. The ferry came in at noon, and I’ve only just unpacked.",
		"The boatmen tell me the river goes quiet when the abbey bell sounds. One day I’ll close up early and listen."],
	"ivo":["Brother Ivo","Chapel gardener",CHAPEL,BROTHER,
		"You’ve caught me shelling peas. There’s a bowl on the step if you’d like to join me.",
		"The sisters plant sweet peas around every gate. They say a good welcome begins before the door."],
	"ada":["Ada","Abbey gardener",CHAPEL,HERBALIST,
		"Stay for a little while. I’m tying bunches of river mint for the boats down at Monks’ Landing.",
		"At night, the water carries the scent of a hundred gardens. I can pick out mine with my eyes shut."],
	"della":["Della","Innkeeper",COTTAGE,HOST,
		"Leave your boots by the door. There’s a pot on the hob and a pile of onions that won’t peel themselves.",
		"That old table is a map. Every traveler carves a little mark beside the road that brought them here."],
	"moss":["Moss","Outfitter",SHOP,TRADER,
		"Pull up a stool. I’ve had a parcel from the meadow mills. There might be something in it for you.",
		"I used to walk these paths with a pack as tall as I am. These days the paths bring people to me."],
	"willa":["Willa","Miller",MILL,MILLER,
		"Cup your hands. Feel how the flour holds the warmth of the stones? We’ve enough for a dozen loaves.",
		"Each of the four mills grinds a different grain. I like to think you can taste the whole meadow in a loaf."],
	"per":["Per","Grain merchant",MILL,TRADER,
		"Mind the flour on the seats. My stock is under the counter, well clear of the dust.",
		"Four boats used to cross here. Then the river sank, and most days you can walk right through it."],
	"hester":["Hester","Seed keeper",MILL,HERBALIST,
		"I save the tallest stalk from every field. Help me sort the seeds for next year?",
		"I’ve still a little barley from my first harvest. Sometimes I plant a row just to see that shade of gold."],
	"lark":["Lark","Miller",MILL,MILLER,
		"Welcome, walker. I keep a little shop for the folk crossing Saffron Pass.",
		"On a clear morning the glass in Aurelis catches the sun. For a breath or two the city looks close enough to touch."],
	"tomas":["Tomas","Ferryman",CHAPEL,KEEPER,
		"I light a candle here each time a boat comes home. Would you join me?",
		"All the canals look alike at dusk. The trick is to follow the reflections of the towers."],
	"rosa":["Rosa","Perfumer",SHOP,HERBALIST,
		"I was just straining rose petals. Come closer if you’d like to see what else I’ve made.",
		"The scent of the orchard lasts longer in a little glass bottle than it does on the branch."],
	"clem":["Clem","Coppersmith",CHAPEL,TRADER,
		"The little lamps tarnish in this damp air. Here’s a clean cloth if you’d like to help.",
		"The old lamps have names scratched on their bases. Sometimes the same family tends one for a hundred years."],
	"opal":["Opal","Glazier",CHAPEL,HOST,
		"Watch your step. I dropped a tray of blue glass and now the floor looks like a patch of sky.",
		"I put a tiny gold bird in every window I make. Even the high ones where only the swifts can see it."],
	"sol":["Brother Sol","Scribe",CHAPEL,BROTHER,
		"I need a steady hand for the last page of this book. Would you press a little gold onto the border?",
		"The margins are for things I don’t want to forget. My mother’s laugh. The first pear of summer."],
	"maris":["Maris","Apothecary",SHOP,HERBALIST,
		"Are you bound for the Court of Rays? Help yourself to some water. It’s a long climb.",
		"Sunstride never made me any fonder of stairs. Still, I’m glad of it halfway up."],
	"arden":["Arden","Chandler",CHAPEL,HOST,
		"We’re making beeswax candles for the evening service. There’s room for one more at the bench.",
		"The wax comes all the way from Rillhaven. Sometimes you can still smell the apple blossom."],
	"abel":["Brother Abel","Sun Minster",CHAPEL,BROTHER,
		"Come in. We’re setting bowls of water on the steps for the birds. Would you fill the last one?",
		"The sun reaches every corner of this hall once a year. I move my chair to follow it."],
}

# Non-merchants offer a small job. Helping again is welcome but unpaid.
const FAVORS = {
	"finn":["Take letter","Thank you. Noll’s at the lighthouse on Beacon Hill. Give him my letter when you see him."],
	"orin":["Press cider","There! A whole jug of amber. Let’s leave a cup on the sill to catch the light."],
	"nell":["Carry loaf","I’ve wrapped it in a clean cloth. Look for Bryn’s shop at Reed Market, just before the Shrine of Springs."],
	"pippa":["Mend sacks","A tidy stitch. The oats will stay dry all winter, and there’s still a little left for the sparrows."],
	"fen":["Spin wool","That’s the trick. Keep a little twist in it. There’s a pair of warm socks in that ball already."],
	"ivo":["Shell peas","A full bowl already! I’ll put a handful aside for the soup and we’ll eat the rest fresh."],
	"ada":["Tie mint","Lovely. Rub a leaf between your fingers. You’ll smell the river all the way home."],
	"della":["Cook stew","Just right. Tear a heel off that loaf and dip it in while it’s hot."],
	"willa":["Sift flour","Look at us. White from head to toe, like two ghosts in a snowstorm."],
	"hester":["Sort seeds","There’s our spring, all tucked away in little paper boats."],
	"tomas":["Light wick","There’s one more light for the crossing. Look how it dances on the water."],
	"clem":["Polish","A fine shine. I can see the whole square in that little lamp."],
	"opal":["Sort glass","Keep that last sliver by the window. It’ll cast a blue fish on the wall at noon."],
	"sol":["Lay gold","Lift the paper slowly. See how the letters catch the light?"],
	"arden":["Dip wicks","One last dip and we’ll hang them up to cool. That’s a week of evenings on a single string."],
	"abel":["Fill bowl","Look there. One little swallow has already come down to drink."],
}

# A delivery can be picked up or completed on a return visit. No timers,
# quest slots or changes to the route through the chapter.
const DELIVERIES = {
	"noll":["finn","Give letter","A letter from Finn? That’s his little star on the seal. Thank you. Here, take this for the road.",2],
	"bryn":["nell","Give loaf","Still warm! I’d know Nell’s crust anywhere. Let me trade you a bottle for that heel.",4],
}

# Shop sign, two flasks (kind, price), one piece of equipment (slot, ID,
# base price). Each purchase grants one item or one further equipment rank.
const GOODS = {
	"noll":["The Beacon Store",[0,2],[3,3],[2,1,7]],
	"bea":["Blue Thread",[0,2],[1,3],[1,1,8]],
	"sorrel":["The Herb Garden",[1,2],[2,3],[4,1,8]],
	"linn":["Foxglove Dyes",[3,2],[4,4],[2,3,14]],
	"bryn":["Reed Market",[0,2],[2,3],[1,5,10]],
	"moss":["The Trail House",[1,3],[4,4],[3,2,14]],
	"per":["The Grain Exchange",[2,3],[0,2],[1,2,16]],
	"lark":["Saffron Mill",[3,2],[1,2],[3,3,21]],
	"rosa":["Rose Orchard",[1,2],[4,3],[2,2,16]],
	"maris":["Court Apothecary",[2,2],[4,3],[4,2,17]],
}

func house(area:int, prop:String, sequence:int) -> Dictionary:
	var id:String
	match prop.rstrip("0123456789_"):
		"priory": id = "finn" if area==4 else "ada"
		"beacon": id = "noll"
		"cider": id = COTTAGES[sequence] if area==5 else INNS[sequence]
		"mill": id = MILLS[sequence]
		"chapel": id = "ivo" if area==5 else CHAPELS[sequence]
		"minster": id = "abel"
		_: return {}
	var person = PEOPLE[id]
	return {"id":id,"name":person[0],"role":person[1],"room":person[2],"look":person[3],
		"shop":GOODS[id][0] if id in GOODS else ""}

enum { VISITED = 1, TALKED = 2, HELPED = 4, DELIVERED = 8 }
const Actor = preload("res://room_actor.gd")
var actor := Actor.new()
var resident := {}
var shopping := false
var focus := 0
var selection := 0
var story := false
var lines := PackedStringArray()
var feedback := ""

static func marked(a,id,flag):
	return (int(a.gear.visits.get(id,0)) & flag)!=0

func mark(a,flag):
	a.gear.visits[resident.id] = int(a.gear.visits.get(resident.id,0)) | flag
	a.gear.save()

static func has_delivery(a,id):
	return id in DELIVERIES and marked(a,DELIVERIES[id][0],HELPED) and not marked(a,id,DELIVERED)

func greeting(a):
	var id = resident.id
	if has_delivery(a,id):
		return "Is that my brother’s writing on the envelope?" if id=="noll" else "Now there’s a smell I’d know anywhere. Have you been to Nell’s?"
	if marked(a,id,HELPED):
		match id:
			"finn":
				if not marked(a,"noll",DELIVERED): return "You’ll find Noll at the beacon. Keep that letter dry if you can."
				return "Noll sent a reply on the morning boat. He’s well. I’ve read it three times already."
			"nell":
				if not marked(a,"bryn",DELIVERED): return "That loaf is for Bryn’s shop at Reed Market. Thank you for carrying it."
				return "Bryn sent the cloth back with a little bag of raisins. Just in time for the next batch."
		return "Good to see you again. There’s a place for you at my table whenever you’re passing."
	if marked(a,id,TALKED) and resident.shop!="":
		return "Welcome back. Sit for a spell, or have a look at what I’ve got for the road."
	return PEOPLE[id][4]

# Wrap once per conversation turn with the same font used on the canvas.
func say(a,text,note=""):
	actor.respond(Actor.SPEAK,clampf(text.length()*.041,1.5,5.))
	story = false
	feedback = note
	lines.clear()
	var line = ""
	for word in text.split(" "):
		var next = word if line.is_empty() else line+" "+word
		if a.font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>493:
			lines.append(line)
			line = word
		else: line = next
	lines.append(line)

func enter(a,home):
	resident = home
	actor.enter(home)
	shopping = false
	focus = 0
	selection = 0
	if not marked(a,home.id,VISITED): mark(a,VISITED)
	say(a,greeting(a))

func talk(a):
	var id = resident.id
	if has_delivery(a,id):
		var parcel = DELIVERIES[id]
		a.gear.potions[parcel[3]] += 1
		mark(a,DELIVERED | TALKED)
		say(a,parcel[2],"+1 "+a.potions.NAMES[parcel[3]])
		a.sound.ui("take1",1.,-9.)
	else:
		if not marked(a,id,TALKED): mark(a,TALKED)
		var tell = not story
		say(a,PEOPLE[id][5] if tell else greeting(a))
		story = tell
		a.sound.ui("select",.92,-11.)

func help_out(a):
	var id = resident.id
	var first = not marked(a,id,HELPED)
	if first:
		var pay = favor_pay(id)
		a.gear.coins += pay
		mark(a,HELPED)
		say(a,FAVORS[id][1],"+%d gold"%pay)
		a.sound.ui("take0",1.08,-10.)
	else:
		say(a,greeting(a) if id in ["finn","nell"] else FAVORS[id][1])
		a.sound.ui("select",1.12,-11.)

func favor_pay(id):
	return 3 if id in ["finn","nell"] else 2

func rest(a):
	var amount = a.gear.max_hp()-a.hp
	a.hp = a.gear.max_hp()
	var pause = [
		"You share a pot of tea. By the time the last cup is empty, the ache has left your feet.",
		"You settle in for a quiet moment. Behind the counter, someone hums a tune you almost remember.",
		"The low rumble of the millstones lulls you to sleep. You wake to the smell of warm bread.",
		"You sit in a pool of colored light. When you open your eyes, it has moved a little way across the floor."]
	say(a,pause[resident.room],"+%d HP"%amount if amount>0 else "Fully rested")
	a.sound.ui("shrine",.89,-14.)

func price(a,item):
	if item.size()==2: return item[1]
	return item[2]+3*a.gear.ranks[item[0]][item[1]]

func at_limit(a,item):
	if item.size()==2: return false
	var rank = a.gear.ranks[item[0]][item[1]]
	return (item[0]==3 and rank>=10) or (item[0]==4 and rank>=15)

func purchase(a):
	var item = GOODS[resident.id][selection+1]
	var cost = price(a,item)
	if at_limit(a,item) or a.gear.coins<cost:
		feedback = "Already at full strength" if at_limit(a,item) else "You need %d more gold."%(cost-a.gear.coins)
		actor.respond(Actor.DECLINE)
		a.sound.ui("locked",1.08,-12.)
		return
	actor.respond(Actor.ACCEPT)
	a.gear.coins -= cost
	if item.size()==2:
		a.gear.potions[item[0]] += 1
		feedback = "+1 "+a.potions.NAMES[item[0]]+" in your supplies"
	else:
		var s = item[0]
		var i = item[1]
		var before = a.gear.max_hp()
		a.gear.ranks[s][i] += 1
		a.hp += a.gear.max_hp()-before
		a.unread = true
		a.last_pickup = Vector2i(s,i)
		feedback = "%s  ·  Rank %d  ·  In your bag"%[a.gear.item_name(s,i),a.gear.ranks[s][i]]
	# Record both sides together. A purchase never changes the loadout.
	a.gear.save()
	a.sound.ui("take2",1.07,-8.)
	focus = selection

# Dialogue has two rows of two. At a shop the top row becomes the three
# display slots. Browsing one never spends money, even on a double tap.
func box(index):
	if shopping:
		if index<3: return Rect2(68+278*index,370,268,67)
		return Rect2(588+157*(index-3),454,147,51)
	return Rect2(588+157*(index%2),394+61*int(index/2.),147,51)

func back():
	if not shopping: return true
	actor.respond(Actor.LISTEN)
	shopping = false
	focus = 1
	feedback = ""
	return false

func activate(a,index):
	focus = index
	if shopping:
		if index<3:
			selection = index
			actor.respond(Actor.BROWSE)
			feedback = ""
			a.sound.ui("select",1.+index*.08,-11.)
		elif index==3: purchase(a)
		else:
			back()
			a.sound.ui("close",1.14,-10.)
	else:
		match index:
			0: talk(a)
			1:
				if resident.shop.is_empty(): help_out(a)
				else:
					shopping = true
					actor.respond(Actor.SHOW)
					focus = selection
					feedback = ""
					a.sound.ui("open",1.15,-9.)
			2: rest(a)
			3: return true
	a.queue_redraw()
	return false

func tap(a,p:Vector2):
	for i in (5 if shopping else 4):
		if box(i).has_point(p): return activate(a,i)
	return false

func key(a,code:int):
	if code in [KEY_ESCAPE,KEY_BACKSPACE]: return back()
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:
		if shopping and focus<3:
			selection = focus
			actor.respond(Actor.BROWSE)
			focus = 3
			feedback = ""
		else: return activate(a,focus)
	elif code==KEY_TAB:
		focus = (focus+1)%(5 if shopping else 4)
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
		if shopping and focus<3:
			focus = posmod(focus+(-1 if code in [KEY_LEFT,KEY_A] else 1),3)
		elif shopping: focus = 7-focus
		else: focus ^= 1
	elif code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
		if shopping: focus = selection if focus>=3 else 3
		else: focus ^= 2
	else: return false
	if shopping and focus<3:
		if selection!=focus: actor.respond(Actor.BROWSE)
		selection = focus
		feedback = ""
	a.queue_redraw()
	return false

const GILT = Color("edbd7b")
const PALE = Color("ffe6af")
const FADED = Color("c9bbc0")
const RUBY = Color("ff9783")
const BRONZE = Color("906246")
const LOAM = Color("301c1d")
const DUSK = Color("181522")
const PAPER = Color("fff3dc")

# Gilded rim and the eight-point rose repeated in the rug and mantel.
func frame(a,rect):
	a.draw_rect(rect.grow(5),Color("0c0715ab"))
	a.draw_rect(rect,DUSK)
	a.draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
		rect.end,Vector2(rect.position.x,rect.end.y)]),
		PackedColorArray([Color("612f3f7d"),Color("31212e33"),Color("22152300"),Color("25162800")]))
	a.draw_rect(rect.grow(-5),Color("724a405f"),false,1.)
	a.pause_menu.frame_rim(a,rect)
	for x in [rect.position.x,rect.end.x]:
		var p = Vector2(x,rect.get_center().y)
		a.diamond(p,7,GILT)
		a.diamond(p,5,LOAM)
		a.diamond(p,2,PALE)

func rose(a,p):
	a.draw_circle(p,15.,LOAM)
	a.ring(p,14.,BRONZE)
	for i in 8:
		var d = Vector2.from_angle(PI*.25*i)
		var short = d.orthogonal()*2.2
		var point = p+d*(10 if i%2 else 16)
		a.draw_colored_polygon(PackedVector2Array([p-short,point,p+short]),GILT if i%2 else PALE)
	a.diamond(p,6.,LOAM)
	a.diamond(p,4.,GILT)
	a.diamond(p,2.,PAPER)

func purse(a,p):
	a.strand.coin(a,p,9.)
	a.pause_menu.left(a,p.x+16,p.y,"%d gold"%a.gear.coins,16,PALE,false,117)

func glyph(a,p,kind,c):
	var ui = a.pause_menu
	match kind:
		"Talk":
			ui.stroke(a,p,[-10,-7,10,-7,10,5,-2,5,-7,10,-7,5,-10,5,-10,-7],c)
			for i in [-5,0,5]: a.draw_circle(p+Vector2(i,-1),1.25,c)
		"Letter":
			ui.stroke(a,p,[-10,-7,10,-7,10,7,-10,7,-10,-7,0,1,10,-7],c)
			a.diamond(p+Vector2.DOWN,2.7,c)
		"Rest":
			ui.stroke(a,p,[-10,-3,6,-3,5,4,2,7,-6,7,-9,4,-10,-3],c)
			ui.stroke(a,p,[6,-2,10,-2,10,2,6,4],c)
			for x in [-5,0]: ui.stroke(a,p,[x,-6,x+1,-9],c)
		"Leave","Back":
			ui.stroke(a,p,[-8,8,-8,-8,2,-8,2,-5],c)
			ui.stroke(a,p,[-2,1,10,1,6,-3],c)
			ui.stroke(a,p,[10,1,6,5],c)
			ui.stroke(a,p,[-8,8,2,8],c)
		"Help":
			ui.stroke(a,p,[-7,9,5,-6],c)
			ui.stroke(a,p,[-4,4,-7,-5,-3,-1,-4,4,3,1,8,2,-4,4],c)
			a.diamond(p+Vector2(5,-6),4,c)
		_: ui.icon(a,p,"Gear",c)

func button(a,index,title,kind,available=true):
	var rect = box(index)
	var hot = focus==index
	var lit = hot and available
	var rim = PALE if hot else Color("8c6e63")
	var ink = LOAM if lit else (PAPER if available else FADED)
	a.draw_rect(rect,Color("e9b574") if lit else Color("302736"))
	a.draw_rect(rect,rim,false,1.)
	if hot: a.draw_rect(rect.grow(-4),Color("a06a3f") if lit else BRONZE,false,1.)
	if lit: a.draw_rect(Rect2(rect.position+Vector2(5,5),Vector2(rect.size.x-10,20)),Color("fff1b534"))
	var font = a.TITLE
	var size = 17
	while size>13 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>100: size -= 1
	var width = font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var p = rect.get_center()
	glyph(a,p-Vector2(width*.5+5,0),kind,LOAM if lit else GILT)
	var at = (p+Vector2(15-width*.5,(font.get_ascent(size)-font.get_descent(size))*.5)).round()
	a.draw_string(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink)

func dialogue(a):
	frame(a,Rect2(48,374,864,150))
	var ui = a.pause_menu
	rose(a,Vector2(84,401))
	ui.left(a,110,401,resident.name,23,PALE,true)
	var end = 126+a.TITLE.get_string_size(resident.name,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
	a.diamond(Vector2(end,401),3,GILT)
	ui.left(a,end+14,401,resident.role,16,FADED)
	for i in lines.size(): ui.left(a,70,430+i*22,lines[i],18,PAPER,false,494)
	a.draw_line(Vector2(70,490),Vector2(562,490),Color("654543"))
	a.diamond(Vector2(78,505),7,Color("bc4551"))
	a.diamond(Vector2(78,503),4,RUBY)
	ui.left(a,92,504,"%d / %d HP"%[a.hp,a.gear.max_hp()],15,PAPER,false,117)
	purse(a,Vector2(231,504))
	var id = resident.id
	var note = feedback
	if note=="" and id in FAVORS:
		if not marked(a,id,HELPED): note = "Favor  ·  +%d gold"%favor_pay(id)
		elif id=="finn" and has_delivery(a,"noll"): note = "Letter for Noll"
		elif id=="nell" and has_delivery(a,"bryn"): note = "Loaf for Bryn"
		else: note = "Favor complete"
	if note!="": ui.left(a,380,504,note,16,ui.JADE,false,182)
	if has_delivery(a,id): button(a,0,DELIVERIES[id][1],"Letter" if id=="noll" else "Help")
	else: button(a,0,"Talk","Talk")
	if resident.shop!="": button(a,1,"Shop","Shop")
	elif id in ["finn","nell"] and marked(a,id,HELPED):
		button(a,1,"About Noll" if id=="finn" else "About Bryn","Letter" if id=="finn" else "Help")
	else: button(a,1,FAVORS[id][0],"Letter" if id=="finn" else "Help")
	button(a,2,"Rest","Rest")
	button(a,3,"Leave","Leave")

func stock(a,index,item):
	var rect = box(index)
	var active = selection==index
	var point = rect.position
	var icon = point+Vector2(35,34)
	var tint:Color
	var title:String
	var info:String
	var flask = item.size()==2
	if flask:
		tint = a.potions.TINT[item[0]]
		title = a.potions.NAMES[item[0]]
		info = "%d owned"%a.gear.potions[item[0]]
	else:
		var s = item[0]
		var i = item[1]
		tint = a.Gear.COLORS[a.Gear.TIERS[s][i]]
		title = a.gear.item_name(s,i)
		var rank = a.gear.ranks[s][i]
		info = "Rank %d"%rank if rank else "New"
	a.draw_rect(rect,Color("483035") if active else Color("262433"))
	a.draw_rect(rect,GILT if active else Color("554450"),false,1.)
	if focus==index: a.draw_rect(rect.grow(-4),BRONZE,false,1.)
	a.draw_circle(icon,25,DUSK)
	a.ring(icon,25,Color(tint,.45))
	a.halo(icon,tint,23,.21)
	if flask: a.potions.hud.icon(a,icon,item[0],42)
	else: a.gear_icon(icon,item[0],item[1],1.)
	a.pause_menu.left(a,point.x+70,point.y+21,title,17,PAPER,false,183)
	a.strand.coin(a,point+Vector2(78,46),9.)
	var cost = price(a,item)
	var capped = at_limit(a,item)
	a.pause_menu.left(a,point.x+94,point.y+46,"Max" if capped else str(cost),16,
		PALE if capped or cost<=a.gear.coins else RUBY,false,55)
	a.pause_menu.left(a,point.x+155,point.y+46,info,15,FADED,false,101)

func market(a):
	frame(a,Rect2(48,316,864,208))
	rose(a,Vector2(84,343))
	var ui = a.pause_menu
	ui.left(a,110,343,resident.shop,23,PALE,true)
	purse(a,Vector2(766,343))
	var shelf = GOODS[resident.id]
	for i in 3: stock(a,i,shelf[i+1])
	var item = shelf[selection+1]
	var cost = price(a,item)
	var capped = at_limit(a,item)
	var desc:String
	var detail:String
	if item.size()==2:
		desc = a.potions.EFFECTS[item[0]]
		detail = "One bottle  ·  Goes into your potion supply"
	else:
		var s = item[0]
		var i = item[1]
		var rank = a.gear.ranks[s][i]
		var tier = a.Gear.TIERS[s][i]
		desc = "%s %s  ·  %s"%[a.Gear.RARITY[tier],a.Gear.SLOTS[s],a.gear.stats(s,i)]
		if s==2: desc += "  ·  "+a.Gear.SUPERS[i]
		detail = "Rank 1  ·  Open your bag to equip"
		if rank: detail = "Upgrade to rank %d"%(rank+1)
		if capped: detail = "Already at full strength"
	ui.left(a,70,467,desc,17,PAPER,false,494)
	ui.left(a,70,492,feedback if feedback!="" else detail,16,ui.JADE if feedback!="" else FADED,false,494)
	button(a,3,"Max" if capped else "Buy  ·  %d"%cost,"Buy",not capped and cost<=a.gear.coins)
	button(a,4,"Back","Back")

func draw(a):
	if shopping: market(a)
	else: dialogue(a)
