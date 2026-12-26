extends "res://anatomy.gd"

const SILK=preload("res://silk.gd")
const HUNT=preload("res://hunt.gd")

func pose(m,clock:float,asleep:=.0):
	begin(m,clock)
	if asleep>.0:breath=lerpf(breath,sin(t*1.52)*.69,asleep)
	match m.kind:
		0:nightjaw(m,asleep)
		1:firecaster(m,asleep)
		2:
			match m.room:
				1:weaver()
				2:warden(m)
				3:keeper()
				4:royal_guard(m,true)
				_:bramble(m,asleep)
		3:spindle()
		4:royal_guard(m,false)
	finish(m)

func nightjaw(m,asleep):
	var leg=step*TAU
	var trot=drift*sin(leg*2.-.63)
	var bound=drift*absf(sin(leg))
	var force=m.get("pounce",.0)*action
	var arc=clampf((phase-.332)/.343,.0,1.)
	var lift_off=4.*arc*(1.-arc)*force
	var settle_down=pulse(phase,.618,.71,.731,.927)*force
	m.clearance=lift_off
	var crouch=load_up*(8.+4.*force)-4.*strike+11.*land-9.*entering-25.*lift_off+8.*settle_down
	var thrust=HUNT.head(load_up,strike,hurt)-41.-5.*strike
	var shoulder_z=41.+2.*breath+3.4*trot-crouch+7.*flinch_back-26.*collapse
	var hip_z=35.+breath-2.8*trot+2.6*bound-2.7*load_up-19.*settle+7.*entering-4.*land
	hip_z+=27.*lift_off-6.*pulse(phase,.687,.779,.796,.952)*force-6.*force*load_up
	# Crouch between the front paws. The forelegs stretch while the
	# haunches tuck in. The head lifts a beat before the rest of the spine.
	shoulder_z-=21.*asleep
	hip_z-=15.*asleep
	thrust+=5.*collapse-6.*flinch_back+6.*asleep
	var neck=p(25.+thrust,.0,shoulder_z+3.)
	var hip=p(-26.+thrust*.47,.0,hip_z)
	var middle=hip.lerp(neck,.55)
	var incline=-atan2((shoulder_z-hip_z-3.)*c,46.)
	sprite("scruff",-9.,hip+p(-4,0,1.4*breath),c*(sin(t*3.1)*.19+.23*drift*cos(leg)+load_up*.34-.32*strike),Vector2.ONE,SHADE,
		frame+roundi(sin(t*2.7+1)*.83))
	sprite("hound",.0,middle,incline,Vector2(1.05+.19*absf(s),1.))
	var bob=sin(leg-.36)*drift*2.+3.7*hurt-.92*breath+5.*flinch_back+2.7*collapse
	var side_turn=(1.-pulse(phase,.0,.27,.745,.99))*1.2*sin(t*2.3)
	var head=p(41.+thrust+5.*strike,side_turn,shoulder_z-4.1+bob-4.*strike-8.*lift_off-6.*asleep*asleep)
	var turn=0 if phase>=0. or drift>.4 else roundi(.65*sin(t*1.17))
	var lift=(.14+.073*breath-.24*load_up+.19*strike-.22*hurt-.31*flinch_back+.23*settle)*c
	var z_head=2. if s>=-.56 else -2.
	var bite=pulse(phase,.12,.417,.542,.627)*action+.71*flinch_back
	var spread=sin(t*5.)*.50+4.*bite
	if s>=-.59:
		sprite("jaw",z_head-.04,head+p(6.,0.,-7.-spread),lift+c*(.01+.54*bite))
	sprite("wolf",z_head,head,lift,Vector2(1.11,1.11),Color.WHITE,frame+turn)
	guard_portrait()
	if s>=-.48:
		glow(head+p(10.,0.,1.4),FIRE,23.,.29+.52*flare_up)
	glow(middle+p(-1.,1.,38.),ORCHID,41.,.17+.08*sin(t*3.2))
	raw_muzzle=head+p(HUNT.FANG,0,-6.)
	m.fang=screen(raw_muzzle)+Vector2(0,raw_muzzle.z)
	for side in [-1,1]:
		var stance=.5 if side>0 else .0
		var fore=foot(step+stance,35.5,15.)
		var rear=foot(step+stance+.43,35.5,13.)
		var front_near=near_leg(side)
		var rear_near=near_leg(side,-1.)
		var color=Color.WHITE if front_near else FAR
		var z=1. if front_near else -4.
		var head_side=side*17.
		var start=neck+p(-4.,head_side,0.)
		var spring=maxf(.0,sin((phase-.36)*PI/.34))*action if phase>.36 and phase<.7 else .0
		spring=maxf(spring,entering)
		var point=25.+side*10.+strike*14.-5.*load_up+22.*collapse+6.*land
		var lead=pulse(phase,.38,.564,.639,.847)*force
		var fore_z=fore.y+spring*17.+lift_off*26.
		point+=14.*lead-9.*lift_off+4.*settle_down+19.*asleep
		var hand=p(point,head_side*(1.25+.23*collapse),fore_z)+track*fore.x
		var elbow=start.lerp(hand,.51)+p(-6.-4.*spring,1.8*side,-1.)
		line_part("shoulder",z,start,elbow,20.,color,1.21)
		line_part("hock",z+.07,elbow,hand-p(2.,0.,-4.),20.,color)
		planted(hand+p(4.),fore_z,14.)
		sprite("paw",z+.14,hand,(-.02*fore.y+.45*lift_off-.18*lead)*c,Vector2.ONE,color)
		color=Color.WHITE if rear_near else FAR
		z=1. if rear_near and s<.67 else -3.
		start=hip+p(1.,side*11.,.0)
		var rear_z=rear.y+strike*4.+pulse(phase,.352,.497,.524,.761)*force*26.
		var kick=18.*lift_off-12.*settle_down
		hand=p(-27.-side*7.-7.*strike-8.*settle-kick+9.*asleep,side*(14.+7.*settle),rear_z)+track*rear.x
		var bend=start.lerp(hand,.42)+p(10.,side*2.,1.5)
		var ankle=start.lerp(hand,.76)+p(-4.,side,.0)
		line_part("haunch",z,start,bend,18.,color)
		line_part("hock",z+.02,bend,ankle,20.,color)
		line_part("hock",z+.048,ankle,hand,20.,color,.74)
		planted(hand+p(4.),rear_z,14.)
		sprite("paw",z+.068,hand,(-.017*rear.y+.72*lift_off)*c,Vector2.ONE,color)

