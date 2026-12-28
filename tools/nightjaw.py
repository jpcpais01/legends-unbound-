"""The crystal hound. The midpoint between the top fangs is the
actual target used in hunt.gd, even when the head is dipping to bite.
"""
from math import pi
import numpy as np
from goldsmith import Model,ellipse
from spectra import (SOOT,SHADOW,HIDE,HORN,ARMOR,GUM,FLINT,HALF,GROUND,
                      GEM,EYE,ENAMEL,DEEP,WARM,THREAD,SURFACE,SILVER,INLAY,TEETH,GLOW)
from raiment import hoop,cord
from opals import trunk,crystal,eye,tuft,flame


def skull(m):
    m.bone=1
    m.layer=5
    trunk(m,[SHADOW,HIDE,HIDE,HIDE,HALF,HIDE,HIDE,GROUND],[
        (-18.,0,1.1,5.1,8.),(-14.,0,1.,10.,11.),(-8.,0,.73,13.,14.),
        (-1.,0,1.14,14.2,13.2),(5.,0,.63,12.41,11.7),
        (10.,0,-.8,9.5,8.77),(15.6,0,-1.34,7.53,6.35),
        (20.,0,-2.14,6.11,4.59),(23.1,0,-2.1,4.81,3.54)],12,.036)
    # A divided leather nose, high angular nasal plate and a black gum.
    m.oval(SHADOW,(22.61,0,-1.2),(3.18,5.57,3.88),-.054,n=10,sides=5)
    cord(m,ARMOR,[(24.4,-3.93,.11),(25.,-.47,1.09),(24.4,3.6,.38)],[.36,.91,.46],.106)
    cord(m,DEEP,[(25.66,.0,-3.51),(25.91,.0,-.53)],.651)
    m.oval(SOOT,(12.6,0,-6.58),(10.2,7.24,2.1),n=10,sides=4)
    # Separate ridges above each eye and stepped planes around the cheek.
    for s in (-1,1):
        m.oval(SOOT,(25.11,s*2.85,-.92),(.89,1.57,.96),n=6,sides=3)
        f=lambda x,y,z:(x,y*s,z)
        for i in range(3):
            tuft(m,ARMOR,f(.48,10.,6.-i*4.49),f(-7,15.,8.21-5.8*i),
                 f(-20.1+1.4*i,20.2-1.6*i,17.2-11.9*i),
                 4.12-i*.37,f(.11,1.,.26),SILVER,.042)
        tuft(m,SHADOW,f(-5.,8.,-4.),f(-8.,12.,-7.),f(-16.,12.6,-14.),4.,f(0,1,0),HIDE)
        eye(m,f(8.15,10.05,2.74),f(.669,.81,.26),f(.84,-.58,-.54),5.41,2.,pupil=True)
        tuft(m,ARMOR,f(13.71,6.2,3.26),f(6.11,11.99,7.54),f(-5.71,15.2,12.46),
             2.77,f(.41,.89,.64),SILVER,.08)
        cord(m,SHADOW,[f(2.4,13.65,4.26),f(9.9,10.76,.11),f(14.03,7.16,-1.22)],
             [.38,1.43,.67])
        cord(m,HALF,[f(3.79,13.18,1.61),f(6.87,12.42,-.3),f(11.13,9.26,-1.44)],.72,.123)
        cord(m,SOOT,[f(4.6,10.73,-5.),f(11.1,8.14,-5.24),f(20.,6.38,-5.94)],1.27)
        for x,y in [(15.23,7.42),(17.,6.93),(19.21,6.31)]:
            m.oval(GROUND,f(x,y,-3.19),(.5,.53,.42),.17,n=5,sides=3)
        # Both top teeth end at (19,+/-5.3,-10.65).
        for x,y,z,r in [(8.,9.58,2.6,1.56),(13.7,7.21,3.36,1.62),(19.,5.3,4.87,2.04)]:
            flame(m,TEETH,f(x+.41,y,-5.78),f(x,y,-5.78-z),r,
                  (.92,s*.51,-.47),.16)
        for n in range(2):
            tuft(m,GROUND,f(-7.74,2.+5*n,9.-n*3.),f(-13.,3.+6*n,12.-n*3.),
                 f(-25.,4.+7.*n,17.-n*2.),3.81,f(-.7,.32,.72),ARMOR)
        cord(m,ARMOR,[f(13.4,2.,3.7),f(8.,4.16,8.65),f(2.17,4.46,12.63),f(-4.84,5.,14.)],
            [.61,1.41,2.05,.48],.098)
    tuft(m,FLINT,(10.,0,8.12),(-2.87,.0,14.23),(-15.31,.0,21.5),4.,(-.01,.0,1.),SILVER,.056)
    # A silver parted crest catches the light behind the ears. Two
    # staggered rows make a saw tooth silhouette on the unlit cheek.
    for s in (-1,1):
        for i in range(3):
            tuft(m,HALF,(-7.,s*(2.91+2.6*i),11.17-1.6*i),
                 (-13.9,s*(4.97+3.1*i),12.47-1.7*i),
                 (-22.1+i*.7,s*(7.11+3.4*i),11.5-2.85*i),
                 3.02,(-.31,.53*s,.54),ARMOR,.118)
        cord(m,FLINT,[(-14.,s*7.9,10.),(-6.34,s*5.77,14.01),
                 (.0,s*5.11,12.58)],[.21,1.15,.42],.166)
        cord(m,HALF,[(9.93,s*5.56,6.81),(14.43,s*4.77,3.98),
             (19.57,s*3.92,.66)],[1.04,.91,.11],.172)
    # Independently alert ears, with a pink inset folded inside the dark rim.
    for s in (-1,1):
        m.bone=19 if s>0 else 20
        a=np.array((2.3,-s*4.6,.0))
        b=np.array((1.,s*5.01,2.4))
        c=np.array((-1.,5.33*s,9.47))
        tip=np.array((-9.,7.14*s,18.3 if s>0 else 17.1))
        ridge=np.array((3.41,2.43*s,6.17))
        m.fan(SHADOW,[a,b,c,tip],.034,ridge)
        m.fan(HIDE,[tip,c,b,a],.052,(-5.,.66*s,5.7))
        m.tri(WARM,a+(.7,.0,.0),ridge+(.7,.0,.0),tip+(.5,-.87*s,-2.5),.091)
        cord(m,FLINT,[b,c,tip],[.87,1.23,.13],.116)
        cord(m,SHADOW,[a,tip],[1.3,.51],.019)
    m.bone=2
    m.layer=6
    trunk(m,[HIDE,GROUND,HALF,GROUND],[(.0,0,0,7.,4.6),(5.,0,-1.2,9.6,4.57),
        (16.,0,-3.15,6.74,3.89),(21.,0,-2.6,5.41,3.03),(24.,0,-2.,3.9,2.72)],n=9)
    m.oval(GUM,(13.7,0,-.34),(9.7,5.71,1.97),.071,n=8,sides=4)
    for s in (-1,1):
        for x in [9.,14.,21.]:
            b=(x,s*(8.4-.17*x),-1.5)
            flame(m,TEETH,b,np.add(b,(.14,.36*s,4.87 if x==14. else 3.)),1.44,
                  (.36,.68*s,.89),.174)
        cord(m,HIDE,[(21.,4.47*s,-4.21),(13.,6.32*s,-5.01),(4.,6.64*s,-3.)],
             [.59,1.47,.73],.161)


