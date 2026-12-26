"""Silk and opal for the Weaver, and the little spindles that nest with her."""
from math import cos, sin, pi
from atelier import (
    off, mid, line, dot, arc, poly, organic, trunk, crystal, talon, diamond, eye,
    roundel, INK, BRASS, PLUM, PITCH, BONE, STEEL, ROYAL, VIOLET, SILVER, GLACIER,
    INDIGO, FEATHER, SEA, CHALK, EMBER
)


def scale(pal,at,h,w=5):
    x,y=at
    poly(pal[1],(x,y-h*.52),(x+w,y-2),(x+w*.61,y+h*.54),(x,y+h),
         (x-w*.81,y+h*.23),(x-w,y-h*.19),edge=INK)
    poly(pal[4],(x,y-h*.35),(x+w-1,y),(x,y+h-2),(x-2,y))
    line(pal[5],(x-w+2,y),(x-2,y),(x,y+h-3))
    dot(pal[6],(x-1,y+1))


def wing(F,upper,side,minor=False):
    """The two families of moth have different cell patterns and margins."""
    first=SEA if minor else ROYAL
    edge=GLACIER if minor else VIOLET
    metal=BRASS if not minor else FEATHER
    warm=INDIGO if minor else PLUM
    outline=PITCH
    start=(1,1)
    if upper:
        ribs=[(20,-54),(47,-76),(76,-89),(111,-99+4*side),(107,-72),
              (104,-51),(99,-32),(89,-18),(72,-8),(46,-3),(18,1)]
        tips=[(75,-86),(104,-96),(106,-72),(100,-57),(95,-38),(83,-24),(68,-13),(43,-8)]
        if side<0:
            ribs[3]=(116,-102)
            ribs[4]=(102,-71)
            ribs[5]=(111,-63)
        focus=(64,-48)
        high=(29,-25)
    else:
        ribs=[(32,-6),(74,-5),(94,5),(95,17),(88,33),(72,45),
              (59,66),(64,87),(48,83),(34,58),(14,43),(5,30)]
        if side<0:ribs[7]=(71,92)
        tips=[(70,-2),(88,9),(89,17),(84,29),(73,36),(60,50),(44,46),(26,39)]
        focus=(54,22)
        high=(25,14)
    # Serrations and a second line of foil along the rim.
    border=[start]
    for i,b in enumerate(ribs):
        a=border[-1]
        q=mid(a,b,.48)
        b0=mid(q,start,.065 if i>3 else -.02)
        border.extend([b0,b])
    poly(outline[2],*border,edge=INK,l=2)
    inset=[mid(a,start,.081) for a in border]
    poly(first[2],*inset,edge=metal[4])
    line(INK,*[mid(a,start,.142) for a in border],w=3)
    line(first[5],*[mid(a,start,.166) for a in border])
    for j in range(len(tips)-1):
        a,b=tips[j],tips[j+1]
        x=mid(a,start,.23)
        y=mid(b,start,.23)
        q=mid(focus,high,.24)
        poly(first[3],high,x,y)
        poly(first[4],mid(x,high,.63),x,y)
        poly(edge[3],mid(x,high,.28),x,y)
        p0=mid(mid(a,b),start,.05)
        p1=mid(p0,start,.078)
        p2=mid(p0,start,.29)
        poly(warm[4],a,p0,b,p2,edge=outline[1])
        dot(metal[5 if j%2 else 4],p1,2.4,2.,INK)
        dot(metal[7],off(p1,-1,-1))
        line(outline[1],high,x,a,w=2)
        line(first[6],x,mid(x,a,.64))
        line(edge[4],mid(high,x,.22),mid(high,x,.56))
    if upper:
        poly(warm[4],(4,-4),(22,-49),(41,-65),(21,-28))
        line(metal[3],(2,-4),(22,-51),(53,-73),(88,-90),w=3)
        line(metal[6],(3,-5),(23,-52),(49,-72),(81,-88))
        line(metal[5],(2,-4),(43,-32),(67,-49),(102,-88))
        for j in range(4):
            q=(24+9*j,-44-9*j)
            diamond(edge,q,2,4)
        line(INK,(0,-2),(32,-9),(65,-17),(85,-29),w=3)
        line(first[5],(1,-2),(32,-10),(65,-18),(81,-27))
        for a,b,r in [((5,-3),(30,-54),4),((12,-16),(55,-70),3),((36,-43),(96,-88),3)]:
            talon(warm,a,b,r,-3.)
        for k in range(5):dot(metal[6],off((14,-23),k*3,-k*6),.85)
        if side>0:
            line(BRASS[3],(105,-73),(104,-61),(110,-55),(109,-40))
            diamond(edge,(109,-37),3,5)
    else:
        line(first[5],(10,8),(20,38),(46,62),(61,81))
        line(metal[3],(23,7),(33,46),(48,70),(60,78),w=3)
        line(metal[6],(21,8),(32,44),(46,70),(58,76))
        for i in range(4):
            diamond(edge,(16+i*7,16+i*10),3,5)
        crystal(edge,(48,55),(59,82),4.)
    # An eye-shaped window with a brilliant apical spot.
    z=.94 if upper else .70
    x,y=focus
    for i,(rx,ry,col) in enumerate([(18,17,INK),(17,16,metal[4]),(15,14,outline[1]),
                                      (13,12,warm[2]),(11,10,edge[4]),(9,8,outline[1])]):
        dot(col,focus,rx*z,ry*z)
    arc(metal[7],focus,16*z,15*z,.92*pi,pi*1.72)
    arc(edge[6],focus,10*z,9*z,-.21*pi,.63*pi)
    diamond(GLACIER if not minor else EMBER,focus,4*z,8*z)
    dot(CHALK,(x-4,y-4),1.2)
    for i in range(6):
        a=i*pi/3
        dot(metal[5],(x+cos(a)*19*z,y+sin(a)*18*z),1.,1.,INK)
        dot(metal[6],(x+cos(a)*19*z,y+sin(a)*18*z))
    # Dust-like iridescent specks. Positions are stable through a beat.
    for j in range(24):
        q=mid(tips[F.r.randrange(len(tips))],start,F.r.uniform(.15,.83))
        dot(first[F.r.choice([4,5,6])],q)
    trunk(outline,(0,0,5),(14,-6 if upper else 3,4),(*high,1.),hard=True)


