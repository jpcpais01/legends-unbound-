"""Iona, last singer of the drowned cloister.

Every dart in the pleated hem has its own moving edge. The two pairs
of veils and the light at her fingertip turn with her. See iona.gd.
"""
from math import sin,cos,pi,tau
import numpy as np
import atelier as a
from atelier import palette
from goldsmith import Model,ellipse,unit,sample
from opals import tuft
from raiment import cord,hoop
from nightpost import (loop,eyes,gem,INK,SHADE,SKIN as SKIN_ID,GOLD,STEEL,CHEEK,
                       CLASP,COAT,HAIR as HAIR_ID,GLASS,CORE,BONE,LEATHER,TRIM,
                       LINEN,APRON,SILVER,WAX,LEAF,LIGHT)


SILK=palette('102538 173751 21536e 177788 3cb4b1 79e9ce d5fff1')
TWILL=palette('23193c 292155 324385 326aa4 4c9fc3 99dbe3 effdec')
SKIN=palette('351d2c 4d2731 753b38 985144 c57959 efa574 ffdba4')
HAIR=palette('262544 474976 7484a9 91bbcb b7ddde e5f4e3 fffae2')
PINK=palette('33122a 542043 804261 b65273 ed7f82 ffa589 fff5bd')
ROPE=palette('181636 3c2954 574579 785599 b379b9 f7c6de fff2dc')

def colours():
    return [[a.INK]*8,a.PITCH,SKIN,a.BRASS,a.STEEL,a.FLESH,a.BRASS,SILK,HAIR,
            a.GLACIER,a.EMBER,a.BONE]+[a.PITCH]*12+[
                a.INDIGO,PINK,ROPE,TWILL,a.SILVER,a.RUBY,a.SEA,a.FEATHER]


def bound(m,colour,triangle,shine):
    indices,points,normals=zip(*triangle)
    m.tri(colour,*points,shine,normals)
    m.triangles[-1][:,6]=indices


def ribbon(m,k):
    # Both stripes share a set of moving battens. Model each stripe
    # with a curved section so it can also be seen from the side.
    s=1-k*2
    m.layer=5+k
    start=34+6*k
    for side in range(2):
        ink=HAIR_ID if not side else TRIM
        def row(j,h):
            x=h/5.
            u=j/5.
            y=(x-.5)*(10.-3.*u) if not side else 7.+3.*u+(x-.5)*5.17
            curl=cos(x*pi*2.)
            p=np.array((curl*.935+side*2.,y*s,(x-.5)*(10.*u*u)+side*(1.+8.*u)))
            n=unit((-1.,s*sin(tau*x)*.746,.11))
            return start+j,p,n
        for j in range(5):
            for h in range(5):
                c=ink
                if h==0:c=GOLD if side else SILVER
                if h==4:c=LINEN if side else SHADE
                q=row(j,h),row(j,h+1),row(j+1,h+1),row(j+1,h)
                shine=[.115,.193,.032,.272,-.084][h]
                bound(m,c,[q[0],q[1],q[3]],shine)
                bound(m,c,[q[1],q[2],q[3]],shine)
        m.bone=start+5
        cord(m,GOLD,[row(5,h)[1] for h in range(6)],.56,.087,4)
        end=row(5,1)[1]
        m.oval(LIGHT if not side else GOLD,end,(1.27,1.117,1.766),.241,7,3)
        if side:gem(m,end+np.array((.0,.0,-3.)),(-1,.372*s,.0),3.,1.618,TRIM)


