"""An Ember Choir falconer in beaten pewter. The glove opens around a
little coal heater in the palm. Hands on the two arms are asymmetric.
"""
import numpy as np
from math import cos,sin,pi,tau
from goldsmith import Model,ellipse
from spectra import (SOOT,SHADOW,HIDE,HORN,ARMOR,GUM,FLINT,HALF,GROUND,
                      GEM,EYE,ENAMEL,DEEP,WARM,THREAD,SURFACE,SILVER,INLAY,TEETH,GLOW)
from raiment import hoop,cord,stone,plume
from opals import trunk,crystal,eye,tuft,flame


def devil(m):
    m.bone=1
    m.layer=5
    # The upper muzzle is separate from the moving jaw and serrated cheek plates.
    trunk(m,[SHADOW,HIDE,WARM,WARM,WARM,SHADOW],[
        (-15.,0,1.1,5.1,7.03),(-9.,0,1.,11.1,12.7),(-1.,0,1.,13.62,14.1),
        (6.,0,-.7,12.,11.82),(11.3,0,-1.,8.81,10.05),
        (13.7,0,-2.16,7.61,6.11),(15.1,0,-3.3,4.2,3.83)],12,.054)
    # A divided iron mask. The crown sweeps out into a pair of fluted
    # horns. The right temple was mended with a little rolled band.
    m.oval(SHADOW,(9.61,.0,1.92),(4.52,10.21,6.02),n=10,sides=5)
    for s in (-1,1):
        f=lambda x,y,z:(x,s*y,z)
        tuft(m,GUM,f(-3.,8.,.0),f(-11.1,16.3,1.71),f(-17.,21.9,7.5),4.21,f(.5,.4,.75),WARM,.14)
        cord(m,ENAMEL,[f(-3.,11.,2.74),f(-10.,16.71,4.76),f(-16.5,21.21,7.04)],
             [.58,.91,.11],.083)
        for i in range(3):
            tuft(m,GROUND,f(-1.,5.+3*i,4.-3*i),f(-11.,8.+2.7*i,.0-2*i),
                 f(-17.+i,12.+2.3*i,-11.-4.*i),4.07,f(.0,.85,.39),HIDE)
        # Horns have a sharp inside edge and a double ridge facing out.
        tip=(-8.7 if s>0 else -6.71,16.35*s,24.21 if s>0 else 21.63)
        path=[f(4.4,6.41,7.6),f(3.21,9.3,10.47),f(.46,12.3,14.8),
              f(-3.74,14.9,18.79),tip]
        m.tube(FLINT,path,[4.27,5.21,3.91,2.77,.16],n=7,light=.03,smooth=False)
        cord(m,SILVER,np.array(path)+np.array([[2.6,.0,1.1],[3.3,1.23*s,1.7],
             [2.91,1.4*s,1.61],[1.8,.93*s,1.2],[.0,.0,.0]]),[.47,.93,.87,.61,.09],.124)
        m.tube(INLAY if s>0 else SHADOW,[f(2.4,10.2,11.67),f(1.71,11.06,12.6)],
               [5.26,5.03],n=8,light=.114,caps=False)
        # The eyes form two strongly slanted slits.
        eye(m,f(10.39,7.94,.83),f(.92,.44,.28),f(.49,-.91,-.56),5.03,2.5,pupil=False)
        tuft(m,ARMOR,f(13.62,1.91,1.32),f(7.01,8.94,6.41),
             f(-2.61,14.61,12.14),3.24,f(.73,.71,.42),SILVER,.084)
        tuft(m,FLINT,f(2.14,12.7,1.26),f(6.31,11.93,-3.11),
             f(10.64,9.46,-10.54),3.16,f(.43,.71,-.19),ARMOR)
        cord(m,SOOT,[f(12.11,.0,-3.61),f(15.71,3.67,-4.04),f(11.62,7.62,-1.88)],.93)
        m.oval(SOOT,f(15.13,3.32,-3.68),(1.54,1.61,.87),n=6,sides=4)
        cord(m,TEETH,[f(13.4,.74,2.38),f(15.46,1.24,-1.16),f(15.97,.91,-2.93)],
             [.22,.86,.27],.034)
        for i in range(3):
            x=15.-i*.63
            y=1.48+2.55*i
            flame(m,TEETH,f(x,y,-5.27),f(x+.61,y+.23,-10.1-(i==2)*2.1),1.69,
                  (1.11,s*.07,.7),.192)
        # Temple hinge studs and the dip in the back of the helmet.
        stone(m,f(-3.,13.38,4.),f(.0,1.,.04),3.11,2.16,INLAY,SHADOW)
        cord(m,FLINT,[f(-.61,6.41,13.4),f(-5.4,9.,11.57),f(-9.31,8.71,6.4),f(-14.53,5.44,2.11)],
             [1.32,1.71,1.47,.23],.111)
    tuft(m,FLINT,(10.,0,3.41),(7.81,.0,11.87),(-4.33,.0,18.4),4.42,(.47,.0,.76),ARMOR)
    stone(m,(10.53,.0,8.63),(.82,0,.62),5.38,3.88,EYE,INLAY)
    crystal(m,(7.,.0,12.),(5.5,.0,18.74),2.82,.33,EYE,GLOW)
    m.bone=2
    m.layer=6
    m.oval(SOOT,(8.57,.0,1.03),(7.48,8.12,3.11),n=9,sides=5)
    m.oval(GUM,(9.63,.0,3.27),(6.,6.19,1.77),n=8,sides=4)
    trunk(m,[HIDE,WARM,GUM],[(.0,.0,.0,8.41,4.16),(5.,0,-1.4,8.81,3.71),
          (14.,0,-1.21,7.12,3.16),(17.,.0,-.37,4.71,2.83)],n=9,light=.066)
    for s in [-1,1]:
        flame(m,HORN,(13.4,s*6.4,1.37),(16.4,s*6.86,5.97),1.43,(1.1,.64*s,1.67),.133)
    stone(m,(16.47,.0,-1.16),(.93,.0,-.32),2.41,2.,GEM,ARMOR)