func firecaster(m,asleep):
	var hawk=m.get("falcon",false)
	var gait=step*TAU
	var sway=drift*sin(gait)
	var bob=absf(cos(gait))*drift
	var push=8.*strike-7.*load_up-hurt*5.-15.*flinch_back+14.*collapse
	var height_hip=35.+bob*4.-load_up*6.+1.2*breath+3.*strike-25.*collapse
	height_hip-=16.*asleep
	var hip=p(-3.+push*.4,0.,height_hip)
	var pitch=(.23+.16*load_up+.24*strike-.35*hurt-.04*breath-.43*flinch_back+.87*settle)*c
	var center=hip+p(5.+push,0.,18.+1.2*breath-.8*bob-6.*settle)
	pitch+=asleep*.31*c
	center+=p(5.*asleep,.0,-3.*asleep)
	sprite("whip",-6.,hip,pitch*(1.-collapse)-(.23*cos(t*3.2+drift)+.14*settle)*c)
	sprite("imp",.0,center,pitch)
	for side in [-1,1]:
		var u=.5 if side>0 else .0
		var fore=foot(step+u,38.,14.)
		var near=near_leg(side)
		var z=-1. if near else -5.
		var color=Color.WHITE if near else FAR
		var joint=hip+p(.0,side*8.)
		var landing=p(-3.+18.*side+6.*strike*side,side*15.,fore.y)+track*fore.x
		var knee=joint.lerp(landing,.41)+p(11.,5.*side,2.)
		var ankle=joint.lerp(landing,.81)+p(-4.,0.,1.)
		line_part("thigh",z,joint,knee,21.,color,1.02)
		line_part("hock",z+.06,knee,ankle,20.,color,1.1)
		planted(landing+p(4.),fore.y,15.)
		sprite("paw",z+.08,landing,fore.y*-.016*c,Vector2(1.11,1.18),color)
		# The right wrist gathers embers, then opens well ahead of the elbow.
		var arm=side>0
		z=2. if near else -2.
		var start=center+p(3.,side*14.,6.)
		var wave=sway*side
		var reach=-13.+12.*wave+2.*breath
		var fist=15.-18.*side+15.*wave
		var raise=11.+2.*sin(t*3.1)+4.*cos(gait*2.3)*drift
		var outward=14.+1.7*sin(t*3.+side)
		if arm:
			reach+=13.*strike-7.*load_up
			fist+=53.*strike-7.*load_up
			raise+=36.*load_up+21.*strike
			outward-=14.*strike
			if hawk:
				# Lift the bird on the glove, then toss it upward.
				fist+=26.*load_up
				raise+=17.*strike+7.*load_up
				outward+=8.*load_up
				reach+=10.*strike
			if strike>.44 and s>.32:z=5.
		else:
			reach+=15.*load_up-19.*strike
			fist+=12.*load_up-29.*strike
			raise-=15.-13.*load_up+2.*strike
			if hawk:
				fist+=13.*load_up
				raise+=21.*load_up-6.*strike
		fist+=flinch_back*(26. if arm else -16.)
		raise+=flinch_back*(31. if arm else 19.)
		var wrist=start+p(fist,outward*side,raise-31.)
		if asleep>.0:wrist=wrist.lerp(p(28.+side*5.,side*6.,18.+side*3.),asleep)
		if collapse>.0:wrist=wrist.lerp(p(35.+side*14.,side*32.,6.),collapse)
		var elbow=start.lerp(wrist,.45)+p(reach*.7,6.*side,-7.+2.*strike)
		line_part("bicep",z,start,elbow,22.,color,1.14)
		line_part("sleeve",z+.06,elbow,wrist,22.,color)
		sprite("hand",z+.12,wrist,c*(-.45*load_up-.9*strike) if arm else c*.32,Vector2(.92,.9),color)
		if arm:
			raw_muzzle=wrist+(p(8.,.0,9.) if hawk else p(6.,.0,1.))
			glow(raw_muzzle,FIRE,42.,flare_up*.89+.12)
	var head=center+p(16.+push*.46,.0,14.+1.5*sin(t*2.5)+3.*hurt-3.*strike-21.*settle)
	head+=p(6.*asleep,.0,-9.*asleep)
	var expression=pitch*.8-.14*c*load_up+.08*cos(t*3.9)*c
	var swivel=roundi(.62*sin(t*.71)) if drift<.5 and phase<.0 else 0
	sprite("grin",3. if s>=-.53 else -1.6,head,expression,Vector2(.94,.94),Color.WHITE,frame+swivel)
	guard_portrait()
	if s>=-.38:glow(head+p(11.,.0,2.),FIRE,22.,.28+.31*flare_up)

