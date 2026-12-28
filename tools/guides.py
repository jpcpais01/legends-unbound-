"""Three flying messengers. Coordinates are forward, right, and up.

The curved leading edges, wing borders, veins and the eye on each
surface share each hinge. The trailing fins flutter independently.
"""
from math import sin,cos,tau,pi
import numpy as np
from atelier import palette,PITCH,INK,BRASS,SILVER
from goldsmith import Model,ellipse,sample
from raiment import cord
PERI=palette('271147 401a74 6137ac 886aff b094ff e1c7ff fff3ff')
GRAPE=palette('271031 611452 902d79 d64eae ff80db ffadf5 fff6fd')
DUSK=palette('18133b 23185b 324197 376ad9 5ee5fb bdf9ff f8fffc')
SOL=palette('391331 781c29 b3451b ed7221 ffad44 ffe575 fffbe1')
FLAME=palette('390d20 741727 b43130 e74633 ff7742 ffb365 ffeabd')
RIVER=palette('0c2637 0c4250 138081 18bdab 41e9c9 adf9df fbffe1')
TIDE=palette('0b2338 143960 186aba 4197ef 65dded bfefff f2ffff')
PAIRS=[(PERI,GRAPE,DUSK),(SOL,FLAME,SOL),(RIVER,TIDE,RIVER)]


# Retain the swept tips and swallow-tails in the original paintings.
FORE=[[(0,-5),(3,7),(9,17),(25,23),(34,22),(28,15),(35,18),(33,11),
     (36,11),(30,6),(26,4),(27,1),(24,-3),(19,-5),(10,-7)],
                  [(0,-4),(2,9),(9,22),(14,26),(15,21),(24,26),(34,23),
     (27,20),(35,14),(30,8),(32,5),(26,6),(22,-1),(16,-4)],
                  [(0,-3),(1,8),(7,15),(15,20),(26,21),(32,19),(38,12),(30,12),
     (33,6),(29,6),(30,3),(20,-2),(14,-4)]]
HIND=[[(0,1),(9,1),(22,-1),(24,-6),(20,-12),(16,-12),(15,-17),
     (17,-23),(19,-30),(13,-26),(9,-19),(6,-13),(3,-12)],
                  [(0,2),(15,2),(29,-4),(32,-9),(24,-9),(20,-15),(24,-19),
     (17,-18),(14,-20),(9,-19),(10,-25),(4,-16),(1,-12)],
                  [(1,3),(15,1),(21,-4),(22,-13),(19,-16),(17,-23),(23,-32),(15,-29),
     (12,-22),(10,-13),(8,-12),(5,-28),(1,-22)]]

DARK,HIGH,LOW,TAIL,EDGE,LINE,PUPIL,LAMP,SPOT=1,2,7,8,9,10,24,27,31

def colours():
    for upper,lower,accent in PAIRS:
        ramps=[PITCH]*32
        ramps[0]=[INK]*8
        ramps[HIGH]=upper
        ramps[LOW]=lower
        ramps[TAIL]=accent
        ramps[EDGE]=upper
        ramps[LINE]=accent
        ramps[PUPIL]=lower
        ramps[LAMP]=BRASS
        ramps[SPOT]=SILVER
        yield ramps


