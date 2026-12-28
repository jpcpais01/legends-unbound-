"""Camera-free blade choreography for Bellwater and the Wreck.

The guard rolls with the whole forearm. Physical cross sections and
joint attachments live in blades.py and jointwork.py.
"""

# The rig's controls are the knuckles in body space (forward, right and
# height), yaw, pitch, chest rotation and displacement over the leading toe.
READY=(23,18,50,.51,.28,-.35,0.)
RILL=(24.,20.7,55.,.184,.195,-.512,.0)
KEEL=(19.4,29.,52.,.437,.487,-.087,.0)
LENGTHS=(79.,84.,81.)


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
            if n==3:
                # The free hand withdraws below the bow on the
                # inside slip, before the point lines up for the thrust.
                slip=pulse(t,.065,.201,.341)
                free-=22.6*slip
                elbow-=12.5*slip
                side-=5.1*slip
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
