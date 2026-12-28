"""An Ember Choir familiar.

Both copies are cast from the same model. The first uses the high joints
on the falconer's glove. The second moves freely in the shot formation.
"""
import numpy as np
from goldsmith import Model,unit
from opals import trunk,tuft,flame
from spectra import SHADOW,GEM,GLOW,EYE,INLAY,THREAD


def vane(m,from_,to,width,lustre=.0):
    """Raised leading edge and one curved strip of fire on each side."""
    a,b=np.array(from_),np.array(to)
    cross=unit(np.cross(b-a,(0.,0.,1.)))
    across=cross*width
    up=np.array([0.,0.,1.])
    arc=a*.53+b*.47+across*.16+up*.386
    ridge=[a,arc+up*.477,b]
    left=[a+across*.62,arc+across,b]
    right=[a-across*.41,arc-across*.71,b]
    low=[a-up*.41,arc-up*.525,b]
    for outer,inner,c,t in [(ridge,left,GEM,.14),(right,ridge,GLOW,.236),
                             (left,low,GLOW,.13),(low,right,GEM,.26)]:
        m.quad(c,outer[0],inner[0],inner[1],outer[1],t+lustre)
        m.tri(GLOW,outer[1],inner[1],b,t+.119+lustre)
    center=arc+up*.57
    m.tri(EYE,a+up*.32,center+across*.237,b,.52+lustre)
    m.tri(EYE,a+up*.32,center-across*.22,b,.43+lustre)


def mount(m,k):
    m.bone=k
    m.layer=10
    trunk(m,[GEM,GLOW,EYE,GLOW,GEM],[(-7.,0,.0,1.71,1.3),(-4.,0,0,3.54,2.52),
          (-1.,0,.0,4.52,4.2),(3.,0,.0,4.1,4.77),(5.,0,.56,3.25,3.32),
          (7.,0,1.,2.,2.05)],n=8,light=.244)
    tuft(m,GLOW,(5.,0,1.),(2.,0,4.23),(-6.,0,2.57),2.85,(0.,0.,1.),EYE,.188)
    for s in (-1,1):
        tuft(m,GLOW,(.0,1.42*s,-.41),(-2.2,s*2.7,-2.61),(-1.,s*2.1,-7.46),
             1.27,(0.,s,0.),EYE,.174)
    m.bone=k+1
    trunk(m,[GEM,GLOW,GLOW,EYE], [(-3.,0.,1.,1.87,2.51),(-1.,.0,1.,3.4,3.35),
          (2.,.0,1.6,3.22,3.11),(4.,.0,1.5,2.12,2.63),(5.,.0,.95,1.63,.88)],8,.216)
    for s in (-1,1):
        m.oval(SHADOW,(2.21,2.82*s,1.71),(1.72,.561,.91),n=5,sides=3)
        m.oval(EYE,(2.8,3.23*s,1.51),(.77,.49,.59),.693,n=5,sides=3)
        tuft(m,GEM,(3.,1.81*s,2.56),(.23,2.61*s,3.33),(-5.3,1.73*s,5.63),
             1.62,(.0,.83*s,.47),GLOW,.14)
    flame(m,INLAY,(3.,0,1.),(7.,0,-.8),1.52,(1.,0.,1.93),.38)
    m.bone=k+2
    for i in range(-2,3):
        vane(m,(.27,1.72*i,.0),(-14.55+i*i*1.89,3.45*i,-.37*i*i),2.12,.032-.051*abs(i))
    for j,s in enumerate([1,-1]):
        h=k+3+7*j
        m.bone=h
        trunk(m,[GEM,GLOW,GLOW,EYE],[(-8.,3.*s,.0,1.75,.41),
             (-4.,s*3.,0.,3.7,1.22),(.0,3.*s,0.,4.24,2.27),
             (1.,3.*s,.1,3.28,1.66),(2.,3.*s,.0,1.12,.77)],n=6,light=.205)
        for i in range(3):
            vane(m,(.31,i*2.88*s,.0),(-9.27+i*.449,(3.+3.45*i)*s,.0),2.174,.02)
        m.bone=h+1
        for i in range(4):
            vane(m,(.0,i*1.94*s,.51),(-7.+i*.451,(4.62+i*2.6)*s,-.21),2.1,.084)
        flame(m,EYE,(-.71,-.34*s,.0),(.36,8.7*s,1.35),1.71,(1.,0,1.),.32)
        for i in range(5):
            m.bone=h+2+i
            vane(m,(.0,.0,.0),(-.21,(12.54-i*.83)*s,1.06-i*.28),1.73-i*.083,.12-.04*i)


def model():
    m=Model()
    mount(m,0)
    return m