def wing(m,k,s,fore):
    m.layer=11 if fore else 10
    form=FORE[k] if fore else HIND[k]
    color=HIGH if fore else LOW
    mid=np.array((14.1,7.5) if fore else (9.1,-7.2))
    def point(q,z=.0):
        u,v=q
        # The costal margin rolls into the wind. A shallow transverse
        # vault makes the underside a different colour when viewed low.
        lift=.0027*u*(34.-u)+.0023*v*(24.-v)+.094*v-.037*u
        return np.array([v,u*s,lift+z])
    def at(j,r=1.,z=.0):
        return point(mid+(form[j]-mid)*r,z)

    for i in range(-1,len(form)-1):
        m.quad(DARK,at(i,1.,-.39),at(i+1,1.,-.39),at(i+1,1.,.39),at(i,1.,.39),.057)
        # A scalloped band of iridescent scales surrounds a milk-white
        # pupil. The underside is quieter, with its own rose border.
        for face in [-1,1]:
            light=.042*face+.057*(i%2)
            line=EDGE if 0<=i<=3 else TAIL
            m.quad(line,at(i,1.,.39*face),at(i+1,1.,.39*face),
                   at(i+1,.892,.64*face),at(i,.892,.64*face),light+(.149 if i in (0,1,2,3) else -.22))
            a=at(i,.892,.64*face)
            b=at(i+1,.892,.64*face)
            p=at(i,.68,.77*face)
            q=at(i+1,.68,.77*face)
            root=point(mid,face*.84)
            m.tri(color,a,b,q,light+.029)
            m.tri(color,a,p,q,light+.051)
            m.tri(color,p,q,root,light+.097)
            if i>=2:
                m.tri(TAIL if face<0 else color,.9*p+.10*q,.12*p+.88*q,
                      .41*a+.46*b+.13*q+np.array((0,0,.2*face)),light+.36)
            m.tri(color,root,p*.83+a*.17,
                  .22*a+.67*p+.11*q+np.array([0,0,face*.22]),light-.185)

    u,v=((18,9) if fore else (12.5,-7.1))
    w,r=((5.45,4.96) if fore else (3.17,2.95))
    for face in [-1,1]:
        def loop(g,z):
            return ellipse(point((u,v),face*z),[0,w*g*s,0],[r*g,0,0],10)
        rim=loop(1.,1.02)
        m.shell([PUPIL,HIGH if fore else LOW,DARK],[loop(1.05,.51),rim,loop(.827,1.34),loop(.69,1.28)],.223,smooth=False)
        m.fan(DARK,loop(.715,1.28),.061,point((u,v),face*1.63))
        iris=point((u,v),face*1.719)
        # A cut blue star, a sun drop and a ring of dew.
        width=w*[.61,.51,.56][k]
        rays=ellipse(iris,[0,width*s,0],[r*.71,0,0],4 if k!=2 else 7,pi*.28 if k==1 else 0.)
        m.fan(LINE,rays,.187,iris+[0,0,face*.64])
        u0=iris+np.array([.89,.57*s,face*.76])
        m.tri(SPOT,u0+[1.12,0,0],u0+[0,.88,0],u0-[1.08,.67,0],.48)
    cord(m,EDGE,[at(i,1.,.13) for i in range(5)],[.39,.75,.73,.58,.23],.226,n=5)
    cord(m,color,[at(i,1.,-.09) for i in range(-1,3)],[.65,.78,.62,.31],-.115,n=4)
    if fore:
        q=[point((0.,.5),.64),point((8.8,5.),.87),point((13.2,6.3),1.25)]
        cord(m,LINE,q,[.74,.65,.13],.329,n=4)
    else:
        for i in (4,7):
            cord(m,HIGH,[point(mid,.76),at(i,.64,1.),at(i,1.,.26)],[.19,.67,.15],.212,n=4)


def model(k):
    m=Model()
    m.layer=7
    # Teardrop thorax, velvet collar and the lantern between the wings.
    m.lathe(LOW,[(-5,1.96),(-2.2,3.57),(1.2,4.14),(4.5,2.86),(5.5,2.13)],9,.048)
    m.oval(EDGE,(.34,0.,.28),(3.36,3.44,4.34),.141,n=8,sides=4)
    m.oval(LINE,(1.,0.,3.59),(2.57,2.63,1.52),.28,n=7,sides=3)
    m.oval(SPOT,(1.6,.25,4.59),(1.26,1.19,.93),.483,n=5,sides=3)
    m.bone=1
    m.layer=5
    m.lathe(HIGH,[(-11.1,.37),(-8.,1.53),(-4.,2.26),(-.39,2.64),(2.,1.45)],8,.154)
    for i in range(3):
        x=-1.85-i*3.13
        g=2.68-.45*i
        m.lathe(LINE,[(x-.77,g-.4),(x,g+.09),(x+.54,g-.24)],7,.217)
    m.bone=2
    m.layer=8
    m.oval(DARK,(.0,.0,.0),(3.24,3.24,3.38),.052,n=9,sides=4)
    for i,s in enumerate((-1,1)):
        m.oval(LINE,(1.65,s*2.35,.72),(1.67,1.36,2.09),.27,n=7,sides=4)
        m.oval(SPOT,(2.19,s*2.74,1.79),(.94,.94,.88),.36,n=5,sides=3)
    for j,s in enumerate((-1,1)):
        m.bone=3+j
        tip=np.array((8.1+1.93*k,8.*s,3.75+.21*s))
        path=sample([(0.,0.,0.),(4.5,.4*s,5.75),(6.1,s*5.7,6.5),tip],5)
        cord(m,TAIL,path,[.71,.56,.52,.52,.61,.52],.22,n=5)
        m.oval(EDGE,tip,(.94,.97,1.51),.48,n=6,sides=3)
        m.bone=5+j
        wing(m,k,s,True)
        m.bone=7+j
        wing(m,k,s,False)
        m.bone=9+j
        m.layer=9
        # Pendant streamers taper to a coloured scale, each on its
        # own pivot so the train catches up after the wing reverses.
        train=[(0.,0,0),(-5.4,s*1.24,1.8),(-9.7-k,s*.97,-.7),(-14.3-2.8*k,-1.8*s,1.3)]
        cord(m,LOW,train,[1.44,.85,.77,.17],.194,n=5)
        m.oval(LINE,train[-2],(2.83,1.29,.87),.176,n=6,sides=3)
    return m
