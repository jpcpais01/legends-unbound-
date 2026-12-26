"""Plant portraits of the different courts, all rooted in the ground plane.

Separate root, braiding and flower passes preserve fine stems between
occluding leaves. Height is measured from the front edge of the flowerbed.
"""
from math import sin, cos, tau
import scenery as s
from scenery import curve, morph, line, poly, tube, oval, dot, gem, glow
from botany import leaf, frond, fan, begin, JADE, FERN, BARK, OLD, R, U, C

# Bloom, reflected sky, shadow within the corolla, wet edge and pollen.
SCARLET='1a1120 400e29 6b1436 91203e be2543 eb4860 fc7275 ffa781 ffdb96 fff4c9'.split()
VIOLET='16132f 271b46 3a2053 5a2877 7b399a 9951bf c774df e09dfb f9d5ff fffdec'.split()
MOON='0e1b31 182453 17456f 12828c 0ea7ac 41dbcc 79e9dc 9cf9f8 d8ffd5 fffff6'.split()
COAL='271022 50182a 73202c b03528 e35426 f87627 ffa340 ffd072 fff390 fffebe'.split()
AUBURN='190f1f 291821 4a182b 682736 8f4143 c66546 ec9051 f8c978'.split()
LUSH='0d1626 132432 173642 29554b 497454 69994f 9bb963 f6db93'.split()
TEAL='0c192b 132438 143444 1d5156 31756e 49a183 79cb99 baebbe'.split()


def bed(x,y,width,pal,n=14):
    for j in range(n):
        xx=x+U(-width,width)
        yy=y-6+U(-6,5)
        oval(xx,yy,R(6,12),pal[R(1,2)],R(3,6),pal[0])
        if j%2==0:fan(xx,yy,U(.29,.64),pal)
        for k in range(5):
            dot(xx+R(-6,5),yy+R(-2,3),pal[R(2,5)])
    for k in range(-2,3):
        q=x+.62*k*width*.5
        yy=y+R(-7,1)
        for i in range(6):
            a=U(-1.3,1.3)
            m=U(17,35)
            leaf(q+R(-3,4),yy,m*sin(a),-m*cos(a),U(3,6),pal,R(2,4))


def spray(x,y,extent,pal,n=4):
    for i in range(n):
        a=U(-1.5,1.5)
        length=U(.3,1.)*extent
        q=x+sin(a)*length
        p=y-abs(cos(a))*length
        if not (3<p<s.H-3 and 2<q<s.W-2):continue
        if i%4==0:gem(q,p,.9,1.6,pal[6],None)
        else:dot(q,p,pal[R(4,8)])


