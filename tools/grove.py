"""The living heart of the Broken Stair. Rotten heartwood and quartz sap."""
from math import cos,sin,pi,tau
from atelier import (
    off, mid, line, dot, poly, organic, trunk, crystal, talon, eye, roundel, band,
    INK, BARK, MOSS, LEAF, ASH, VIOLET, VOID, PLUM, PITCH
)


def cluster(F,p,r,drape=False):
    for j in range(4):
        x=(j-1.6)*r*.47
        q=off(p,x,sin(x)*2)
        if drape:
            l=8+F.r.uniform(2,20)
            line(MOSS[1],q,off(q,-3,l*.41),off(q,0,l),w=3)
            line(MOSS[4],off(q,-1,0),off(q,-4,l*.39),off(q,1,l+3))
            for z in range(3,int(l),6):
                a=off(q,-3,z)
                dot(LEAF[4],a,2.4,1.3,LEAF[2])
        dot(MOSS[1],q,r*.48,4)
        dot(MOSS[3],off(q,-1,-2),r*.48,3)
        dot(MOSS[5],off(q,-3,-4),r*.31,2)
        dot(MOSS[6],off(q,-4,-5))
    for j in range(7):
        a=off(p,F.r.uniform(-r,r),F.r.uniform(-4,2))
        b=off(a,F.r.uniform(-3,4),-F.r.randint(4,9))
        d=band(a,b)
        poly(LEAF[F.r.randint(3,5)],a,d(.35,-2),b,d(.55,1))
        dot(MOSS[6],mid(a,b,.8))


def bud(p,size):
    for i in [3,0,1,2]:
        angle=pi*.5*i+.22
        b=off(p,size*cos(angle),size*sin(angle)*.78)
        dot(PLUM[5],b,size*.63,size*.59,PLUM[1])
        dot(VIOLET[6],off(b,0,-1),size*.29)
    dot(VIOLET[7],p,size*.38)


def fork(F,side):
    p=lambda x,r,h:F(x,r*side,h)
    # A forked antler of living saplings. Each fork carries one thorn.
    n=[(-1,0,0,8),(-4,7,10,7),(-8,18,16,5.8),(-6,21,28,5),(-12,23,42,3.8),
       (-8,30,51,2),(-9,38,53,0)]
    trunk(MOSS,*[(*p(x,r,h),w) for x,r,h,w in n],grain=True)
    trunk(ASH,(*p(-7,21,22),4.4),(*p(-12,32,28),3.4),(*p(-15,36,39),2.6),
          (*p(-11,44,43),.2),grain=True)
    trunk(BARK,(*p(-8,14,14),4.2),(*p(-14,12,25),3.),
          (*p(-9,8,36),2),(*p(-11,4,43),.2),grain=True)
    talon(ASH,p(-10,22,39),p(-18,20,50),2.4,1)
    talon(ASH,p(-15,35,35),p(-22,38,40),2.2,-1)
    talon(MOSS,p(-3,8,9),p(4,7,22),3.5,2)
    if side==1:
        crystal(VIOLET,p(-12,20,28),p(-16,14,43),4.2)
        cluster(F,p(-14,36,38),4)
        bud(p(-13,34,41),3)
    else:
        crystal(MOSS,p(-10,23,18),p(-2,27,34),4.)
        bud(p(-7,22,26),2.8)
        cluster(F,p(-9,15,12),6,True)
    cluster(F,p(-1,5,4),5)


