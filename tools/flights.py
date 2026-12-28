"""Objects launched into the air. In each model the impact point is
the origin. The tang extends along -X. Both faces and the thin edge must
read at the scale of a single pixel even at the crest of a throw.
"""
from math import cos, sin, tau

import numpy as np
from blades import bezel
from goldsmith import (Model, UNDER, BRONZE, VELVET, GLASS,
    IRON, VIOLET, AZURE, SKY, OPAL, SEA, NIGHT, COPPER, MOON, BLUE, WIND)
from pinion import primary


def prism(m, marks, lip, center, edge, glint):
    # Axial sections are diamond-shaped at the point, double hollow-ground
    # at the shoulder. A long highlight breaks just below the ricasso.
    for sign in (-1,1):
        for plane in (-1,1):
            wire=[]
            for x,width,depth in marks:
                wire.append([(x,width*u*sign,depth*v*plane) for u,v in
                             [(0.,1.),(.265,.64),(.571,.45),(.83,.37),(1.,.04)]])
            wire=np.array(wire)
            for i,color in enumerate([center,glint,edge,lip]):
                m.shell(color,wire[:,i:i+2],(.122,.196,-.016,.156)[i],
                        closed=False,smooth=False)
        rim=np.array([[(x,y*sign,z*.04),(x,y*sign,-z*.04)] for x,y,z in marks])
        m.shell(lip,rim,.14,closed=False,smooth=False)
    for x,w,h in [marks[0],marks[-1]]:
        m.fan(edge,[(x,w,0),(x,0,h),(x,-w,0),(x,0,-h)])


def vane(m,a,b,c,palette,t=.0):
    # Thin, pointed brass quill with a glass face and a recessed reverse.
    a,b,c=np.array([a,b,c])
    d=(b+a*.29+c*.71)*.5
    normal=np.cross(b-a,c-a)
    normal=normal/max(1e-8,np.linalg.norm(normal))
    for k in (-1.,1.):
        peak=d+normal*k*(2.5+t)
        m.tri(palette[0],a,b,peak,.038)
        m.tri(palette[1],b,c,peak,.11)
        m.tri(palette[2],c,a,peak,.062)


def spear():
    m=Model()
    m.layer=1
    m.lathe([OPAL,SEA,AZURE,OPAL,BRONZE,NIGHT,OPAL,GLASS],
            [(-77.35,.1),(-73.,3.7),(-69.,3.12),(-63.,3.32),(-61.,4.62),
             (-59.,3.64),(-36.,3.79),(-34.,5.),(-29.,4.)],8,.032)
    for i in range(3):
        q=tau*i/3.+.24
        v=np.array([0.,cos(q),sin(q)])
        def at(x,w):
            return np.array([x,.0,.0])+v*w
        vane(m,at(-55.,2.),at(-72.,11.),at(-68.,1.),[SEA,GLASS,IRON],-.8)
        m.quad(GLASS,at(-60.,3.28),at(-35.,3.85),at(-35.,4.35),at(-60.,3.65),.23)
    m.layer=2
    prism(m,[(-35.,4.,3.),(-30.,8.,5.72),(-21.,9.,4.8),(.0,.06,.08)],MOON,SEA,AZURE,GLASS)
    for side in (-1,1):
        vane(m,(-13.,side*3.,.0),(-38.,side*13.4,.0),(-32.,side*3.,.0),[IRON,OPAL,SEA])
        bezel(m,(-27.,.0),7.,4.52,4.35,6.2,SKY,OPAL,side)
    return m


def loom():
    m=Model()
    m.layer=2
    prism(m,[(-72.,.12,.13),(-42.,5.42,3.42),(-21.,3.8,2.7),(.0,.08,.08)],
          MOON,VIOLET,SEA,BLUE)
    m.layer=1
    for side in (-1,1):
        for j in range(3):
            y=side*(15.-j*4.)
            apex=(-58.-j*9.,y,(j-1)*1.3)
            stem=(-28.-j*8.,side,.0)
            notch=(-52.-j*8.,y*.38,(j-1)*1.3)
            vane(m,stem,apex,notch,[VIOLET,IRON,SEA],-.96)
            m.tube([IRON,VIOLET,MOON],[stem,(-38.-j*8.,5.*side,.0),
                np.array(apex)*.94,apex],[1.04,1.81,1.3,.15],n=5,smooth=False)
        # Gilded almond, pierced on its axis. A fine point and staggered
        # vanes read through the brightest part of the violet trail.
        bezel(m,(-43.,.0),13.,6.5,.0,3.42,VIOLET,COPPER,side,6)
        bezel(m,(-43.,.0),7.,4.3,3.36,4.71,MOON,VIOLET,side)
        m.tri(OPAL,(-32.,1.,3.46*side),(-6.,.0,1.31*side),(-27.,.0,3.86*side),.25)
    return m