def thorn(x,y,r,turn):
    """The far lip catches a blue rim, the lower petals are still opening."""
    pal=SCARLET
    t=turn*.76
    def p(i,j):
        return x+r*(i*cos(t)-j*sin(t)),y+r*(j*cos(t)+i*sin(t))
    def path(*pts):return [p(*q) for q in pts]
    def fill(k,*pts,outline=1):
        poly(path(*pts),pal[k],pal[outline] if outline>=0 else None)
    def edge(k,*pts):line(path(*pts),pal[k])
    for sign in (-1,1):
        poly(path((0,.99),(sign*.57,.87),(sign*.98,.41),(sign*.76,.49),
                  (sign*.53,.32),(0,.43)),LUSH[2],LUSH[0])
        line(path((.16*sign,.81),(.6*sign,.62),(.96*sign,.43)),LUSH[4])
    fill(2,(-.95,-.22),(-.74,-.47),(-.6,-.84),(-.01,-.79),(.47,-.88),(.7,-.58),
         (.65,-.37),(.98,-.25),(.74,.53),(.13,.84),(-.71,.42))
    # Wrap the inner petals around the coiled bud.
    fill(4,(-.74,-.15),(-.6,-.84),(-.27,-.88),(.32,-.53),(.37,-.1))
    edge(6,(-.6,-.82),(-.34,-.81),(.11,-.62))
    fill(4,(.03,-.21),(.13,-.72),(.43,-.89),(.7,-.56),(.52,.39))
    edge(6,(.09,-.58),(.4,-.79),(.61,-.58))
    fill(5,(-.49,-.1),(-.39,-.56),(.13,-.61),(.48,-.41),(.42,.14),(.09,.31))
    edge(7,(-.35,-.52),(-.18,-.56),(.23,-.52),(.36,-.31))
    edge(2,(-.19,-.25),(.24,-.26),(.13,-.4),(-.11,-.41),(-.28,-.17),(.11,.1))
    # Two turned edges in front of the centre.
    fill(3,(-.79,-.08),(-.53,-.42),(-.21,-.19),(.17,.13),(.44,.57),(-.62,.35))
    edge(6,(-.7,-.31),(-.52,-.37),(.08,.02))
    fill(3,(.72,-.55),(.41,-.46),(.15,-.14),(-.22,.13),(-.25,.62),(.75,.35))
    edge(6,(.66,-.48),(.45,-.37),(.17,-.05),(-.11,.1))
    # An unfurling lower petal breaks the silhouette.
    fill(3,(-1.04,-.2),(-.76,-.27),(-.25,.11),(.02,.53),(-.87,.37),(-.85,.13))
    fill(5,(-1.08,-.24),(-.64,-.31),(-.29,.17),(-.64,-.09),(-.86,-.05),outline=-1)
    edge(7,(-1.09,-.24),(-.71,-.25),(-.47,-.09))
    fill(2,(.17,.77),(.51,-.08),(.81,-.32),(1.04,-.33),(.86,.23),(.86,.51))
    edge(5,(.38,.22),(.59,-.04),(.78,-.13),(1.03,-.33))
    fill(3,(-.81,.51),(-.51,.1),(-.03,.31),(.49,.02),(.77,.39),(.26,.86),(-.3,.8))
    fill(4,(-.52,.62),(-.38,.18),(-.09,.39),(.44,.25),(.23,.58),(-.24,.74),outline=-1)
    edge(6,(-.49,.18),(-.09,.31),(.27,.21),(.5,.09))
    edge(5,(-.48,.65),(-.27,.79),(.22,.74))
    dot(*p(-.34,-.55),pal[9])
    dot(*p(-.84,-.24),pal[8])
    glow(x,y-r*.39,r*.76,'ff2557',.118)


def roses():
    begin(128,101,'rose')
    bed(64,93,33,FERN)
    for x,y,w,stem,lean in [(79,24,18,60,-11),(34,43,12,48,10),
                              (99,53,10,87,-3),(64,54,7,54,10),(21,66,6,36,4)]:
        path=[(stem,88),(stem+lean,63),(x+lean,y+16),(x,y)]
        tube(path,(2.9,1.3),LUSH)
        if w>11:
            q=curve(path,.72)
            leaf(*q,(-1 if x<55 else 1)*21,-8,5.9,LUSH,4)
            leaf(*q,(1 if x<55 else -1)*17,-4,4.,FERN,5)
            line([curve(path,.31),curve(path,.52),curve(path,.72)],LUSH[5])
        for j in range(4):
            q=curve(path,.19+j*.155)
            k=(-1)**j
            poly([q,(q[0]+4*k,q[1]-1),(q[0]+k,q[1]+4)],FERN[4],FERN[0])
            if j%2:leaf(*q,U(10,22)*-k,U(-12,-7),4.6,LUSH,R(3,4))
        thorn(x,y,w,U(-.9,.9))
        spray(x,y,1.5*w,SCARLET)
    for x,y,k in [(49,30,1),(102,39,1),(24,49,-1)]:
        tube([(x-k*12,y+32),(x-k*5,y+21),(x,y)],(1.59,.75),LUSH)
        poly([(x-4,y),(x-3,y-6),(x+3*k,y-10),(x+4,y-4),(x+4,y),(x,y+3)],SCARLET[4],SCARLET[1])
        line([(x-3,y-1),(x-2,y-5),(x+k,y-6)],SCARLET[6])
        poly([(x-5,y-3),(x+1,y),(x+6,y-4),(x,y+5)],LUSH[4],LUSH[1])
    for j in range(4):
        frond(68,88+R(-3,4),(-1)**j*(25+j*6),-U(6,17),U(3,5),LUSH)
    for i in range(11):
        x=R(18,107)
        y=R(81,94)
        line([(x,y),(x+2,y-1),(x+3,y)],SCARLET[R(3,6)])
    s.finish(1)



