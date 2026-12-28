"""An articulated, right-handed model for both the Spire and the turntable."""
from math import sin,cos,pi,sqrt
import numpy as np
from scipy.spatial.transform import Rotation

(BLADE, HIPS, CHEST, HOOD, COLLAR, THIGH, SHIN, BOOT,
 LEFT_THIGH, LEFT_SHIN, LEFT_BOOT, SLEEVE, ARM, SHOULDER, HAND,
 LEFT_SLEEVE, LEFT_ARM, LEFT_SHOULDER, LEFT_HAND, SKIRT, LEFT_SKIRT,
 SATCHEL, COIF, JOINTS)=range(24)

# Wrist pronation in radians along each fencing phrase. Positive tips
# the cutting edge towards the wielder's right. Starcut has a second
# sharpened edge. Stormkeel has to turn over to lead with its belly.
HOLD=(.258,-.31,-.068)
HANG=(.32,-.243,.23)
ROLL=[
    [(.21,.32,1.21,.77),(.235,.29,1.265,.64),
     (.248,.37,1.51,.91),(.213,.327,-.98,-.53)],
    [(.219,.343,-.581,-.36),(.221,.305,-1.19,-.71),
     (.226,.334,-1.46,-.93),(.147,.314,.32,.49)],
    [(.23,.331,-1.27,-.88),(.196,.319,1.667,1.24),
     (.232,.311,-.136,-.349),(.213,.314,1.675,.64)]
]


def smooth(t):
    t=min(1.,max(.0,t))
    return t*t*(3.-2.*t)


def turn(sword,i,t):
    start,high,attack,catch=ROLL[sword][i]
    hold=HOLD[sword]
    preload=hold*.83+.37*attack
    def move(lo,hi):return smooth((t-lo)/(hi-lo))
    w=hold+(preload-hold)*move(.0,start)
    w+=(attack-preload)*move(start,high)
    w+=(catch-attack)*move(.455,.642)+(hold-catch)*move(.642,.951)
    return w


def wrist(slot,state,t,beat,run,travel,blend,uncoil,brace):
    hold=HOLD[slot]
    low=HANG[slot]
    if isinstance(state,int):
        angle=turn(slot,state,t)
    elif state.startswith('link'):
        i=int(state[-1])
        a=turn(slot,i,.38+.62/3.+t*.056)
        b=turn(slot,i+1,.19-(1.-t)*.048)
        angle=a+(b-a)*smooth(t)
    elif state=='kindle':
        angle=hold+(low-hold)*smooth(t/.25)
    elif state=='nova':
        angle=hold*(1.-brace)+brace*(.42*cos(t*6.28)-.1)
    elif state=='fan':
        angle=hold+(-1.06-hold)*smooth(t/.35)*(1.-smooth((t-.512)/.368))
    elif state=='dash':
        angle=hold+(.78-hold)*sin(t*pi)**2
    elif state=='recoil':
        angle=hold-.68*sin(t*pi)
    elif travel>0.:
        sway=.16*cos(beat+.35)+.05*sin(beat*2)
        angle=hold+(low-hold)*run+.17*sin(pi*run)+sway*travel
    else:
        angle=hold+.203*sin(beat-.76)+.043*sin(beat*2.)
    angle+=(low-angle)*blend
    return low+(angle-low)*smooth(uncoil)


def rot(yaw=.0,pitch=.0,roll=.0):
    """X forward, Y right, Z up. Positive pitch raises the blade."""
    return Rotation.from_euler('ZYX',(yaw,-pitch,roll)).as_matrix()


def unit(v):
    u=np.linalg.norm(v)
    assert u>1.e-7
    return v/u


def frame(x,y,z):
    return np.column_stack((x,y,z))


def vertical(up,across):
    z=unit(up)
    x=unit(np.cross(across,z))
    return frame(x,np.cross(z,x),z)


def lengthwise(start,end,across,span):
    # Local +Z points from the distal joint toward the proximal one.
    d=np.subtract(start,end)
    z=unit(d)
    x=unit(np.cross(across,z))
    return frame(x,np.cross(z,x),d/span)


