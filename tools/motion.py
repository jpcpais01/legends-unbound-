"""Solve the Courier's motion in body space before any view is chosen.

X is forward, Y points out through the sword arm, Z points up. Moving the
observer is never allowed to change a pose, contact, or the weapon's size.
"""
from math import sin, cos, atan2, asin, hypot, pi, tau, sqrt
import sys
import edgework
from jointwork import Skeleton, wrist
WEAPON=0


def clamp(t):
    return max(0.,min(1.,t))


def smooth(t):
    t=clamp(t)
    return t*t*(3.-2.*t)


def pulse(t,l,m,h):
    return smooth((t-l)/(m-l))*(1-smooth((t-m)/(h-m)))


def ease_keys(keys,t):
    # Nonuniform Catmull-Rom interpolation through the contact poses.
    i=0
    while i<len(keys)-2 and t>keys[i+1][0]:i+=1
    k,j=keys[i:i+2]
    h=keys[max(0,i-1)]
    m=keys[min(i+2,len(keys)-1)]
    span=j[0]-k[0]
    u=clamp((t-k[0])/span)
    return [k[n]*(1-smooth(u))+j[n]*smooth(u)+u*(1-u)*((1-u)*(j[n]-h[n])*span/(j[0]-h[0])-u*(m[n]-k[n])*span/(m[0]-k[0])) for n in range(1,len(k))]
# All poses carry the weapon on the anatomical right. Coordinates relative to
# the pelvis: forward reach, lateral reach, elevation, yaw, pitch, torso, drive.
# The knuckles arrive slightly before the blade. Each cut passes through the
# locked heading at frame CONTACT, and leaves room on the other side to brake.
CONTACT=.38
READY=(23.5,23.,51.,.327,.308,-.35,0.)
ATTACK=[
 [(0,*READY),(.095,4,22,47,1.31,.10,.34,-3),(.19,-7,26,39,2.25,-.28,.88,-6),
  (.245,5,32,34,1.86,-.30,.72,-5),(.30,26,25,36,1.20,-.26,.15,1),
  (.345,39,15,41,.51,-.14,-.38,6),(.38,46,3,48,0,0,-.82,9),
  (.426,41,-10,57,-.72,.23,-1.16,11),(.49,23,-22,64,-1.54,.56,-1.37,10),
  (.595,7,-24,67,-2.14,.86,-1.53,7),(.7,12,-16,61,-1.94,.97,-1.17,5),
  (.84,22,7,48,-.31,.93,-.62,1.6),(.94,18,15,42,.36,.46,-.20,.2),(1,*READY)],
 [(0,*READY),(.1,22,-4,63,-.52,1.10,-.58,-1),(.2,8,-17,69,-1.94,.84,-1.36,-4),
  (.255,15,-18,64,-1.91,.54,-1.40,-4),(.302,28,-19,59,-1.27,.39,-1.29,-1),
  (.345,41,-10,61,-.58,.15,-1.01,5),(.38,45,2,57,0,0,-.63,7),
  (.45,30,26,42,1.02,-.26,.16,10),(.518,6,34,39,1.93,-.31,.74,8),
  (.62,-8,27,42,2.32,-.22,.96,6),(.78,-1,22,42,1.89,.1,.79,3),
  (.92,14,18,44,.68,.39,.11,.5),(1,*READY)],
 [(0,*READY),(.10,6,27,51,1.47,.37,.57,-3),(.205,-2,25,55,2.66,.14,1.50,-7),
  (.268,5,35,54,2.46,.06,1.23,-4),(.316,26,26,40,1.42,.022,.42,3),
  (.38,46,2,39,0,0,-.76,14),(.446,26,-26,39,-1.54,-.012,-1.61,15),
  (.53,-8,-26,49,-2.72,.24,-2.09,12),(.64,0,-22,59,-2.75,.72,-1.83,9),
  (.76,16,-14,57,-1.72,.92,-1.12,6),(.88,24,7,49,-.1,.69,-.38,2),(1,*READY)],
 # Reversal. Turn back into the strike from the left hip. The point
 # passes through deck level, chest height, then over the right shoulder.
 [(0,*READY),(.08,19,3,44,-.16,.02,-.64,-3),(.172,3,-14,34,-1.72,-.36,-1.48,-6),
  (.217,1,-17,30,-2.16,-.37,-1.61,-6),(.27,12,-19,29,-1.69,-.35,-1.42,-3),
  (.327,37,-12,32,-.79,-.32,-1.06,9),(.38,49,2,43,.0,.01,-.72,16),
  (.428,39,19,59,.62,.44,-.25,18),(.488,32,25,73,1.23,.79,.22,14),
  (.565,26,22,82,1.46,1.23,.46,9),(.657,19,23,71,1.58,1.1,.54,6),
  (.772,9,23,56,1.99,.23,.53,4),(.895,20,20,41,.79,.07,-.04,1),(1,*READY)]
]
FAN=[
 (0,*READY),(.116,8,26,52,1.14,.47,.35,-5),
 (.202,2,28,61,1.49,.86,.73,-9),(.26,10,26,61,1.29,.94,.46,-7),
 (.335,34,11,54,.54,.42,-.34,4),(.4,48,1,52,.0,.0,-.87,11),
 (.478,40,4,52,-.092,.07,-.95,9),(.56,30,7,56,-.11,.36,-.72,5),
 (.692,18,16,56,.29,.61,-.3,1),(.85,17,23,48,.66,.23,.09,-1),(1,*READY)]
