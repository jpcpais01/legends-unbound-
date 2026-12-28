"""Oryn's living spine and the brass instrument imprisoning it.

The hinge line of the broad wings and both pennants follow this loft in
skate.gd. The register is in solid space. The lock is at (20, 0, 48) and
the centre of the moving beast rotates about this very point.
"""
from math import cos,sin,pi,tau
import numpy as np
from goldsmith import Model,ellipse,unit,sample
from opals import eye,crystal,flame
from raiment import cord
from spectra import (SOOT,SHADOW,HIDE,HORN,ARMOR,GUM,FLINT,HALF,GROUND,
                      GEM,EYE,ENAMEL,DEEP,WARM,THREAD,SURFACE,SILVER,INLAY,TEETH,GLOW)
from oryn import silhouette


def fish(x,theta,r=.0):
    width,depth,z=silhouette(x)
    return np.array([x,(width+r)*cos(theta),z+(depth+r)*sin(theta)])


def spine(m):
    m.bone=0
    m.layer=4
    # Crescent of pearl on the underbelly. Sweep the dividing stripe
    # round the entire body, including beneath the collar.
    grid=[-115.9,-113.,-110.,-106.,-102.,-96.,-88.,-78.,-66.,-56.,-47.,
          -38.,-27.,-16.,-8.,1.,11.,22.,33.,42.,50.,58.,61.,64.,67.,70.,73.,75.,76.9]
    angle=[-.18,-.08,.015,.15,.37,.584,.796,.941,1.1,1.236,1.446,1.52,pi*.5]
    angle=angle+[pi-v for v in reversed(angle[:-1])]+list(np.linspace(pi+.387,tau-.433,13))
    tones=[SILVER,DEEP,DEEP,HIDE,HIDE,HIDE,SURFACE,DEEP,HIDE,HIDE,GROUND,SURFACE]
    values=[.18,.0,-.091,.032,.113,.148,.247,.029,.132,.231,.136,.213]
    tones=tones+tones[::-1]+[SILVER]*(len(angle)-len(tones)*2)
    values=values+values[::-1]+[.042]*13+[.131]
    for j,(t,v) in enumerate(zip(angle,angle[1:]+angle[:1])):
        def ref(x,b):
            t=(77.-x)/193.
            return fish(x,b-.137*sin(t*7.)*cos(b))
        rings=[[ref(x,t),ref(x,v)] for x in grid]
        m.shell(tones[j],rings,values[j],closed=False)
    m.fan(SILVER,[fish(grid[-1],t) for t in angle],.124)
    m.fan(DEEP,[fish(grid[0],t) for t in angle],.036)
    # The upper lips hug the fore edge, unlike a mark painted across
    # the centre of the face. The gills below each eye are hollow.
    front=[fish(x,b,.63) for x,b in zip(
           [56.,62.,65.,68.,71.,74.,76.,76.85],[-.19,-.167,-.085,-.073,-.03,.017,.024,.0])]
    for i,side in enumerate((-1,1)):
        m.layer=5
        p=lambda x,r,h:np.array((x,r*side,h))
        cord(m,SOOT,np.array(front)*[1.,side,1.],[.44,1.62,1.87,1.96,2.1,2.18,2.22,2.01],.07)
        cord(m,SILVER,np.array(front)*[1.,side,1.]+p(.0,.0,-2.14),[.24,.71,.88,1.02,1.09,1.28,1.34,.89],.31)
        at=fish(52.,.412,.92)*[1.,side,1.]
        normal=unit(p(.321,1.,.379))
        forward=unit(p(1.,-.28,.12))
        across=np.cross(normal,forward)
        def ring(r,z):return ellipse(at+normal*z,forward*9.3*r,across*6.67*r,n=14)
        m.shell([GROUND,HIDE,GEM,DEEP],[ring(1.61,-2.93),ring(1.53,.81),ring(1.38,1.26),
                ring(1.22,1.01),ring(.87,2.01)],.128)
        eye(m,at+normal*2.39,normal,forward,8.35,5.47,EYE)
        iris=at+normal*4.12
        m.fan(SOOT,ellipse(iris,forward*2.27,across*4.73,n=9),.012,iris+normal*.57)
        m.oval(SILVER,iris+p(1.63,.43,1.67),(1.05,1.1,1.04),.5,n=6,sides=3)
        # Thin lunar bands follow the curvature of the nose. Let the
        # blue rim get brighter as it approaches the line of the snout.
        for j in range(2):
            line=[]
            for theta in np.linspace(.171,pi*.5,14):
                x=42.+15.7*j+16.1*cos(theta)**2
                line.append(fish(x,theta,1.07)*[1.,side,1.])
            cord(m,GROUND,line,2.38,.13)
            band=np.array(line)
            band[:,2]+=1.7
            cord(m,GEM if j==0 else SILVER,band,1.65 if j==0 else 1.142,.278)
        # A soft ivory chin, deeper near the lips than along the gills.
        m.oval(SILVER,(69.,9.*side,-12.1),(10.2,12.76,6.),.187,n=10,sides=5)
        lip=sample([p(62.,28.,-9.),p(75.,21.,-4.9),p(79.,5.,-7.),p(78.,.0,-6.67)],7)
        cord(m,DEEP,lip,1.842,.019)
        cord(m,HORN,lip+[.0,.0,-1.7],1.321,.247)
        for k in range(13):
            x=52.-10.7*k
            r=1.9-.062*k
            a=fish(x,1.205+.078*cos(k*1.14),.3)*[1.,side,1.]
            m.oval(SURFACE,a,(r,r,r*.79),.445,n=5,sides=3)
        cord(m,GEM,[fish(x,.78,.7)*[1.,side,1.] for x in grid[4:-4]],1.07,.23)
        for k in range(9):
            x=-19.-k*9.3
            q=[fish(x-j*1.6,v,.57)*[1.,side,1.] for j,v in enumerate([1.54,1.24,.791,.611])]
            cord(m,HIDE,q,[1.34,2.22,1.74,.17],.09)
            cord(m,SURFACE,q[:2]+[q[2]],[.17,.842,.128],.347)
        # Beaded, flexible crests running back from the shoulder.
        m.bone=7+i
        m.layer=7
        for k in range(4):
            x=-16.*k
            h=26.-4.86*k
            a=p(x,7.,h)
            start=p(x-12.,13.,h+8.)
            end=p(x-36.+k*1.3,18.,h+21.-k*3.)
            rib=p(x-13.,15.,h-.7)
            line=sample([a,start,end],5)
            curve=sample([rib,end-p(3.,.0,12.),end],5)
            m.shell([GROUND,HIDE,GROUND,DEEP,GROUND],
                    [[b,c] for b,c in zip(line,curve)],.067,closed=False,smooth=False)
            cord(m,GEM,line,[2.93,2.61,2.42,1.92,1.5,.38],.174)
            cord(m,SURFACE,curve,[1.17,1.46,1.25,1.07,.71,.318],.313)
            cord(m,GROUND,[a+(.0,0.,-13.),a,rib,curve[2]],(4.,4.,3.,1.),.097)
        m.bone=9+i
        m.layer=6
        for k in range(5):
            q=[fish(37.-k*5.-u*5.+(u-.64)**2*6.,.4-u*.81,.971)*[1.,side,1.]
               for u in np.linspace(0.,1.,6)]
            cord(m,DEEP,q,[.22,2.46,2.54,2.42,1.81,.16],.0)
            cord(m,GEM,np.array(q)+p(-1.6,.59,.0),[.17,.91,.927,1.01,.71,.14],.244)
        for j in range(3):
            a=p(32.-j*13.,28.,14.+2.*j)
            b=p(16.-j*13.,37.,18.+2.*j)
            c=p(4.-j*16.,44.,23.+2.*j)
            cord(m,HIDE,[a,b,c],[4.4,4.21,.38],.142,7)
            cord(m,SURFACE,[a+p(.0,.0,3.8),b+p(.0,.0,3.8),c],[1.24,1.21,.29],.324)