func bramble(m,asleep):
	var sway=drift*sin(step*TAU)
	var rise=drift*absf(sin(step*TAU))
	var launch=strike*(1. if m.pattern!=1 else .58)
	var rush=launch*18.-load_up*14.-5.*hurt-12.*flinch_back+13.*collapse
	var lean=breath*1.77+4.*cos(1.84*t)
	var base=p(1.,sway*5.,50.+rise*5.-3.*load_up-29.*collapse)
	var slope=c*(.102*sway-.17*load_up+.32*launch-.115*hurt-.19*flinch_back+.51*collapse)
	var center=base+p(4.+rush*.56+lean*.42,.0,31.+1.8*breath+6.*load_up-14.*launch-8.*collapse)
	var head=center+p(18.+rush*.37,0.,26.+lean*.52+5.*load_up-6.*launch+7.*flinch_back-29.*settle)
	var rotation=.1*c+.49*slope+c*(.067*sin(t*3.)+.39*settle)
	# A rooted mass of branches uncurls from the crown down. Brace
	# each hand against the paving while the upper boughs rise.
	if asleep>.0:
		base+=p(.0,.0,-22.*asleep)
		center+=p(9.*asleep,.0,-32.*asleep)
		head+=p(18.*asleep,.0,-55.*asleep*asleep)
		slope+=c*.39*asleep
		rotation+=c*.63*asleep*asleep
	var front=-2. if s<-.54 else 3.
	# Open one shoulder to the camera. The unbroken bough draws back
	# while the short arm braces the forward foot.
	var side_roll=1. if c>=0. else -1.
	var width=1.21+.23*absf(c)
	var chest=frame+roundi(c*.87) if s>=-.45 else frame
	sprite("bramble",.0,center,slope,Vector2(width,1.),Color.WHITE,chest)
	for side in [-1,1]:
		var color=Color.WHITE if side*c>=-.26 else FAR
		var twig=head+p(-6.-side*8.,12.*side,13.)
		sprite("antler_l" if side<0 else "antler_r",front-.7,twig,
			rotation*.72+side*(.046*sin(t*2.7+side*.3)+.34*settle),Vector2(1.09,.93),color,frame+roundi(1.62*absf(c)) if s>=-.45 else frame)
		var walk=foot(step+(.5 if side>0 else .0),43.,13.,.65)
		var near=near_leg(side)
		var fk=base+p(0.,15.*side,6.)
		var place=p(-side*24.,side*25.,walk.y)+track*walk.x
		var knee=place.lerp(fk,.54)+p(7.,6.*side,1.)
		var z=-1. if near else -5.
		line_part("wood",z,fk,knee,30.,color)
		line_part("branch",z+.05,knee,place,36.,color,1.21)
		planted(place,walk.y,36.)
		sprite("roots",z+.10,place,walk.y*-.012*c,Vector2(1.16,1.05),color)
		var sweep=side*side_roll
		var shoulder=center+p(-13.*side*c,35.*side,12.+sway*side*3.)
		var reach=launch if m.pattern!=1 or side>0 else .1*launch
		var high=load_up if side>0 or m.pattern!=1 else .21*load_up
		var wave=sway*side
		var grab=26.-9.*sweep+11.*wave+reach*(28.+8.*sweep)
		var lifting=45. if m.pattern!=1 else 77.
		var brace=high*(.56+.44*maxf(sweep,.0))
		var hand_at=Vector3(grab-brace*39.,side*(11.+4.*breath+12.*high-reach*18.),
			-54.+brace*103.+reach*(lifting-47.)+4.*sin(t*2.+side)+4.*absf(wave))
		var grip=shoulder+plane(hand_at)+p(-17.*flinch_back,side*10.*flinch_back,27.*flinch_back)
		if asleep>.0:grip=grip.lerp(p(39.-13.*sweep,side*52.,23.),sqrt(asleep))
		if collapse>.0:grip=grip.lerp(p(55.-sweep*8.,side*54.,14.),collapse)
		var elbow=shoulder.lerp(grip,.48)+p(-17.-brace*11.+reach*19.,7.*side,-7.+reach*17.)
		z=1. if near else -4.
		line_part("bough",z,shoulder,elbow,35.,color,1.21)
		if s>.58 and high>.35:z=3.12
		if s>.1 and reach>.41:z=4.
		line_part("branch",z+.06,elbow,grip,36.,color,1.16)
		var angle=c*(brace*2.24-.4*reach+.17*breath+.43*collapse+.37*asleep)
		sprite("talons",z+.12,grip,angle,Vector2(1.14,1.09),color)
		if high>.1 or reach>.1:glow(grip,ORCHID,52.,high*.26+reach*.24)
		if side>0:raw_muzzle=grip+p(17.,.0,-6.)
	sprite("burl",front,head,rotation,Vector2(1.15,1.09))
	guard_portrait()
	if s>=-.52:glow(head+p(16.,.0,1.8),ORCHID,27.,.21+.28*flare_up)
	if s>-.23:glow(center+p(21.,0.,2.),ORCHID,37.,.22+.07*breath+.27*flare_up)

func moth_wings(at:Vector3,small:bool,beat:float):
	var base=.51 if small else .99
	var sweep=.715+.19*beat+.26*load_up-.11*strike+.36*settle
	var tilt=.11+.12*sin(t*1.35)
	for side in [-1,1]:
		var suffix="_r" if side==1 else "_l"
		var tone=Color.WHITE if side*c>=-.3 else Color(.77,.78,.96)
		var rear=-4. if side*c<-.1 else -3.
		var attachment=at+p(-7.,(9. if not small else 3.)*side,0.)
		# The veins follow two articulated membranes. Sweep backwards on
		# the recovery and open laterally on the power stroke.
		for index in 2:
			var upper=index==1
			var key=("dart" if small else "orchid")+("_high" if upper else "_low")+suffix
			var wingbeat=beat if upper else beat*.55+.21*sin(t*3.2)
			var fold=sweep*(.84 if upper else 1.07)+.39*entering
			var ray=p(-fold,(.9-.18*beat-.63*settle-.69*entering)*side,.11+.084*beat-.31*settle)
			var across=Vector2(ray.x,.35*ray.y-.12*wingbeat-.13*(1.-absf(s)))
			across=across.limit_length(1.02)
			var along=Vector2(.065*c,.97-.13*wingbeat)
			if not upper:along.x=-.15*c
			# Only one membrane can turn edge-on at a time. A slender rim
			# takes its place at the crossover between its two faces.
			var span=absf(across.cross(along))
			if span<.031:continue
			var amount=(1.03 if upper else .86)*base
			var fold_angle=(.19*wingbeat+tilt-.04)*side+(.74*settle-.33*flinch_back)*c
			var matrix=Transform2D(across.rotated(fold_angle)*amount,along.rotated(fold_angle)*amount,screen(attachment))
			var color=Color(tone,smoothstep(.03,.18,span))
			var height=(1.03 if upper else .71)*amount
			var across_floor=matrix.x+Vector2(.48,1.31)*(.15*wingbeat+.127)*amount
			var axis=matrix.y-Vector2(.48,1.31)*height
			var shadow=Transform2D(across_floor,axis,floor_point(attachment))
			add_piece(rear+.21*index,table[key][0],matrix,color,shadow)
			var eye=matrix*Vector2(64,-48) if upper else matrix*Vector2(54,22)
			glow(eye,BLUE if not small else FIRE,33.*amount,.23*color.a*(1.-.44*beat))