def orient(x,y,size,a):
    c=cos(a)*size
    d=sin(a)*size
    def p(i,j):return x+i*c-j*d,y+i*d+j*c
    def points(*pts):return [p(*xy) for xy in pts]
    return p,points


def freckled(x,y,size,a):
    """Hanging bells with a backlit, spotted lower lip."""
    p,path=orient(x,y,size,a)
    pal=VIOLET
    poly(path((0,-.8),(.61,-.37),(.64,.39),(.96,.72),(.43,1.08),
              (-.4,1.07),(-.95,.66),(-.59,.23),(-.55,-.4)),pal[3],pal[0])
    poly(path((0,-.64),(.32,-.51),(.46,.22),(.86,.64),(-.44,.65),
              (-.75,.48),(-.43,-.23)),pal[5],None)
    poly(path((-.39,-.27),(-.02,-.58),(.04,.48),(-.74,.61)),pal[6],None)
    line(path((-.4,-.23),(-.51,.19),(-.77,.5)),pal[7])
    oval(*p(.0,.68),size*.86,pal[2],size*.34,pal[6])
    poly(path((-.79,.56),(-.35,.76),(.16,.88),(.75,.63),(.54,1.04),
              (-.12,1.26),(-.51,1.07)),pal[7],None)
    line(path((-.79,.63),(-.41,1.08),(-.01,1.23),(.5,1.02)),pal[8])
    if size>=5:
        for i,j in [(-.29,.87),(.21,.98),(.53,.82)]:dot(*p(i,j),pal[3])
        line(path((-.24,.54),(-.06,.87)),pal[7])
        dot(*p(-.08,.87),COAL[8])
    poly(path((.08,-1.0),(.49,-.43),(.05,-.51),(-.23,-.27),(-.56,-.44)),
         TEAL[4],TEAL[1])
    dot(*p(-.2,-.55),TEAL[6])


def foxglove():
    begin(128,101,'foxglove')
    bed(62,92,34,TEAL,12)
    shapes=[(62,81,18,6,6),(44,50,-15,4,5),(85,58,14,5,4.6),(59,45,-8,4,4)]
    for x,h,dx,count,r in shapes:
        y=89
        shoot=[(x,y),(x-dx*.32,y-h*.51),(x+dx*.33,y-h*.99),(x+dx,y-h)]
        tube(shoot,(2.3,.83),TEAL)
        for t,sign in [(.15,1),(.26,-1),(.36,1),(.43,-1)]:
            leaf(*curve(shoot,t),sign*U(11,19),-U(9,17),U(3,5),TEAL,R(3,4))
        for j in range(3):
            q=curve(shoot,.9+j*.05)
            leaf(*q,(-1)**j*r*.64,-r*.95,1.9,VIOLET,6)
        for i in range(count):
            u=.91-i*.53/(count-1)
            sign=(-1)**i*(1 if dx>0 else -1)
            x0,y0=curve(shoot,u)
            f=(.59+.64*i/(count-1))*r
            dx0=sign*(f*1.29+.48)
            q=[(x0,y0),(x0+dx0*.8,y0-f*.46),(x0+dx0,y0+f*.42)]
            line(q,TEAL[0],3)
            line(q,TEAL[5])
            leaf(x0,y0,sign*f*.9,-f*.65,1.6,TEAL,4)
            freckled(x0+dx0*1.2,y0+f*.94,f,-sign*U(.22,.6))
        glow(x+dx*.54,y-h*.71,h*.32,'c53ade',.19)
        spray(x,y-h*.72,h*.33,VIOLET,9)
    for i in range(6):
        leaf(63,89,(-1)**i*U(16,44),U(-17,-4),U(4,7),JADE,R(2,4))
    frond(68,93,-36,-8,4.1,TEAL)
    s.finish(1)