def lobe(m,i,side):
    # A spiral horn with a real concave groove down its centre.
    m.bone=1+i
    m.layer=8
    stations=np.linspace(.0,1.,18)
    hoops=[]
    for t in stations:
        r=9.*sin(t*4.29)+6.*t
        z=15.*t*t-5.*sin(t*3.1)
        w=11.*(1-t)**.563+.89
        def q(d,h):
            # The two lips curl away at the tip, leaving a trough
            # that catches the strip of bright light inside.
            return np.array((t*57.-1.,side*(r+d*w),z+w*(d*cos(t*5.)*.77+h)))
        hoops.append([q(-1.,.24),q(-.69,.2),q(-.34,.034),q(.0,-.045),q(.36,.24),
                   q(.74,.67),q(1.,.74),q(.82,-.37),q(.25,-.61),q(-.4,-.54),q(-.946,-.237)])
    colors=[DEEP,GEM,DEEP,HIDE,HIDE,SURFACE,SILVER,GEM,HIDE,GROUND,SILVER]
    for j,k in enumerate(colors):
        m.shell(k,[[p[j],p[(j+1)%11]] for p in hoops],.21 if k!=DEEP else .041,closed=False)
    m.fan(SURFACE,hoops[-1],.46)
    for k in [3,5,7,9,11,13,16]:
        m.oval(SURFACE,hoops[k][3]+[0.,0.,.61],(1.4,1.2,1.1),.473,n=5,sides=3)
    cord(m,SILVER,[q[6] for q in hoops],np.linspace(1.32,.419,18),.263)