def heart(F):
    # The trunk's separate bands turn round the back. On the front they
    # part to expose conductive fibres and one large splinter of quartz.
    trunk(BARK,(*F(0,0,-44),12.),(*F(-2,0,-22),21.),(*F(1,0,-3),24.),
          (*F(-1,0,19),33.),(*F(1,0,27),25.),(*F(4,0,38),19.),grain=True)
    rings=[(cos(a)*18,sin(a)*28,0,a,i) for i,a in enumerate(j*tau/15 for j in range(15))]
    for x,y,z,a,i in F.ordered(rings):
        n=sin(F.angle+a)
        p=lambda b,r,h:F(cos(a+b)*19*r,sin(a+b)*29*r,h)
        k=1 if i%2 else -1
        pal=ASH if i%2 else BARK
        m=5.1+sin(a)*1.3
        trunk(pal,(*p(-.36,.63,-51+3*k),.7),(*p(-.17,.77,-36),m*.7),
              (*p(.16,.76,-18),m*.91),(*p(.06,.9,-1),m),
              (*p(-.11,1.07,16),m+1.6),(*p(0,1.04,28),m),(*p(.09,.88,40),1.),grain=True)
        if cos(a)>.58 and n>-.34:
            talon(MOSS,p(.0,1.05,9),p(.21,1.26,27),5.3,-1.3)
        if i%3==1:
            talon(MOSS,p(.0,1.12,18),p(.09,1.51,42),6.2,F.c*3)
            if n>-.55:cluster(F,p(.0,1.12,25),9,i in (4,10))
        if n>-.03 and i%3==0:
            line(MOSS[3],p(.0,.91,-9),p(.14,.81,-21),p(.25,.79,-31),w=3)
    if F.s>-.2:
        c=F(21,0,2)
        scale=.65+.35*max(0,F.s)
        organic(VOID,c,11*scale,16,F.c*3,0)
        for k in F.order:
            p=lambda f,y,z:F(f,y*k,z)
            for i in range(3):
                g=off(c,-k*scale*(2+i),-17.+i*8)
                trunk(ASH,(*p(13,21,10+i*8),4.3),(*p(20,15,4+i*8),3.5),
                      (*p(21,10,-7+i*8),2.9),(*g,.3),grain=True)
                line(VIOLET[3+i],off(c,k*3,4),off(c,k*(4+2*i),11+2*i),
                     off(c,k*5,16+i),off(c,1+i*k,25+5*i))
        roundel(ASH,VOID,c,8*scale,14)
        crystal(VIOLET,off(c,-2,7),off(c,3,-13),6*scale)
        line(VIOLET[7],off(c,-1,-1),off(c,1,-7),off(c,2,-3))
    else:
        cluster(F,F(-17,5,19),12,True)
        talon(ASH,F(-15,0,-9),F(-25,1,29),6.,4.)
        for k in range(4):crystal(MOSS,F(-17,-9+5*k,1),F(-29,-18+9*k,22-3*k),5.3)


def stump(F):
    organic(BARK,F(-2,0,5),22,20,F.c*2.)
    for x,y,z in F.ordered([(-10,-13,8),(-7,13,9),(-14,5,8),(-16,-4,9)]):
        talon(ASH,F(x,y,z),F(x-7,y*1.27,z+13),4.3,-1)
    if F.s<-.56:
        for i in range(-2,3):
            p=F(-18,7*i,1)
            trunk(ASH,(*off(p,0,-14),3),(*p,5),(*off(p,3,14),4),(*off(p,6,20),0),grain=True)
        cluster(F,F(-12,4,18),7,True)
        return
    c=F(12,0,-1)
    organic(PITCH,c,17,17,F.c*3)
    shade=[F(12,0,17),F(6,18,6),F(9,16,-7),F(16,0,-22),F(9,-16,-7),F(6,-18,6)]
    poly(PITCH[1],*shade,edge=INK)
    for k in F.order:
        p=lambda x,r,h:F(x,r*k,h)
        if F.c*k<-.84:continue
        side=-1 if p(2,15,6)[0]<p(18,1,4)[0] else 1
        # The grain converges below the eye socket.
        for j in range(3):
            sx=5-j*4
            trunk(ASH if j!=1 else BARK,(*p(sx,17,7),4.),(*p(sx+7,17-j,-3),4.7),
                  (*p(sx+9,12-j,-13),4.),(*p(12-j,10-j*3,-23-abs(j-1)*3),.4),grain=True)
        eye(VIOLET,p(14,9,1),7.2,side,.67)
        trunk(MOSS,(*p(18,3,2),3.3),(*p(11,10,8),5.4),(*p(5,18,12),4.4),
              (*p(-4,25,26),.2),grain=True)
        line(ASH[6],p(16,5,5),p(10,11,11),p(5,17,13))
        talon(ASH,p(6,17,-4),p(19,11,-14),3.1,-.4)
    for j in range(-2,3):
        q=F(17,4*j,-6-.41*abs(j))
        tail=F(15,4*j,-23-6*cos(j*.89))
        trunk(ASH if j%2 else BARK,(*q,3.),(*off(mid(q,tail),2,-1),2.4),(*tail,0))
    trunk(ASH,(*F(15,0,12),5),(*F(19,0,5),4),(*F(21,0,-4),1.),grain=True)
    crystal(VIOLET,F(13,0,9),F(10,0,24),5.)
    cluster(F,F(2,-7,19),8)
    bud(F(0,-6,19),2.9)