def wax(x,y,size,a):
    p,path=orient(x,y,size,a)
    pal=COAL
    poly(path((0,-1.31),(.4,-.49),(.55,.38),(.37,.84),(0,1.09),
              (-.37,.64),(-.55,.29),(-.32,-.56)),pal[4],pal[1])
    poly(path((.01,-1.24),(-.38,-.2),(-.42,.51),(-.09,.86),
              (.26,.27),(.12,-.15)),pal[6],None)
    line(path((0,-1.3),(-.2,-.63),(-.29,.27)),pal[8])
    line(path((0,-.71),(.07,-.12),(-.07,.52)),pal[7])
    line(path((.11,.75),(.04,.27),(.53,-.01)),pal[3])
    # Thin saffron filaments bend out of the waxy sheaths.
    line(path((.0,-.69),(-.18,-1.02),(.02,-1.68)),pal[7])
    dot(*p(.02,-1.65),pal[9])


def candles():
    begin(128,101,'candle')
    bed(64,92,35,AUBURN)
    for x,h,dx,r in [(62,66,8,1.),(41,49,-8,.81),(83,38,10,.72),
                     (34,23,-14,.45),(61,28,-5,.56)]:
        path=[(x,86),(x-dx*.34,86-h*.46),(x+dx,86-h)]
        tube(path,(3.,1.4),AUBURN)
        for step in (0,1,2,3,4):
            q=curve(path,.07+step*.09)
            sign=(-1)**step*(1 if dx>0 else -1)
            leaf(*q,sign*U(11,24),-U(7,24),U(3,6),AUBURN,R(3,5))
        heading=dx/h
        wax(*curve(path,1),8.6*r,heading)
        for i in range(4):
            for sign in (-1,1):
                k=1 if dx>=0 else -1
                q,t=curve(path,.93-i*.115+.033*sign*k)
                w=(5.4+i*.69)*r
                wax(q+sign*(.7+i*.15)*w,t+w*.22,w,heading+sign*(.47+i*.17))
                line([(q,t+w),(q+sign*w*.8,t+w*.63),(q+sign*w*1.5,t+w*.26)],
                     AUBURN[4+i%2])
        for i in range(2):
            leaf(*curve(path,.41),(-1)**i*12*r,-30*r,3.8*r,AUBURN,4)
        glow(x+dx,84-h,h*.23,'ff480f',.42,h*.46)
        spray(x+dx,89-h,r*21,COAL,8)
    for j in range(6):
        x=R(35,90)
        leaf(x,89+R(-2,3),(-1)**j*U(7,22),-U(7,17),3.7,AUBURN,R(4,5))
    s.finish(1)


def lotus(x,y,size,a):
    # Outer petals cup the inner ring from underneath. The pistil lies
    # inside the lip, in a small gold pool between the two petal fans.
    p,path=orient(x,y,size,a)
    pal=MOON
    def petal(i,j,w,l,k):
        start=p(.12*i,.3+l)
        tip=p(i,j+l)
        q=p(i*.63+w,.3+j*.65+l)
        t=p(i*.52-w,.29+j*.54+l)
        ridge=p(i*.56,.22+j*.52+l)
        poly([start,q,tip,t],pal[k],pal[1])
        poly([start,t,tip,ridge],pal[k+1],None)
        line([t,tip,q],pal[k+2])
        line([ridge,tip],pal[k+3])
    for dx in [-.94,.83,-.5,.41,-.09]:
        petal(dx,-1.11+.77*dx*dx,.21,-.05,3)
    for dx in (-.6,.68,-.27,.26):
        petal(dx,-.65+.65*dx*dx,.18,-.01,4)
    oval(x,y,size*.34,COAL[4],size*.18,MOON[2])
    for u in (-.22,-.1,.04,.16,.28):
        t=-U(.08,.27)
        line(path((u*.5,.09),(u,t)),COAL[6])
        dot(*p(u,t),COAL[7])
    for sx in [-1,1]:
        poly(path((0,.45),(.28*sx,.04),(.8*sx,.01),(1.17*sx,-.21),(.79*sx,.39),
                  (.51*sx,.56)),pal[3],pal[1])
        line(path((.01,.44),(.38*sx,.16),(.92*sx,.02),(1.13*sx,-.17)),pal[6])
        line(path((.01,.44),(.42*sx,.36),(.94*sx,.08)),pal[4])
        line(path((.52*sx,.56),(.83*sx,.34),(1.14*sx,-.16)),pal[5])
    poly(path((-.67,.09),(-.08,.19),(.73,.09),(.31,.55),(-.04,.68),(-.4,.51)),
         pal[4],pal[2])
    line(path((-.67,.09),(-.08,.16),(.72,.09)),pal[6])
    line(path((-.52,.11),(-.07,.46),(.64,.14)),pal[5])
    dot(*p(.29,.12),pal[9])
    glow(x,y-size*.17,size*.83,'40baaa',.17)


