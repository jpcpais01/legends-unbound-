extends Node2D
# All furniture is drawn in logical viewport pixels. Text stays live at the
# device resolution. Only the long middles of gilt borders ever stretch.
const PANELS=preload("res://art/panels.png")
const GOLD=Color("dfbd80")
const PEARL=Color("fff0d6")
const STEEL=Color("8c7d72")
const PALE=Color("c3bdce")
const SHADE=Color("0c0a18ed")
const TEAL=Color("75ead9")
const FONT=preload("res://fonts/barlowcondensed.ttf")
const TITLE=preload("res://fonts/cinzel.ttf")
const BOSS=["Corrupted Bramble-Terror","Weaver of Thorns","The Cinder Warden","Keeper of the Crossing","The Hollow King"]
const LABELS=["Starcut","Veil Step","Shard Fan","Sunburst","Crimson Flask"]
const KEYS=["J","Space","K","L","Q"]
var a
var dock=preload("res://hud.gd").new()
var mouse=Vector2(-1,-1)
var map_box=Rect2()
var pause_box=Rect2()
var dock_pos=Vector2.ZERO
var controls=[]
var sliders={}
var clock=.0
var age=.0
var frames={}
var key_focus=-1
var drag_field=""
var drag_id=-99
var last_panel=""
var last_touch=false

func _init():
	var regions=JSON.parse_string(FileAccess.get_file_as_string("res://art/panels.json"))
	for key in regions:
		var r=regions[key]
		frames[key]=Rect2(r[0],r[1],r[2],r[3])

func panel_changed():
	if drag_field!="":end_slide()
	age=.0
	controls.clear()
	sliders.clear()
	key_focus=-1

func size_of(s,size=19,font=FONT):
	return font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func label(p,s,size=19,c=PEARL,align=0,font=FONT,outline=4):
	if c.a<=0:return
	var w=size_of(s,size,font)
	p=(p-Vector2(w*(align+1)*.5,0)).round()
	if outline>0:draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,outline,Color(.027,.021,.058,.81*c.a))
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func centered(p,s,size=19,c=PEARL,align=0,font=FONT):
	# Text origins in Godot sit on the baseline. Ascenders in Cinzel and
	# Barlow have noticeably different cap heights.
	label(p+Vector2(0,size*(.36 if font==TITLE else .338)),s,size,c,align,font)

func gem(p,r,c):
	if r<.34 or c.a<=.001:return
	draw_colored_polygon(PackedVector2Array([p-Vector2(0,r),p+Vector2(r*.74,0),p+Vector2(0,r),p-Vector2(r*.74,0)]),c)

func glow(p,w,h,c,gain=.7):
	draw_texture_rect(a.SOFT,Rect2(p-Vector2(w,h)*.5,Vector2(w,h)),false,Color(c,c.a*gain))

func sprite(key,p,width=.0,c=Color.WHITE):
	var source=frames[key]
	var extent=source.size if width<=.0 else (source.size*(width/source.size.x)).round()
	draw_texture_rect_region(PANELS,Rect2((p-extent*.5).round(),extent),source,c)

func nine(key,box,border=36,tint=Color.WHITE):
	var source=frames[key]
	var both=Vector2.ONE*border
	var edge=both.min((box.size*.5).floor())
	var inside=box.size-edge*2
	var stretch=source.size-both*2
	var df=[Vector2.ZERO,edge,edge+inside]
	var dw=[edge,inside,edge]
	var sf=[Vector2.ZERO,both,both+stretch]
	var sw=[both,stretch,both]
	for i in 3:
		if dw[i].x<=0.:continue
		for j in 3:
			if dw[j].y<=0. or (i==1 and j==1 and key in ["edge","gilt"]):continue
			var rect=Rect2(box.position+Vector2(df[i].x,df[j].y),Vector2(dw[i].x,dw[j].y))
			var region=Rect2(source.position+Vector2(sf[i].x,sf[j].y),Vector2(sw[i].x,sw[j].y))
			draw_texture_rect_region(PANELS,rect,region,tint)

func plate(box,shade=SHADE,key="edge"):
	var b=box.grow(-4.)
	draw_rect(Rect2(b.position+Vector2(0,7),b.size),Color("040312ad"))
	draw_rect(b,shade)
	nine(key,box)

func active(box,index):
	return index==key_focus or (not last_touch and key_focus<0 and box.has_point(mouse))

func button(p,w,text,index,style="button",size=23):
	var b=Rect2(p-Vector2(w*.5,29),Vector2(w,58))
	controls.append([b,index])
	var on=active(b,index)
	if on:glow(p,w*1.35,91,TEAL,.11)
	nine("focus" if on else style,b,25)
	var tint=TEAL if on else PEARL if style=="button" else Color("ffdfa0")
	centered(p,text,size,tint)

func switch(p,w,text,index,enabled):
	var b=Rect2(p-Vector2(w*.5,26),Vector2(w,52))
	controls.append([b,index])
	var on=active(b,index)
	draw_rect(b,Color("28213c") if on else Color("100f1e"))
	draw_line(b.position+Vector2(0,b.size.y),b.end,Color("484252"))
	var icon_center=p+Vector2(w*.5-36,0)
	centered(p-Vector2(w*.5-16,0),text,22,PEARL,-1)
	var c=TEAL if enabled else Color("806e74")
	draw_line(icon_center-Vector2(11,0),icon_center+Vector2(11,0),c.darkened(.53),14.,true)
	for k in [-1,1]:draw_circle(icon_center+Vector2(11*k,0),7,c.darkened(.53),true,-1.,true)
	draw_circle(icon_center+Vector2(11 if enabled else -11,0),8.5,c,true,-1.,true)
	gem(icon_center+Vector2(11 if enabled else -11,0),4,Color("262338"))

func slide(p,w,text,index,what):
	var b=Rect2(p-Vector2(w*.5,27),Vector2(w,54))
	controls.append([b,index])
	var on=active(b,index) or drag_field==what
	var c=TEAL if on else GOLD
	var t=a.get(what)
	var u=(t-.82)/.40 if what=="pad_scale" else t
	var l=p-Vector2(w*.5-145,0)
	var r=p+Vector2(w*.5-72,0)
	var knob=l.lerp(r,u)
	sliders[index]=[what,l.x,r.x]
	draw_rect(b,Color("222236") if on else Color("10101e"))
	centered(p-Vector2(w*.5-16,0),text,22,PEARL,-1)
	centered(p+Vector2(w*.5-13,0),str(roundi(100.*t))+"%",20,c,1)
	draw_line(l,r,Color("51475c"),5.,true)
	draw_line(l,knob,c,4.,true)
	for j in 11:
		var dot=l.lerp(r,float(j)/10.)
		draw_line(dot+Vector2(0,6),dot+Vector2(0,9 if j%5==0 else 7),STEEL,1.)
	gem(knob,17.,Color("090718"))
	gem(knob,14.,c)
	gem(knob,9.,Color("362334"))
	gem(knob,5.,PEARL)

func scroll_setting(what,value):
	if what=="pad_scale":value=.82+.4*value
	var next=snappedf(value,.01)
	if is_equal_approx(a.get(what),next):return
	a.set(what,next)
	a.apply_audio()

func move_slide(x):
	for info in sliders.values():
		if info[0]==drag_field:
			scroll_setting(drag_field,clampf(inverse_lerp(info[1],info[2],x),0.,1.))
			return

func end_slide():
	if drag_field!="":a.save_settings()
	drag_field=""
	drag_id=-99

func timecode(seconds):
	var count=floori(seconds)
	return "%d:%02d"%[count/60,count%60]