def dress(m):
    # A vertex on the side of a panel belongs to its moving rib.
    # The next panel uses that same rib, even in a hard turn.
    m.layer=4
    def column(j,u,d=.0):
        j%=18
        x=14.16*u*u+d
        z=-47.*u+u*u*1.72*cos(j*5.*tau/18.)
        return j+16,np.array((x,.0,z)),unit((1.,.0,.642*u))
    hs=[.0,.13,.27,.39,.57,.721,.829,.882,.921,.956,.984,1.]
    for j in range(18):
        ink=COAT if j%5 not in (0,3) else APRON
        for h,(v,w) in enumerate(zip(hs,hs[1:])):
            kind=ink if h not in [7,9,10] else [GOLD,APRON,GLASS][[7,9,10].index(h)]
            light=[-.076,.037,-.021,.095,.134][j%5]+.054*cos(v*pi*2.)
            a,b,c,d=column(j,v),column(j+1,v),column(j+1,w),column(j,w)
            bound(m,kind,[a,d,c],light)
            bound(m,kind,[a,c,b],light)
        m.bone=16+j
        stripe=[column(j,v,.14)[1] for v in hs]
        cord(m,APRON if j%3 else LINEN,stripe,.581,-.086,4)
        cord(m,GOLD,stripe[4:],[.23,.54,.625,.493,.61,.683,.71,.686],.089,4)
        if j%2==0:
            gem(m,column(j,.793,.49)[1],(1.,.0,.47),3.12,1.636,TRIM if j%4 else GLASS)
            pearl=column(j,1.019,.389)[1]
            m.oval(LIGHT,pearl,(.86,.93,1.439),.278,6,3)
    # Tied coral vest, chased metal buckle and the knot of the train.
    m.bone=0
    m.layer=7
    m.shell([GOLD,APRON,GOLD,LEATHER,GOLD,COAT,GOLD],[hoop(z,x,y,n=18)
            for z,x,y in [(-5.4,11.94,13.),(-4.33,12.16,13.43),(-3.13,11.726,13.),
                (-1.88,11.841,12.96),(-.49,11.73,12.878),(.48,11.55,12.8),(2.19,11.423,12.33),
                (2.94,11.376,12.27)]],.057,caps=True)
    for s in [-1,1]:
        gem(m,(11.97*s,-1.,-.43),(s,.0,.064),5.476,4.629,GLASS)
        cord(m,GOLD,[(11.72*s,-.6,-4.73),(12.47*s,.23,-8.367),(13.37*s,.77,-14.53)],
             [.669,.433,.541],.124)
        m.oval(LIGHT,(13.317*s,.761,-14.53),(1.24,1.18,1.85),.287,7,4)
    m.bone=1
    m.shell([COAT,COAT,COAT,COAT,COAT,GOLD,SKIN_ID],
        [hoop(z,x,y,dx,n=16) for z,x,y,dx in [(-1.,10.1,10.917,.0),(5.,8.34,9.465,.0),
          (13.,9.726,11.18,.742),(16.87,10.57,12.48,.682),(19.87,8.931,11.82,.278),
          (24.13,6.12,6.327,.0),(24.772,5.421,6.4,.15),(30.,4.431,4.846,.671)]],.041,caps=True)
    for s in [-1,1]:
        for side in [-1,1]:
            path=[(s*x,(y*side),z) for x,y,z in [(3.1,-9.41,21.82),(7.78,-7.2,19.7),
                  (9.67,-4.122,16.58),(10.58,.0,13.69),(8.68,4.3,5.27),(7.96,6.71,2.77)]]
            cord(m,TRIM,path,[2.45,2.61,2.291,2.379,2.38,1.761],.077)
            cord(m,GOLD,[np.array(p)+(2.41*s,.0,.0) for p in path],.584,.14,4)
        gem(m,(s*11.52,.0,15.92),(s,.0,.351),4.192,3.755,TRIM)


def hands(m,k):
    s=1-2*k
    m.layer=8+k
    m.bone=8+3*k
    m.shell([APRON,APRON,COAT,APRON,GOLD],[
        hoop(z,x,x,n=10) for z,x in [(-2.,3.8),(2.,4.46),(7.,4.768),(13.,5.44),
                                      (16.,5.64),(17.,5.763)]],.071,caps=True)
    m.oval(COAT,(.0,.0,16.22),(6.37,6.52,6.39),.11,10,5)
    loop(m,GOLD,hoop(15.,6.38,6.74,n=10),.713,.167)
    for y in [1,-1]:
        gem(m,(3.39,y*5.47,16.12),(.59,.81*y,.12),3.7,2.88,TRIM)
    m.bone+=1
    m.shell([GOLD,CLASP,GOLD,APRON,COAT,APRON],
            [hoop(z,x,x,n=9) for z,x in [(-.93,3.8),(.043,4.234),(1.2,4.089),(2.18,4.191),
                (5.024,4.527),(13.68,4.61),(18.91,4.249)]],.123,caps=True)
    m.bone+=1
    m.layer=10
    m.oval(SKIN_ID,(1.76,.0,.0),(3.817,3.05,1.864),.206,10,4)
    cord(m,SKIN_ID,[(.0,-s*.937,.0),(2.26,-s*3.,.627),(3.81,-s*3.47,1.282)],
          [1.71,1.171,.732],.222)
    for j in range(4):
        h=(j-1.6)*s*1.46
        x=9.16 if j==0 else 8.641-j*.923
        z=1.927 if j==0 else .82-j*.53
        cord(m,SKIN_ID,[(2.75,h,.0),(5.62,h,.66),(x,h*1.25,z)],[1.132,.849,.736],.279,5)
    m.oval(GOLD,(3.624,.0,1.317),(1.553,2.471,.537),.046,8,3)
    # A long embroidered split sleeve with two pearl weights.
    m.bone=14+k
    m.layer=8+k
    wires=[]
    for j in range(7):
        u=j/6.
        edge=[]
        for i in range(7):
            t=i/6.
            edge.append(np.array((3.-8.*u+t*(5.+11.*u),s*(u*5.72+1.903*sin(t*tau+.61*u)),
                       -u*(30.+5.31*cos(3.43*t)))))
        wires.append(edge)
    m.shell([APRON,COAT,APRON,COAT,APRON,COAT],np.transpose(wires,(1,0,2)),
            .086,closed=False,smooth=False)
    for j in [0,3,6]:
        cord(m,GOLD if j in [0,6] else GLASS,[row[j] for row in wires],.574,.178,4)
    cord(m,GOLD,wires[-1],.768,.156,4)
    for pt in wires[-1][::3]:
        m.oval(LIGHT,pt,(.932,1.,1.43),.248,6,3)


