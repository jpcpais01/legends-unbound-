extends "res://kin.gd"

# A floating hem with eighteen gold darts. Two hair ribbons are woven
# over each of the five articulated spans on either side of the crown.
const TIP=Vector3(9.16,-2.92,1.927)
var finger:=Vector3.ZERO
var belt:=Vector3.ZERO
var head_at:=Vector3.ZERO
var face:=Basis.IDENTITY
var chest:=Basis.IDENTITY
var phase:=.0
var cue:=.0
var drift:=.0

func animate(dir:Vector2,time:float,lift:float,speed:float):
	look=(dir/FLAT).normalized()
	if look==Vector2.ZERO:look=Vector2.RIGHT
	phase=time*2.466
	cue=smoothstep(.0,1.,lift)
	drift=clampf(speed,.0,1.)
	gleam=fposmod(time*.479,2.38)-.71
	flash=.391*cue
	var wave=sin(phase)
	belt=Vector3(-1.27*drift,.559*sin(phase-.61),54.1+2.3*wave+1.4*cue)
	place(0,belt,pitch(.076*wave,.012*cue,.039*wave))
	chest=pitch(-.19*cue+.059*sin(phase-.419),-.032*drift+.063*cue+.02*wave,-.07*cue)
	place(1,belt,chest)
	head_at=belt+chest*Vector3(1.+.61*sin(phase-.3),.0,33.+1.2*cue)
	face=pitch(.067*sin(phase-.29),.159+.114*cue+.083*sin(phase-.78),.1*wave+.061*cue)
	place(2,head_at,face)
	var u=fposmod(phase/TAU,1.)
	var wink=smoothstep(.611,.663,u)*(1.-smoothstep(.698,.756,u))
	for k in 2:
		var s=1.-k*2.
		var eye=face*pitch(.421*s,.061,-.078*s)
		eye.z*=1.-.94*wink
		place(3+k,head_at+face*Vector3(9.767,4.212*s,2.114-.937*wink),eye)
		place(6+k,head_at+face*Vector3(-.72,10.77*s,3.8),
			pitch(.126*wave,-.16*drift+.114*sin(phase-1.6),.152*wave+.11*s))
		hand(k)
		veil(k)
	for j in 18:
		var a=j*TAU/18.
		var out=Vector3(cos(a),sin(a),.0)
		var turn=Vector3(-out.y,out.x,.0)
		var flare=.981+.276*sin(phase-1.287+2.*a)+.137*sin(3.*a-.61)
		var deep=.913+.017*cos(a*3.1)+.048*wave-.029*drift
		var draw=Vector3(7.84+5.413*drift+2.73*cos(phase-.78),3.7*sin(phase+.88),.0)
		var column=Z*deep+(draw+turn*1.61*sin(phase+a*3.))/47.
		place(16+j,belt+out*Vector3(9.68,10.21,.0),Basis(out*flare,turn,column))
	measure()

func hand(k:int):
	var s=1.-k*2.
	var lead=cue if k==0 else .27*smoothstep(.15,.927,cue)
	var wave=sin(phase+.71-k*1.72)
	var root=belt+chest*Vector3(.0,10.74*s,18.16)
	var flourish=sin(PI*lead)
	var turn=sin(phase-1.17*k)
	var glove=Vector3(13.45+10.31*lead+1.74*wave+1.68*flourish,
		s*(10.34+9.75*lead+1.7*turn+4.63*flourish),
		3.18+27.46*lead+2.34*wave-1.71*k-4.77*flourish)
	var wrist=belt+chest*glove
	var joint=8+3*k
	var pole=chest*Vector3(-.73,.852*s,-.11)
	pair(joint,joint+1,root,wrist,chest*Vector3(.63,.13*s,-.78),pole,17.4,17.4,17.4,true)
	var palm=chest*pitch(s*(.19+.167*wave+.15*lead),.021+.726*lead+.168*turn-.135*flourish,-.29*s-.138*wave)
	place(joint+2,wrist,palm)
	if k==0:finger=wrist+palm*TIP
	var forearm=frames[(joint+1)*3]
	var elbow=Vector3(frames[3*joint].w,frames[3*joint+1].w,frames[3*joint+2].w)
	var silk=elbow.lerp(wrist,.181)
	var swing=.15*sin(phase-.71-k*1.19)+.383*lead
	place(14+k,silk,pitch(.42*s+.127*forearm.z,swing,s*(.168+.087*sin(phase-.281))))

func veil(k:int):
	var s=1.-k*2.
	var root=head_at+face*Vector3(-4.83,6.879*s,7.526)
	for j in 6:
		var u=j/5.
		var swell=phase-3.791*u+s*.28
		var turn=.062*sin(phase)+(.32*sin(swell)-.086*cue)*u
		var frame=pitch(turn,-.49+.226*u-.22*drift+.28*sin(swell+.864),
				s*(.108+.235*u+.361*sin(swell-.412)+.117*cos(6.48*u)))
		place(34+k*6+j,root,frame)
		root-=frame.z*13.817
