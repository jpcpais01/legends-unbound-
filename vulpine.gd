extends "res://kin.gd"

# Lumen. Joint space is forward, towards the fox's right, up. Keep the
# meeting spot, the bell, all four soles and the light on the brush in
# that same space until the camera is chosen.
const RINGS=19
const CHEEK=Vector3(1.,.0,9.)
var tip:=Vector3.ZERO
var charm:=Vector3.ZERO
var brow:=Vector3.ZERO
var nose:=Vector3.ZERO
var paws:=PackedVector3Array()
var brush:=PackedVector3Array()
var spine:=PackedVector3Array()
var arc:=PackedFloat32Array()
var phase:=.0
var breathe:=.0
var sit:=.0
var doze:=.0
var sniff:=.0
var nuzzle:=.0
var stride:=.0
var run:=.0
var hip:=Vector3.ZERO
var shoulder:=Vector3.ZERO

static func flick(u:float,a:float,b:float,c:float)->float:
	return smoothstep(a,b,u)*(1.-smoothstep(b,c,u))

static func along(tangent:Vector3)->Basis:
	var x=tangent.normalized()
	var y=Z.cross(x).normalized()
	if y==Vector3.ZERO:y=Vector3(0,1,0)
	return Basis(x,y,x.cross(y))

func animate(clip:String,u:float,heading:float,speed:float):
	if brush.is_empty():
		brush.resize(RINGS)
		spine.resize(RINGS)
		arc.resize(RINGS)
		paws.resize(4)
	look=Vector2.from_angle(heading)
	phase=u*TAU
	sit=smoothstep(.0,1.,u) if clip=="sit" else float(clip in ["listen","nuzzle","nest","sleep","curled"])
	nuzzle=sin(u*PI)*sin(u*PI) if clip=="nuzzle" else .0
	doze=smoothstep(.0,1.,u) if clip=="nest" else float(clip=="sleep")
	sniff=sin(PI*u)*sin(PI*u) if clip=="sniff" else .0
	breathe=.59*sin(phase) if clip in ["idle","listen","sleep","curled"] else .0
	stride=smoothstep(1.,54.,speed) if clip=="bound" or clip=="trot" else .0
	run=smoothstep(147.,224.,speed)*stride
	var blink:=.0
	var twitch:=.0
	var turn:=.0
	var roll:=.0
	if clip=="idle" or clip=="listen":
		twitch=.76*flick(u,.19,.28,.36)+flick(u,.74,.81,.9)
		blink=flick(u,.354,.417,.499)
		turn=.26*sin(phase)*sin(phase+.7)*sin(phase*.5)
		roll=.11*flick(u,.1,.28,.58)
	elif clip=="sniff":
		turn=.34*sin(phase)*sniff
		blink=.79*sniff
	elif clip=="sleep" or clip=="nest":
		roll=.41*doze
		turn=.24*doze
		blink=doze
		if clip=="sleep":twitch=flick(u,.09,.19,.26)
	elif clip=="curled":
		# A drowsy glance at the passing lights above the cushion.
		var wake=flick(u,.219,.46,.745)
		doze=1.-.19*wake
		blink=1.-wake+flick(u,.512,.539,.562)
		twitch=flick(u,.273,.307,.36)+flick(u,.73,.756,.822)
		turn=.59-.27*wake+.077*sin(phase)
		roll=.35-.17*wake
	elif clip=="nuzzle":
		blink=smoothstep(.0,.294,nuzzle)
		turn=sin(phase)*.14
		roll=.26*nuzzle
	var rise:=stride*lerpf(1.27*cos(2.*phase+.49),3.3*cos(2.*phase-.7)+.63,run)
	var dip:=stride*lerpf(1.1*sin(phase-.83),3.9*sin(phase-1.42),run)
	shoulder=Vector3(11.-5.*sit+7.*doze,.0,24.+breathe+rise+dip+2.*sit-9.*sniff-16.*doze)
	hip=Vector3(-12.+4.*sit,.0,25.+.39*breathe+rise-dip-15.*sit-2.*doze)
	var head_at:=shoulder+Vector3(8.-2.*sit+6.*sniff+2.*doze,.0,
		8.5+3.1*sit+.5*breathe-2.*nuzzle-10.*sniff-10.83*doze+rise*.14-.87*(stride+run)+.34*sin(phase)*nuzzle)
	var back:=along(shoulder-hip)
	back.x*=shoulder.distance_to(hip)/23.
	place(0,hip,back)
	place(1,shoulder)
	place(2,hip)
	var ruff:=shoulder.lerp(head_at,.51)
	var neck:=pitch(turn*.5,-.156-.369*sniff-.126*doze,.43*roll)
	place(3,ruff,neck)
	# Tilt the muzzle into the palm, about the space between the ears.
	var brow_axis:=pitch(turn,.0,roll)
	var face:=brow_axis*pitch(.0,.174*nuzzle-.087*sniff)
	brow=head_at+brow_axis*CHEEK
	head_at=brow-face*CHEEK
	nose=head_at+face*Vector3(13.9,.0,-1.7)
	place(4,head_at,face)
	for i in 2:
		var s:=1.-2.*i
		var curl:=1.76*twitch*(1. if i else .27)+3.1*doze
		var ear:=Vector3(-1.35,5.86*s,5.1)
		var lean:=.088*curl+.092*(stride+run)+.24*nuzzle
		place(5+i,head_at+face*ear,face*pitch(.391*s+.117*s*twitch,-lean,(-.069*curl-.26*nuzzle)*s))
		var eye:=Vector3(5.49,6.69*s,2.13-.96*blink)
		var axis:=face*pitch(s*.837,.183,-s*.174)
		axis.z*=1.-.94*blink
		place(7+i,head_at+face*eye,axis)
	var bob:=.174*sin(phase-.47)*stride+.09*turn
	var weight:=pitch(turn*.38,bob,.187*sin(phase+.38)*stride)
	charm=ruff+neck*Vector3(9.7,.0,-2.14)-weight.z*4.86
	charm.z=maxf(charm.z,3.01)
	place(9,charm,weight)
	for k in 4:foot(k,u)
	curl_tail(clip,u)
	gleam=fposmod(u,1.)
	measure()