func weaver():
	var beat=sin(t*5.26+.18*sin(t*1.62))*(1.-collapse)+flinch_back
	var flight=4.*cos(t*3.+1.3)+beat*2.+15.*flinch_back-27.*collapse+6.*settle
	var focus=p(3.*breath+strike*12.,sin(t*1.7)*3.,93.+flight+load_up*13.-strike*12.+hurt*3.)
	var slope=c*(-.14*load_up+.24*strike-.17*hurt+.06*sin(t*1.83)+.39*collapse)
	moth_wings(focus,false,beat)
	var fold=focus+p(-4.,.0,-17.)
	sprite("skirt",-.61,fold,slope+.071*sin(t*1.46))
	for side in [-1,1]:
		var tint=Color.WHITE if near_leg(side) else SHADE
		var sway=sin(t*2.35+side)*.18-side*.14
		sprite("chime",-.72,fold+p(-4.,side*19.,-6.),sway,Vector2(.94,.82+side*.096),tint)
		var side_turn=flare_up*.47
		var shoulder=focus+p(2.,side*17.,10.)
		var elbow=shoulder+p(-5.+strike*21.,side*(11.+6.*side_turn),-20.+load_up*18.+strike*14.)
		var hand=shoulder+p(24.+strike*24.-load_up*8.+side*5.,side*(18.+19.*load_up-17.*strike),-22.+8.*sin(t*2.42+side)-side*6.+46.*load_up+22.*strike)
		if collapse>.0:
			hand=hand.lerp(focus+p(15.,side*7.,6.),collapse)
			elbow=elbow.lerp(focus+p(2.,side*25.,-13.),collapse)
		var z=1. if near_leg(side) else -.92
		line_part("silkarm",z,shoulder,elbow,26.,tint)
		line_part("spindle",z+.051,elbow,hand,26.,tint)
		sprite("silkhand",z+.1,hand,c*(.15-.95*flare_up),Vector2.ONE,tint)
		glow(hand,ORCHID,44.,.18+.63*flare_up)
		if side>0:raw_muzzle=hand+p(5.,.0,-5.)
	sprite("loom",.0,focus,slope)
	var q=focus+p(7.-load_up*4.+9.*settle,1.+.8*breath,33.+breath-11.*settle)
	sprite("mask",2.,q,slope+.045*sin(t*1.62))
	guard_portrait()
	if s>=-.45:glow(q+p(15.),ORCHID,23.,.24+.19*load_up)
	glow(focus+p(14.,.0,4.),BLUE,33.,.19+.23*load_up)

func spindle():
	var beat=sin(t*21.+falling*13.)*(1.-settle)
	var neck=SILK.head(t,load_up,strike,beat)
	var point=p(neck.x-9.*stagger,.0,neck.y-32.*entering+15.*land-26.*stagger)
	point+=p(17.*collapse,21.*sin(collapse*PI),7.*flinch_back-36.*collapse)
	var pitch=(.11+.12*breath+.23*drift+.57*strike-.38*load_up+.97*settle-.67*stagger)*c
	moth_wings(point,true,beat*(1.-.55*stagger))
	sprite("drone",.0,point,pitch)
	guard_portrait()
	raw_muzzle=point+p(16.,.0,-5.)
	glow(point+p(11.,.0,3.),FIRE,25.,.19+.68*flare_up)