NOVA=[
 (0,*READY),(.082,13,22,47,1.02,.58,-.16,-5),
 (.16,16,10,79,.87,1.31,-.34,-5),(.267,19,6,102,.6,1.86,-.27,-1),
 (.327,25,5,97,.21,1.24,-.38,1),(.406,38,5,68,.08,.19,-.71,7),
 (.48,34,5,47,.0,-.83,-.76,13),(.55,29,6,41,.0,-.93,-.7,12),
 (.625,30,6,52,.0,-.87,-.64,10),(.72,26,11,62,.17,-.39,-.49,4),
 (.823,24,16,63,.22,.52,-.31,1),(.921,20,19,56,.52,.53,-.23,-1),(1,*READY)]
# Raise the blade from its hanging run carry into a ready stance and back.
# Recoil is a free reaction. World simulation may leave this clip for any
# action without waiting for the sword to come back down.
RECOIL=[
 (0,*READY),(.12,14,16,56,.41,.69,-.19,-3),(.28,9,13,57,-.06,1.24,.04,-6),
 (.43,13,11,52,-.19,1.10,-.01,-5),(.74,19,16,46,.39,.59,-.24,-1),(1,*READY)]
# A short fencing pass. Throw the empty hand forward and let the sword
# stretch the line of the back before it comes up from the landing.
DODGE=[
 (0,*READY),(.089,16,24,39,.94,.18,-.21,1),
 (.183,3,28,32,1.56,-.06,.21,4),
 (.27,-8,26,34,2.38,-.13,.53,7),
 (.414,-15,21,41,2.98,.0,.73,10),(.55,-16,19,44,3.01,.028,.76,9),
 (.66,-14,22,37,2.63,-.056,.63,7),
 (.75,-1,25,29,1.88,-.11,.34,4),
 (.842,15,26,31,1.22,.0,-.01,2),
 (.923,23,21,39,.72,.24,-.36,0),(1,*READY)]


def passing_leg(t,side,stagger,spread):
    # Compress, drive the front knee past the belt, stretch the heel
    # towards the landing, then let the ankle roll under the ribs.
    if side==1:
        track=[(0,stagger,0,0),(.09,stagger-4.,2.,.14),
               (.224,8.,13.,.32),(.387,11.,19.,.5),
               (.51,23.,15.,.26),(.635,34.,8.,-.18),(.723,36.,.0,-.21),
               (.82,28.,.0,.07),(.93,stagger+1.,.0,.02),(1,stagger,0,0)]
    else:
        track=[(0,-stagger,0,0),(.119,-24.,.0,.46),
               (.264,-27.,4.,.89),(.417,-32.,10.,1.18),
               (.548,-31.,14.,1.12),(.72,-26.,10.,.79),
               (.851,-22.,2.,.37),(.937,-stagger-1.,.0,.09),(1,-stagger,.0,.0)]
    f,h,pitch=ease_keys(track,t)
    r=spread+(11.-spread)*pulse(t,.0,.37,1.)
    return f,side*r,max(0.,h),pitch