# The toe stays planted while the knee carries the flank forward.
# Heel lift and hind-leg collection change as the trot opens into a bound.
func foot(k:int,u:float):
	var front:=k<2
	var s:=1.-2.*(k%2)
	var root:=(shoulder if front else hip)+Vector3(.0,s*5.45,.0)
	var reach:=.0
	var lift:=.0
	if stride>.0:
		var bias:=lerpf(.5,.126,run) if s<0. else .0
		if not front:bias+=lerpf(.5,.615,run)
		var t:=fposmod(u+bias,1.)
		var stance:=lerpf(.505,.329,run)
		var distance:=lerpf(55.,94.,run)
		if t<stance:reach=(.5*stance-t)*distance
		else:
			var q:=(t-stance)/(1.-stance)
			reach=distance*stance*(smoothstep(.0,1.,q)-.5)-sin(q*TAU)*lerpf(3.1,5.2,run)
			lift=lerpf(8.3,13.,run)*pow(maxf(.0,sin(q*PI)),1.37)
		reach*=stride
		lift*=stride
	var lane:=s*(5.3 if front else 6.4)
	var open:=(1.-stride)*3.75*(1.-sit*.42)
	var foot_x:=reach+(14.3-s*open if front else -12.+s*open)
	foot_x+=(-3.7 if front else 10.)*sit+(7.84 if front else -1.6)*doze+(6. if front else -2.)*sniff
	var y:=lane*(1.043+.21*sniff+(.31*sit if not front else .0))
	var sole:=Vector3(foot_x,y,lift)
	paws[k]=sole
	var wrist:Vector3
	var heel:Vector3
	if front:
		wrist=Vector3(lerpf(foot_x,root.x,.72)+lift*.076-3.1,y,root.z*.65+lift*.28-1.)
		heel=Vector3(lerpf(foot_x,root.x,.24)+lift*.361,y,7.9+lift-root.z*.04)
		wrist=wrist.lerp(Vector3(4.,y,5.61),doze)
		heel=heel.lerp(Vector3(14.,y,3.76),doze)
	else:
		wrist=Vector3(root.x+5.1+reach*.46+lift*.28,y,root.z*.57+lift*.51)
		heel=Vector3(foot_x-4.9+maxf(.0,-reach)*.4-5.3*sit-1.7*run,y,9.3+lift*.91-4.9*sit)
	var joint:=10+4*k
	var toe:=pitch(.047*s,.0,.0)
	# Keep the hinge's lateral axis even when a hind leg folds flat.
	link(joint,root,wrist,10.)
	link(joint+1,wrist,heel,10.)
	link(joint+2,heel,sole+Vector3(.0,.0,1.3),7.)
	place(joint+3,sole,toe)