func warden(m):
	var lean=drift*sin(step*TAU)
	var lift=drift*absf(lean)
	var slam=load_up if m.pattern!=1 else .27*load_up
	var beat=strike if m.pattern!=1 else .20*strike
	var thrust=20.*beat-10.*slam-6.*hurt-12.*flinch_back+13.*collapse
	var pelvis=p(.0,5.*lean,54.+lift*5.-3.*slam-7.*beat-34.*collapse)
	var center=pelvis+p(2.+thrust*.64,.0,37.+1.78*breath+slam*6.-beat*8.-7.*collapse)
	var tilt=c*(.05*lean-.13*slam+.26*beat-.06*hurt-.12*flinch_back+.29*collapse)
	var head=center+p(12.+thrust*.29+17.*settle,0.,51.+1.2*breath-4.*beat-22.*settle)
	sprite("engine",.0,center,tilt)
	for side in [-1,1]:
		var color=Color.WHITE if near_leg(side) else FAR
		var clock=step+(.5 if side>0 else .0)
		var walk=foot(clock,42.,12.,.67)
		var hip=pelvis+p(0.,18*side,3.)
		var where=p(-20.*side,side*27.,walk.y)+track*walk.x
		var knee=hip.lerp(where,.52)+p(14.+4.*beat+8.*collapse,5.*side,6.-10.*collapse)
		var z=-1. if near_leg(side) else -5.
		line_part("lever",z,hip,knee,34.,color,1.28)
		line_part("piston",z+.05,knee,where+p(0.,.0,6.),34.,color,1.26)
		sprite("ironfoot",z+.13,where,-.018*c*walk.y,Vector2.ONE,color)
		planted(where+p(4.),walk.y,31.)
		var boiler=center+p(-27.+side*6.,side*32.,28.-side*4.+breath)
		var chimney_tilt=tilt*.46+side*s*.12
		sprite("funnel",-3.,boiler,chimney_tilt,Vector2.ONE,color)
		var mouth=screen(boiler)+Vector2(0,-28.).rotated(chimney_tilt)
		vents.append([mouth,.43+.23*flare_up+.34*flinch_back-.38*collapse,side*3.1])
		glow(mouth,FIRE,46.,.23+.16*flare_up)
		var shoulder=center+p(-c*side*9.+thrust*.21,36.*side,16.-lean*side*4.)
		var grip:Vector3
		var arm_tilt=beat*.23-slam*.25
		if side>0:
			grip=shoulder+p(24.+lean*9.+35.*beat+7.*slam,10.+6.*slam-35.*beat,-42.+79.*slam+13.*beat+breath*2.7)
		else:
			grip=shoulder+p(37.-13.*lean-12.*slam-13.*beat,-9.-13.*beat,-41.+13.*slam+6.*beat+breath*2.)
		if collapse>.0:grip=grip.lerp(p(35.,side*50.,25. if side>0 else 31.),collapse)
		var elbow=grip.lerp(shoulder,.56)+p(-17.-slam*7.,14.*side,-7.+17.*beat)
		z=1. if near_leg(side) else -2.
		line_part("lever",z,shoulder,elbow,34.,color,1.05)
		sprite("dome",z+.08,shoulder,c*arm_tilt,Vector2.ONE,color)
		if side>0 and s>.1:z=3.
		line_part("piston",z+.16,elbow,grip,34.,color,1.09)
		if side>0:
			# The raised hammer follows an arc, plants its striking face
			# on the warning's center and stays there through the shockwave.
			var swing_angle=.72-1.19*slam+1.57*beat
			var aim=grip+p(85.*sin(swing_angle),27.*absf(s)-side*10.*beat,98.*cos(swing_angle))
			if phase>=.0 and m.pattern!=1 and m.has("target"):
				var offset=m.target-m.p
				var destination=Vector3(offset.x,offset.y,.0)
				aim=aim.lerp(destination,smoothstep(.48,.62,phase)*(1.-smoothstep(.72,.96,phase))*(1.-recovery))
			if falling>.0:
				# Recover the height of this exact wrist before rotating
				# the mallet out of the interrupted swing. Its iron head
				# describes a full arc instead of folding through the arm.
				var wrist_z=grip.z
				var ray=aim-grip
				var h=ray.z
				var along=Vector2(ray.x,(ray.y+h)/FLOOR_RATIO).rotated(-frame*PI/8.)
				var drop=smoothstep(.0,.398,falling)
				var length=lerpf(sqrt(along.length_squared()+h*h),91.,drop)
				var down=asin(clampf((31.-wrist_z)/maxf(1.,length),-1.,1.))
				var pitch=lerpf(atan2(h,along.length()),down,drop)
				var yaw=lerp_angle(along.angle(),.09,drop)
				var flat=length*cos(pitch)
				aim=grip+p(flat*cos(yaw),flat*sin(yaw),length*sin(pitch))
				m.mallet_height=wrist_z+length*sin(pitch)
			var hot=implement("hammer",z+.25,grip,aim,90.,1.,color)
			m.mallet=hot
			glow(hot,FIRE,58.,.18+.36*flare_up)
		else:
			sprite("sunshield",z+.39,grip+p(5.,-6.,2.),.15*c,Vector2.ONE,color)
		sprite("mitt",z+.31,grip,c*arm_tilt,Vector2.ONE,color)
	sprite("furnace",2. if s>=-.54 else -1.7,head,tilt*.74,Vector2(1.11,1.14))
	guard_portrait()
	raw_muzzle=center+p(28.,.0,4.)
	if s>=-.25:
		glow(raw_muzzle,FIRE,48.,.36+.31*flare_up+.08*cos(t*4.))
		glow(head+p(16.,.0,2.),FIRE,31.,.2+.22*flare_up)


func pinion(side:int,joint:Vector3,lift:float):
	var top=side*c
	var z=2. if top>-.34 else -6.
	var tint=Color.WHITE if top>-.09 else SHADE
	var rise=.76*load_up-.19*strike+lift+.72*flinch_back-.33*settle
	# Spread on the upstroke. Stagger the long flight feathers so the
	# tips lag behind the leading joint.
	var elbow=joint+p(-18.+6.*load_up,side*(17.+14.*rise+24.*collapse),33.+rise*13.-5.*s-18.*collapse)
	var cusp=elbow+p(-21.,side*(19.+27.*rise+37.*collapse),.0+rise*16.-5.*s-8.*settle)
	var edge=joint+p(-56.,side*6.,8.)
	var spread=sin(t*2.7+side*.41)*.05
	for i in 9:
		var u=i/8.
		var v=(1.-u)
		var a=cusp.lerp(edge,u*.76)
		var open=u*1.57+.14*spread
		var b=a+p(-69.+u*31.+rise*24.,side*(19.+61.*rise+62.*collapse)*v,44.*cos(open)-65.*u+6.+v*(6.*rise-18.*s)-56.*settle*v+13.*settle*u)
		line_part("primary",z,a,b,68.,tint,1.15)
	for i in 7:
		var u=i/6.
		var a=elbow.lerp(joint,u*.82)
		var b=cusp.lerp(edge,u)+p(-27.,side*(7.+18.*rise)*(1.-u),18.-21.*u)
		line_part("secondary" if i%2==0 else "tertiary",z+.05,a,b,68.,tint,.94)
	for i in 5:
		var u=i/4.
		var a=elbow.lerp(joint,u)
		var b=a+p(-32.,side*(11.+8.*rise)*(1.-u),9.-24.*u)
		line_part("crownfeather",z+.11,a,b,68.,tint,.82)
	line_part("vambrace",z+.21,joint,elbow,31.,tint,1.32)
	line_part("crownfeather",z+.25,elbow,cusp+p(-17.,side*11.,26.+8.*rise),68.,tint,.83)
	sprite("knot",z+.32,joint,c*.1,Vector2.ONE,tint)