def portrait(m):
    m.bone=2
    m.layer=11
    m.oval(HAIR_ID,(-2.039,.0,2.344),(10.315,11.31,13.188),.113,16,6)
    m.oval(HAIR_ID,(-5.71,-.531,13.71),(8.33,9.626,9.12),.071,14,6)
    loop(m,GOLD,hoop(14.2,8.514,9.784,-5.71,-.531,14),.88,.137)
    m.shell(SKIN_ID,[hoop(z,x,y,dx,n=16) for z,x,y,dx in [
        (-9.623,1.52,2.91,5.),(-8.56,4.731,5.423,4.421),(-5.48,7.61,8.33,2.393),
        (-1.9,8.81,10.104,1.536),(3.,9.274,10.273,1.401),
        (6.34,9.361,10.23,.963),(9.774,6.107,6.395,1.036)]],.293,caps=True)
    m.oval(SKIN_ID,(10.13,.0,-.418),(1.217,1.28,3.05),.228,7,4)
    m.oval(SKIN_ID,(11.012,.0,-1.47),(1.181,1.437,1.267),.328,8,4)
    cord(m,TRIM,[(9.93,-2.61,-4.062),(10.,.0,-5.048),(9.91,2.67,-4.33)],
         [.251,.733,.259],-.063,4)
    for s in [-1,1]:
        def p(x,y,z):
            return np.array((x,s*y,z))
        cord(m,SHADE,[p(10.49,2.19,4.16),p(9.81,4.224,4.84),p(8.,6.831,4.97)],
              [.443,.777,.297],-.139,4)
        cord(m,SHADE,[p(10.636,2.541,1.69),p(9.611,4.852,1.1),p(8.16,6.93,2.12)],
             [.191,.466,.39],-.171,4)
        m.oval(SKIN_ID,p(.0,10.17,-1.),(2.83,1.63,3.821),.19,8,4)
        for j in range(3):
            tuft(m,HAIR_ID,p(.748,2.72+j*2.7,11.81),
                 p(6.96-j*1.19,5.28+j*2.64,8.445-j*.52),
                 p(10.63-j*3.641,2.075+j*4.48,5.636-j*4.59),
                 3.981,(1.,s*.7,.34),LIGHT,.214-.052*j)
        cord(m,GOLD,[p(10.291,0,5.72),p(9.011,6.48,6.837),p(5.229,10.391,8.557),
             p(-.278,11.79,9.),p(-9.,9.235,7.33)],.796,.238)
        cord(m,GOLD,[p(-1.,7.,8.),p(-3.48,17.4,22.367)],1.009,.187)
        m.oval(TRIM,p(-3.48,17.4,22.367),(1.734,1.74,2.03),.184,7,3)
        gem(m,p(-2.522,14.18,18.19),(.833,s*.46,.0),3.54,1.983,GLASS)
        tuft(m,HAIR_ID,p(-6.326,4.57,9.),p(-10.241,7.9,.762),
             p(-10.78,4.229,-13.21),6.48,(-1.,.51*s,.12),HAIR_ID,.076)
    gem(m,(10.792,.0,6.411),(1,.0,.07),3.625,2.21,GLASS)
    gem(m,(-13.49,.0,4.741),(-1,.0,.17),5.024,4.714,TRIM)
    gem(m,(-4.072,-.2,21.417),(.557,.0,.372),5.84,3.061,TRIM)
    for k in range(2):
        eyes(m,1,k)
        s=1-2*k
        m.layer=13
        m.bone=6+k
        cord(m,GOLD,[(.0,.0,.0),(1.25,2.18*s,-7.4),(2.43,2.789*s,-17.5)],
             [.829,.7,.469],.113)
        gem(m,(1.286,s*2.3,-7.68),(.81,s*.75,.0),5.418,2.61,TRIM)
        m.oval(LIGHT,(2.43,2.789*s,-17.5),(1.387,1.347,2.357),.344,7,3)


def model():
    m=Model()
    dress(m)
    portrait(m)
    for k in range(2):
        ribbon(m,k)
        hands(m,k)
    return m
