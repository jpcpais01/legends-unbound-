"""The last herald of the Crossing, a griffin of pale jasper and beaten gold."""
from math import sin, cos, tau, pi
from atelier import (
    off, line, dot, poly, organic, trunk, crystal, talon, diamond, eye, roundel,
    band, INK, BRASS, STEEL, PITCH, GLACIER, CHALK, palette, SEA, FEATHER
)
SNOW=palette('1d2332 33455c 586c81 8296a0 bac7c3 e7e9d8 fffae9')
JADE=palette('112936 173c48 245760 318080 5cafa3 98dfc0 effbd2')


def feather(pal,a,b,r,curl=0.,trim=False):
    axis=band(a,b)
    p=lambda t,u:axis(t,r*u+sin(t*pi)*curl)
    parts=[p(0,-.17),p(.21,-.7),p(.43,-1),p(.56,-.88),p(.52,-.65),p(.61,-.87),
           p(.82,-.67),p(1,0),p(.78,.61),p(.64,.7),p(.51,.32),p(.55,.89),
           p(.31,.91),p(.09,.55)]
    poly(pal[2],*parts,edge=INK)
    poly(pal[4],*parts[:8],p(.62,-.13),p(.11,-.04))
    poly(pal[5],p(.22,-.58),p(.38,-.82),p(.89,-.34),p(.97,-.07),p(.7,-.12))
    poly(pal[3],p(.11,.04),p(.51,.21),p(.98,.0),p(.62,.44),p(.39,.60))
    line(pal[6],p(.13,-.11),p(.32,-.2),p(.64,-.08),p(.87,-.04))
    line(pal[5],p(.63,.09),p(.83,.27),p(.93,.04))
    line(pal[1],p(.52,.05),p(.76,.39))
    if r>=7:
        line(pal[3],p(.26,.64),p(.49,.74))
        line(pal[4],p(.51,.74),p(.32,.23))
        line(pal[2],p(.70,-.31),p(.74,-.51))
        line(pal[2],p(.38,-.13),p(.53,-.42))
    if trim:
        line(BRASS[1],p(.42,-.79),p(.61,0.),p(.4,.8),w=4)
        line(BRASS[5],p(.42,-.79),p(.61,0.),p(.4,.8),w=2)
        line(BRASS[7],p(.44,-.64),p(.56,-.1))
        dot(BRASS[7],p(.39,-.06),1.2)
        line(GLACIER[5],p(.64,-.44),p(.81,-.04))
    line(INK,*parts,parts[0])


def chest(F):
    # The white chest ruff is drawn as a set of overlapping feathers,
    # separated from the swept dark mantle on the back of the beast.
    trunk(JADE,(*F(-38,0,0),16),(*F(-27,0,3),23),(*F(1,0,1),22),(*F(20,0,4),29),
          (*F(35,0,11),19),hard=True)
    for x,r,z in F.ordered([(-31,0,2),(-10,0,1),(15,0,6),(26,0,8)]):
        organic(JADE,F(x,r,z),25.,21. if x<5 else 27.,-5*F.c)
    for i in range(-2,3):
        q=F(-26+cos(i*2.)*9,i*9,13)
        talon(SNOW,q,F(-49,i*12,25-3*abs(i)),6,2*F.c)
    for k in F.order:
        if k*F.c<-.33:continue
        p=lambda f,r,h:F(f,k*r,h)
        for i in range(5):
            q=p(-18+6*i,17,14)
            b=p(-28+6*i,24,3)
            feather(JADE,q,b,6.1,-1.7)
            line(BRASS[4],q,b)
        pts=[p(-28,12,16),p(-18,20,7),p(-9,21,-4),p(3,24,-14),p(15,26,-9)]
        line(INK,*pts,w=5)
        line(BRASS[4],*pts,w=3)
        line(BRASS[6],*pts)
        for j in (1,3):diamond(GLACIER,pts[j],3.,5.)
    neck=F(24,0,15)
    organic(SNOW,neck,27,26,F.c*5.)
    for row in [0,1]:
        tips=[]
        for i in range(13):
            a=i*tau/13+.16*row
            x,y=cos(a),sin(a)
            if sin(a+F.angle)<-.24:continue
            tips.append((25+x*21,y*23,17+12*row,a,i))
        for x,y,z,a,i in F.ordered(tips):
            top=F(x,y,z)
            h=23+2*cos(i*2.7)+sin(i*1.7)*6
            end=F(x+cos(a)*9-6,y+sin(a)*8,z-h)
            feather(SNOW if row else FEATHER,top,end,7.3,1.4*F.c)
    if F.s>-.28:
        at=F(46,0,4)
        roundel(BRASS,PITCH,at,11,14)
        diamond(GLACIER,at,6,12)
        for i in (-1,1):
            line(BRASS[5],off(at,i*10,-3),F(36,22*i,-3),F(15,24*i,12))
            line(BRASS[6],off(at,i*10,-8),F(36,22*i,0),F(15,24*i,15))
    else:
        for i in range(5):
            p=F(7*i-18,0,19)
            feather(FEATHER,p,F(-24+7*i,0,6),7.4,1)