func keeper():
	var stride=drift*sin(step*TAU)
	var rise=drift*absf(stride)
	var beat=sin(t*2.32+.06*sin(t*4.82))
	var spring=pulse(phase,.29,.49,.56,.67)*action
	var thrust=strike*19.-load_up*13.-hurt*7.
	var hip=p(-35.+thrust*.25,.0,59.+rise*7.+2.*breath-6.*load_up+14.*spring-33.*settle)
	var front=p(34.+thrust,.0,68.+2.*breath+strike*3.-load_up*13.+15.*spring-4.*rise+9.*flinch_back-45.*collapse)
	var center=hip.lerp(front,.5)
	var bow=c*(.05-.13*spring+.12*load_up+.03*beat+.16*collapse)
	sprite("pelt",.0,center,bow,Vector2(1.05,1.))
	# Three independently curved sections maintain the weight of the tail.
	var root=hip+p(-11.,.0,2.)
	var base=root+p(-29.,6.+8.*sin(t*2.45),-9.+6.*breath)
	var mid=base+p(-19.,-6.+18.*sin(t*2.45-.85),17.+7.*beat)
	var last=mid+p(4.-23.*settle,11.+5.*breath,38.+2.*stride-41.*settle)
	line_part("tail",-2.5,root,base,42.,SHADE,1.1)
	line_part("tail",-2.4,base,mid,42.,SHADE,.79)
	line_part("wisp",-2.3,mid,last,44.,Color.WHITE,.91)
	for side in [-1,1]:
		var color=Color.WHITE if near_leg(side) else FAR
		var start=.5 if side>0 else .0
		for i in 2:
			var fore=i==0
			var z=1. if near_leg(side,1. if fore else -1.) else -4.
			if fore and s<-.54:z=-4.
			var slide=foot(step+start+(.0 if fore else .41),47.,21.,.55)
			var joint=(front if fore else hip)+p(-5. if fore else 4.,side*(21. if fore else 18.),1.)
			var offset=(41.+17.*strike if fore else -42.-9.*strike)
			offset+=22.*collapse if fore else -8.*settle
			var up=slide.y+spring*(33. if fore else 17.)
			var paw=p(offset+side*(11. if fore else -10.),side*23.,up)+track*slide.x
			var knee=joint.lerp(paw,.46)+p(-9. if fore else 16.,side*3.,spring*13.)
			line_part("fleece",z,joint,knee,31.,color,1.12)
			line_part("vambrace",z+.06,knee,paw+p(.0,.0,4.),31.,color,1.06)
			planted(paw+p(8.),up,21.)
			sprite("clutch",z+.14,paw,-c*up*.012,Vector2.ONE,color)
		pinion(side,center+p(12.,17.*side,17.+beat),.132*beat)
	var head=front+p(17.+5.*strike,1.7*breath,33.+3.*sin(t*2.1)-23.*strike+5.*load_up+7.*flinch_back-29.*settle)
	var pose=bow+.13*c+.25*c*strike+.53*c*settle
	var gaze=frame+roundi(.67*sin(t*.71)) if phase<0. and drift<.4 else frame
	sprite("raptor",4. if s>=-.55 else -1.,head,pose,Vector2.ONE,Color.WHITE,gaze)
	guard_portrait()
	if s>-.48:glow(head+p(16.,.0,5.),BLUE,33.,.19+.45*flare_up)
	raw_muzzle=head+p(29.,.0,-5.)


# A pair of local XYZ joints drives both the blade on screen and the
# collision segment on the flags. Mid-stroke probes work without _draw().
static func cross_grip(u:float)->float:
	return smoothstep(.0,.375,u)*(1.-smoothstep(.767,.98,u))

static func wrist_turn(u:float)->int:
	return roundi(-3.*cross_grip(u))