def skirt(F):
    organic(PITCH,(0,1),19,11)
    for j in range(11):
        u=pi*j/10-F.angle
        def k(a,h,f=1.):return F(-h*.17+cos(u+a)*14*f,sin(u+a)*20*f,-h)
        x=1.36+.31*sin(u*3)
        y=1.77+.22*cos(u*3)
        h=45+13*cos(u*4)+7*sin(u)
        a,b=k(-.27,1),k(.27,4)
        d,e=k(.35,24,x),k(-.38,21,x)
        tip=k(.06,h,y)
        poly(ROYAL[2],a,b,d,tip,e,edge=PITCH[1])
        poly(PLUM[4],a,k(0,20,x),tip,e)
        line(PLUM[5],k(-.22,5),k(-.29,20,x),k(-.08,h*.77,y))
        line(BRASS[4],e,tip,d)
        scale(ROYAL,k(0,21,x),min(h*.38,14.),5)
        dot(VIOLET[6],mid(e,tip,.71),1.)
        if j%3==1:
            line(BRASS[5],k(.18,5),k(.06,30,x),tip)
            diamond(GLACIER,tip,3,5)


def thorax(F):
    trunk(PLUM,(*F(0,0,-24),13),(*F(-2,0,-9),10.2),(*F(0,0,7),17.),
          (*F(0,0,17),15.),(*F(1,0,27),8.))
    for j in range(3):
        q=F(0,0,-20.+j*6)
        dot(PITCH[1],q,15-j,7)
        arc(BRASS[4],q,14-j,6,.1,3.,w=2)
        arc(BRASS[6],q,14-j,5.,.97,2.45)
        for k in range(-1,2):
            dot(BRASS[6],off(q,8*k,3-2*abs(k)))
    for k in F.order:
        p=lambda f,r,h:F(f,k*r,h)
        talon(ROYAL,p(-4,6,6),p(-13,15,32),7,k*2.)
        crystal(PLUM,p(-5,12,8),p(-12,23,29),6)
        if k*F.c>-.71:
            trunk(BRASS,(*p(1,14,16),5.2),(*p(6,14,5),4.),(*p(12,4,-3),1.6),hard=True)
            line(BRASS[6],p(4,17,15),p(9,13,5),p(12,5,1))
            for j in range(3):
                scale(ROYAL,p(4,14-j*2,8-j*4),8,4)
    if F.s>-.2:
        c=F(14,0,4)
        roundel(BRASS,VIOLET,c,8,12)
        crystal(GLACIER,off(c,1,7),off(c,-2,-9),4.)
    else:
        for i in range(6):scale(STEEL,F(-10,1,17-6*i),8,6)