def mask(F):
    organic(FEATHER,F(-2,0,3),24,23,-2*F.c,0)
    for k in F.order:
        p=lambda x,r,h:F(x,k*r,h)
        for j in range(4):
            q=p(-5,12,7-j*4)
            feather(SNOW if j%2 else FEATHER,q,p(-26,20-j,12-j*12),7,1.7*F.c)
        feather(SNOW,p(-5,14,10),p(-21,25,29),6.,3.)
        talon(BRASS,p(-6,13,16),p(-12,26,34),4.4,-2.)
    if F.s<-.56:
        for x,r,z in F.ordered([(-19,-16,11),(-19,15,12),(-21,0,7),(-14,0,17),(-17,5,11)]):
            feather(SNOW,F(x,r,z),F(x-13,r*.8,-14),6,1.)
        diamond(BRASS,F(-21,0,8),5,7)
    else:
        for k in F.order:
            if k*F.c<-.79:continue
            p=lambda x,r,h:F(x,k*r,h)
            mask=[p(17,0,10),p(8,19,15),p(6,23,2),p(14,17,-8),p(17,7,-13),p(21,0,-6)]
            poly(SNOW[5],*mask,edge=INK)
            poly(SNOW[6],p(16,3,7),p(12,17,12),p(14,13,-4),p(17,6,-9))
            sign=1 if p(4,17,7)[0]>p(15,1,7)[0] else -1
            q=p(16,10,5)
            eye(GLACIER,q,6.,sign)
            trunk(BRASS,(*p(19,1,7),3.),(*p(11,14,13),4.),
                  (*p(-2,24,16),2.),(*p(-11,28,21),0.),hard=True)
            line(BRASS[7],p(13,10,14),p(5,20,16),p(-2,22,17))
            feather(FEATHER,p(9,17,1),p(-6,29,-8),4.6,-1.)
            diamond(BRASS,p(16,12,-2),2.,4.)
        beak=[F(17,7,3),F(22,0,6),F(33,0,1),F(36,0,-7),F(31,0,-13),
              F(29,0,-8),F(18,-7,-5),F(17,-7,3)]
        poly(BRASS[3],*beak,edge=INK)
        trunk(BRASS,(*F(20,0,1),6.),(*F(29,0,1),4.5),(*F(34,0,-4),3.1),(*F(31,0,-12),.0),hard=True)
        line(BRASS[6],F(17,0,4),F(24,0,5),F(31,0,2),F(33,0,-3))
        dot(BRASS[1],F(25,2*F.near,2))
    for j in (1,-1,0):
        talon(BRASS,F(6,6*j,16),F(-4,14*j,34.-4*abs(j)),5.,2.)
    crystal(GLACIER,F(12,0,11),F(4,0,31),4.9)


def shank(F):
    trunk(JADE,(0,-5,9),(-2,7,12),(1,23,7),(0,31,5),hard=True)
    organic(SNOW,(1,1),10,10)
    for i in range(3):
        feather(FEATHER if i%2 else SNOW,(4-i*5,4),(-11*F.c+5-i*5,17+i*3),5,1.7)
    line(JADE[5],(4.,15.),(2.,21.),(3.,28.))
    diamond(BRASS,(2,17),4,7)


def vambrace(F):
    trunk(JADE,(0,0,6),(0,8,7.7),(1,23,5.),(0,31,4.),hard=True)
    for j in range(2):
        a,b=1+9*j,17+8*j
        poly(SEA[3],(-10,a),(-1,a-3),(9,a),(6,b-4),(-1,b),( -7,b-4),edge=INK)
        poly(SEA[5],(-8,a),(-2,a),(-1,b-2),(-6,b-5))
        line(BRASS[5],(-9,a),(-1,a-3),(9,a),w=2)
        dot(BRASS[7],(-5,a-1),1)
    diamond(GLACIER,(0,12),3,5)
    line(BRASS[3],(-5,24),(5,26),w=4)
    line(BRASS[7],(-4,23),(4,25))


def foot(F):
    organic(SNOW,F(1,0,6),10,8)
    for x,r,h in F.ordered([(11,-6,4),(14,0,4),(11,6,4)]):
        q=F(x*.7,r,h+2)
        dot(JADE[3],q,5,4,INK)
        talon(BRASS,q,F(x+7,r*1.3,-1),3.7,-1.7*F.c)
        line(BRASS[6],F(x*.8,r,h+4),F(x+3,r*1.1,h))


def loop(F):
    trunk(JADE,(0,0,6),(1,13,5),(-1,28,3.),(0,42,3.),hard=True)
    for j in range(3):
        line(INK,(-3,4+4*j),(4,5+4*j),w=3)
        line(BRASS[5],(-3,4+4*j),(3,5+4*j))


def plume(F):
    for k in [-1,1,0]:
        feather(SNOW if k else JADE,(k*2,0),(k*12,44-abs(k)*7),8,k*3.,k==0)
    roundel(BRASS,GLACIER,(0,3),6,7)


def pin(F):
    organic(JADE,(0,0),17,17)
    roundel(BRASS,STEEL,(0,0),15,14)
    for i in range(6):
        a=i*pi/3
        dot(BRASS[6],(11*cos(a),10*sin(a)),1.6)
    diamond(GLACIER,(0,0),8,12)
    dot(CHALK,(-2,-2),1.)


def aerie(c):
    for key,fn in {
        'pelt':chest,'raptor':mask,'fleece':shank,'vambrace':vambrace,
        'clutch':foot
    }.items():c.slot(key,fn)
    c.slot('knot',pin,1)
    c.slot('wisp',plume,1)
    c.slot('tail',loop,1)
    for key,pal,r,trim in [('primary',SNOW,10,False),('secondary',SEA,12,True),
                           ('tertiary',FEATHER,12,False),('crownfeather',JADE,11,True)]:
        c.slot(key,lambda f:feather(pal,(0,0),(0,68),r,4,trim),1)