def wooden(F,arm=False):
    size=12 if arm else 13
    end=35 if arm else 30
    trunk(ASH,(1,-8,size*.5),(0,0,size),(1,11,size+2),(-1,end-4,size-2),
          (2,end,7),grain=True)
    for k in range(-1,2):
        x=k*6.
        trunk(BARK if k<1 else ASH,(x,-3,4),(x+3,10,5),(x,16,4),
              (x-1,end,4),(x-3,end+6,.1),grain=True)
    if arm:
        organic(MOSS,(0,1),18,15)
        for i in range(4):
            q=F(-7+i*5,7,4)
            talon(MOSS,q,off(q,(-13+i*7)*F.c,-19+3*sin(i)),5.4,2.)
        cluster(F,(4,-7),9,True)
    else:
        talon(MOSS,(-6,5),(-15,-8),5,.72)
        cluster(F,(-2,0),9)


def bracer(F):
    trunk(BARK,(0,0,8),(3,11,14),(1,26,10),(-1,36,8),grain=True)
    for k in [-1,0,1]:
        a=6*k
        trunk(ASH if k!=0 else MOSS,(a,0,5),(a+2,9,6.1),(a-2,21,5),(a+2,28,4),
              (a,41-2*k,.5),grain=True)
    talon(MOSS,(-8,13),(-17,-4),4,3)
    talon(ASH,(9,10),(13,-2),3.1,-1)
    crystal(VIOLET,(4,18),(7,6),3.5)
    cluster(F,(-4,2),6)


def claw(F):
    organic(BARK,(0,0),13,10)
    for x,y,z in F.ordered([(5,-11,0),(7,-4,-1),(7,4,0),(4,11,1),(-4,14,2)]):
        a=F(x*.7,y,z)
        b=F(x+9,y*1.45,-8.)
        c=F(x+11,y*1.67,-17.)
        trunk(ASH,(*a,4.4),(*b,3.7),(*c,2.4),(*off(c,-2.,6),0.),grain=True)
        line(ASH[6],off(b,-2,-1),off(c,-1,0))


def rooted(F):
    for x,r,h in F.ordered([(-17,-10,0),(-19,12,0),(9,-14,0),(12,14,0),(21,3,0)]):
        a=F(0,r*.3,17)
        b=F(x*.74,r,8)
        c=F(x,r*1.17,4)
        d=F(x*1.39,r*1.63,.8)
        trunk(ASH,(*a,7.2),(*b,6),(*c,3.2),(*d,.1),grain=True)
    cluster(F,F(1,-6,12),6)


def grove(c):
    for name,fn in {
        'bramble':heart,'burl':stump,'bough':lambda f:wooden(f,True),
        'wood':wooden,'roots':rooted,'branch':bracer,'talons':claw,
        'antler_l':lambda f:fork(f,-1),'antler_r':lambda f:fork(f,1)
    }.items():c.slot(name,fn)