def cowl(m):
    m.bone=0
    m.layer=4
    m.shell([HIDE,WARM,GUM,WARM,DEEP], [hoop(z,x,w,d,n=12)
        for z,x,w,d in [(-2.,8.,9.,.0),(5.,8.7,10.,.0),(15.,12.,13.5,.0),
                 (25.,15.4,17.1,1.),(31.,14.1,15.2,2.),(35.,8.,10.,4.)]],.152,caps=True)
    for s in [-1,1]:
        for i in range(3):
            # Curved ribs on the breast, peeking out beneath the harness.
            a=13.01+5.24*i
            cord(m,WARM,[(.0,(13.8+i)*s,a+2.1),(8.2,(10.6+1.23*i)*s,a+.42),
                 (11.01+2.17*i,4.44*s,a-3.77)],[1.31,1.68,.37],.16)
        strap=[(8.,7.14*s,4.7),(12.47,6.41*s,12.51),(16.11,.0,23.41),
               (13.21,-8.44*s,30.77),(4.61,-10.8*s,34.53),(-5.01,-11.03*s,32.14)]
        m.tube(HALF,strap,2.59,1.16,n=7,normal=(1.,.0,.0),light=.06)
        cord(m,THREAD,np.array(strap)+(1.32,.81*s,.32),.58,.116)
        for i in range(3):
            crystal(m,(-1.,s*(9.+i),20.+4.*i),(-15.2+i*3.,s*18.,26.+7.*i),
                    4.+.31*i,i*.84,FLINT,SILVER)
    for i in range(4):
        z=30.-6.4*i
        m.oval(HIDE,(-11.+i,.0,z-2.),(8.33,9.43,5.18),n=9,sides=4)
        tuft(m,ARMOR,(-9.+i,.0,z),(-17.+1.72*i,.0,z+2.33),
             (-23.+i*2.7,.0,z+8.),4.34,(-1.,0,.75),SILVER,.11)
    stone(m,(16.83,0,23.41),(1,0,.1),6.31,5.,EYE,THREAD)
    m.bone=3
    m.layer=7
    m.shell([SHADOW,HALF,THREAD,HALF,GROUND,HALF,INLAY],
        [hoop(z,r,1.24*r,n=14,fold=lambda a:1.04*sin(2*a+.13*z)) for z,r in
            [(-6.,8.96),(-4.,11.31),(-2.63,11.83),(-1.11,11.81),
             (1.51,11.4),(3.04,11.49),(5.4,10.7),(6.8,10.01)]],.12,caps=True)
    for k in range(9):
        a=k*tau/9.
        stone(m,(11.97*cos(a),14.66*sin(a),.48+sin(2*a)),
              (cos(a),sin(a),-.04),2.3,2.64,INLAY,SHADOW,height=.22)
    stone(m,(12.79,0,1.),(1,0,.0),5.66,4.58,GEM,INLAY)
    for s in (-1,1):
        tuft(m,HALF,(.0,10.63*s,.0),(-5.1,13.26*s,-5.3),(-11.,14.7*s,-16.47),4.49,
             (.09,s,.17),THREAD,.08)
    for i in range(3):
        m.bone=4+i
        m.lathe([GUM,WARM,GUM],[(-14.5,4.23-.84*i),(-8.,4.07-.86*i),
                                 (-3.,4.49-.74*i),(.0,3.67-.72*i)],n=8,light=.152)
        if i==1:
            m.lathe([SHADOW,INLAY,GUM],[(-5.,3.91),(-3.41,4.1),(-1.9,4.1),(-1.7,3.74)],8,.09)
    tuft(m,FLINT,(-9.,0,.0),(-14.,.0,.0),(-22.,.0,.0),4.17,(0,1,.0),EYE,.11)