def pad(x,y,r,angle):
    p,path=orient(x,y,r,angle)
    pal=TEAL
    def arc(radius=1,dy=0):
        points=[p(0,dy)]
        for i in range(17):
            t=.33+i*(tau-.66)/16
            points.append(p(-sin(t)*radius,dy+cos(t)*radius*.55))
        return points
    poly(arc(1,.22),pal[1],pal[0])
    poly(arc(),pal[3],pal[1])
    poly(arc(.85),pal[4],None)
    for i,t in enumerate(arc(.9)[2:-1:2]):
        line([(x,y),t],pal[5 if i<4 else 3])
    line(arc()[2:9],pal[6])
    line(arc()[0:2],pal[5])
    dot(*p(-.6,-.21),pal[7])
    if r>15:
        oval(*p(.32,-.16),1.8,pal[4],1.7,pal[2])
        dot(*p(.28,-.21),pal[7])


def waterlilies():
    begin(128,101,'waterlily')
    bed(64,89,32,TEAL,9)
    for i in range(8):
        x=64+(-1)**i*R(17,45)
        pad(x,R(68,81),U(10,15),U(-.45,.45))
    for x,y,r,dirn in [(60,24,20,-.16),(31,48,13,-.31),(93,55,14,.32),(57,70,9,.14)]:
        root=64+.61*(x-64)
        path=[(root,87),(root-(x-root)*.7,y+24),(x,y)]
        tube(path,(2.7,1.1),TEAL)
        if r>10:
            k=1 if x>45 else -1
            q,t=curve(path,.43)
            shoot=[(q,t+3),(q+k*7,t-13),(q+k*14,t-9)]
            tube(shoot,(1.4,1),TEAL)
            pad(*shoot[-1],11,dirn-.03)
        lotus(x,y,r,dirn)
        spray(x,y+r*.25,r*1.53,MOON,9)
    for x,y,r in [(38,85,12),(69,86,17),(91,82,13),(113,76,8)]:
        pad(x,y,r,U(-.64,.35))
    s.finish(1)



LANTERN='21112b 451e3a 843049 b03549 e06037 e9972c ffc955 ffe680 fff9b0 fffff5'.split()
BRAID='151222 211c32 363048 474357 636274 8b877d b3b085 e3d685'.split()
CORAL='1b102d 31153e 542352 8b3755 bd4148 de6033 f79932 ffb357 ffc987 fcebbe'.split()
PORCELAIN='160f28 321736 58264c 874053 a9615a c08759 d5ad75 f4c183 fff8be fffff9'.split()


def lantern(x,y,w,lean):
    p,path=orient(x,y,w,lean)
    l=LANTERN
    # Teardrop-shaped seed, ribbed paper skin, open seams and calyx.
    def rib(t):
        span=[(0,-1.34),(t*.9,-.99),(t*1.04,-.3),(t*.84,.65),
              (t*.35,1.28),(0,1.65)]
        return path(*span)
    for i,(side,near) in enumerate([(1.,3),(.77,5),(.57,6),(.27,8)]):
        poly(rib(side)+rib(-side)[::-1],l[near],l[near-1])
    oval(x,y,w*.55,l[8],w*.68)
    oval(x,y,w*.34,l[9],w*.54)
    for t in [-.79,.16,.78]:
        line(rib(t),l[4])
        line(rib(t-.065)[1:4],l[7])
    for sign in (-1,1):
        poly(path((0,-1.55),(.78*sign,-1.05),(.86*sign,-.56),(.42*sign,-.83),
                  (0,-.55)),BRAID[3],BRAID[0])
        line(path((.02*sign,-.88),(.53*sign,-1.01),(.88*sign,-.66)),LUSH[5])
        line(path((.69*sign,.88),(.7*sign,1.39),(.49*sign,1.66)),l[4])
        dot(*p(.49*sign,1.66),l[8])
    poly(path((-.29,-1.41),(.31,-1.5),(.23,-.76),(.01,-.33),(-.32,-.61)),
         TEAL[3],TEAL[1])
    line(path((-.22,-1.36),(.04,-1.19),(-.07,-.66)),TEAL[6])
    line(path((.14,1.46),(.09,1.99),(-.12,2.38)),l[4])
    gem(*p(-.12,2.44),w*.127,w*.27,l[7],None)
    glow(x,y,w*1.42,'ff6c24',.17)


