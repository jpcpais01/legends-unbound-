"""Keeper of the crossing. Three courses of feathers overlap between
the two flight joints, covering the lacquered spars as they flex.
"""
from math import cos,sin,pi,tau
import numpy as np
from goldsmith import Model,ellipse,unit,sample
from opals import trunk,eye,crystal,tuft,flame
from lepidoptera import cabochon
from raiment import hoop,cord
from spectra import (SOOT,SHADOW,HIDE,HORN,ARMOR,GUM,FLINT,HALF,GROUND,
                      GEM,EYE,ENAMEL,DEEP,WARM,THREAD,SURFACE,SILVER,INLAY,TEETH,GLOW)


def plume(m,path,width,normal,tip=HIDE,edge=ARMOR,vein=HIDE,lit=.118,stem=True,bar=False):
    """Fold a silver barb around its stem. Never a single-sided surface."""
    line=sample(path,5)
    normal=unit(np.array(normal))
    rails=[]
    for i,point in enumerate(line):
        tangent=unit(line[min(5,i+1)]-line[max(0,i-1)])
        y=unit(np.cross(tangent,normal))
        z=np.cross(y,tangent)
        w=width*(.32,.81,1.,.817,.49,.024)[i]
        h=width*(.29,.33,.31,.237,.161,.027)[i]
        rails.append([point-y*w,point+z*h,point+y*w*.761,point-z*h*.61])
    for j in range(5):
        tone=tip if j>1 else edge
        prev=rails[j]
        at=rails[j+1]
        m.quad(tone,prev[0],prev[1],at[1],at[0],lit+.064)
        m.quad(tone,prev[1],prev[2],at[2],at[1],lit-.056)
        m.quad(tone,prev[2],prev[3],at[3],at[2],lit-.083)
        m.quad(tone,prev[3],prev[0],at[0],at[3],lit+.049)
    m.fan(edge,rails[0],lit)
    if bar:
        # Gild both faces along the actual camber. The inlay dies
        # inside each barb, clear of the moving tips.
        for j in (1,3):
            off=normal*(.217 if j==1 else -.217)
            p,q,r=np.array(rails[1:4])+off
            n=(j+1)%4
            a=.21*p[n]+.79*p[j]
            b=.41*q[n]+.59*q[j]
            c=.57*q[j]+.43*r[j]
            m.quad(INLAY,a,p[j],q[j],b,.258)
            m.tri(INLAY,b,q[j],c,.33)
            m.tri(GROUND,b,c,.84*q[n]+.16*q[j],.1)
    if stem:
        m.tube(vein,np.asarray(rails)[:,1],np.array([.61,1.,.82,.64,.423,.156])*width*.16,
               n=4,light=.231)
        # One clipped notch on each side of the final light pennon.
        p,q=rails[3:5]
        for j in (0,2):
            a=p[j]+normal*.147
            b=.75*p[j]+.25*q[j]+normal*.129
            c=q[1]+normal*.123
            m.tri(edge,a,b,c,lit-.056)


def head(m):
    m.bone=2
    m.layer=6
    m.oval(HIDE,(.0,.0,1.31),(20.14,21.21,21.71),.139,n=13,sides=8)
    for s in (-1,1):
        p=lambda x,r,h:(x,s*r,h)
        for j in range(3):
            plume(m,[p(11.,13.,8.-j*6.),p(-3.,25.1,10.-j*8.),p(-20.,25.-2.*j,8.-j*11.)],
                  6.84,p(.11,1.,.08),SILVER,HIDE,HIDE,.183,False)
        plume(m,[p(6.,12.,7.),p(-10.,24.,16.),p(-21.,25.,32.)],
              6.7,p(.31,.93,.11),SILVER,HIDE,HIDE,.226)
        flame(m,HORN,p(-4.,11.,11.),p(-12.,27.,34.),4.57,p(.39,1.,3.),.189)
        m.oval(SHADOW,p(14.,11.,3.),(6.87,6.12,5.78),n=8,sides=4)
        eye(m,p(18.14,14.18,4.11),p(.721,.71,.19),p(.68,-.721,-.358),6.88,3.41,GLOW)
        cord(m,INLAY,[p(20.,1.,7.),p(16.,11.,11.),p(7.,20.,16.),p(-7.,24.,19.)],
             [2.41,4.01,2.83,.41],.154,7)
        cord(m,INLAY,[p(17.,8.,.0),p(9.,19.,2.),p(4.,22.,-3.)],
             [1.01,1.71,.526],.175)
        crystal(m,p(14.,16.,3.),p(14.,17.,-6.),2.67,.31,INLAY,EYE)
        for j in range(2):
            flame(m,INLAY,p(7.,6.*j,16.),p(-3.,4.+13.*j,38.-5.*j),4.12-j,
                  p(4.,1.,2.),.197)
    crystal(m,(14.,.0,12.),(7.,.0,36.),5.79,.16,GROUND,GEM,n=6)
    # Hammered upper bill with a hooked end and a channel in each cheek.
    trunk(m,[HORN,INLAY,HORN,HORN,HORN],[(13.,0.,.0,9.,8.),(17.,0.,1.,9.,8.21),
          (23.,0.,.17,7.21,6.12),(29.,0.,-1.,4.51,4.54),(33.,0.,-5.,3.2,3.51),
          (31.,0.,-12.,.43,.34)],n=9,light=.124)
    for s in (-1,1):
        cord(m,SHADOW,[(18.,s*7.,-4.),(25.,s*4.,-4.11),(31.,s*1.04,-6.)],.816)
        m.oval(GROUND,(23.,s*5.87,2.),(2.14,.91,.86),n=5,sides=3)
    m.bone=3
    m.layer=7
    trunk(m,[SHADOW,HORN,INLAY], [(.0,.0,0.,6.72,4.),(8.,0.,-1.,6.01,4.13),
           (13.,0.,.034,4.,2.08),(18.,0.,2.74,.095,.12)],n=7,light=.127)
    for i,s in enumerate([1,-1]):
        m.bone=44+i
        m.layer=8
        for j in range(4):
            path=[(.0,s*4.*j,2.11*j),(-8.,s*6.*j,2.52*j+7.61),(-19.-j*2.,s*6.7*j,3.*j-3.)]
            plume(m,path,5.21,(.0,s*.14,1.),SILVER,HIDE,HIDE,.149,False)


