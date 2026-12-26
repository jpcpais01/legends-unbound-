"""Weapons of Bellwater and the Wreck. The fist closes over the tang
before the forearm, hair and armour settle into their proper depth order.

All coordinates below are in the blade plane. The tip is shared with the
contact solver, scuffs, trail, floor shadow and moving spell emitters.
"""
from math import hypot, sin, cos, atan2, pi

# The rig's controls are the knuckles in body space (forward, right and
# height), yaw, pitch, chest rotation and displacement over the leading toe.
READY=(23,18,50,.51,.28,-.35,0.)
RILL=(29.,14.,55.,.15,.077,-.59,.0)
KEEL=(14.,22.,46.,.95,.58,.049,.0)
LENGTHS=(79.,84.,81.)


def reed(h,p,q,roll,lit):
    """An estoc with a pierced basket guard like the gills of the carp."""
    line,poly,point=h.line,h.poly,h.point
    at=h.frame(p,atan2(q[1]-p[1],q[0]-p[0]))
    n=hypot(q[0]-p[0],q[1]-p[1])
    s=1 if cos(roll)>=0 else -1
    breadth=.41+.59*abs(cos(roll))
    k=.54+.46*breadth
    x=min(1.,n/55.)
    def f(t,z):return at(t,z*s*k)
    # A long leather handle, a bronze tear and two reverse quillons.
    line(0,at(-15,0),at(12,0),w=6)
    line(8,at(-15,0),at(12,0),w=3)
    for i in (-11,-8,-5,-2,2,5):line(12,f(i,-1.3),f(i+1,1.3))
    poly(12,f(-21,0),f(-15,-4.5),f(-10,0),f(-15,4.5),b=0)
    line(17,f(-19,-1),f(-15,-3),f(-13,-1))
    line(26,f(-17,0),f(-15,-1),f(-13,0))
    point(f(-16,0),28)
    # Edge of a pale water lily. The fuller warms from the hilt during
    # a pass, leaving the last third of the estoc a fine silver needle.
    a=9.+(n-9.)*.58
    b=9.+(n-9.)*.82
    poly(25,f(8,-2.2*x),f(18,-4.*x),f(a,-2.74*x),f(b,-1.93*x),f(n+1,.0),
         f(b,1.92*x),f(a,2.52*x),f(18,3.8*x),f(8,2*x),b=0)
    line(27,f(10,-1.7*x),f(a,-1.*x),f(n,.0),w=2)
    line(17 if lit else 16,f(17,.0),f(a,.55*x),f(b,.44*x),f(n,.0))
    line(28 if lit else 24,f(17,-2.93*x),f(a,-1.92*x),f(b,-1.*x),f(n-1,.0))
    if n>36:
        tip=min(37,n-6)
        line(12,f(15,1.6),f(22,2.4),f(tip,1.1))
        line(29,f(17,-.87),f(tip,-.73))
        for t in (19,24,29):
            point(f(t,0),28)
            if h.DENSITY>1:
                line(24,f(t-1,0),f(t,-1),f(t+1,0),f(t,1),f(t-1,0))
        point(f(a,-1.3),17)
        if n>64:point(f(b,0),28)
    # The small crescent is open towards the wrist. Its opposing tine
    # trails down past the grip to catch the other fencer's point.
    poly(11,f(5,3),f(6,7),f(3,10),f(-4,12),f(-12,10),f(-15,4),f(-13,2),
         f(-10,7),f(-5,9),f(0,8),f(3,4),b=0)
    line(13,f(-12,5),f(-10,9),f(-4,11),f(1,10))
    for sign in (-1,1):
        m=sign
        poly(10,f(4,0),f(6,7*m),f(13,11.8*m),f(19,12*m),f(15,8.5*m),
             f(10,6*m),f(14,3.5*m),f(12,0),b=0)
        line(13,f(5,3*m),f(8,8*m),f(16,11*m))
        line(25,f(7,3*m),f(10,6*m),f(13,5*m),w=2)
        line(28,f(9,3*m),f(13,5*m))
        line(12,f(8,1*m),f(15,4*m),f(21,3*m))
        point(f(16,10*m),17)
    poly(25,f(4,0),f(10,-4),f(20,0),f(10,4),b=0)
    line(12,f(6,0),f(10,-3),f(18,.0),f(10,2.7),f(6,0))
    line(27,f(9,0),f(12,-1),f(16,0))
    point(f(11,-1),17)


