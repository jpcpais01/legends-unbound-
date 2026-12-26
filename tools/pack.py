"""Nightjaws and firecasters. Each socket is painted round to the back."""
from math import cos, sin, tau
from atelier import (
    off, line, dot, arc, poly, organic, trunk, crystal, talon, diamond, eye,
    roundel, INK, FUR, PITCH, STEEL, FLESH, LEATHER, BONE, SILVER, EMBER, VIOLET,
    BRASS
)


def jaw_head(F):
    # A long animal muzzle projects differently from the bowl of the skull.
    ears=[]
    for k in F.order:
        def ear(s=k):
            p=lambda x,r,h:F(x,r*s,h)
            blade=[p(3,8,7),p(-1,15,12),p(-13,15,24),p(-9,6,6)]
            poly(FUR[3],*blade,edge=INK)
            poly(PITCH[1],p(2,11,10),p(-1,13,13),p(-10,14,21),p(-3,9,10))
            line(FUR[6],p(0,14,13),p(-10,15,22))
            line(FLESH[4],p(1,11,10),p(-8,14,19))
        ears.append(ear)
        ear()
    organic(FUR,(0,-1),16,14,-3*F.c)
    for k in F.order:
        p=lambda x,r,h:F(x,k*r,h)
        for j in range(3):
            talon(STEEL,p(-4,10,5-j*5),p(-19+j,19,14-j*11),4.4,k*1.7)
    if F.s<-.68:
        # The eyes and nostrils go behind the jaw.
        organic(PITCH,F(-3,0,1),12,11,1,0)
        for r in [-7,1,7]:
            talon(FUR,F(-3,r,6),F(-17,r*1.43,6+abs(r)*.81),4,2.1)
    else:
        throat=F(5,0,-1)
        tip=F(22,0,-4)
        trunk(FUR,(*throat,10),(*F(12,0,-1),8),(*tip,5),hard=True)
        for k in F.sides(-.07):
            p=lambda x,r,h:F(x,k*r,h)
            poly(FUR[2],p(7,4,0),p(21,5,-4),p(20,5,-8),p(6,12,-7),edge=INK)
            line(PITCH[1],p(1,12,-5),p(10,9,-7),p(20,5,-8),w=3)
            for x in (11,16,20):
                a=p(x,8-(x-11)*.28,-6.8)
                talon(BONE,a,off(a,-1.*F.c,5 if x==16 else 3),1.85)
            sign=1 if p(2,13,7)[0]>p(15,2,4)[0] else -1
            arc=F(8,11*k,2.4)
            eye(EMBER,arc,5.1,sign)
            trunk(STEEL,(*p(13,6,3),1.9),(*p(6,12,8),3.7),(*p(-4,14,11),.1),hard=True)
            line(FUR[5],p(6,11,-4),p(0,14,-1),p(-5,15,1))
            dot(FUR[5],p(14,6,-3))
        dot(PITCH[1],tip,4,3,INK)
        line(STEEL[5],off(tip,-3,-1),off(tip,-1,-2),off(tip,2,-2))
    if F.c*F.near>.21:ears[-1]()
    if F.s>-.61:
        line(FLESH[5],F(11,0,3),F(18,0,0),F(19,0,-1))
        for k in F.sides(.13):
            line(FUR[6],F(3,14*k,-3),F(7,11*k,-5))
            dot(FUR[5],F(9,8*k,-3))
    crystal(STEEL,F(0,0,11),F(-6,0,21),4.3)
    line(FUR[6],F(13,0,6),F(6,0,10),F(-1,0,12))


def mandible(F):
    p=F(10,0,-1)
    trunk(FUR,(*F(0,0,0),5),(*F(8,0,-3),5),(*F(16,0,0),3))
    trunk(FLESH,(*F(2,0,0),3),(*F(9,0,0),3),(*F(16,0,0),1.2))
    for k in F.sides(-.26):
        line(FUR[4],F(0,k*3,-3),F(7,k*4,-5),F(15,k*3,-2))
        for x in (4,8,13):
            a=F(x,k*4,0)
            talon(BONE,a,off(a,1*F.c,-3.9 if x==13 else -2.8),1.82)