def shoots(path,n,size,palette):
    for i in range(n):
        pos=curve(path,.1+.83*i/n)
        direction=(-1)**i
        length=U(.63,1.17)*size
        leaf(*pos,direction*length,U(-.87,.42)*length,U(.19,.28)*length,palette,R(3,5))
        if i%4==1:
            pos=curve(path,.13+.83*i/n)
            leaf(*pos,-direction*length*.55,-.77*length,.25*length,palette,4)


def lanternvine():
    begin(169,200,'lanternvine')
    bed(84,193,35,JADE,14)
    # Twisted stems turn over at the tip under the weight of the pods.
    for stem,x,y,r,turn in [(91,124,80,14,-.2),(81,28,102,12,.1),(72,54,49,17,.13),
                             (104,139,131,9,-.23),(79,72,131,12,.08)]:
        dx=x-stem
        control=[(stem,186),(stem-dx*.79,123),(x-dx*.59,y-r*3.1),
                 (x+dx*.27,y-r*2.7),(x+sin(turn)*r*1.34,y-r*1.34)]
        tube(control,(6.4,1.75),BRAID)
        strand=[(curve(control,i/34)[0]+3.9*sin(i*.41),curve(control,i/34)[1]+2.7*cos(i*.41)) for i in range(32)]
        line(strand,TEAL[1],3)
        line(strand,LUSH[4])
        shoots(control,12,16,TEAL)
        for i in range(3):
            p=curve(control,.46+i*.18)
            shoot=[p,(p[0]+R(-13,15),p[1]+13),(p[0]+R(-8,8),p[1]+R(21,46))]
            line([curve(shoot,j/10) for j in range(11)],LUSH[1],2)
            line([curve(shoot,j/10) for j in range(11)],LUSH[4])
            shoots(shoot,7,5.9,LUSH)
            if i==2:
                gem(*shoot[-1],1.7,3.8,COAL[6],COAL[2])
        lantern(x,y,r,turn)
        spray(x,y,r*1.78,LANTERN,7)
    for i in range(9):
        j=(-1)**i
        frond(84+R(-10,10),187+R(-5,3),j*U(11,51),U(-31,0),U(4,8),JADE)
    s.finish(1)


def bracket(x,y,w,angle):
    p,path=orient(x,y,w,angle)
    # The brackets open like fans. Each ivory ring follows a scalloped edge.
    def edge(r=1.,v=0.):
        pts=[]
        for j in range(27):
            t=(j-13)/13
            d=1+.041*sin(t*16)+.036*cos(t*22)
            pts.append(p(t*.98*r*d,(.46-.61*abs(t)**3)*r*d+v-.14))
        return pts
    a=PORCELAIN
    poly(edge()+edge(.84,.24)[::-1],a[3],a[1])
    q=p(0,.62)
    for i,t in enumerate(edge(.96,.04)[2:-2]):
        line([t,morph(t,q,U(.22,.74))],a[2+i%2])
        line([t,morph(t,q,U(.09,.27))],a[4+i%3])
    # The far lip disappears where the shelf grows through the stump.
    back=[p((i-12)/12,-.14-.25*(1.-((i-12)/12)**2)+.037*cos(i*1.3)) for i in range(25)]
    poly(back+edge()[::-1],a[2],a[0])
    line(back[0:9],a[4])
    line(back[-8:],a[5])
    for d,k in [(1.,9),(.937,6),(.81,4),(.77,5),(.69,3),(.52,4),(.39,2),(.144,1)]:
        poly([p(-.05,-.36),p(-.56*d,-.31)]+edge(d)+[p(.44*d,-.26)],
             a[7] if k>=8 else CORAL[k],None)
    for i in range(7):
        # A few darker rings curve up through the lacquered centre.
        stripe=edge(U(.4,.96))
        j=R(0,20)
        line(stripe[j:j+R(3,7)],a[3+i%3])
    line(edge(.86),CORAL[7])
    line(edge(.6)[4:-3],CORAL[6])
    line(edge(.39)[1:-3],a[4])
    for j in (3,6,9,13,16,19,21):
        dot(*edge(.76)[j],a[7])
    for j in range(16):
        t=C(edge(U(.41,.89)))
        dot(*t,LANTERN[R(5,9)])
    glow(*p(0,.13),w*.83,'ff931d',.13,w*.38)