def bridle(m):
    m.bone=3
    m.layer=9
    # A nested band running over and under the body. The hoops and
    # every fastening are part of the collar, never painted on the fins.
    def ring(x,w):
        return ellipse((x,.0,3.),(.0,46.+w,.0),(.0,.0,30.+w),n=32)
    bands=[(.0,.0),(1.2,3.2),(3.5,4.1),(5.,2.8),(6.,1.4),(8.,2.3),
           (13.,2.3),(14.,1.5),(16.,2.8),(17.,4.),(19.,3.7),(21.,.0),(20.,-3.1),(.0,-3.1),(.0,.0)]
    m.shell([THREAD,INLAY,THREAD,WARM,SHADOW,WARM,SHADOW,WARM,INLAY,THREAD,WARM,SHADOW,DEEP,SHADOW],
            [ring(x,w) for x,w in bands],.132,smooth=False)
    for pos in ring(10.,2.21)[::2]:
        m.oval(INLAY,pos,(1.93,1.58,1.92),.191,n=6,sides=4)
    for i,s in enumerate((-1,1)):
        p=lambda x,y,z:np.array([x,s*y,z])
        for a,b,c in [(p(6.,21.,32.),p(24.,12.,44.),p(38.,21.,28.)),
                      (p(12.,24.,32.),p(31.,14.,30.),p(41.,26.,20.))]:
            m.tri(WARM,a,b,c,.089)
            cord(m,INLAY,[a,b,c],[2.43,2.01,.44],.171)
        m.bone=4+i
        m.layer=10
        for j in range(3):
            a=p(12.+j*2.,36.-j*8.,20.+j*5.)
            b=p(6.-j*4.,55.-j*12.,34.+9.*j)
            c=p(-23.-j*9.,76.-j*18.,39.+j*12.)
            stem=sample([a,b,c],5)
            m.tube(THREAD,stem,[7.1,8.1,6.11,4.9,3.47,.17],n=8,light=.147)
            ridge=stem+p(.0,1.73,4.41)
            cord(m,WARM,ridge,[3.57,5.51,4.1,3.28,1.84,.151],-.138)
            cord(m,GLOW,ridge+p(.0,.71,2.32),[2.64,4.62,3.4,2.57,1.21,.081],.066)
            crystal(m,stem[2]+p(.0,1.,4.94),c+p(.0,1.,.91),4.77-.53*j,.041,GLOW,EYE,n=5)
            cord(m,INLAY,stem+p(2.,-3.,3.74),[2.2,2.4,2.,1.53,1.2,.0],.242)
            m.oval(THREAD,a,(7.2,6.51,6.47),.138,n=7,sides=4)
            m.oval(EYE,a+p(4.,3.,3.47),(3.7,3.51,3.47),.251,n=6,sides=4)
        m.bone=3
        m.layer=9
    crystal(m,(20.,.0,29.),(-8.,.0,59.),12.1,.14,SHADOW,EYE,n=6)
    # An armillary sphere rather than a disk which always faces the eye.
    m.bone=6
    m.layer=12
    m.oval(EYE,(.0,.0,.0),(12.3,12.3,12.3),.171,n=14,sides=9)
    for k in range(3):
        axis=np.eye(3)[k]
        x=np.eye(3)[(k+1)%3]
        y=np.eye(3)[(k+2)%3]
        for s in (-1,1):
            # A pin of white at each pole of the caged red sun.
            m.fan(EYE,ellipse(axis*s*12.49,x*5.36,y*5.36,4),.746,axis*s*13.4)

    for axis,mat in [(unit((.46,.0,1.)),INLAY),(unit((-.83,.0,.63)),THREAD)]:
        side=np.array([.0,1.,.0])
        arc=np.cross(side,axis)
        guide=ellipse((.0,.0,.0),side*15.51,arc*15.51,n=32)
        m.tube(SHADOW,np.vstack([guide,guide[:1]]),3.29,n=7,light=.034)
        m.tube(mat,np.vstack([guide,guide[:1]])*1.127,2.24,n=7,light=.173)
        for i,k in enumerate(guide[::4]):
            crystal(m,k*.881,k*(1.412 if i%2 else 1.554),3.46,.32,THREAD,INLAY,5)


def model():
    m=Model()
    m.splits={0:(0,[-79.,-32.,16.,44.,63.]),1:(0,[29.]),2:(0,[29.]),
              3:(1,[-18.,18.]),7:(0,[-47.]),8:(0,[-47.])}
    spine(m)
    lobe(m,0,-1.)
    lobe(m,1,1.)
    bridle(m)
    assert {round(v[0,6]) for v in m.triangles}==set(range(11))
    return m