def nightjaw(F):
    trunk(FUR,(*F(-31,0,1),7),(*F(-22,0,2),13),(*F(-8,0,2),14),
          (*F(7,0,0),19),(*F(18,0,2),21),(*F(28,0,5),10))
    for f in (20,-20):
        organic(FUR,F(f,0,2),16 if f<0 else 20,14 if f<0 else 19,F.c*3)
    # The ribs wrap over the spine and travel behind the foreleg.
    for f,r,z in F.ordered([(14,0,0),(4,0,2),(-6,0,3),(-16,0,1)]):
        for k in F.order:
            p=lambda b,h:F(f+b,k*(15-.16*h),h+z)
            trunk(STEEL,(*p(2,7),5),(*p(-2,1),4.6),(*p(-2,-6),3),(*p(3,-11),0),hard=True)
            line(STEEL[5],p(-2,4),p(-4,-2),p(-1,-6))
    for x,r,z in F.ordered([(-18,0,10),(-9,0,14),(1,0,16),(10,0,15),(21,0,15)]):
        organic(PITCH,F(x,r,z-5),10,8,-2*F.c)
        line(FUR[5],F(x-6,r-4,z-1),F(x-2,r,z+2),F(x+5,r+4,z))
    for k in F.order:
        if k*F.c<-.3:continue
        for j in range(3):
            crystal(VIOLET,F(13-j*11,14*k,7-j),F(7-j*12,24*k,18-j),4)
    for x,r,z,h,w in F.ordered([(-22,1,9,15,5.3),(-12,-1,12,24,7),
                                  (-3,1,13,26,7),(9,2,14,35,8.4),(20,-2,16,21,6.3),
                                  (14,-10,11,24,6),(5,8,12,25,6.8)]):
        crystal(VIOLET,F(x,r,z),F(x-h*.49,1.93*r,z+h),w)


def night_tail(F):
    pts=[(-1,0,0,5),(-13,4,3,6),(-20,5,8,4),(-27,4,9,3),(-35,3,15,0)]
    trunk(FUR,*[(*F(x,y,z),r) for x,y,z,r in pts],grain=True)
    for i in range(3):
        talon(STEEL,F(-12-i*5,5,6+i*2),F(-16-i*6,7,12+i*4),2.6,-1.)
    crystal(VIOLET,F(-22,4,8),F(-37,1,16),4)


def night_leg(F,fore):
    p=lambda x,z: (x*F.c,z)
    t=20 if fore else 18
    trunk(FUR,(0,-4,4),(1,4,9),(p(-1,11)[0],10,7),(*p(0,t),4))
    organic(PITCH,(0,1),9,10,-1*F.c)
    talon(FUR,p(-3,4),p(-11,13),3.4,1.)
    line(FUR[5],p(3,10),p(1,14),p(2,17))
    if fore:
        crystal(STEEL,(-2,1),F(-4,0,14),5)
        crystal(VIOLET,(3,4),F(-2,2,7),3.)
    else:
        line(FUR[6],(-5,1),(-2,-1),(2,-2))
        line(FUR[5],(-5,4),(-2,2),(4,0))


def night_shin(F):
    trunk(PITCH,(0,-2,5),(0,6,6),(0,13,4),(0,20,3.8))
    organic(FUR,(0,1),5,6,-1,0)
    for j in (5,10):
        line(STEEL[4],(-4,j),(-2,j+3),(3,j+1),w=2)
        line(STEEL[6],(-3,j),(-2,j+2),(2,j))
    talon(STEEL,(F.c*-3,3),(F.c*-10,0),2.9,-1.)


def hound_foot(F):
    organic(FUR,F(-1,0,5),7,5)
    for f,s,h in F.ordered([(5,-4,4),(7,0,4),(5,4,4)]):
        p=F(f,s,h)
        dot(FUR[3],p,4,3,INK)
        talon(BONE,p,F(f+5,s*1.31,1),1.9,.55)
        dot(FUR[5],off(p,-1,-1))


def imp_head(F):
    organic(FLESH,(0,-2),14,15,1)
    for k in F.order:
        a=lambda x,y,h:F(x,k*y,h)
        talon(FLESH,a(-6,8,1),a(-17,21,6),4.1,-3*k)
        line(FLESH[5],a(-3,12,1),a(-12,18,4))
    for k in range(-2,3):
        x=k*4
        talon(FUR,F(-5,x,2),F(-14-abs(k),x*1.4,-12-abs(k)),4,k)
    if F.s<-.65:
        organic(FUR,F(-5,0,1),11,11,-1)
        for i in range(3):talon(FUR,F(-7,i*4-4,9),F(-12,8*i-6,-6),3,1)
    else:
        mask=[F(11,0,10),F(8,10,4),F(10,8,-8),F(15,0,-13),
              F(10,-8,-8),F(8,-10,4)]
        poly(PITCH[1],*mask,edge=INK)
        if abs(F.c)>.53:
            organic(FLESH,F(10,0,-3),9,8,3*F.c)
        chin=F(15,0,-7)
        dot(INK,chin,7,4)
        for j in range(-2,3):
            p=off(chin,j*2.7,-1.-abs(j)*.52)
            poly(BONE[6],p,off(p,1,3+(j%2)),off(p,2,0))
        for k in F.sides():
            p=lambda x,r,h:F(x,k*r,h)
            talon(STEEL,p(2,10,2),p(10,9,-9),4,1.4*k)
            sign=1 if p(1,12,7)[0]>p(12,2,4)[0] else -1
            eye(EMBER,p(10,7,1),4.5,sign)
            trunk(STEEL,(*p(14,2,3),1.),(*p(8,8,7),3.7),(*p(-1,11,9),.6),hard=True)
        line(BONE[5],F(13,0,2),F(15,0,-2),F(13,1,-1))
    for k in F.order:
        p=lambda x,r,h:F(x,k*r,h)
        if k*F.c<-.51:continue
        trunk(PITCH,(*p(0,9,8),5),(*p(-4,11,15),4),(*p(-5,13,21),2),(*p(0,14,26),0),hard=True)
        line(FUR[5],p(1,11,12),p(-2,13,17),p(-3,14,21))
        line(BRASS[5],p(4,8,11),p(-1,14,14))
    crystal(EMBER,F(4,0,9),F(0,0,15),3.)