def fan():
    m=Model()
    m.layer=2
    prism(m,[(-56.,.05,.05),(-45.,6.1,3.),(-24.,7.8,4.36),(.0,.08,.08)],
          MOON,SKY,VIOLET,AZURE)
    m.layer=1
    for side in (-1,1):
        vane(m,(-19.,2.*side,.0),(-54.,12.*side,.0),(-42.,3.*side,.0),
             [VIOLET,OPAL,AZURE],-.28)
        bezel(m,(-38.,.0),10.57,5.25,2.55,5.17,WIND,OPAL,side)
        m.tri(MOON,(-32.,.0,5.*side),(-10.,.0,2.33*side),(-26.,-1.*side,4.9*side),.18)
    return m


def shard(j):
    # The socket is retained when a vane comes off the King's wing.
    m=Model()
    primary(m,j)
    for tri in m.triangles:
        tri[:,0]-=132.
        tri[:,6]=0
    return m


def verdict(n):
    m=Model()
    m.layer=2
    w=(15.,12.,10.)[n]
    edge=(SKY,OPAL,MOON)[n]
    center=(VELVET,GLASS,OPAL)[n]
    prism(m,[(-117.,w*.81,5.68),(-100.,w*.57,6.1),(-91.,w,6.25),
             (-57.,w,6.43),(-41.,w,6.06),(.0,.058,.08)],
          edge,center,NIGHT,SKY if n==0 else COPPER)
    for sign in (-1,1):
        for i in range(5-n):
            x=-36.-i*11.
            y=(w*.91+1.23*(i-2.)**2)*sign
            for face in (-1,1):
                a=(x-12.,.45*y,face*4.)
                b=(x-17.,y,face*1.)
                c=(x-2.,.76*y,face*2.)
                vane(m,a,b,c,[IRON,OPAL,UNDER],-.84)
        # Three staggered points form an open crown. Wires secure the
        # stones on the rear as well as running around the front.
        x=36.-n*3.
        y=x*sign
        m.layer=1
        m.tube([UNDER,BRONZE,OPAL,OPAL],[(-109.,sign*3.,.0),(-118.,.5*y,.0),
                (-119.,.73*y,.0),(-123.,y,.0),(-127.,y,.0)],
               [9.,6.13,4.77,3.7,.1],n=7,smooth=False)
        m.tube([BRONZE,OPAL,IRON],[(-105.,.55*y,.0),(-98.,.73*y,.0),
                (-91.,.69*y,.0),(-82.,.64*y,.0)],
               [6.,3.99,2.37,.1],n=6)
        m.tube([OPAL,IRON,NIGHT,BRONZE],[(-99.,.65*y,.0),(-110.,.87*y,.0),
                (-124.,.69*y,.0),(-135.,.47*y,.0),(-142.,.531*y,.0)],
               [4.,5.3,4.,1.86,.42],n=7)
        m.oval(GLASS,(-142.,.531*y,.0),(6.,4.35,3.75),n=7,sides=3,smooth=False)
        m.oval(SKY,(-122.,.99*y,.0),(4.,3.,3.5),n=6,sides=3,smooth=False)
        vane(m,(-67.,sign*19.,.0),(-112.,sign*10.,.0),(-95.,sign*22.,.0),[BRONZE,IRON,OPAL])
        m.layer=2
    m.layer=1
    m.lathe([SKY,IRON,OPAL,BRONZE,SEA,GLASS,OPAL],
        [(-156.,.1),(-149.,5.),(-143.,6.7),(-139.,4.),(-127.,4.9),
         (-119.,9.1),(-116.,12.),(-108.,11.)],8)
    for face in [-1,1]:
        bezel(m,(-111.,.0),20.,17.,.0,9.,VELVET,OPAL,face,10)
        bezel(m,(-111.,.0),12.8,10.45,8.5,10.1,SKY,COPPER,face,8)
        bezel(m,(-111.,.0),8.,6.9,10.46,12.76,OPAL,NIGHT,face,4 if n==0 else 6)
        for i in range(6):
            theta=tau*i/6+face*.24
            p=(-111.+15.*cos(theta),13.1*sin(theta),face*9.51)
            m.oval(MOON,p,(1.24,1.31,1.21),.11,n=4,sides=2)
    return m


def ironwork():
    """A welded, hollow oval. Successive eyes thread through each
    other at right angles, so both faces and the inside rim matter."""
    m=Model()
    m.layer=15
    wires=[]
    for i in range(17):
        angle=i*tau/16
        center=np.array([7.63*cos(angle),4.19*sin(angle),.0])
        normal=np.array([4.19*cos(angle),7.63*sin(angle),.0])
        normal/=np.linalg.norm(normal)
        def ring(r,z):return center+normal*r+[0.,0.,z]
        wires.append([ring(1.37,.0),ring(.83,1.083),ring(-.55,1.16),
                      ring(-1.37,.0),ring(-.71,-1.03),ring(.74,-1.14)])
    for k,color in enumerate([4,3,6,6,3,4]):
        m.shell(color,[[q[k],q[(k+1)%6]] for q in wires],
                (.29,.104,-.03,-.01,.176,.288)[k],closed=False)
    return m


def ordnance():
    return [spear(),loom(),fan(),shard(2)]+[verdict(i) for i in range(3)]+[shard(5),ironwork()]