def chest(m):
    m.bone=0
    m.layer=4
    trunk(m,[SHADOW,HIDE,HIDE,GROUND,HIDE,HIDE,HIDE,SHADOW],
          [(-33.,0,3.,6.,7.),(-26.,0,1.,12.,12.),(-20.,0,1.,15.,14.),
           (-10.,0,.0,14.,13.),(-.1,0,.0,15.,14.),(9.,0,1.,18.,18.),
           (18.,0,2.,19.46,20.),(27.,0,.72,14.,16.),(31.,0,.63,10.,12.)],12,.075)
    for k in (-1,1):
        for j in range(4):
            x=14.-9.26*j
            r=[19.87,17.1,15.1,14.93][j]
            curve=[(x+2.42,k*r*.61,13.),(x-.13,k*r,5.07),(x-1.46,k*r,-4.),
                   (x+2.21,k*r*.779,-12.)]
            m.tube(FLINT,curve,[3.87,3.14,2.83,.21],[2.,2.,1.76,.12],
                   n=6,normal=(.0,1.,.0))
            cord(m,ARMOR,np.array(curve)+(-1.1,k*1.53,.1),[.52,.98,.79,.27],.122)
            x=14.-10.7*j
            tuft(m,GROUND,(x,10.*k,9.),(x-4.,16.8*k,10.34),
                 (x-12.,18.2*k,4.23),3.88,(.0,k,.27),HALF)
            if j<3:
                crystal(m,(x,k*r*.74,7.-j),(x-8.,k*(r+7.61),18.-j*1.24),
                        3.76-.35*j,j*.96)
    # Deliberately offset ridges. Each crystal has different shoulders
    # and a distinct fracture. These are closed solids seen from below.
    for i,(x,y,z,h,w) in enumerate([(-23.,1.,9.,14.,5.03),(-12.,-1.,10.,21.,6.77),
            (-3.,1.,12.,25.,6.62),(9.,2.,14.,33.,7.93),(20.,-2.,15.,19.,6.),
            (14.,-10.,11.,22.,5.6),(3.,8.,12.,23.,6.17)]):
        m.oval(SHADOW,(x,y,z-3.1),(8.,7.6,7.53),n=7,sides=4)
        crystal(m,(x,y,z-2.6),(x-.49*h,y*1.71+(-1)**i,z+h),w,i*.47)
    m.bone=3
    m.layer=7
    trunk(m,[HIDE,GROUND,HIDE],[(-17.,0,0,4.23,4.46),(-11.,0,0,6.,6.74),
        (-5.,0,0,5.84,6.45),(.0,0,0,3.56,4.73)],n=9,light=.051)
    for s in (-1,1):
        tuft(m,FLINT,(-6.,2.8*s,3.),(-12.,3.16*s,4.72),(-18.27,5.13*s,9.43),
             2.83,(0,s,.3),SILVER)
    m.bone=4
    m.tube(GROUND,[(.0,0,0),(-5.44,0,0),(-12.,0,1.),(-16.,0,1.76)],
           [4.1,5.23,3.82,.15],light=.14)
    crystal(m,(-7.,.0,.0),(-21.,-.91,1.14),4.3,.13)