def stroke(n,t):
    """Body choreography of the chain and the reversal. The two hand positions,
    torso coil, weight transfer and support-foot pivot change together.
    t is shared with the collision sweep and the trail at export time.
    """
    if WEAPON:return edgework.action(WEAPON,n,t,sys.modules[__name__])
    wind=pulse(t,.0,.20,.37)
    load=pulse(t,.22,.46,.985)
    strike=pulse(t,.23,.38,.77)
    plant=smooth((t-.14)/.237)*(1-smooth((t-.67)/.33))
    toe=pulse(t,.10,.264,.378)
    leave=pulse(t,.65,.79,.99)
    sling=.18*wind+.95*pulse(t,.20,.53,1.)
    brace=0.
    if n==0:
        # Draw from the outside hip, rolled forward onto the right foot.
        fall=.31*wind+.23*load
        pitch=.46*load
        step=33.
        landing=7*toe+4*leave
        off=8.*wind
        height=3.5*wind
        hip=.19*wind-.17*load
        free=6.7+23*wind-26*load
        out=-16-7*wind-12*load
        elbow=48+2*wind+2*load
        twist=-.27*load
        head=.05*wind-.07*load
    elif n==1:
        # A tight rising pivot, left hand guarding the ribs, leading into
        # a backhand cut with a dipped shoulder and a compact recovery.
        heave=pulse(t,.05,.335,.60)
        fall=-.38*heave+.39*pulse(t,.38,.57,.99)
        pitch=.64*load
        step=25.
        landing=3*toe+5*leave
        off=7*wind+8*load
        height=5*wind+8*pulse(t,.31,.492,.635)
        hip=-.49*wind+.52*load
        free=6.7+8*wind-19*load
        out=-16-5*wind-16*load
        elbow=48+12*wind+3*load
        twist=.31*heave
        head=-.19*heave+.1*load
    elif n==2:
        # Coil into a deep, two-handed finishing cut. Unweight the
        # back heel and turn through the strike before coming upright.
        fall=.47*wind+.76*pulse(t,.22,.43,.915)
        pitch=.78*load
        step=40.
        landing=10*toe+7*leave
        off=4*wind+3*load
        height=4*wind+4*pulse(t,.38,.57,.78)
        hip=.71*wind-.82*load
        free=6.7+5*wind-15*load
        out=-16-9*wind-14*load
        elbow=48+8*wind+8*load
        twist=-.29*strike
        head=.17*wind+.04*load
        brace=smooth((t-.01)/.135)*(1.-smooth((t-.42)/.24))
    else:
        # Keep low until just before contact, extend the back ankle and
        # let the left hand open behind as the right follows the blade.
        wind=pulse(t,.0,.225,.47)
        load=pulse(t,.24,.393,.805)
        fall=.81*wind+.22*load-.585*pulse(t,.409,.564,.888)
        pitch=.79*pulse(t,.23,.438,.89)
        step=42.
        plant=smooth((t-.155)/.225)*(1.-smooth((t-.593)/.407))
        landing=12*toe+7*leave
        off=6*wind+9*pulse(t,.31,.544,.75)
        height=4*wind+13*pulse(t,.27,.437,.632)
        hip=-.49*wind+.47*pulse(t,.33,.51,.89)
        free=6.7+16*wind-34*pulse(t,.27,.451,.934)
        out=-16-4.*wind-12.*load
        elbow=48+4*wind-9*load+9*pulse(t,.44,.667,.89)
        twist=-.48*wind+.52*pulse(t,.38,.547,.892)
        head=.14*wind-.21*pulse(t,.29,.546,.854)
        sling=wind*.51+pulse(t,.24,.462,1.)
        brace=smooth((t-.046)/.088)*(1.-smooth((t-.27)/.12))
    # Keep every component in the hand-off. Re-evaluating the stance
    # on the following stroke causes a visible one-frame foot switch.
    return (*ease_keys(ATTACK[n],t),wind,load,sling,fall,pitch,step,plant,
            landing,off,height,hip,free,out,elbow,twist,head,brace,
            pulse(t,.14,.36,.78),1.-smooth(t/.20)+smooth((t-.78)/.22))


def segue(n,t):
    # The outgoing wrist keeps its velocity for the first few frames.
    # A gentle extension of the grip prevents the blade from folding
    # through the shoulder during the change of direction.
    a=stroke(n,CONTACT+(1.-CONTACT)/3.+t*.056)
    b=stroke(n+1,.19-(1.-t)*.048)
    mix=smooth(t)
    path=[v+(u-v)*mix for v,u in zip(a,b)]
    path[2]+=sin(t*pi)*(3.6 if n==0 else .7)
    # Lift the toe, never the dimensionless fraction of the stride.
    path[14]+=sin(t*pi)*2.1
    return path


def reach(shoulder,grip):
    v=[b-a for a,b in zip(shoulder,grip)]
    size=sqrt(sum(i*i for i in v))
    if size<.01:return grip
    extension=max(9.,min(size,37.1))
    return tuple(a+extension*b/size for a,b in zip(shoulder,v))


def foot_cycle(t,amount):
    # The contact segment is linear. Heel strike, toe off, recovery and reach
    # are not evenly spaced. A run has two flight intervals, a walk has none.
    extent=18.5+3.*amount
    contact=2.*extent/(64.69+(121.47-64.69)*amount)
    if t<contact:
        u=t/contact
        return extent*(1-2*u),0,.41*smooth((u-.69)/.31)-.18*(1-smooth(u/.15))
    u=(t-contact)/(1-contact)
    return ease_keys([(0,-extent,0,.41),(.135,-extent-5,4+6*amount,.53+.3*amount),
        (.31,-12-7*amount,9+13*amount,.6+.38*amount),
        (.51,-1,10+12*amount,.56),(.73,12+5*amount,7+6*amount,-.02),
        (.906,extent+2,3,-.24),(1,extent,0,-.18)],u)


