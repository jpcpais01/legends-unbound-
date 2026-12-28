"""An articulated pair of rose windows. A blade is a garnet window in a
rib of blue-black enamel. Its front carries a slim lancet, its back a vein
of bronze. Nothing faces the camera, including the opening around the gem.
"""
from math import cos, sin, tau
import numpy as np
from goldsmith import (Model, INK, UNDER, BRONZE, GILT, VELVET, GLASS,
    IRON, VIOLET, AZURE, SKY, OPAL, SEA, NIGHT, COPPER, MOON, BLUE,
    ellipse)
from blades import bezel


def primary(m,j):
    """Two flanges, thick root and a leaded seam descending to the point."""
    m.layer=2
    m.bone=j
    tall=j in (0,2,5)
    w=1.05 if tall else .89 if j in (3,6,7) else .965
    cusp=1.14 if j<3 else .88 if j<5 else .605
    # Longest primaries sweep upward at their tips. The neck and the tip
    # stay on the physical pivot line, which is also the release vector.
    shape=[(0.,2.8,2.1,3.), (17.,-3.,8.,5.2),(50.,-8.,12.32,5.86),
           (79.,-11.21,11.27,5.3),(110.,-7.4,6.47,3.54),(132.,.0,.07,.07)]
    sections=[]
    for x,sweep,width,height in shape:
        row=[(x,sweep*cusp+w*width*u,height*v) for u,v in
             [(-1.,.04),(-.784,.586),(-.469,.832),(.013,1.),(.538,.69),(.915,.43),(1.,.02)]]
        sections.append(row)
    shell=np.array(sections)
    leading=OPAL if tall else IRON
    for side in (-1,1):
        wire=shell*[1.,1.,side]
        k=[leading,SEA,VELVET if side>0 else VIOLET,NIGHT,AZURE,IRON]
        for i,col in enumerate(k):
            m.shell(col,wire[:,i:i+2],.04 if i!=0 else .125,closed=False,smooth=False)
        # The narrow line is one single piece of red glass, with an
        # asymmetric bevel. It touches a real point on the leaded brace.
        def rail(i,u,extra=.0):
            x,r,a,b=shape[i]
            return (x,r*cusp+w*a*u,(b*(1.008-.26*abs(u))+extra)*side)
        low=.745 if side>0 else .476
        ridge=[(1,0.,.26),(2,-low,.16),(3,-low*.73,.18),(4,-low*.44,.2),(5,0.,.0)]
        a=[rail(i,u,k) for i,u,k in ridge]
        b=[rail(i,.042,.7 if i!=5 else .0) for i,_,_ in ridge]
        c=[rail(i,-u*.48,.18) for i,u,_ in ridge]
        for i in range(4):
            paint=SKY if side>0 or j in (2,5) else COPPER
            m.quad(paint,a[i],b[i],b[i+1],a[i+1],(.015,.054,.112,.22)[i]-.09*(not tall))
            m.quad(VELVET if side>0 else BRONZE,b[i],c[i],c[i+1],b[i+1],.083)
        for i in (2,3):
            first=rail(i,-.89,.19)
            reach=rail(i,.047,.92)
            p=rail(i+1,-.005,.91 if i<4 else .0)
            q=np.mean([p,reach,reach,reach],axis=0)
            m.tri(OPAL if i==2 and tall else BRONZE,first,reach,q,.115)
            m.tri(UNDER,q,first,np.mean([p,reach,reach],axis=0))
        m.tri(MOON if side==1 else COPPER,rail(3,-.93,.14),rail(4,-.92,.17),
              rail(4,-.57,.14),.12)
        # Tiny lower barb. A glint at the shoulder gives the leading
        # edge a different profile in every other feather.
        if j in (0,2,4,5,7):
            here=rail(2,.8,.0)
            outer=rail(3,.9,.0)
            point=(97.,8.+2.*cusp,1.08*side)
            middle=(69.,6.,3.2*side)
            m.tri(SEA,here,outer,middle,.08)
            m.tri(NIGHT,middle,outer,point,.107)
            m.tri(BRONZE,here,middle,point,.13)
    for k in (0,-1):
        m.shell(AZURE,np.stack([shell[:,k,:],shell[:,k,:]*[1.,1.,-1]],axis=1),
            .141,closed=False,smooth=False)
    m.fan(IRON,np.vstack([shell[0],shell[0,::-1]*[1,1,-1]]))
    m.fan(SKY,np.vstack([shell[-1],shell[-1,::-1]*[1,1,-1]]))
    # A rib broad enough to read when the face is edge-on.
    m.lathe([BRONZE,OPAL,SEA,IRON],[(-4.,2.),(7.,6.5),(10.,7.39),(16.,6.4),(23.,4.7)],7,smooth=False)


