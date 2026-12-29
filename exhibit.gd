extends RefCounted

# A separate, freely tumbling view of the same steel used in battle.
# The centre is halfway between pommel and point in model coordinates.
const STUDIO=preload("res://studio.gd")
const BALANCE=[29.,31.,27.]
const DETAILS=[
	["Twin edges","Kite guard","Three stars"],
	["Fluted steel","Lily guard","Pearl petals"],
	["Hooked spine","Anchor guard","Storm glass"]
]
var lens
var chosen:=-1
var pose:=Basis.IDENTITY
var goal:=Basis.IDENTITY
var anchor:=Vector2.ZERO
var age:=.0
var automatic:=true
var reveal:=.0

func open(parent:Node,blade:int):
	if not lens:
		lens=STUDIO.new()
		lens.straight=true
		lens.resize(STUDIO.SALON,Vector2(230,220),3.49)
		lens.incline(Vector2(0.,1.))
		lens.material.set_shader_parameter("on_deck",false)
		parent.add_child(lens)
	lens.select(blade)
	chosen=blade
	age=.0
	automatic=true
	reveal=.0
	goal=opening(.0)
	pose=goal*Basis(Vector3.RIGHT,-.698)

static func opening(t:float)->Basis:
	# A brief unprompted roll presents both engravings and the
	# blade's profile. The first gesture takes permanent control.
	var phase=maxf(.0,t-.86)*.401
	var roll=(floorf(phase)+smoothstep(.0,.867,fmod(phase,1.)))*PI*.5
	var yaw=-.235+.229*sin(.813*t)
	var rise=-.678+.071*sin(t*.718)
	return Basis(Vector3.UP,rise)*Basis(Vector3.BACK,yaw)*Basis(Vector3.RIGHT,roll-PI*.5)

func grab(p:Vector2):
	anchor=p
	automatic=false
	goal=pose

func move(p:Vector2):
	var delta:=p-anchor
	anchor=p
	turn(delta.x*.015,-delta.y*.015)

func turn(yaw:float,tilt:float):
	if automatic:grab(anchor)
	goal=(Basis(Vector3.BACK,yaw)*Basis(Vector3.RIGHT,tilt)*goal).orthonormalized()

func flip():
	# Roll along the tang to see the marks on the reverse side.
	if automatic:grab(anchor)
	goal=(goal*Basis(Vector3.RIGHT,PI*.5)).orthonormalized()
	reveal=1.

func advance(dt:float,held:bool,calm:bool):
	var step:=minf(dt,.06)
	age+=step
	reveal=maxf(.0,reveal-step*2.7)
	if automatic:
		goal=opening(.0 if calm else age)
		if calm:pose=goal
	pose=pose.slerp(goal,1.-exp(-step*(57. if held else 16.))).orthonormalized()
	if pose.is_equal_approx(goal):pose=goal
	lens.joint(0,Transform3D(pose,-pose.x*BALANCE[chosen]))
	lens.expose(Vector2.RIGHT,.045+.29*reveal,fposmod(age*.53,1.97)-.42)

func paint(ui,at:Vector2,thread:Color,title:String):
	var origin:=(at+Vector2(0,-1)).round()
	var fade:=smoothstep(.0,.196,age)
	ui.glow(at,425.,406.,ui.SHADE,.95)
	ui.glow(origin,329.,296.,thread,.27*fade)
	var tang:Vector2=origin+Vector2(pose.x.x,-pose.x.z)*(10.-BALANCE[chosen])*lens.scale
	ui.glow(tang,129.,129.,thread,(.37+reveal*.52)*fade)
	ui.glow(at+Vector2(0,139),279.,48.,ui.SHADE,.92)
	var shape:Rect2=lens.crop
	# This lens looks straight down its Y axis. The gallery box is
	# fixed so that the weapon never grows as its point comes closer.
	var raw=lens.portrait()
	var tint=Color(1.09,1.07,1.16,fade)
	if lens.printed and lens.color_sheet:
		ui.draw_texture(lens.color_sheet,origin-lens.offset,tint)
	else:
		ui.draw_texture_rect_region(raw,Rect2(origin+shape.position-lens.offset,shape.size),shape,tint)
	ui.centered(at-Vector2(0,220),title,28,ui.PEARL,0,ui.TITLE)
	ui.glow(at+Vector2(0,220),593.,84.,ui.SHADE,.97)
	ui.glow(at+Vector2(0,219),520.,58.,ui.SHADE,.94)
	var detail=DETAILS[chosen]
	ui.centered(at+Vector2(0,220),"  ·  ".join(detail),19,ui.PEARL)
	var prompt="Drag to turn   ·   Tap to roll"
	if ui.a.controller.active:prompt="Right stick   Turn     Y   Roll     X   Moves"
	elif not ui.a.touch:prompt="Drag or use WASD   ·   Click to roll"
	ui.centered(at+Vector2(0,257),prompt,20,ui.GOLD)