def tinder():
    begin(120,166,'tinder')
    bed(60,156,29,FERN)
    paths=[[(52,146),(68,119),(74,97),(46,57),(68,8)],
           [(49,151),(61,103),(31,85),(33,46)],
           [(62,141),(93,114),(78,78),(90,69)]]
    for stem in paths:
        tube(stem,(14.6,4.),BARK)
        for i in (0,1):
            t=[(x+sin(y*.19)*1.5+5*i,y) for x,y in [curve(stem,j/23) for j in range(22)]]
            line(t,OLD[0],3)
            line(t,BARK[4+i])
        shoots(stem,8,11,LUSH)
    for sign in [-1,1]:
        tube([(54,119),(58+sign*25,145),(69+sign*34,155)],(10,1.5),OLD)
    for x,y,r,t in [(66,18,16,-.23),(48,33,26,.1),(78,44,25,-.27),
                    (31,56,19,.15),(51,69,34,-.13),(85,79,22,-.03),
                    (45,99,36,.12),(77,116,31,-.2),(31,130,17,.2),(54,143,16,-.01)]:
        bracket(x,y,r,t)
    for j in range(4):
        frond(60,153,(-1)**j*U(21,38),U(-23,-3),R(3,6),LUSH)
    s.finish(2)


def funnel(x,y,r,lean):
    p,path=orient(x,y,r,lean)
    a=CORAL
    pts=path((-.87,-.05),(-.66,.52),(-.23,.99),(-.12,1.87),
             (.14,1.87),(.28,.99),(.91,.18),(.98,-.05))
    poly(pts,a[2],a[0])
    for j in range(9):
        u=(j-4)*.21
        line(path((u,.11),(u*.61,.63),(u*.22,1.),(u*.11,1.63)),a[3+int(j<4)+j%2])
    def edge(t,v):
        pts=[]
        for i in range(33):
            q=tau*i/32
            d=1+.11*sin(q*5+.42)+.074*sin(q*7)
            pts.append(p(t*cos(q)*d,.48*sin(q)*t*d+v))
        return pts
    poly(edge(1,0),a[6],a[1])
    poly(edge(.9,.01),a[4],None)
    poly(edge(.69,.06),a[2],a[3])
    for i,t in enumerate(edge(.69,.06)):
        line([t,morph(t,p(.0,.37),.68)],a[3+i%3])
    poly(edge(.44,.16),a[6],None)
    poly(edge(.28,.18),a[8],None)
    line(edge(.96,.0),LANTERN[7])
    for sign in [-1,.07,1]:
        q,t=p(.26*sign,-U(.53,1.09))
        line([p(0,.25),(q,t)],a[5])
        gem(q,t,.09*r,.13*r,LANTERN[8],None)
    glow(x,y,r*1.12,'f87336',.27)


def trumpets():
    begin(99,117,'trumpets')
    bed(49,109,18,AUBURN)
    for x,y,r,lean in [(55,22,17,.1),(25,48,13,-.41),(75,56,14,.32),(45,73,11,.16),(23,85,9,-.4)]:
        end=(x-sin(lean)*r*1.37,y+cos(lean)*r*1.37)
        path=[(47,104),(53,74),end]
        tube(path,(4.1,r*.14),AUBURN)
        shoots(path,5,11,AUBURN)
        funnel(x,y,r,lean)
        spray(x,y,r*1.3,COAL,6)
    for i in range(5):
        leaf(47,107,(-1)**i*U(14,32),-U(6,23),U(4,7),LUSH,R(3,5))
    s.finish(1)


def court_blossoms():
    roses()
    foxglove()
    candles()
    waterlilies()
    lanternvine()
    tinder()
    trumpets()


if __name__=='__main__':
    court_blossoms()