func link(k:int,start:Vector3,end:Vector3,span_length:float):
	var up=start-end
	if up.length_squared()<.001:up=Z*.032
	var forward=Vector3(up.z,.0,-up.x).normalized()
	place(k,end,Basis(forward,up.cross(forward).normalized(),up/span_length))

func curl_tail(clip:String,u:float):
	for j in RINGS:
		var q:=j/18.
		var wave:=phase-q*2.7
		var gather:=sit*smoothstep(.0,1.,u*1.52-.5*q) if clip=="sit" else sit
		var angle:=-q*(3.52+.42*doze)
		var scroll:=Vector3(sin(angle)*16.,(1.-cos(angle))*10.83,
			2.8+3.5*sin(q*PI)+3.6*flick(q,.68,1.,1.16))
		var wag:=4.+5.7*sin(wave+.37)
		var spread:=lerpf(16.+4.*sin(wave),5.+4.4*cos(wave),stride)
		var height:=hip.z-10.22*sin(PI*q)-.76*q+9.5*q*q*q*q+4.8*sin(wave-.5)*q+breathe*q
		height+=run*q*(6.+8.*sin(phase-q*3.))+(stride-run)*q*4.+q*6.*sniff
		spread*=1.-.55*run
		var path:=Vector3(-q*(42.+1.1*cos(wave)),(spread+wag)*pow(q,1.8),height).lerp(scroll,gather)
		path.z+=gather*(1.-q)*(1.-q)*(hip.z-2.8)+6.*nuzzle*pow(q,5.)+sit*(.83*breathe+2.6*sin(wave))*pow(q,5.)
		path.z=maxf(path.z,4.24+4.4*sin(PI*q))
		path.y+=gather*(doze*1.35+1.4*breathe)*q+gather*(1.-gather)*31.*q*q
		spine[j]=path+Vector3(hip.x,0,0)
		if j>0:arc[j]=arc[j-1]+spine[j].distance_to(spine[j-1])
	# Distribute the fur by distance, keeping the articulated spine the
	# same length as the brush swings from a tight curl into a gallop.
	var mark=spine[0]
	brush[0]=mark
	var k:=1
	for j in range(1,RINGS):
		var length_here:=arc[RINGS-1]*(j/18.)
		while k<RINGS-1 and arc[k]<length_here:k+=1
		var point:=spine[k-1].lerp(spine[k],inverse_lerp(arc[k-1],arc[k],length_here))
		var direction:=(point-mark).normalized()
		var floor_z:=4.24+4.4*sin(PI*j/18.)
		var rise:=(floor_z-brush[j-1].z)/2.78
		if direction.z<rise:
			var across:=Vector2(direction.x,direction.y).normalized()*sqrt(1.-rise*rise)
			direction=Vector3(across.x,across.y,rise)
		brush[j]=brush[j-1]+2.78*direction
		mark=point
	tip=brush[RINGS-1]
	var normal:=Z
	for j in RINGS:
		var tangent:=(brush[mini(RINGS-1,j+1)]-brush[maxi(0,j-1)]).normalized()
		var lateral:=normal.cross(tangent).normalized()
		normal=tangent.cross(lateral)
		place(j+26,brush[j]-tangent*(j*2.7),Basis(tangent,lateral,normal))