def keel(h,p,q,roll,lit):
    """A first mate's falchion cast around a splinter of Oryn's yoke.
    Sweep the heavy foible below the point. Keep the centre of its
    striking edge within one pixel of the last part of the tip ray.
    """
    line,poly,point=h.line,h.poly,h.point
    at=h.frame(p,atan2(q[1]-p[1],q[0]-p[0]))
    n=hypot(q[0]-p[0],q[1]-p[1])
    k=.31+.69*abs(cos(roll))
    s=1 if cos(roll)>=0 else -1
    def f(t,y):return at(t,y*s*(.61+.39*k))
    def b(x,y):return at(8.+(n-8.)*x,y*s*k*min(1.,n/51.))
    # Carved pommel, copper ferrules and a wrapped two-handed grip.
    line(0,at(-23,0),at(15,0),w=8)
    line(8,at(-22,0),at(15,0),w=5)
    line(9,at(-21,-1),at(13,-1),w=2)
    for i in range(-19,9,3):
        line(11,f(i+2,-2.4),f(i,1.6))
        point(f(i+2,-2.3),12)
    poly(10,f(-27,-2),f(-21,-5),f(-17,-3),f(-17,3),f(-22,6),f(-24,4),b=0)
    line(12,f(-25,-2),f(-21,-4),f(-18,-2))
    line(13,f(-23,-2),f(-21,-3))
    line(26,f(-22,-1),f(-21,3),w=2)
    point(f(-22,0),17)
    # The broken dorsal fin and bevelled belly are visible on both faces.
    poly(3,b(.0,-5),b(.13,-8.4),b(.58,-8),b(.66,-12.1),b(.76,-8.2),
         b(.973,-6),b(1.,.0),b(.864,8.1),b(.74,12.),b(.58,12.9),b(.32,10.),
         b(.18,8),b(.0,7.),b=0)
    poly(14,b(.041,-3),b(.213,-6.7),b(.63,-6.),b(.76,-8.),b(.96,-5.7),
         b(.844,-3.6),b(.72,-2.),b(.54,.5),b(.13,1.3))
    line(16,b(.14,-7),b(.578,-6.93),b(.667,-10.),b(.754,-7),b(.961,-5.4))
    line(11,b(.702,-4),b(.762,-6.),b(.914,-4.1))
    line(0,b(.1,-2.),b(.52,-3.),b(.655,-5.),b(.706,-3.4),b(.894,-3.6),w=2)
    poly(25,b(.03,5.),b(.32,6.),b(.65,5.),b(.78,2.),b(.992,-2.),b(.992,.0),
         b(.856,7.),b(.753,10.9),b(.6,12.),b(.38,10.4),b(.18,7.2))
    poly(26,b(.21,6),b(.61,7.9),b(.82,3.7),b(.981,-1.1),b(.871,5.3),b(.726,9.3),b(.58,10.1))
    line(28 if lit else 27,b(.23,7.9),b(.59,11.),b(.735,9.8),b(.888,5.4),b(1,.0),w=2)
    line(17,b(.22,8.1),b(.592,11.75),b(.732,10.8),b(.859,6.6),b(1,.0))
    if n>=34:
        # Gaps in the inlay continue the shape of the lightning on the yoke.
        poly(0,b(.04,.0),b(.271,-3.),b(.373,-1.),b(.618,-3.),b(.55,.0),b(.711,1.),
             b(.493,3.),b(.342,2.),b(.121,5.))
        line(26,b(.07,1.9),b(.273,-1.),b(.347,1.),b(.55,-1.),b(.49,1.),b(.68,1.),w=2)
        line(28 if lit else 27,b(.079,1.),b(.27,-2.),b(.353,.0),b(.529,-1.9))
        for t in (.414,.66,.85):
            line(12,b(t,-5.3),b(t-.038,-3.7))
            point(b(t,-4.8),13)
        line(12,b(.218,-6.),b(.35,-4.),b(.54,-5.))
        if h.DENSITY>1:
            for t in (.29,.39,.49):
                line(15,b(t,-5.),b(t+.036,-3.),b(t+.069,-5.))
                line(15,b(t,4.),b(t+.04,5.),b(t+.063,5.))
            line(27,b(.56,5.),b(.741,3.4),b(.88,-1.))
        point(b(.53,-1.9),17)
    # Anchor-shaped guard. A half-wheel of enamel covers the long tang.
    poly(9,f(4,-2),f(4,-8),f(1,-11),f(-4,-10),f(-1,-16),f(5,-16),
         f(11,-9),f(12,-5),f(18,-4),f(15,5),f(12,6),f(10,12),f(4,18),
         f(-1,15),f(5,11),f(6,5),b=0)
    line(12,f(-2,-13),f(1,-15),f(5,-14),f(11,-8),f(14,-6),w=2)
    line(12,f(5,16),f(10,9),f(10,6),f(15,4),w=2)
    line(13,f(3,-14),f(5,-13),f(11,-7))
    line(13,f(6,14),f(9,10))
    poly(11,f(4,-6),f(14,-8),f(21,.0),f(13,8),f(6,6),b=0)
    line(13,f(5,-5),f(14,-6),f(20,.0),f(14,6))
    poly(29,f(5,0),f(10,-5.6),f(18,0),f(10,5.6),b=0)
    line(26,f(8,.0),f(11,-3),f(15,0),f(11,3),f(8,0),w=2)
    line(28,f(9,.0),f(11,-2),f(14,0))
    point(f(11,-1),17)