def core(m):
    m.bone=0
    m.layer=4
    trunk(m,[DEEP,HALF,HALF,HALF,HALF,HIDE],[(-51.,0.,3.1,5.61,8.),
         (-39.,0.,1.61,18.16,19.),(-27.,0.,.13,22.,22.87),(-6.,0.,.0,18.9,19.36),
         (14.,0.,.0,24.,23.76),(26.,0.,.0,26.1,26.73),(43.,0.,3.,15.,17.13)],n=13,light=.151)
    for s in (-1,1):
        p=lambda x,y,z:(x,s*y,z)
        for i in range(6):
            x=-33.+8.9*i
            plume(m,[p(x,14.,8.),p(x-5.,21.,1.27),p(x-18.,20.,-9.)],7.,
                  p(.21,1.,.11),HALF,GROUND,GLOW,.126,False)
        cord(m,INLAY,[p(13.,6.,22.),p(7.,21.,13.),p(4.,22.,1.),p(-3.,18.,-7.),p(-8.,8.,-17.)],
             [2.36,2.21,1.81,1.82,1.75],.182,6)
        for i in range(3):
            plume(m,[p(-21.-6.*i,5.,15.),p(-33.-6.*i,7.,24.),p(-46.-7.*i,11.,17.)],
                  6.4,p(-.31,.41,1.),SILVER,HIDE,ARMOR,.241,False)
    m.bone=1
    m.layer=5
    # The nape and lapels share the pose of the chest, clear of the bill.
    m.oval(HIDE,(.0,.0,5.),(21.,24.86,29.),.164,n=11,sides=7)
    for side in (-1,1):
        p=lambda x,y,z:(x,y*side,z)
        for j in range(6):
            x=16.-j*6.11
            y=sin(.71+j*.374)*23.8
            for i in range(2):
                plume(m,[p(x,y*.76,21.-11.*i),p(x-1.,y+4.,11.-18.*i),
                     p(x-7.,y+8.,-3.-16.*i-3.*cos(j*1.43))],7.61,
                     p(.38,y/21.,.0),SILVER if i==0 else HIDE,HIDE,ARMOR,.234,False)
        cord(m,INLAY,[p(4.,21.,21.),p(13.,18.,5.),p(19.,11.,-2.),p(23.,.0,-6.)],
             [4.1,4.62,3.14,2.71],.167,6)
    m.layer=9
    m.bone=7
    cabochon(m,(.0,.0,.0),(1.,.0,-.1),13.72,15.91,GLOW,INLAY,GROUND,lum=.268)
    for i,k in enumerate([4,46,5,47]):
        m.bone=k
        m.layer=5
        r=5.1-.41*i
        m.shell([HALF,HALF,GROUND,INLAY if i%2 else HALF,HALF],
            [hoop(z,r*t,r*t,n=8) for z,t in [(-1.6,.854),(1.2,1.08),(9.,.98),
              (11.4,1.1),(14.,1.05),(18.84,.93)]],.104,caps=True)
    m.bone=6
    m.layer=6
    for j in range(-2,3):
        plume(m,[(.0,.0,1.5),(-1.,3.9*j,17.),(-3.,5.4*j,37.-4.7*abs(j))],
              6.46,(1.,.0,.0),HIDE if j%2 else HALF,HIDE,INLAY,.215)
    for s in [-1,1]:
        cabochon(m,(1.6*s,.0,10.4),(s,.0,.0),6.3,7.1,GEM,INLAY,GROUND,8,.256)


