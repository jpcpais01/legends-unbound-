extends Node2D
# One monochrome mask per sampled heading and clip. Interpolation holds
# the opacity of the overlap steady, including a wing crossing its own body.
const CASTS=preload("res://art/casts.png")
const CASTER=preload("res://anatomy.gd")
var clips:PackedInt32Array
var spans:PackedInt32Array
var stride:int
var contact_marks:PackedFloat32Array
var rest_marks:PackedFloat32Array
var variant_offset:Dictionary={}
var areas:Array[Rect2]=[]
var offsets:Array[Rect2]=[]
var game

func _init():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var info=JSON.parse_string(FileAccess.get_file_as_string("res://art/casts.json"))
	for entry in info.regions:
		var size=Vector2(entry[2],entry[3])
		areas.append(Rect2(Vector2(entry[0],entry[1]),size))
		offsets.append(Rect2(Vector2(entry[4],entry[5]),size*info.ratio))
	clips=PackedInt32Array(info.steps)
	spans=PackedInt32Array([0,clips[0],clips[0]+clips[1]])
	spans.append(spans[2]+clips[2])
	stride=spans[3]+clips[3]
	rest_marks=PackedFloat32Array(info.rests)
	contact_marks=PackedFloat32Array(info.marks)
	for i in info.extras.size():
		var pair=info.extras[i]
		var code=int(pair[0])*8+int(pair[1])
		variant_offset[code]=int(info.forms)*16*stride+i*16*clips[2]-spans[2]

func sample(p:Vector2,key:int,amount:float):
	if amount<.024:return
	var target=offsets[key]
	target.position+=p
	var opacity=1.-pow(.48,amount)
	draw_texture_rect_region(CASTS,target,areas[key],Color(1.,1.,1.,opacity))

func blend(p:Vector2,index:int,clip:int,clock:float,weight:float):
	if weight<.018:return
	var n=clips[clip]
	var phase=fposmod(clock,1.)*n
	var a=floori(phase)
	var u=phase-a
	if clip==2:
		a=clampi(contact_marks.bsearch(clock)-1,0,n-2)
		u=clampf(inverse_lerp(contact_marks[a],contact_marks[a+1],clock),0.,1.)
	var key=index+spans[clip]
	sample(p,key+a,(1.-u)*weight)
	sample(p,key+(a+1)%n,u*weight)

func branch(form:int,facing:int,pattern:int)->int:
	var index=form*8+(1 if form==6 and pattern==3 else pattern)
	if variant_offset.has(index):
		return variant_offset[index]+facing*clips[2]
	return (form*16+facing)*stride

func courier():
	# One unified body and sword mask. Feet use their projected position
	# on the paving, including the heel roll on the return cut.
	var key:int=game.hero_key()
	var frame:PackedInt32Array=game.painter.frames[key]
	var size:=Vector2(frame[12],frame[13])
	var source:=Rect2(Vector2(frame[10],frame[11]),size)
	var target:=Rect2(game.hero.round()+Vector2(frame[14],frame[15]),size*3.)
	draw_texture_rect_region(game.painter.shadow[key/game.painter.STRIDE],target,source,Color(1.,1.,1.,.55))

func outline(m,weight:float):
	if weight<.018:return
	var form=m.kind if m.kind<=1 else (m.room+2 if m.kind==2 else m.kind+4)
	var facing=CASTER.facing(m.dir)
	var base=(form*16+facing)*stride
	var pos=(m.p+Vector2(.48,.31)*m.get("aloft",.0)).round()
	if m.has("fallen"):
		# Begin with the exact shadow which was already on the ground.
		# Transfer its weight to the two contact poses as the knees fold.
		var old=smoothstep(.04,rest_marks[0],m.fallen)
		var lower=smoothstep(rest_marks[0],rest_marks[1],m.fallen)
		var first=base+spans[3]
		sample(pos,first,weight*old*(1.-lower))
		sample(pos,first+1,weight*lower)
		weight*=1.-old
		if weight<.018:return
	if m.phase>=.0:
		blend(pos,branch(form,facing,m.pattern),2,m.phase,weight)
	else:
		var move=smoothstep(.03,.93,m.get("motion",m.speed))
		blend(pos,base,0,(game.time+m.seed)*2.83/TAU,(1.-move)*weight)
		blend(pos,base,1,m.get("stride",.0),move*weight)

func _draw():
	if game==null:return
	if game.threshold.age<.0:courier()
	var view=Rect2(game.focus-game.center,game.bounds).grow(246.)
	game.storm.shadow(self,view)
	game.lumen.shadow(self,view)
	for f in game.effects:
		if f.type=="fall" and view.has_point(f.p):outline(f.m,game.aftermath.opacity(f))
	for m in game.enemies:
		if m.room==game.WRECK or m.hp<=0. or not view.has_point(m.p):continue
		outline(m,1.)