# The reed begins with a stop thrust, rises from beneath the other
# fencer's elbow, then disengages through a high outside line. The riposte
# starts as a slip past the shoulder. The lead knee comes through last.
ESTOC=[
 [(0,*RILL),(.089,20,19,53,.34,.22,-.28,-2),(.17,13,16,50,.29,.12,-.06,-6),
  (.217,8,16,47,.23,.02,.1,-6),(.27,23,11,45,.11,.08,-.24,-3),
  (.326,39,6,47,.028,.064,-.62,8),(.38,49,1,50,0.,0.,-.91,17),
  (.429,48,-1,50,-.024,-.038,-.98,18),(.505,41,-5,50,-.17,-.1,-.98,14),
  (.604,24,-11,47,-.74,-.16,-1.12,9),(.731,16,-4,45,-.58,-.16,-.81,3),
  (.87,23,7,49,-.13,.14,-.63,1),(1,*RILL)],
 [(0,*RILL),(.085,17,6,55,-.5,.34,-.81,-2),(.172,8,-11,42,-1.28,-.05,-1.33,-5),
  (.225,6,-14,35,-1.56,-.366,-1.47,-5),(.287,21,-20,35,-1.2,-.34,-1.23,-3),
  (.337,34,-13,42,-.57,-.19,-1.02,4),(.38,45,2,51,0.,0.,-.66,8),
  (.427,37,18,57,.58,.23,-.33,10),(.518,22,27,64,1.53,.61,.48,9),
  (.594,11,28,69,1.94,.72,.64,7),(.672,9,25,66,2.1,.84,.71,5),
  (.78,14,24,58,1.42,.84,.35,1),(.89,20,18,52,.36,.33,-.31,-1),(1,*RILL)],
 [(0,*RILL),(.098,16,17,60,.85,.66,.16,-2),(.168,5,21,65,1.81,.94,.71,-6),
  (.236,4,27,61,2.17,.49,1.1,-7),(.29,19,31,54,1.7,.3,.52,-1),
  (.335,38,19,46,.92,.16,-.04,7),(.38,48,3,44,0.,0.,-.69,13),
  (.432,35,-15,41,-1.12,-.062,-1.31,15),(.506,10,-22,37,-2.14,-.23,-1.91,13),
  (.59,5,-18,41,-2.34,-.24,-1.92,9),(.704,8,-13,49,-1.64,.18,-1.47,6),
  (.826,23,-1,57,-.51,.64,-.83,1),(.93,26,12,56,.19,.27,-.67,0),(1,*RILL)],
 [(0,*RILL),(.092,22,1,62,-.43,.39,-.91,-3),(.164,9,-15,59,-1.05,.26,-1.42,-7),
  (.238,4,-13,53,-.76,-.07,-1.22,-9),(.304,26,-9,48,-.41,.006,-.78,1),
  (.38,51,0,49,.0,.0,-.92,19),(.438,49,2,50,.09,.0,-.89,20),
  (.508,41,9,55,.35,.098,-.71,17),(.59,28,26,62,.93,.43,-.23,11),
  (.702,18,28,59,1.09,.51,.24,7),(.837,14,21,53,.71,.18,-.21,2),(1,*RILL)]
]