static func armament(king:bool,pattern:int,u:float,walk:float,bob:float,rewind:=.0,sink:=.0):
	var fraction=smoothstep(.462,.778,u)
	var windup=smoothstep(.0,.36,u)*(1.-smoothstep(.44,.60,u))
	var drive=smoothstep(.409,.616,u)*(1.-smoothstep(.654,.96,u))
	var backhand=cross_grip(u)
	var yaw=.56-.19*walk
	var tilt=-.317+.055*bob+.064*walk
	var hand_forward=28.-walk*15.
	var hand_side=31.
	var hand_height=69.+bob*1.92+walk*7.
	if king:
		if pattern in [1,3]:
			yaw=lerpf(yaw,1.42,backhand)
			tilt+=1.69*windup-.055*drive
			hand_height+=49.*windup
		elif pattern==2:
			yaw=lerpf(yaw,.0,backhand)
			hand_height+=99.*windup+3.*drive
			hand_forward+=22.*drive
			hand_side-=25.*backhand
			tilt=lerpf(tilt,1.92*windup-asin(clampf((hand_height-2.)/136.,.0,1.))*drive,backhand)
		else:
			yaw=lerpf(yaw,lerpf(1.97,-1.89,fraction),backhand)
			# Come down from high guard onto the Courier’s shoulder line.
			# Ease past the hip before recovering to keep the tip off the deck.
			var crosscut=sin(fraction*PI)
			tilt=lerpf(tilt,.75-.02*windup-1.28*fraction-.26*crosscut,backhand)
			hand_forward+=34.*drive-37.*windup
			hand_side=lerpf(31.,32.*sin(yaw),backhand)
			hand_height+=28.*backhand+15.*windup-12.*drive-31.*crosscut
	else:
		# The point travels from the outside shoulder to centre mass.
		drive=smoothstep(.467,.616,u)*(1.-smoothstep(.654,.96,u))
		yaw=lerpf(.18,-.23+.13*drive,backhand)
		tilt=lerpf(.97+.1*bob,-.048-.033*drive,backhand)
		hand_forward+=39.*drive-35.*smoothstep(.0,.36,u)*(1.-smoothstep(.475,.61,u))
		hand_side-=19.*drive
		hand_height+=7.*backhand
	if rewind>.0:
		# Blend the angles, not the endpoints. The shaft stays rigid
		# throughout a canceled thrust or overhead swing.
		yaw=lerp_angle(yaw,.56-.19*walk if king else .18,rewind)
		tilt=lerpf(tilt,-.317+.055*bob+.064*walk if king else .97+.1*bob,rewind)
		hand_forward=lerpf(hand_forward,28.-walk*15.,rewind)
		hand_side=lerpf(hand_side,31.,rewind)
		hand_height=lerpf(hand_height,69.+bob*1.92+walk*7.,rewind)
		backhand*=1.-rewind
	if sink>.0:
		hand_forward+=9.*sink
		hand_side+=6.*sink
		hand_height-=12.*sink
		tilt=lerpf(tilt,-asin(clampf((hand_height-2.)/136.,.0,1.)) if king else .31,sink)
	var grip=Vector3(hand_forward,hand_side,hand_height)
	var length=136. if king else 126.
	var tip=grip+Vector3(cos(yaw)*cos(tilt),sin(yaw)*cos(tilt),sin(tilt))*length
	return [grip,tip,yaw,backhand]

static func royal_probe(m,u:float,clock:float):
	var king=m.kind==2
	var data=armament(king,m.pattern,u,.0,sin((clock+m.seed)*2.83))
	var d=Vector2.from_angle(facing(m.dir)*PI/8.)
	var gain=1.09 if king else .72
	for j in 2:
		var q:Vector3=data[j]
		var ground=d*gain*q.x+Vector2(-d.y,d.x)*gain*q.y
		data[j]=Vector3(ground.x,ground.y*FLOOR_RATIO,q.z*gain)
	return data