def grip(m,s,n):
    m.layer=12 if s==1 else 13
    m.bone=n
    m.shell([HIDE,GUM,WARM,SHADOW,ARMOR],[
            hoop(z,r,r,n=9) for z,r in [(-2.,5.),(2.,6.36),(4.,6.23),(16.,6.8),(19.,7.3),(25.,5.6)]],
            .1,caps=True)
    m.oval(FLINT,(.0,.0,20.),(8.68,8.37,8.48),.15,n=9,sides=5)
    for k in (0,1):
        tuft(m,ARMOR,(3.,4.*s,20.+k),(-4.,8.01*s,19.1+3.*k),
             (-14.,8.*s,14.+11.*k),4.21,(.0,s,.4),SILVER,.074)
    m.bone=n+1
    heater=s>0
    m.shell([SHADOW,THREAD if heater else FLINT,HALF,HIDE,ARMOR,SHADOW,FLINT,INLAY if heater else ARMOR,HIDE],[
            hoop(z,r,.97*r,n=9) for z,r in [(1.06,3.54),(3.41,5.37),(4.64,5.48),(7.,5.7),
                (15.,7.),(16.,7.43),(17.,7.63),(20.,7.82),(21.,7.51),(25.41,5.6)]],.057,caps=True)
    for k in (-1,1):
        tuft(m,FLINT,(2.,5.34*k,7.),(.0,7.11*k,15.),(-2.,8.4*k,26.8),
             3.13,(.24,k,.17),EYE if heater else SILVER,.073)
    stone(m,(4.,5.97*s,12.),(.44,s,.0),4.4,3.2,GLOW if heater else GEM,INLAY)
    m.bone=n+2
    # A forked wrist guard lets four separately posed talons spread
    # around a bird of fire without breaking through the palm.
    trunk(m,[GUM,HALF,WARM,HIDE],[(-1.,0,0,4.1,4.61),(3.,0,0,5.61,4.74),
        (8.,0,.0,7.51,4.67),(11.,0,0,6.61,3.91),(13.,0,0,5.61,2.7)],n=10,light=.127)
    if heater:
        stone(m,(8.,.0,4.46),(.0,.0,1.),5.66,4.44,EYE,THREAD,up=(1.,0,0))
        for i in (-1,1):
            cord(m,INLAY,[(.0,i*3.71,2.71),(3.84,i*5.61,1.89),(11.,i*6.2,1.41)],.846,.073)
    for k in range(4):
        m.bone=n+3+k
        trunk(m,[GUM,WARM,GUM],[(.0,.0,.0,1.52,1.57),(2.81,.0,.2,2.11,2.28),
            (7.07,.0,.21,1.66,1.78),(9.1,.0,1.11,1.03,1.17)],n=6,light=.147)
        flame(m,SILVER if k%3==0 else HORN,(7.26,0,.53),(12.61-k*.29,.0,5.16),1.64,(1.,s*.13,.09),.141)
        m.oval(THREAD if heater else HIDE,(4.,.0,.01),(1.,2.,2.16),.08,n=5,sides=3)
    m.bone=n+7
    m.tube(WARM,[(.0,.0,.0),(5.,-.46*s,.2),(7.,-1.42*s,1.86)],[2.43,2.68,1.94],n=7,light=.14)
    flame(m,HORN,(5.83,-1.13*s,1.31),(10.,-1.27*s,5.17),1.77,(1.,.0,.14),.196)


def boot(m,s,n):
    m.bone=n
    m.layer=8 if s>0 else 9
    m.shell([WARM,GUM,HALF,HIDE,HALF,GROUND],
          [hoop(z,r,.93*r,n=10) for z,r in [(-1.,6.01),(4.,6.28),(7.63,6.7),(9.,7.04),
              (15.,7.84),(19.,7.93),(24.5,6.73)]],.077,caps=True)
    m.bone=n+1
    m.shell([GROUND,HALF,FLINT,HIDE,ARMOR,GROUND],[
        hoop(z,r,r,n=9) for z,r in [(-4.,4.26),(3.2,4.7),(5.2,5.26),(7.,5.1),
             (12.53,5.4),(17.83,6.),(22.,6.1)]],.095,caps=True)
    m.oval(ARMOR,(1.,.0,19.51),(7.51,7.3,7.86),.073,n=9,sides=5)
    tuft(m,FLINT,(4.,.0,9.),(6.,0,16.),(8.11,.0,24.),4.66,(1.,0,.02),SILVER)
    m.bone=n+2
    m.oval(HIDE,(2.43,0,4.8),(9.42,8.64,6.59),.126,n=9,sides=5)
    for i in (-1,0,1):
        m.oval(GROUND,(8.53,5.01*i,4.14),(5.21,3.26,4.18),.124,n=6,sides=4)
        flame(m,TEETH,(9.,i*5.1,4.6),(16.31-i*i,i*6.,.1),2.23,(.54,.33*i,1.82),.12)


def model():
    m=Model()
    m.splits={0:(2,[11.,23.,31.]),1:(2,[7.,15.])}
    devil(m)
    cowl(m)
    for s in (1,-1):
        grip(m,s,7 if s==1 else 15)
        boot(m,s,23 if s==1 else 26)
    from emberwing import mount
    mount(m,29)
    return m
