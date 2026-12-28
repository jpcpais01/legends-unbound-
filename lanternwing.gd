extends "res://kin.gd"

# In the resting frame +X looks forward and +Y points to the right.
# All four wings sweep about their roots, with the hindwings and the
# pendants trailing the costal edge through each reversal.
const LIFT=52.
const AXLE=Vector3(0.,0.,LIFT)
const TRAIN=[Vector3(-19.,10.4,-3.04),Vector3(-17.,11.,-2.352),Vector3(-21.,16.,-3.42)]
var kind:=0
var hinges=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]

func _init(slot:int):
	super(VESPER+slot)
	kind=slot

func animate(heading:float,phase:float,bank:=.0,dive:=.0):
	look=(Vector2.from_angle(heading)/FLAT).normalized()
	var clock:=phase*TAU
	var t:=clock+.146*cos(clock)
	var stride:=sin(t)
	var sway:=.046*cos(clock+.71*kind)
	var thorax:=pitch(.061*stride,.216-.094*stride-.36*dive,bank+sway)
	place(0,AXLE,thorax)
	place(1,AXLE-thorax.x*3.,thorax*pitch(.062*cos(t-.65),.21+.171*sin(t-.76)))
	var head:=AXLE+thorax*Vector3(6.48,.0,1.43)
	var eyes:=thorax*pitch(-.63*bank,-.082*cos(t),-.38*bank)
	place(2,head,eyes)
	for j in 2:
		var s:=2.*j-1.
		place(3+j,head+eyes*Vector3(1.,1.61*s,2.4),eyes*pitch(s*.091*sin(t-1.21),.132*sin(t-.842)))
		for k in 2:
			var lead:float=t-.423*k+.072*s*bank
			var lift:=.245+.915*sin(lead)-dive*.091-.179*bank*s
			var sweep:=.244*cos(lead-.29)-.094-.204*k-.143*maxf(.0,sin(lead))-.196*dive
			var twist:=.172*cos(lead+.281)-.052
			var bone:=5+j+2*k
			var root:=AXLE+thorax*Vector3(1.46-3.18*k,s*1.61,1.17-1.75*k)
			hinges[bone-5]=root
			var hinge:=thorax*Basis(Z,-s*sweep)*Basis(X,s*lift)*Basis(Y,twist)
			place(bone,root,hinge)
			if k:
				var tail:Vector3=TRAIN[kind]
				tail.y*=s
				var pivot:=root+hinge*tail
				place(9+j,pivot,hinge*pitch(s*.24*sin(lead-1.06),-.091+.48*cos(lead-.68)))
	gleam=.67+.36*stride
	measure()

func present(canvas:Node2D,point:Vector2,size:float,tone:=Color.WHITE):
	if size<=.002:return
	canvas.draw_set_transform(point.round()+Vector2(0,LIFT*size),.0,Vector2.ONE*size)
	imprint(canvas,tone)
	canvas.draw_set_transform(Vector2.ZERO)

func shadow_at(canvas:Node2D,point:Vector2,height:float,alpha:float):
	var base:=point+Vector2(0,LIFT*scale)+Vector2(.48,1.31)*(height-LIFT*scale)
	cast_on(canvas,base.round(),alpha)