func royal_guard(m,king:bool):
	var palette="regal_" if king else "guard_"
	scale=1.09 if king else .72
	var walk=sin(step*TAU)*drift
	var stomp=absf(cos(step*TAU))*drift
	var spell=king and m.pattern in [1,3] and phase>=0.
	var high=king and m.pattern==2 and phase>=0.
	var lean=load_up*(.0 if spell else 1.)
	var charge=strike*(.35 if spell else 1.)
	var thrust=21.*charge-10.*lean-5.*hurt-14.*flinch_back+15.*collapse
	var weight=6.*lean+8.*charge+8.*stagger+12.*land
	var pelvis=p(0.,2.*walk,67.+4.*stomp+1.6*breath-weight-36.*collapse)
	var center=pelvis+p(5.+.68*thrust,1.6*walk,34.+2.4*breath-weight*.47-6.*settle)
	var sway=(.06-.078*walk-.13*lean+.24*charge-.12*hurt-.17*flinch_back+.31*collapse)*c
	var head=center+p(6.+.23*thrust+16.*settle+8.*stagger,.0,41.+sin(t*2.83+.41)-3.*charge-15.*settle-6.*stagger)
	var crest=head+p(.0,.0,29.+2.*cos(t*3.1))
	var cant=sway+c*(.08*sin(t*1.83)+.39*settle)
	if king:
		var unbind=smoothstep(.245,.78,falling)
		crest+=Vector3(-13.*c,-86.,86.)*unbind
		var azimuth=t*.18+.67*load_up+.14*charge-1.6*unbind
		var disc=head+p(-13.,0.,4.)+Vector3(-22.*c,-71.,71.)*unbind
		var bright=1. if m.get("enraged",false) else .79
		sprite("halo",-8.,disc,azimuth,Vector2(.94,.94),Color(1.3,1.,1.,bright))
		glow(crest,Color("ff63a4"),77.,.09+.18*flare_up)
	var back=center+p(-14.,.0,25.)
	if king:
		m.socket_back=screen(back)*scale+shift
		m.socket_height=back.z*scale-shift.y
		m.erase("plumage")
	var cloak=sway*.4+c*(.074+.046*sin(t*1.71)+.15*drift+.15*charge)
	var cape_z=2.1 if s<-.39 else -5.
	drape(palette+"cape",cape_z,back,cloak)
	sprite(palette+"chest",.0,center,sway)
	for side in [-1,1]:
		var color=Color.WHITE if near_leg(side) else SHADE
		var gait=foot(step+(.5 if side>0 else .0),47.,16.)
		var hip=pelvis+p(.0,side*12.,0.)
		var fold=m.get("aloft",.0)*.43
		var shoe=p(side*(15.+8.*charge)-fold,side*18.,gait.y+fold*(1.3 if side==1 else .27))+track*gait.x
		var knee=hip.lerp(shoe,.51)+p(11.+6.*charge+4.*lean+10.*collapse,side*5.,5.+(10. if side>0 else -15.)*collapse)
		var z=-1. if near_leg(side) else -4.
		line_part(palette+"leg",z,hip,knee,35.,color,1.16)
		line_part(palette+"cuff",z+.05,knee,shoe+p(0.,.0,6.),33.,color,.98)
		sprite(palette+"foot",z+.1,shoe,-.016*c*gait.y,Vector2.ONE,color)
		if fold<.7:planted(shoe+p(6.),gait.y,23.)
	var knee_angle=c*(.13*walk+.08*breath-.33*charge+.66*collapse)
	sprite(palette+"tabard",.3 if s>=-.13 else -2.,pelvis+p(13.,.0,4.),knee_angle,Vector2(.86,.95-.27*collapse))
	sprite(palette+"helm",2.5 if s>-.44 else -1.7,head,cant)
	guard_portrait()
	if king:
		sprite("crown",2.79,crest,cant*.47,Vector2(1.16,1.05))
		guard_portrait()
		if s>=-.47:glow(head+p(16.,.0,4.),RUBY,24.,.29+.17*load_up)
	var ready=phase>=.0 and phase<.95
	var data=armament(king,m.pattern,phase,walk,breath,recovery,maxf(stagger,land*.56))
	if falling>.0:yield_weapon(data,king,collapse,settle,flinch_back)
	var grip=plane(data[0])
	var tip=plane(data[1])
	var yaw=data[2]
	var backhand=data[3]
	# Carry the rim ahead of the left bracer. When the spear levels, the
	# second hand takes the haft and turns the cup out of the way.
	var armed=not king and m.get("buckler",true) and falling<=.0
	var edge_len=136. if king else 126.
	var sword_layer=1.6 if near_leg(1,1.) else -2.35
	if ready and s>.11:sword_layer=3.
	if ready and s<-.56:sword_layer=-2.3
	if king and not high and not spell and backhand>.42:
		sword_layer=3. if s*cos(yaw)+c*sin(yaw)>-.24 else -2.3
	var tip_drawn=implement("sword" if king else "spear",sword_layer,grip,tip,edge_len,1.,Color.WHITE,frame+roundi(yaw*8./PI))
	m.edge=tip_drawn*scale+shift
	m.hilt=screen(grip)*scale+shift
	m.cutting=not spell and m.phase>.472 and m.phase<.76 and not m.has("fallen")
	for side in [-1,1]:
		var color=Color.WHITE if near_leg(side) else SHADE
		var shoulder=center+p(-6.*side*walk+4.*side*lean,side*27.,18.-6.*charge)
		var wrist=grip
		var open=.0
		if side<0:
			open=pulse(phase,.0,.39,.61,.92)*action if spell else .0
			wrist=shoulder+p(13.+walk*12.-14.*charge+9.*lean+26.*open,-10.-2.*breath-10.*open,-49.+82.*open+11.*lean)
			if not king:
				if armed or released:
					wrist=wrist.lerp(shoulder+p(38.+walk*4.,4.,-25.+walk*4.+breath),1.-recovery)
				wrist=wrist.lerp(shoulder+p(23.,23.,-19.),stagger)
				wrist=wrist.lerp(grip.lerp(tip,.28),backhand)
			if collapse>.0:wrist=wrist.lerp(p(45.,-34.,9.),collapse)
			raw_muzzle=wrist+p(6.,.0,4.)
			if open>.0:glow(raw_muzzle,RUBY,62.,open*.76)
		var elbow=shoulder.lerp(wrist,.46)+p(-17.-7.*lean,10.*side,-7.+9.*charge)
		var z=1. if near_leg(side) else -3.
		line_part(palette+"leg",z,shoulder,elbow,35.,color,.91)
		sprite(palette+"pauldron",z+.12,shoulder,c*.16*lean,Vector2.ONE,color)
		if side>0:z=sword_layer
		elif open>.27 and s>.0:z=2.74
		line_part(palette+"cuff",z+.08,elbow,wrist,33.,color,.92)
		sprite(palette+"hand",z+.16,wrist,c*(-.46*load_up+.32*charge),Vector2.ONE,color)
		if side<0 and armed:
			var yaw_slot=wrist_turn(phase)
			var anchor=wrist+p(9.-15.*backhand,-6.-25.*backhand,1.)
			var depth=(anchor.y+anchor.z)/FLOOR_RATIO
			var layer=2.19 if depth>-4. else -3.27
			var tone=Color.WHITE if depth>.0 else SHADE
			var rake=c*(.09*walk-.24*backhand)+.032*breath
			sprite("aegis",layer,anchor,rake,Vector2(.92,.92),tone,frame+yaw_slot)
			m.rim=screen(anchor)*scale+shift
			var turn=(frame+yaw_slot)*PI/8.
			if sin(turn)>.0:
				var gem=screen(anchor)+Vector2(15.6*cos(turn),15.6*FLOOR_RATIO*sin(turn)).rotated(rake)
				glow(gem,BLUE,41.,.23+.082*sin(t*4.2))
	if king and ready:
		glow(tip_drawn,RUBY,43.,.66*load_up+.15*charge)

# The spear slips outwards. The greatsword locks into the flags as
# the king sinks to one knee. Keep the point above the floor even
# when the last hit interrupts a committed overhead attack.
static func yield_weapon(data:Array,king:bool,drop:float,dip:float,rock:float):
	var span=136. if king else 126.
	var original:Vector3=data[0]
	var axis:Vector3=(data[1]-original)/span
	var hand=original.lerp(Vector3(38.,32.,37.) if king else Vector3(24.,39.,13.),drop)
	hand+=Vector3(-6.,9.,12.)*rock
	var yaw=lerp_angle(atan2(axis.y,axis.x),.25 if king else .72,drop)
	var floor_pitch=-asin(clampf((hand.z-1.)/span,.0,1.))
	var tilt=lerpf(asin(clampf(axis.z,-1.,1.)),floor_pitch,dip)
	tilt=maxf(floor_pitch,tilt+.23*rock)
	data[0]=hand
	data[1]=hand+Vector3(cos(yaw)*cos(tilt),sin(yaw)*cos(tilt),sin(tilt))*span
	data[2]=yaw
	data[3]*=1.-drop