def mask(F):
    organic(PLUM,(0,0),17,18,3*F.c)
    for k in F.order:
        p=lambda x,r,h:F(x,r*k,h)
        talon(ROYAL,p(-9,8,8),p(-19,16,-32),6,-3.6*k)
        line(BRASS[5],p(-10,12,3),p(-14,18,-16),p(-12,19,-27))
        diamond(VIOLET,p(-12,19,-28),3,6)
    if F.s>=-.66:
        tips=F(16,0,-16)
        mask=[F(11,0,8),F(6,13,12),F(10,13,-1),tips,F(10,-13,-1),F(6,-13,12)]
        poly(BONE[4],*mask,edge=INK)
        for k in F.order:
            p=lambda x,r,h:F(x,r*k,h)
            if F.c*k<-.83:continue
            poly(SILVER[6],p(15,0,-15),p(17,0,1),p(10,7,10),p(11,13,5),p(12,10,-3))
            poly(SILVER[5],p(17,0,1),p(13,10,-3),p(14,6,-7))
            line(BRASS[4],p(14,0,-15),p(13,8,-7),p(9,13,1),p(7,12,11),w=2)
            line(SILVER[7],p(16,1,4),p(14,4,0),p(16,1,-11))
            sign=1 if p(6,12,5)[0]>p(15,0,0)[0] else -1
            eye(VIOLET,p(14,7,1),4.3,sign,.43)
            dot(BRASS[5],p(14,5,-4))
            dot(PLUM[3],p(15,3,-7))
        crystal(BRASS,F(14,0,1),F(10,0,20),5.2)
        diamond(GLACIER,F(13,0,10),3.,6.)
    else:
        for j in range(3):
            scale(ROYAL,F(-14,1,14-j*7),10.,6.)
    for k in F.order:
        p=lambda x,r,h:F(x,r*k,h)
        crystal(BRASS,p(-1,11,8),p(-10,23,32),4)
        crystal(VIOLET,p(-3,13,11),p(-4,18,28),3.7)
        nodes=[p(-1,9,12),p(-3,15,25),p(-9,18,40),p(-12,26,43),p(-9,29,39)]
        line(INK,*nodes,w=3)
        line(BRASS[5],*nodes)
        diamond(GLACIER,p(-8,29,39),2.6,4.)


def arm(F):
    trunk(ROYAL,(0,-2,4),(-1,10,5),(0,21,3),(0,26,3),hard=True)
    organic(BRASS,(0,1),8,7)
    for k in range(3):scale(PLUM,(k*4-4,2-2*(k%2)),11,5)
    diamond(GLACIER,(0,3),3,6)
    line(BRASS[6],(-4,16),(-1,18),(3,16))


def pin(F):
    trunk(STEEL,(0,-1,3),(1,4,6),(1,16,4),(0,26,2),hard=True)
    for j in range(3):scale(BRASS if j==0 else PLUM,(0,1+6*j),9,5)
    talon(VIOLET,(3,6),(7,-11),3,1)
    dot(BRASS[4],(0,24),4,2,INK)
    line(BRASS[7],(-2,22),(3,22))


def hand(F):
    organic(PITCH,(0,0),5,6)
    for x,r,z in F.ordered([(4,-4,2),(4,1,1),(3,4,0)]):
        a=F(x,r,z)
        b=F(x+7,r*2.7,z-5)
        trunk(STEEL,(*a,1.9),(*b,1.4),(*F(x+8,r*3.1,-13),.1))
        dot(BRASS[6],b,1.)
    diamond(BRASS,F(0,0,3),3,4)


def silken(F):
    chain=[(0,1),(-3,13),(-8,23),(-3,38),(1,47),(1,58),(-4,71)]
    line(INK,*chain,w=3)
    line(BRASS[5],*chain)
    for j in (1,3,5):
        dot(BRASS[6],chain[j],2,2,INK)
    diamond(BRASS,chain[-1],5,9)
    diamond(GLACIER,chain[-1],3,6)


def drone(F):
    for k in F.order:
        p=lambda x,r,h:F(x,r*k,h)
        for j in [-1,0,1]:
            pts=[p(j*5,5,0),p(j*9,13,-2),p(j*11,15,-9),p(j*13,12,-16)]
            line(INK,*pts,w=4)
            line(BRASS[5],*pts,w=2)
            dot(BRASS[7],pts[1])
            talon(INDIGO,pts[-2],pts[-1],2,k)
    trunk(PITCH,(*F(10,0,1),9),(*F(2,0,0),11),(*F(-10,0,-3),8),
          (*F(-21,0,-10),5),(*F(-32,0,-13),0),hard=True)
    for x in range(-22,6,6):
        scale(SEA,F(x,0,x*.53+7),6.,7)
        arc(BRASS[6],F(x,0,x*.53+6),6,4,.91,2.61)
    organic(PITCH,F(10,0,3),12,11)
    for k in F.order:
        p=lambda x,r,h:F(x,r*k,h)
        pts=[p(12,5,7),p(8,11,16),p(13,17,22)]
        line(INK,*pts,w=3)
        line(BRASS[5],*pts)
        diamond(EMBER,pts[-1],2.7,4.1)
        if F.c*k<-.66 or F.s<-.51:continue
        roundel(BRASS,EMBER,p(15,7,4),4.,6.)
        talon(BONE,p(15,5,0),p(20,1,-8),3.,-k)
    crystal(GLACIER,F(4,0,7),F(1,0,20),4.)


def loom(c):
    for name,fn in {
        'skirt':skirt,'loom':thorax,'mask':mask,'silkarm':arm,
        'spindle':pin,'silkhand':hand,'drone':drone
    }.items():c.slot(name,fn)
    c.slot('chime',silken,1)
    for k in (-1,1):
        for minor in (True,False):
            for high in (True,False):
                name=('dart' if minor else 'orchid')+('_high' if high else '_low')+('_l' if k<0 else '_r')
                c.slot(name,lambda f:wing(f,high,k,minor),1)