def imp_chest(F):
    trunk(FLESH,(*F(1,0,19),9),(*F(4,0,10),15),(*F(2,0,0),14),
          (*F(-2,0,-14),9),(*F(-5,0,-21),7))
    for k in F.order:
        p=lambda x,y,h:F(x,y*k,h)
        if k*F.c>-.38:
            for j in range(3):
                line(FLESH[5],p(3,8,-j*4),p(7,6,-5-j*4),p(9,2,-6-j*4))
            talon(LEATHER,p(-2,9,-7),p(-11,11,-21),3.4,1)
    for i in range(4):
        p=F(-9,0,12-i*7)
        organic(PITCH,p,9,6)
        talon(STEEL,p,F(-24+i*2,0,20-i*7),4,1)
    for k in F.order:
        p=lambda x,y,h:F(x,y*k,h)
        for j in range(3):
            crystal(STEEL,p(-3,10+j,6+j*4),p(-17+j*4,17+j,12+j*8),4+j*.7)
    if F.s>-.13:
        for j in range(2):
            line(LEATHER[1],F(9,11*j-5,10),F(13,6-j*6,0),F(9,7*j-8,-10),w=5)
        roundel(BRASS,EMBER,F(14,0,3),5,6)
    for i in range(2):
        pts=[F(-4+cos(t)*10,sin(t)*12,-16+i*4+sin(t)*1.5) for t in (j*tau/16-F.angle for j in range(9))]
        line(INK,*pts,w=6)
        line(LEATHER[3+i],*pts,w=4)
        line(BRASS[5],*[off(p,0,-2) for p in pts])
    for n in range(3):diamond(BRASS,F(-1,n*5-5,-16),2,3)


def imp_tail(F):
    chain=[(0,0,0,4),(-9,4,-7,4),(-24,7,-9,3),(-33,4,-5,2.6),(-37,-3,1,2),(-39,-5,9,1)]
    trunk(FLESH,*[(*F(x,y,z),r) for x,y,z,r in chain])
    talon(PITCH,F(-37,-4,1),F(-32,-7,17),4,2)
    line(EMBER[4],F(-36,-6,5),F(-35,-7,12))


def imp_leg(F):
    trunk(FLESH,(0,-3,3),(1,4,9),(1,11,8),(0,21,4))
    organic(FUR,(0,3),8,8)
    for i in range(3):
        line(LEATHER[1],(-5,4+4*i),(5,7+4*i),w=3)
        line(LEATHER[5],(-4,4+4*i),(5,6+4*i))
    talon(FUR,(-1,0),(-11*F.c,13),3.,1)


def imp_arm(F):
    trunk(FLESH,(0,-3,4),(0,5,7),(0,14,6),(0,22,4))
    organic(PITCH,(0,-1),9,9)
    for i in range(2):
        a=(-5+8*i,0)
        talon(STEEL,a,off(a,-8*F.c,-10-i*7),4,-2)
    line(FLESH[5],(-4,9),(-2,13),(-3,18))


def imp_sleeve(F):
    trunk(FUR,(0,-4,4),(0,7,7),(-1,15,5),(0,22,4),hard=True)
    organic(STEEL,(0,4),7,8)
    talon(STEEL,(-2,5),(-12*F.c,-7),4,1)
    for j in [13,17]:
        line(LEATHER[1],(-5,j),(0,j+2),(5,j+1),w=4)
        line(BRASS[4],(-5,j-1),(0,j+1),(4,j))
        dot(BRASS[6],(-3,j))


def imp_hand(F):
    organic(FLESH,(0,0),7,6,2*F.c)
    for x,r,h in F.ordered([(4,-5,0),(5,-1,-1),(5,3,-2),(0,6,-1)]):
        p=F(x,r,h)
        q=F(x+5,r*1.61,h-5)
        trunk(FLESH,(*p,2.4),(*q,1.8))
        talon(SILVER,q,F(x+7,r*2.,h-11),1.9,-2.)
    line(STEEL[4],F(4,4,4),F(7,-3,4))


def pack(c):
    for name,fn in {
        'jaw':mandible,'hound':nightjaw,'wolf':jaw_head,'scruff':night_tail,'paw':hound_foot,
        'hock':night_shin,'haunch':lambda f:night_leg(f,False),'shoulder':lambda f:night_leg(f,True),
        'imp':imp_chest,'grin':imp_head,'whip':imp_tail,'thigh':imp_leg,
        'bicep':imp_arm,'sleeve':imp_sleeve,'hand':imp_hand
    }.items():c.slot(name,fn)