def travel_grip(t,run):
    """Undelayed twist drives the shoulders, the point follows later."""
    beat=t*tau
    stride=cos(beat+.06)
    lag=cos(beat-.53)
    lift=43.+3.45*lag+run*(.12-2.95*stride)+1.55*sin(2*beat)
    forward=(15-8.8*stride)*(1.-run)+(-3.44-6.88*stride)*run
    lateral=21.4+1.29*sin(beat-.5)+run*1.1
    yaw=(.227+.117*lag)*(1.-run)+(2.963+.08*cos(beat-.45))*run
    pitch=(.154-.138*lag)*(1.-run)+(-.082+.113*sin(beat-.65))*run-.245*sin(run*pi)
    if WEAPON==1:
        # Keep the light estoc balanced just in front of the hip
        # through the first and final steps. The sword arm can relax
        # without dropping its high thrust guard all at once.
        forward+=(3.6+1.6*stride)*(1.-run)
        lift+=1.83*(1.-run)
        yaw-=.109*(1.-run)
        pitch-=.164*(1.-run)
        pitch+=.087*run
    if WEAPON==2:
        lateral+=4.4*(1.-run)
        # Let the weight settle before the final running step.
        load=(1.-run)**1.58
        lift+=4.6*load
        forward+=1.87*load
        yaw+=.117*(1.-run)
        pitch+=.24*(1.-run)
        pitch-=.065*run
    # Lead the turn outwards from the elbow. The pommel must orbit the
    # right thigh while the point turns from forward to trailing.
    arc=sin(run*pi)
    forward+=arc*(5.42+1.58*stride)*(1.-.56*run**2)
    lateral+=arc*(7.89-2.47*run)
    lift+=arc*(4.49-1.72*run)
    twist=(.32+.17*run)*stride+.09*run
    return forward,lateral,lift,yaw,pitch,twist,2.05*sin(beat+.67)


# Clip frames that replace the beginning of each action when it is
# launched from a sprint. The active edge and release keys stay identical.
MOVES=(0,1,2,3,'dash','fan','nova')
# Keep the original hit and release instants. Give the sleeve and
# the off-hand their own keys half-way through each fast sword arc.
SUB=2
STRIKE=25*SUB+1
STEPS=(4*SUB,5*SUB,5*SUB,5*SUB,3,4,5)
OFFSET=(2*SUB,0,0,0,0,0,0)
RATE=(.038/SUB,)*4+(1./11,1./15,1./25)


def overstep(t,run,travel,stagger,spread,side):
    """Project a foot on its return to stance. Keep one leg supporting
    the pelvis while the other recovers instead of sliding both together.
    """
    step,h,pitch=foot_cycle((t+(.5 if side<0 else 0))%1,run)
    lateral=6.15*side+1.4*cos(t*tau+.06)*min(1.,h*.1)
    if travel<1.:
        gap=hypot(step-stagger*side,lateral-spread*side)
        support=1 if t<.5 else -1
        # The free foot comes home first. The last foot rolls onto its
        # toe before following. Both retain the height of the live cycle.
        amount=clamp(1.34*travel-(.34 if support!=side else 0.))
        step=stagger*side+(step-stagger*side)*amount
        lateral=spread*side+(lateral-spread*side)*amount
        h=amount*h+(sin(pi*amount)**2)*min(6.,gap*.24)
        pitch=pitch*amount+(.22 if side<0 else -.1)*sin(pi*amount)
    return step,lateral,h,pitch



# A relaxed blade trails the hip. The heavy back of Stormkeel pulls
# down on the wrist. The stiffer estoc can be held farther from the boot.
REST=32
EASED=(0,4,5,6)
CARRY_BACK=[
    (-11.,17.2,40.,2.83,-.34),
    (-13.,18.5,42.,2.74,-.30),
    (-10.,19.5,39.,2.88,-.414),
]


def salute(base,amount,breath=.0,rock=.0):
    hf,hr,lift,yaw,up=CARRY_BACK[WEAPON]
    end=(hf+2.6*rock,hr+1.27*breath,lift+1.29*breath+.4*rock,yaw+.09*rock,up+.053*breath)
    hf,hr,lift,yaw,up=[q+(p-q)*amount for q,p in zip(base,end)]
    hr+=15.*sin(amount*pi)
    return hf,hr,lift,yaw,up