# Cut the rope diagonally. Catch the blade on the low side with the
# left hand, step through a long return and bring down the keel.
FALCHION=[
 [(0,*KEEL),(.09,8,24,57,1.61,.63,.6,-3),(.18,-6,25,69,2.39,.79,1.14,-6),
  (.244,5,29,71,2.46,.53,1.16,-6),(.307,26,27,61,1.46,.36,.43,0),
  (.35,36,13,53,.71,.21,-.19,7),(.38,44,2,45,0.,0.,-.84,11),
  (.428,36,-13,36,-.94,-.29,-1.21,14),(.506,15,-23,34,-1.91,-.39,-1.68,12),
  (.585,-3,-26,37,-2.46,-.28,-1.89,9),(.683,-1,-21,36,-2.22,-.19,-1.57,6),
  (.8,21,0,43,-.91,.039,-.83,1),(.905,24,12,46,.32,.28,-.34,0),(1,*KEEL)],
 [(0,*KEEL),(.085,26,7,41,-.14,.11,-.59,-1),(.15,14,-13,41,-1.23,-.22,-1.08,-4),
  (.217,-1,-22,36,-2.23,-.284,-1.72,-6),(.27,8,-25,38,-2.16,-.09,-1.79,-4),
  (.326,31,-16,45,-1.27,-.036,-1.34,4),(.38,44,1,49,0.,0.,-.67,10),
  (.433,31,25,56,1.29,.033,.21,13),(.507,5,32,63,2.36,.119,.99,11),
  (.576,-9,23,69,2.78,.41,1.31,9),(.664,-6,19,64,2.65,.53,1.33,6),
  (.762,-3,20,55,2.43,.63,1.19,3),(.876,11,23,46,1.29,.56,.52,1),(1,*KEEL)],
 [(0,*KEEL),(.076,8,26,58,1.83,.56,.66,-3),(.167,-2,18,75,2.69,.55,1.327,-7),
  (.239,9,18,87,2.13,1.24,.91,-9),(.281,17,13,91,1.4,1.53,.59,-7),
  (.321,29,7,77,.61,1.24,.06,2),(.358,41,4,62,.13,.57,-.48,11),
  (.38,45,1,47,.0,.0,-.81,16),(.418,42,-1,30,-.084,-.39,-1.03,18),
  (.496,34,-8,19,-.217,-.58,-1.19,16),(.603,30,-9,20,-.26,-.53,-1.19,14),
  (.707,23,-8,23,-.28,-.33,-.97,10),(.846,17,8,36,.37,-.08,-.49,4),
  (.94,17,18,42,.86,.27,-.17,0),(1,*KEEL)],
 [(0,*KEEL),(.1,21,7,43,-.17,.11,-.64,-2),(.18,8,-14,34,-1.62,-.21,-1.54,-8),
  (.23,-2,-18,28,-2.57,-.18,-1.92,-9),(.286,12,-21,29,-1.89,-.29,-1.47,-6),
  (.334,28,-18,37,-1.19,-.14,-1.18,7),(.38,48,0,44,0.,0.,-.61,14),
  (.432,28,27,52,1.49,.18,.39,18),(.507,1,24,66,2.69,.43,1.19,14),
  (.597,-5,21,72,2.97,.61,1.46,10),(.723,2,26,61,2.52,.47,.93,6),
  (.885,11,23,42,1.27,.14,.31,1),(1,*KEEL)]
]