def covert(m,j):
    m.layer=3
    m.bone=8+j
    end=[58.,51.,63.,61.,53.,47.][j]
    for sign in (-1,1):
        rim=[(0.,0.,.65*sign),(22.,-13.,3.62*sign),(42.,-8.,2.4*sign),
             (end,-4.,.25*sign),(39.,4.,3.*sign),(21.,11.,4.35*sign)]
        center=(24.,-2.,8.*sign)
        for i,(p,q) in enumerate(zip(rim,rim[1:]+rim[:1])):
            color=[VIOLET,IRON,SEA,AZURE,NIGHT,UNDER][i]
            m.tri(color,p,q,center,.07)
            if sign<0:
                a,b=np.array([p,q])*[1,1,-1]
                m.quad(NIGHT,p,q,b,a,.041)
        p,q,r=(6.,.0,3.35*sign),(26.,-8.7,6.24*sign),(end-4.,-4.8,1.14*sign)
        m.tri(BRONZE if j%2 else IRON,p,q,center,.13)
        m.tri(COPPER if j%2==0 else OPAL,q,r,center,.066)
        m.tri(GLASS if sign>0 else AZURE,(18.,-3.,7.5*sign),center,r,.051)
        if j in [1,3,5]:bezel(m,(28.,-3.),10.73,3.92,6.,8.34,SKY,OPAL,sign)


def spindle(m):
    m.bone=14
    m.layer=1
    m.lathe([BRONZE,COPPER,IRON,NIGHT,VIOLET,NIGHT,OPAL,BRONZE],
            [(-12.,5.),(2.,11.),(7.,10.),(19.,7.),(27.,9.2),(47.,6.),(73.,8.),
             (87.,11.5),(95.,14.)],n=8,smooth=False)
    for x,diam in [(19.,10.),(35.,10.),(71.,10.4)]:
        m.lathe([BRONZE,OPAL,IRON],[(x-5.,7.),(x-1.,diam),(x+1.6,diam),(x+3.,6.5)],
                n=8,smooth=False)
    for sign in (-1,1):
        for j in (-1,1):
            m.tube(BRONZE,[(0.,.0,6.*sign),(19.,14.*j,7.*sign),(47.,9.*j,6.*sign),
                    (64.,11.*j,5.2*sign),(84.,17.*j,7.*sign)],[2.7,3.82,1.48,1.78,2.81],n=5)
        bezel(m,(50.,0.),18.7,5.4,5.4,8.6,SKY,OPAL,sign)


def oculus(m,base=False):
    m.bone=16 if base else 15
    m.layer=3
    def rim(r,z,n=14):
        return ellipse((0.,0.,z),(r,0.,0.),(0.,r,0.),n)
    for s in (-1,1):
        m.shell([IRON,OPAL,BRONZE,SEA,NIGHT],[rim(r,s*z) for r,z in
                 [(27.,.0),(28.,4.),(26.56,6.),(24.,7.),(20.,6.8),(17.,6.)]],.07)
        m.shell([OPAL,IRON,SEA,BRONZE,COPPER,VELVET],
            [rim(r,z*s) for r,z in [(20.,5.),(19.,8.),(17.,8.),(16.,7.),
                (15.,9.7),(13.,10.7),(11.,9.29)]],.07)
        m.fan(GLASS,rim(11.25,9.42*s),.16,(.0,.0,14.7*s))
        for i in range(7):
            a=tau*i/7.
            def arc(r,d,h):
                return (r*cos(a+d),r*sin(a+d),h*s)
            a1=arc(29.,.0,6.6)
            a2=arc(15.,.0,11.31)
            aa=arc(21.,-.219,9.1)
            bb=arc(21.,.219,9.1)
            p=arc(22.,.0,10.48)
            m.tri(OPAL,a1,aa,p,.065)
            m.tri(BRONZE,a1,bb,p,.05)
            m.tri(COPPER,a2,bb,p,.111)
            m.tri(OPAL,a2,aa,p,.124)
            m.tri(SKY,arc(25.,.0,10.1),arc(21.,-.11,10.7),arc(18.,.0,11.37),.02)
            m.tri(IRON,arc(17.,-.05,11.1),arc(17.,.05,11.1),arc(10.,.0,11.25),.138)
        bezel(m,(.0,.0),12.,8.45,10.,13.06,BLUE,OPAL,s)
    m.shell([VIOLET,BRONZE,IRON],[rim(19.,-6.),rim(25.,-4.),rim(25.,4.),rim(19.,6.)])
    m.oval(VIOLET,(.0,.0,.0),(21.,21.,7.),-.01,n=9,sides=4)


def wing():
    m=Model()
    for j in range(8):primary(m,j)
    for j in range(6):covert(m,j)
    spindle(m)
    oculus(m)
    oculus(m,True)
    return m