def paws(m):
    for s,foot in [(1,5),(-1,12)]:
        for i,n in enumerate([20.,20.,0.,18.,20.,14.,.0]):
            m.bone=foot+i
            m.layer=8+(2 if s>0 else 0)+int(i>2)
            if n>0:
                q=1. if i==0 else 1.17 if i==3 else .694 if i==5 else .765
                profile=[(-2.,4.86),(.87,6.7),(.189*n,6.),(.54*n,6.74),
                         (.84*n,8.3 if i%3==0 else 6.62),(1.04*n,5.65)]
                m.shell([SHADOW,HALF,HIDE,HIDE,GROUND],[hoop(z,r*q,.93*r*q,n=8)
                       for z,r in profile],.072,caps=True)
                m.oval(HIDE,(.0,.0,n*.83),(q*7.9,q*7.8,n*.49),.046,n=7,sides=4)
                if i%3==0:
                    # Three narrow overlapping tufts down the muscle.
                    for k in range(3):
                        x=5.1-3.1*k
                        tuft(m,HALF,(x,4.81*s,n*.82),(x-1.6,7.77*q*s,n*.71),
                             (x-4.1,(4.9+1.5*k)*q*s,n*.35),1.96,
                             (.082,s,.19),ARMOR,.121)
                    cord(m,FLINT,[(-4.,5.61*q*s,n*.54),(1.4,6.79*q*s,n*.41),
                         (5.24,4.83*q*s,n*.32)],[.44,1.23,.23],.122)
                    for delay in (0.,5.17):
                        tuft(m,HALF,(.0,6.3*s,n-delay),(-4.2,s*7.9,n-6.-delay),
                            (-12.7,s*8.,n-7.82-delay),3.61,(0,s,.0),FLINT,.046)
                    crystal(m,(-3.,6.7*s,13.),(-8.1,10.3*s,17.1),1.72,.15)
                else:
                    cord(m,HALF,[(-2.,4.57*q*s,n+1.21),
                         (-2.67,6.53*q*s,n*.74),(.0,6.04*q*s,n*.26)],
                         [.53,1.19,.67],.142)
                    band=hoop(5.1,7.04*q,6.61*q,n=8,fold=lambda a:1.04*np.sin(a+.21))
                    cord(m,FLINT,[*band,band[0]],.91,.099,n=4)
            else:
                m.oval(HALF,(2.21,0,4.),(9.31,6.43,4.69),.087,n=9,sides=4)
                for k in (-1,0,1):
                    advance=1.32 if k==0 else 0.
                    m.oval(GROUND,(7.3+advance,k*3.94,3.17),(5.15,2.61,3.61),.106,n=6,sides=4)
                    cord(m,ARMOR,[(6.71+advance,k*3.94,6.61),
                         (9.67+advance,k*3.99,5.46),(11.3+advance,k*4.29,3.37)],
                         [1.01,1.41,.4],.112)
                    flame(m,HORN,(9.+advance,k*4.,3.),(15.+advance,k*4.46,.1),
                          2.18,(.23,k*.26,1.9),.172)


def model():
    m=Model()
    m.splits={0:[(2,[11.,19.,25.,32.,36.,39.,42.]),(0,[-10.,8.])],1:(0,[-9.,3.,15.]),
              19:(2,[4.,8.,12.,16.]),20:(2,[4.,8.,12.,16.])}
    skull(m)
    chest(m)
    paws(m)
    return m