def action(style,n,t,h):
    """Retarget shoulder, trunk, leading toe and weight transfer together."""
    smooth,pulse=h.smooth,h.pulse
    pose=h.ease_keys((ESTOC if style==1 else FALCHION)[n],t)
    guard=1.-smooth(t/.187)+smooth((t-.805)/.195)
    wind=pulse(t,.0,.215,.37)
    load=pulse(t,.198,.427,.923)
    plant=smooth((t-.129)/.248)*(1.-smooth((t-.619)/.371))
    lift=pulse(t,.09,.261,.371)
    recover=pulse(t,.62,.792,1.)
    brace=0.
    if style==1:
        if n in (0,3):
            # Extend the arm before driving from the ball of the foot.
            # The other hand uncoils along the line of the thrust.
            load=pulse(t,.234,.403,.851)
            fall=.29*wind+.49*load-.09*recover
            pitch=.66*load+.28*recover
            landing=10*lift+7*recover
            lead=46. if n==0 else 49.
            off=9.*wind+9.*recover
            heel=4.*wind+7.*recover
            hip=.27*wind-.53*load
            free=6.7+12*wind-39*load
            side=-16-7*wind-6*load
            elbow=48+12*wind+14*load
            twist=.09*wind-.19*load
            head=.17*wind-.14*load
        else:
            turns=1 if n==1 else -1
            arc=pulse(t,.233,.546,.93)
            fall=(.35+.23*turns)*wind+.22*load-.17*arc
            pitch=.49*load+.11*arc
            lead=32. if n==1 else 40.
            landing=6*lift+3*recover
            off=3*wind+11*arc
            heel=2*wind+6*arc
            hip=-turns*(.31*wind-.59*arc)
            free=6.7+7*wind-28*load
            side=-16-4*wind-18*load
            elbow=48+9*wind+6*load
            twist=-.17*turns*wind+.25*turns*arc
            head=.1*turns*wind-.19*turns*load
        sling=.26*wind+.79*pulse(t,.191,.47,.92)
    else:
        turns=1 if n in (0,2) else -1
        wind=pulse(t,.0,.227,.394)
        heave=pulse(t,.31,.523,.986)
        arc=pulse(t,.28,.539,.911)
        fall=.31*wind+.53*heave
        pitch=.74*heave
        lead=39.
        landing=9*lift+5*recover
        off=8.*wind+11.*arc
        heel=4.*wind+7.61*arc
        hip=turns*(.53*wind-.66*heave)
        free=6.7+9*wind-17*load
        side=-16-2*wind-11*arc
        elbow=48+12*wind+7*load
        twist=turns*(.21*wind-.33*arc)
        head=-turns*(.06*wind-.19*arc)
        brace=smooth((t-.046)/.108)*(1.-smooth((t-.424)/.219))
        if n==2:
            # Drop the front heel and drive the iron into the paving.
            brace=smooth((t-.007)/.144)*(1.-smooth((t-.717)/.18))
            fall=.22*wind-.524*pulse(t,.12,.27,.39)+.928*pulse(t,.335,.522,.897)
            hip=.59*wind-.39*load
            lead=43.
            landing=20.*pulse(t,.108,.254,.375)+5*recover
            heel=3*wind+10*arc
            head=-.19*wind+.28*arc
            twist=.19*wind-.17*arc
        sling=.19*wind+1.23*pulse(t,.234,.568,.984)
    return (*pose,wind,load,sling,fall,pitch,lead,plant,landing,off,heel,
            hip,free,side,elbow,twist,head,brace,pulse(t,.14,.36,.78),guard)


# The resting hand can turn the guard out between active strokes. These
# are angular offsets to the same right wrist, never a mirrored cel.
HAND=[
    [(.05,.06),(.02,.04),(-.15,.0),(-.21,-.19),(.03,.07),(.0,.09),
     (.0,.19),(.03,.17),(.11,.0),(.04,-.08),(-.26,-.37),(.45,-.04),
     (.11,.0),(.0,.06),(.0,.15),(.0,.12)],
    [(-.39,.06),(-.51,-.395),(-.57,-.608),(.06,-.369),(-.24,.006),
     (-.26,-.041),(-.19,-.03),(-.17,-.057),(-.36,-.089),(-.51,-.13),
     (.33,-.148),(.036,-.1),(-.16,-.052),(-.16,-.17),(-.25,-.11),(-.34,.0)]
]


# The enlarged portrait is a salute. Tilt the point a little higher
# in profile without moving the wrist or the fencer's opening strike.
SALUTE=[
    [(.09,.318),(.015,.227),(-.04,.132),(-.16,.22),(.08,.292),(.026,.18),
     (.0,.154),(.023,.321),(.15,.193),(.09,.066),(.0,.0),(.0,.0),
     (.0,.0),(.0,.0),(.0,.138),(-.08,.365)],
    [(.0,.0),(.06,.085),(-.12,.191),(.08,.185),(.04,.062)]+[(.0,.0)]*11
]


def parade(style,yaw,up,angle,guard,run,travel,salute=False):
    # Recover the screen heading from the avatar's ground rotation.
    i=round(atan2(sin(angle)*.685,cos(angle))*8/pi)%16
    a,b=HAND[style-1][i]
    if salute:
        dx,dy=SALUTE[style-1][i]
        a+=dx
        b+=dy
    mix=guard*(1.-run)*(1.-.33*travel)
    return yaw+a*mix,up+b*mix