def bend(start,end,toward,span):
    d=np.subtract(end,start)
    extension=unit(d)
    across=unit(np.cross(extension,toward))
    pole=np.cross(across,extension)
    joint=(start+end)*.5+pole*sqrt(max(.025,span*span-np.dot(d,d)*.25))
    return joint,across


def rotate_to(start,end,v):
    # Parallel transport about the rest vector. A fixed world-space
    # pole flips as a recovering fist passes directly through the pole.
    axis=np.cross(start,end)
    w=np.cross(axis,v)
    return v+w+np.cross(axis,w)/max(.00001,1.+np.dot(start,end))


def axis_angle(a,b,t):
    if t<.0001:return a
    if t>.9999:return b
    arc=Rotation.from_matrix(a.T@b).as_rotvec()
    return a@Rotation.from_rotvec(arc*t).as_matrix()


class Skeleton:
    def __init__(self,slot):
        self.slot=slot
        self.joints=np.zeros((JOINTS,3,4),dtype='f')
        self.pads={}
        self.legs={}
        self.soles={}
        self.support=.0

    def put(self,bone,p,basis):
        self.joints[bone,:,:3]=basis
        self.joints[bone,:,3]=p

    def body(self,hips,neck,skull,stream,beat,twist,leg_angle,dip,run,turn,nod,strain,breath):
        hips=np.array(hips)
        neck=np.array(neck)
        self.put(HIPS,hips,rot(leg_angle,.0,.057*sin(beat)*run))
        transverse=np.array([-sin(twist),cos(twist),(.153*twist+1.032*turn)])
        chest=vertical(neck-hips,transverse)
        chest[:,2]=(neck-hips)/26.
        self.put(CHEST,hips,chest)
        for side in (-1,1):
            self.pads[side]=neck+10.65*side*transverse
        # The eyes look over the leading shoulder. The trailing fold
        # follows a little later and lifts slightly in a sprint.
        tilt=.02+.105*run+.154*dip+.089*strain-.039*breath+nod
        head=rot(.15*twist,.258-.76*tilt,-.08*turn+.034*sin(beat))
        self.put(HOOD,skull,head)
        self.put(COIF,skull,head@rot(.085*sin(beat-.6),-.051*run+.053*sin(beat)))
        collar=rot(.31*twist,-tilt*.47)
        self.put(COLLAR,skull+collar@(0,0,-10.51),collar)
        self.knot=np.array(skull)+collar@(-10.2,-.52,-8.63)
        for j,index in [(1,SKIRT),(-1,LEFT_SKIRT)]:
            flutter=sin(beat-.5*j+1.3)
            spread=.156+.102*flutter*run+.055*stream
            position=hips+rot(leg_angle)@(-4.,5.74*j,-1.8)
            self.put(index,position,rot(leg_angle*.83+spread*j,
                -.33-.61*run-.76*stream-.063*flutter,.21*j+.13*sin(beat+j)))
        bag=rot(leg_angle)
        self.put(SATCHEL,hips+bag@(2.,-10.14,-1.72),bag@rot(.0,-.093*strain,.106*run*sin(beat)))

    def shoulder(self,j):
        return self.pads[j]

    def blade(self,grip,axis,roll,yaw,up):
        # Around the zenith, yaw must remain the wrist's chosen tangent.
        # Taking the yaw of the projected tip here would flip the guard.
        x=unit(np.array(axis))
        y=unit(np.cross(rot(yaw,up)[:,1],x))
        z=np.cross(x,y)
        self.hilt=frame(x,y,z)@rot(.0,.0,roll)
        self.grip=np.asarray(grip)
        self.point=self.grip+axis
        self.put(BLADE,grip,self.hilt)
        self.put(HAND,grip,self.hilt)

    def second(self):
        return self.grip-self.hilt[:,0]*(10.4 if self.slot==2 else 9.64)

    def arm(self,j,grip,brace,greeting,caress,turn):
        shoulder=self.pads[j]
        grip=np.array(grip)
        # Swing the pole with the reach instead of projecting it from
        # a stationary point. The elbow keeps its side of the wrist as
        # the hand moves past the hip on the return from a run.
        reach=np.linalg.norm(grip-shoulder)
        d=unit(grip-shoulder)
        if reach>37.1:
            # Let the shoulder slide forward as it braces under the
            # second hand, without stretching either forearm.
            shoulder=shoulder+d*(reach-37.1)
            self.pads[j]=shoulder
        rest=unit(np.array((.32,.0,-.96) if j==1 else (-.11,.21,-.97)))
        # Raise and lower the hand over the open side of the sleeve.
        # Going straight from the dropped arm to an overhead reach
        # makes the elbow invert when the two directions are opposite.
        lift=smooth((d[2]+.45)/.77)
        guide=unit(rest*(1.-lift)+np.array((.87,.36*j,-.58))*lift)
        pole=rotate_to(rest,guide,np.array((-1.,j*.53,-.42)))
        normal=rotate_to(guide,d,pole)
        elbow,across=bend(shoulder,grip,normal,18.6)
        index=SLEEVE if j==1 else LEFT_SLEEVE
        self.put(index,elbow,lengthwise(shoulder,elbow,across,18.6))
        self.put(index+1,grip,lengthwise(elbow,grip,across,18.6))
        outer=rot(.18*turn,.0,-.14*j)
        self.put(index+2,shoulder,outer)
        if j<0:
            self.support=brace
            self.left=grip
            palm=rot(.21+.39*turn,-.27,-1.34)
            if greeting:
                palm=axis_angle(palm,rot(.21,-.19-.26*caress,-1.52),smooth(caress+.35))
            self.put(LEFT_HAND,grip,axis_angle(palm,self.hilt,brace))

    def plant(self,j,hip,foot,pitch,posture,travel,blend,kneel):
        index=THIGH if j==1 else LEFT_THIGH
        pole=np.array((1.,posture*j,.10))
        yaw=(.13 if j==1 else -.71)*(1.-min(1.,travel+blend))+.064*j
        orientation=rot(yaw,-pitch)
        root=np.asarray(foot,float)
        # With one end of the sole planted the other can leave the ground.
        # Preserve the recorded contact beat when the heel is raised.
        root[2]=max(root[2],min(7.,max(-4.2*sin(pitch),8.1*sin(pitch))))
        ankle=root+orientation@(.0,.0,5.75)
        self.legs[j]=(index,np.array(hip),ankle,pole,kneel)
        sole=8.1 if pitch>=0. else -4.2
        contact=root+orientation@(sole,.0,.0)
        self.soles[j]=np.array([*(root+orientation@(1.6,.0,.0))[:2],max(.0,min(contact[2],foot[2]))])
        self.put(index+2,root,orientation)

    def balance(self):
        # The planted soles define two reach spheres. Project the pelvis
        # inside both while the legs exchange the load. Translating the
        # pelvis as a unit prevents either thigh from stretching against
        # an already planted boot during a recovery.
        drift=np.zeros(3)
        limit=44.71
        for _ in range(8):
            previous=drift.copy()
            for _,hip,ankle,_,_ in self.legs.values():
                d=hip+drift-ankle
                reach=np.linalg.norm(d)
                if reach>limit:drift-=(reach-limit)*unit(d)
            if np.linalg.norm(drift-previous)<.00001:break
        for j,(index,hip,ankle,pole,kneel) in self.legs.items():
            hip+=drift
            knee,across=bend(hip,ankle,pole,22.45)
            if kneel>0 and j<0:
                centre=(hip+ankle)*.5
                d=unit(ankle-hip)
                span=np.linalg.norm(knee-centre)
                drop=unit((.0,.0,-1.)+d*d[2])
                lateral=unit(np.cross(d,drop))
                a=np.clip((centre[2]-5.4)/(span*(-drop[2])),.0,1.)
                bend_to=drop*a+sqrt(1.-a*a)*lateral
                knee=centre+span*unit((1.-kneel)*unit(knee-centre)+kneel*bend_to)
                across=unit(np.cross(d,knee-centre))
            # The patella plate faces the bend. The lower limb's outward
            # axis is opposite the elbow pole used by the arms.
            self.put(index,knee,lengthwise(hip,knee,-across,22.45))
            self.put(index+1,ankle,lengthwise(knee,ankle,-across,22.45))
        return drift