def solve(state,phase):
    if isinstance(state,str) and state.startswith("link"):
        if phase<=0.:return solve(int(state[-1]),CONTACT+(1.-CONTACT)/3.)
        if phase>=1.:return solve(int(state[-1])+1,CONTACT*.5)
    skeleton=Skeleton(WEAPON)
    # A running entry uses the same rig as its grounded counterpart.
    # Interpolate targets first, solve the two-bone chains only once.
    uncoil=False
    at_ease=state=='rest'
    rest_phase=phase*tau if at_ease else .0
    if at_ease:
        phase=.25
        state='kindle'
    through=state=='through'
    if through:
        # The last five steps carry the original stride through the
        # foot plant. The final cel shares a silhouette with run key 4.
        if phase>=1.:return solve('run',4./28.)
        entry=phase
        phase=(7.+4.*entry)/11.
        state='dash'
        runner=4./28.-.211*(1.-entry)
        blend=smooth((phase-.572)/.395)
    arriving=isinstance(state,tuple)
    if arriving:
        action_index,support=state
        uncoil=support==2
        if uncoil and phase==0.:return solve('rest',0.)
        state=MOVES[action_index]
        entry=phase
        runner=.071+.5*support+entry*.152
        phase=(OFFSET[action_index]+entry*STEPS[action_index])*RATE[action_index]
        blend=0. if uncoil else 1.-smooth(entry)
    elif not through:
        blend=0.
    getting=isinstance(state,str) and state.startswith("step")
    transition=isinstance(state,str) and state.startswith('carry')
    transfer=isinstance(state,str) and state.startswith('link')
    run=float(state[-1])/7 if transition else float(state=='run')
    travel=float(state[-1])/3 if getting else float(transition or bool(run) or state=='walk')
    greeting=state=='kindle'
    dash=state=='dash'
    swing=isinstance(state,int)
    spell=state in ('fan','nova','recoil')
    pose=swing or spell or dash or transfer
    beat=phase*tau
    breath=sin(beat) if state=='idle' else 0
    if at_ease:breath=.92*sin(rest_phase)
    rock=.5*(1.-cos(rest_phase))
    stride=cos(beat+.06) if travel else 0
    waiting=READY if greeting else (READY,edgework.RILL,edgework.KEEL)[WEAPON]
    hf,hr,lift,yaw,up,twist,drive=waiting
    wind=lunge=stream=dip=0.
    sway=-.5+1.12*breath
    cut=swing or transfer
    turn=hip_turn=nod=brace=0.
    guard=1.-smooth(phase/.20)+smooth((phase-.78)/.22) if pose else 1.
    if pose:
        if cut:
            action=stroke(state,phase) if swing else segue(int(state[-1]),phase)
            (hf,hr,lift,yaw,up,twist,drive,wind,lunge,stream,dip,heel_angle,
             lead,plant,foot_z,heel,heel_z,hip_turn,free,side,height2,turn,
             nod,brace,velocity,guard)=action
            if transfer:beat=(.57+.62*phase)*tau
        else:
            track=DODGE if dash else FAN if state=='fan' else RECOIL if state=='recoil' else NOVA
            arm_time=min(.58,phase) if through else phase
            if dash and arriving:
                # The running hand is already behind the hip. Carry it
                # directly over the back step, clear of the leading heel.
                arm_time=.27
                guard=0.
            hf,hr,lift,yaw,up,twist,drive=ease_keys(track,arm_time)
            if WEAPON:
                amount=1.-smooth(phase/.102)+smooth((phase-.837)/.163)
                arm=(hf,hr,lift,yaw,up,twist)
                hf,hr,lift,yaw,up,twist=[k+amount*(target-p) for k,target,p in zip(arm,waiting,READY)]
            wind=pulse(phase,.0,.20,.37)
            lunge=pulse(phase,.22,.46,.985)
            stream=.18*wind+.95*pulse(phase,.20,.53,1.)
            if dash:
                wind=.63*pulse(phase,.0,.13,.31)
                lunge=pulse(phase,.062,.36,.91)
                dip=.59*pulse(phase,.0,.157,.341)+.56*lunge+.98*pulse(phase,.5,.75,1.)
                stream=1.1*pulse(phase,.03,.429,1.)
                nod=.24*lunge+.19*dip
                turn=-.16*lunge+.11*dip
                drive+=1.44*lunge
            if state=='recoil':
                wind=pulse(phase,.0,.25,.93)
                lunge=0.
                stream=.36*wind
                dip=.37*wind
                nod=-.23*wind
                brace=.61*wind
            if state=='fan':
                # Gather behind the right shoulder, send the leading
                # hand out, and let the recoil fold the elbow back.
                wind=pulse(phase,.0,.217,.34)
                lunge=pulse(phase,.236,.423,.839)
                dip=.41*wind+.42*lunge
                stream=.93*pulse(phase,.226,.47,.846)
                hip_turn=.3*wind-.43*lunge
                turn=.086*wind-.12*lunge
                nod=-.107*wind+.23*lunge-.13*pulse(phase,.49,.59,.78)
            if state=='nova':
                # Both hands join on the grip. The trailing knee loads
                # under a raised sword before the weight drives down.
                wind=pulse(phase,.054,.244,.391)
                lunge=pulse(phase,.291,.51,.952)
                dip=.59*pulse(phase,.0,.085,.182)+.80*pulse(phase,.346,.53,.852)
                brace=smooth((phase-.047)/.172)*(1.-smooth((phase-.692)/.20))
                hip_turn=-.14*wind-.39*lunge
                hr+=7.*wind
                nod=-.25*wind+.40*lunge
                stream=1.04*pulse(phase,.091,.378,.906)
                turn=-.12*wind+.13*lunge
        sway+=1.84*twist+2.35*wind-2.85*lunge
    elif travel:
        own=travel_grip(phase,run)
        rest=(*waiting[:6],-.5)
        hf,hr,lift,yaw,up,twist,sway=[q+(p-q)*travel for p,q in zip(own,rest)]
    else:
        hf+=1.46*cos(beat-.15)
        lift+=1.34*breath+.66*sin(beat*2-.5)
        yaw+=.066*cos(beat-.42)
        up+=.082*sin(beat-.8)
        twist+=.061*sin(beat-.47)
    if not cut:
        free=(6.7+3.3*travel)-24*lunge+stride*(14+6*run)*travel+wind*11
        side=-16-6*(lunge+wind*.62)
        height2=48-4*travel+6*(lunge+wind*.62)+max(0,stride)*travel*(9+6*run)+breath*1.07
        if state=='fan':
            free,side,height2=ease_keys([(0,6.7,-16,48),(.192,31,-13,56),
                (.30,28,-19,52),(.43,-12,-27,46),(.57,-9,-24,42),
                (.77,4,-21,39),(1,6.7,-16,48)],phase)
        if dash:
            free,side,height2=ease_keys([
                (0,6.7,-16,48),(.164,21,-24,37),(.33,36.,-18,47.),
                (.493,41.,-12,54.),(.67,32,-14,47),
                (.78,22.,-18.,31.),(.93,8,-17.,43.),(1,6.7,-16,48)],phase)
    if greeting:
        # The right hand takes the edge away from the animal. Shift
        # weight onto the lead foot first, then offer the empty hand.
        lower=smooth((phase-.279)/.349)
        caress=smooth((phase-.65)/.35)
        reach_out=smooth((phase-.271)/.387)
        yield_arm=smooth(phase/.25)
        brace=0.
        if WEAPON and yield_arm<1.:
            rest=edgework.RILL if WEAPON==1 else edgework.KEEL
            hf+=rest[0]-READY[0]
            hr+=rest[1]-READY[1]
            lift+=rest[2]-READY[2]
            yaw+=rest[3]-READY[3]
            up+=rest[4]-READY[4]
        hf,hr,lift,yaw,up=salute((hf,hr,lift,yaw,up),yield_arm,breath,rock)
        lift-=11.*lower
        twist+=(.24-twist)*yield_arm+.27*lower+.09*caress
        nod=.23*yield_arm+.24*lower+.086*caress
        drive=2.75*lower-3.1*pulse(phase,.238,.335,.455)+1.2*caress
        sway+=1.36*lower
        free=6.7+40.5*reach_out+4.75*caress
        side=-16.+7.75*reach_out+1.4*caress
        height2=48.+4.4*sin(pi*reach_out)+.4*reach_out-1.6*caress
        beat*=.83
        if at_ease:
            beat+=rest_phase
            # Exhale into the supporting hip. The off arm swings in a
            # smaller arc than the laden wrist. Both boots stay planted.
            sway-=1.51*breath+1.23*rock
            drive-=2.2*rock
            free+=3.86*breath-1.6*rock
            side-=1.64*rock
            height2-=2.1*breath+2.6*rock
            twist-=.119*breath+.04*rock
            nod+=.072*sin(2.*rest_phase)-.14*rock
            turn+=.062*breath
    if uncoil:
        # A first cut, a step, a fan or a ground strike can start from
        # low guard without visiting the high, forward pointing idle.
        u=1.-smooth(entry)
        hf,hr,lift,yaw,up=salute((hf,hr,lift,yaw,up),u)
        if state=='nova':
            lift+=10.*sin(entry*pi)
            up+=.56*sin(entry*pi)
        twist+=(.24-twist)*u
        sway+=(-.5-sway)*u
        free+=(6.7-free)*u
        side+=(-16.-side)*u
        height2+=(48.-height2)*u
        nod+=(.23-nod)*u
        drive*=1.-u
        lunge*=1.-u
        turn*=1.-u
        dip*=1.-u
        brace*=1.-u
        stream*=1.-u
        wind*=1.-u
    if blend:
        old=travel_grip(runner,1.)
        goal=(hf,hr,lift,yaw,up,twist,sway)
        hf,hr,lift,yaw,up,twist,sway=[v+(u-v)*blend for u,v in zip(old,goal)]
        # Swing the fist out around the flank. The diagonal from a
        # trailing sprint carry to a backhand otherwise crosses the
        # ribcage and sends the elbow through its own pole.
        if state in (1,3):
            # A sprint carries the sword point-first behind the right
            # hip. Wind the long arc at an even rate around the flank.
            # Blending directly to a moving backhand concentrated the
            # entire turn into the two frames before it crossed the belt.
            ready_yaw=stroke(state,.19)[3]
            yaw=old[3]+(ready_yaw-old[3])*(.78*entry+.22*smooth(entry))
        if state in (1,3,'nova'):
            arc=sin(entry*pi)
            lane=max(.0,min(1.,.8-.048*hf))
            hf+=arc*(23.5 if state in (1,3) else 17.)
            hr+=arc*lane*(7. if state==1 else 4.)
            lift+=arc*(4.5 if state==1 else -3.)
            up+=arc*(.55 if state==3 else .22)
        ts=cos(runner*tau+.06)
        free+=(10+20*ts-free)*blend
        side+=(-16.-side)*blend
        height2+=(44+max(0,ts)*15.-height2)*blend
        drive*=1.-blend
        turn*=1.-blend
        nod*=1.-blend
        brace*=1.-blend
        stream*=1.-blend
        dip*=1.-blend
        wind*=1.-blend
        lunge*=1.-blend
    strain=lunge+wind*.62
    lean=4.35+travel*1.15+run*7.4+dip*13.8+8*lunge-5.*wind
    if cut:lean-=dip*6.8
    elif state=='recoil':lean-=11.*wind
    elif dash:lean+=4.5*lunge+3.*wind
    rise=43.6+1.74*travel-4.5*strain-12.4*dip+breath*.56
    if at_ease:lean-=1.8*rock
    if greeting:
        # Rest on the trailing knee. The final eight cels are a small
        # returnable caress from just above the nose to the near ear.
        lean+=9.9*lower+2.25*caress
        rise-=21.45*lower+.6*caress
        dip=.35*lower
    if dash:rise+=4.*lunge-2.63*dip
    if state=='nova':
        rise+=14.4*wind
        lean-=2.2*wind
    if state=='fan':lean+=3.8*lunge-4.1*wind
    if travel:rise+=travel*(-1.35-1.42*run)*cos(2*beat-1.43)
    if blend:
        run=blend
        rise+=(45.34-2.77*cos(2*runner*tau-1.43)-rise)*blend
        lean+=(12.9-lean)*blend
        # The coat keeps travelling after the shift in body weight.
        beat+=atan2(sin(runner*tau-beat),cos(runner*tau-beat))*blend
    hips=(drive,sway,rise)
    neck=(drive+lean,sway*.48,rise+26.2-3.5*strain-7*dip+breath*.75-run*2.5)
    skull=(neck[0]+1.3+strain*4+run*2.75,neck[1],
           neck[2]+13.8+(.67*cos(2*beat-1.5)*(travel+blend)))
    leg_angle=(-.17*stride)*travel+(.47*twist+hip_turn)*(1.-travel)
    if blend:leg_angle+=(-.17*ts-leg_angle)*blend
    stagger=14.75
    spread=10.4
    roll=wrist(WEAPON,state,phase,beat,run,travel,blend,entry if uncoil else 1.,brace)
    for j in [1,-1]:
        base=(drive-sin(leg_angle)*j*5.2,sway+5.25*j*cos(leg_angle),rise)
        lateral=spread*j
        if travel:
            step,lateral,height,pitch=overstep(phase,run,travel,stagger,spread,j)
        else:
            height=0
            step=stagger*j
            pitch=0
            if pose:
                if cut:
                    if j==1:
                        step+=(lead-stagger)*plant
                        height=foot_z
                        pitch=-.05*foot_z
                        lateral+=4.*lunge+hip_turn*7
                    else:
                        pitch=heel_angle
                        step+=heel-(17.-stagger)*lunge
                        lateral-=4*wind+hip_turn*6.
                        height=heel_z
                elif state=='recoil':
                    step-=4.*wind
                    if j==1:
                        pitch=-.34*wind
                        height=2.5*wind
                elif dash:
                    step,lateral,height,pitch=passing_leg(phase,j,stagger,spread)
                elif state in ('nova','fan'):
                    # Give the free knee and the trailing ankle separate
                    # paths. Both settle into the stance before release.
                    if state=='nova':
                        stretch=smooth((phase-.194)/.253)*(1.-smooth((phase-.697)/.26))
                        if j==1:
                            height=23.*pulse(phase,.107,.269,.453)+5.*pulse(phase,.69,.829,.959)
                            step+=stretch*(35.-stagger)
                            lateral+=5.*lunge
                            pitch=.31*wind-.19*pulse(phase,.31,.405,.478)
                        else:
                            height=11.*pulse(phase,.149,.296,.507)
                            pitch=.87*wind+.49*lunge
                            step+=5.*wind-(19.-stagger)*lunge
                            lateral-=2.6*wind+2.*lunge
                    elif j==1:
                        step+=(36.-stagger)*smooth((phase-.154)/.233)*(1.-smooth((phase-.591)/.322))
                        height=13.4*pulse(phase,.083,.237,.389)+6.4*pulse(phase,.62,.739,.917)
                        lateral+=5.9*lunge
                        pitch=-.28*pulse(phase,.221,.319,.393)
                    else:
                        pitch=.66*lunge
                        step+=3.6*wind-(21.-stagger)*lunge
                        lateral-=4.2*wind
        if greeting:
            plant=smooth((phase-.243)/.223) if j==1 else lower
            step+=((22.2 if j==1 else -19.)-step)*plant
            lateral+=(j*10.4-lateral)*plant
            height=7.*sin(pi*plant) if j==1 else 4.1*plant
            pitch=(.22*sin(pi*plant) if j==1 else .82*plant)
        if blend:
            before=overstep(runner,1.,1.,stagger,spread,j)
            after=step,lateral,height,pitch
            step,lateral,height,pitch=[p+(q-p)*blend for p,q in zip(after,before)]
            if not through:height+=3.*sin(pi*blend)
        posture=.41 if j==1 else 1.05-.49*lunge
        posture+=(.23-posture)*(travel+blend)
        skeleton.plant(j,base,(step,lateral,height),pitch,posture,travel,blend,lower if greeting else .0)
    drift=skeleton.balance()
    skeleton.body(hips+drift,neck+drift,skull+drift,stream,beat,twist,
                  leg_angle,dip,run,turn,nod,strain,breath)
    for j in (1,-1):
        upper=skeleton.shoulder(j)
        if j==1:
            grip=(drive+hf,hr,lift)+drift
            grip=reach(upper,grip)
            length=edgework.LENGTHS[WEAPON]
            # Keep the actual tip out of the deck. The Sunburst plunge
            # sinks the blade progressively to its rune, then draws it out.
            if state=="nova" and up<-.1:
                length=min(length,grip[2]/-sin(up))
            else:
                up=max(up,-asin(clamp((grip[2]-2.75)/length)))
            stroke_axis=(cos(yaw)*cos(up)*length,sin(yaw)*cos(up)*length,length*sin(up))
            if state=='nova':
                # Plant the point in the rune until the second push.
                weight=smooth((phase-.384)/.093)*(1.-smooth((phase-.601)/.123))
                target=(80.,4.,.0)
                stroke_axis=tuple(k+weight*(b-h-k) for k,b,h in zip(stroke_axis,target,grip))
                # During the plant the visible endpoint is exactly the
                # intersection with the floor. The rest of the same steel
                # continues beneath it, including as the tip emerges.
                length=edgework.LENGTHS[WEAPON]
                portion=length/sqrt(sum(x*x for x in stroke_axis))
                if stroke_axis[2]<0.:
                    portion=min(portion,-grip[2]/stroke_axis[2])
                stroke_axis=tuple(x*portion for x in stroke_axis)
            skeleton.blade(grip,stroke_axis,roll,yaw,up)
        else:
            target=(drive+free,side,height2)+drift
            grip=reach(upper,target)
            if brace>0.:
                anchor=skeleton.second()
                # Reach in front of the ribs to take the second grip.
                # Passing straight from hip to hilt puts the free hand
                # inside the jacket halfway through a two-handed raise.
                x,y,z=grip+(anchor-grip)*brace
                width=abs(grip[1]-anchor[1])
                lead=min(28.,max(.0,neck[0]+drift[0]+23.-x,upper[0]+16.-x))
                grip=(x+sin(pi*brace)*min(1.,width*.05)*lead,y,z)
        skeleton.arm(j,grip,brace,greeting,caress if greeting else 0.,turn)
    return skeleton


STATES=([('idle',40),('walk',28),('run',28),(0,STRIKE),(1,STRIKE),(2,STRIKE),(3,STRIKE),
         ('dash',12),('fan',16),('nova',26)]
        +[('carry'+str(i),12) for i in range(1,7)]
        +[('step1',12),('step2',12),('link0',9),('link1',9),('recoil',9)]
        +[((action,foot),count) for foot in range(2) for action,count in enumerate(STEPS)]
        +[('through',5),('kindle',33),('rest',REST)]
        +[((action,2),STEPS[action]) for action in EASED])


def at_time(state,n,j):
    if isinstance(state,int):
        first=10*SUB
        return CONTACT*j/first if j<=first else CONTACT+(1-CONTACT)*(j-first)/(n-first-1)
    cyclic=state in ('idle','walk','run','rest') or str(state).startswith(('carry','step'))
    return j/n if cyclic or isinstance(state,tuple) else j/(n-1)