def leg(m,i):
    k=8+3*i
    m.bone=k
    m.layer=10
    m.shell([GROUND,HALF,HALF,HALF,HALF],[hoop(z,r,r*.936,n=8) for z,r in
        [(-3.,6.22),(.0,8.81),(6.,9.26),(17.,11.42),(26.,12.11),(34.,9.1)]],.125,caps=True)
    for side in (-1,1):
        plume(m,[(.0,side*7.,29.),(-3.,side*11.,21.),(-7.,side*14.,6.)],
              6.26,(-.23,side,.0),SILVER,HIDE,ARMOR,.166,False)
    m.bone=k+1
    m.shell([HORN,INLAY,GROUND,HALF,HALF,INLAY,HIDE],
          [hoop(z,r,r,n=8) for z,r in [(-3.,5.11),(.0,6.87),(3.,6.52),
          (8.,6.11),(17.,7.14),(24.,8.21),(26.,9.13),(33.,7.58)]],.199,caps=True)
    crystal(m,(5.,.0,20.),(8.,.0,6.),3.71,.0,INLAY,GLOW)
    for side in (-1,1):
        cord(m,INLAY,[(2.,7.*side,26.),(3.,8.*side,20.),(3.,7.*side,3.)],[.15,1.61,.91],.165)
    m.shell([GROUND,INLAY,HORN,GROUND],
          [hoop(z,r,r,n=10) for z,r in [(1.,7.),(3.,8.32),(5.,8.61),(6.,8.07),(7.,6.08)]],.191)

    for s in [-1,1]:
        plume(m,[(.0,5.54*s,16.),(-3.1,9.52*s,28.),(-5.71,12.3*s,33.)],
              4.77,(.073,s,.0),HIDE,FLINT,INLAY,.222,False)
    m.bone=k+2
    m.layer=11
    m.oval(HIDE,(2.,.0,7.7),(11.11,9.76,8.37),.173,n=9,sides=5)
    for j in (-1,0,1):
        m.oval(SILVER,(9.22,5.61*j,5.44),(6.1,4.11,4.14),.125,n=6,sides=4)
        flame(m,HORN,(11.1,5.76*j,6.32),(22.-j*j*2.88,9.81*j,.31),3.12,
              (2.24,2.71*j,2.61),.153)


def wing(m,i,s):
    m.layer=12
    m.bone=20+i
    y=lambda x,d,z:(x,s*d,z)
    m.tube(HALF,[y(1.,.0,.0),y(1.,21.,5.),y(.0,39.,.0)],
          [11.74,9.,7.36],n=8,light=.164)
    for j in range(5):
        q=j*7.6
        plume(m,[y(.0,q,3.12),y(-13.,q+6.,.0),y(-36.,q+14.,-11.)],
              9.91,(.0,.0,1.),HALF,GROUND,INLAY,.236,False)
    m.layer=13
    m.bone=22+i
    m.tube(HIDE,[y(1.,-2.,.0),y(.0,17.,3.),y(.0,41.,.0)],
          [8.14,6.63,3.92],n=8,light=.164)
    for j in range(6):
        q=j*7.35
        plume(m,[y(1.,q,2.),y(-16.,q+9.1,.0),y(-44.1,q+17.,-16.+j*3.1)],
              11.32,(.0,.0,1.),HIDE if j%2 else HALF,HIDE,ARMOR,.214)
        plume(m,[y(3.,q,4.),y(-12.,q+9.,6.04),y(-21.,q+17.,3.2)],
              6.77,(.0,.0,1.),HALF,GROUND,INLAY,.133)
    m.layer=14
    m.bone=24+i
    m.oval(HALF,(.0,.0,.0),(13.76,13.43,13.28),.144,n=9,sides=5)
    cabochon(m,(6.8,13.61*s,4.7),(.39,.89*s,.26),16.38,16.71,GLOW,INLAY,GROUND,lum=.283)
    for j in range(3):
        cord(m,INLAY,[y(-1.,15.,-3.),y(-11.,17.,4.-j*9.),y(-27.-j*4.,14.,7.-j*12.)],
             [2.4,3.8,.14],.217)
        plume(m,[y(.0,9.,5.-j*4.),y(-11.,15.,11.-j*13.),y(-31.-j,8.,9.-j*16.)],8.17,
              (.1,s,.0),HALF,GROUND,GEM,.136)

    for j in range(9):
        m.bone=26+9*i+j
        m.layer=15-j%2
        length=83.-j*3.57
        plume(m,[y(2.,-7.,.0),y(3.,length*.51,2.31),y(-5.,length*.81,3.91),
                 y(-8.,length,1.39)],11.41-j*.26,(.0,.0,1.),SILVER if j%3!=2 else HIDE,HIDE,ARMOR,.141-.013*(j%3),bar=j%3!=1)
        plume(m,[y(-1.,-6.,4.),y(-1.,length*.21,4.7),y(-3.,length*.46,3.71)],
              8.31,(.0,.0,1.),HALF,GROUND,INLAY,.121)


def model():
    m=Model()
    m.splits={0:(0,[-22.,12.]),2:(2,[4.,17.]),1:(2,[7.,21.]),
             20:(1,[20.]),21:(1,[-20.]),22:(1,[21.]),23:(1,[-21.])}
    core(m)
    head(m)
    for i in range(4):leg(m,i)
    wing(m,0,1)
    wing(m,1,-1)
    assert {round(v[0,6]) for v in m.triangles}==set(range(48))
    return m
