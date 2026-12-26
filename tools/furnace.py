"""Broad bronze lames on the Cinder Warden. The open grate is its face."""
from math import sin, cos, tau, pi
from atelier import (
    off, mid, line, dot, arc, poly, organic, trunk, crystal, talon, diamond, eye,
    roundel, INK, BRASS, STEAM, LEATHER, EMBER, BONE, CHALK, palette
)

IRON=palette('1d1824 30222d 42323c 58434b 79575a a57668 d6af8e')
COAL=palette('171320 211d2b 332b3a 484052 66525f 906e6a cf9b79')


def drum(metal,at,w,h,depth=.31,foot=1.,studded=False,leak=False):
    """Turned sides with a central crease and the reflected edge of the forge."""
    x,y=at
    e=h*.5
    bottom=y+e
    top=y-e
    pts=[(x-w,top),(x+w,top),(x+w*foot,bottom),(x-w*foot,bottom)]
    dot(metal[1],(x,bottom),w*foot,w*depth*foot,INK)
    poly(metal[2],*pts,edge=INK)
    def p(a,m):
        r=w*(1-(1-foot)*m)
        return x+r*cos(a),y-e+m*h+r*depth*sin(a)
    for i,k in enumerate([2,3,2,2,2,3,4,5,4,4,3,3,4,5,6,5,5,3,2,2]):
        a=i*pi/20
        b=(i+1)*pi/20
        poly(metal[k],p(a,0),p(a,1),p(b,1),p(b,0))
    arc(INK,(x,bottom),w*foot,w*depth*foot,0,pi)
    line(INK,pts[0],pts[3])
    line(INK,pts[1],pts[2])
    arc(metal[6],(x,bottom-1),w*foot-1,w*depth*foot,.51*pi,.91*pi)
    if studded:
        for i in range(7):
            a=(i+.5)*pi/7.
            q=p(a,.47)
            dot(INK,q,1.66)
            dot(metal[6],off(q,-1,-1),.7)
            dot(metal[4],q)
    if leak:
        arc(EMBER[4],(x,bottom+1.),w*foot,w*depth*foot,.07*pi,.97*pi,w=2)
        arc(EMBER[6],(x,bottom+1.),w*foot,w*depth*foot,.4*pi,.83*pi)
    dot(metal[2],(x,top),w,w*depth,INK)
    arc(metal[5],(x,top),w-1,w*depth-1,.17*pi,1.46*pi)
    arc(metal[7],(x,top),w-1,w*depth-1,.50*pi,.89*pi)


def grate(at,w,h,a,delta,metal=BRASS):
    p=lambda t,r:(at[0]+w*cos(a+delta*t),at[1]+h*r+w*.39*sin(a+delta*t))
    q=[p(-1,1.),p(-1,.11),p(-.61,-.58),p(0,-1.),p(.62,-.58),p(1,.11),p(1,1.)]
    line(metal[1],*q,w=5)
    line(metal[4],*q,w=3)
    line(metal[6],*q)
    poly(EMBER[4],*q,edge=INK)
    poly(EMBER[6],p(-.68,.74),p(-.67,.11),p(0,-.42),p(.63,.08),p(.64,.74))
    line(EMBER[7],p(-.49,.28),p(0,-.07),p(.41,.34))
    line(metal[1],p(-1,.61),p(1,.61),w=2)
    line(metal[4],p(-1,.63),p(1,.63))
    poly(metal[1],p(-1,1.),p(0,.82),p(1,1.))


def engine(F):
    # A suspended brazier bound by a brass pressure cage. The doors rotate
    # round the ribcage. A bolted rear brace replaces the open fire at the back.
    drum(IRON,(0,29),21,19,.39,.91,True)
    drum(BRASS,(0,25),25,6,.35,.91,True,True)
    drum(COAL,(0,0),33,45,.4,.73)
    for j in range(7):
        a=F.angle+(j-3)*tau/15
        if sin(a)<.16:continue
        grate((0,-4),28,16,a,.141,STEAM)
    if F.s<-.13:
        for j in (-1,0,1):
            a=F.angle+pi+j*.52
            if sin(a)<.25:continue
            p=lambda r,h:(r*cos(a),r*.44*sin(a)-h)
            trunk(IRON,(*p(27,-19),5),(*p(33,0),6),(*p(32,18),4),hard=True)
            line(BRASS[5],p(27,-17),p(33,-1),p(33,14))
            dot(BRASS[2],p(34,1),3,3,INK)
    for k in F.order:
        a=F.angle+k*1.52
        if sin(a)<-.1:continue
        p=lambda r,h:(r*cos(a),r*.46*sin(a)-h)
        arcplate=[p(22,-23),p(35,-7),p(38,13),p(24,16),p(19,-4)]
        poly(IRON[2],*arcplate,edge=INK)
        line(BRASS[4],*arcplate[:3],w=3)
        dot(IRON[4],p(29,-3),8,10,INK)
        roundel(BRASS,EMBER,p(29,-3),6,7)
    drum(BRASS,(0,16),31,5.,.37,.94,True)
    drum(IRON,(0,10),32,3.,.39,.99)
    arc(EMBER[5],(0,22),26,9,.09*pi,.93*pi)
    for i in range(9):
        a=i*tau/9.+F.angle
        if sin(a)<.2:continue
        q=(28*cos(a),21+sin(a)*10)
        tip=off(q,4*cos(a),11+6*(i%2))
        poly(COAL[2],off(q,-4,-1),off(q,3,-2),tip,edge=INK)
        line(BRASS[4],off(q,-2,1),mid(q,tip,.72))
    # A spine of riveted plates locks both shoulders together.
    drum(IRON,(0,-23),36,12,.34,.89,False,True)
    drum(BRASS,(0,-27),33,6,.34,1.06,False)
    drum(COAL,(0,-34),25,9,.44,1.19)
    for k in F.order:
        p=lambda x,r,h:F(x,r*k,h)
        talon(STEAM,p(0,23,20),p(-7,32,49),7,k*3.)
        if k*F.c<-.56:continue
        talon(BRASS,p(12,21,24),p(13,28,40),4,-k)
    if F.s>-.18:
        x=24*F.c
        c=(x,-12+F.s*14)
        k=.5+.5*max(0,F.s)
        roundel(IRON,BRASS,c,12*k,13)
        diamond(EMBER,c,6*k,9)
        crystal(EMBER,off(c,-1,5),off(c,1,-7),4*k)
    else:
        p=F(-23,0,21)
        roundel(STEAM,IRON,p,10,11)
        dot(EMBER[4],p,4,6,INK)


def funnel(F):
    drum(IRON,(0,-8),13,28,.34,1.13,True)
    for j in range(5):
        a=F.angle+j*tau/5.
        if sin(a)<.27: continue
        x=round(13*cos(a))
        line(BRASS[4],(x,-15),(x,1),w=3)
        line(IRON[1],(x+2,-15),(x+2,1))
    drum(BRASS,(0,-19),16,6,.42,.89,True,True)
    drum(COAL,(0,-25),13,6,.41,1.05)
    dot(INK,(0,-28),10,4)
    dot(EMBER[4],(0,-28),8,3)
    dot(EMBER[6],(0,-28),6,2)
    line(CHALK,(-4,-28),(1,-29),(4,-28))


def blazon(F):
    organic(COAL,(0,-1),20,20,F.c*2.)
    drum(IRON,(0,0),19,20,.43,.85)
    if F.s>-.43:
        mask=[F(11,14,9),F(20,0,12),F(11,-16,10),F(13,-15,-6),F(18,0,-13),F(14,14,-7)]
        poly(COAL[1],*mask,edge=INK)
        for k in F.order:
            if k*F.c<-.67:continue
            p=lambda x,r,h:F(x,k*r,h)
            sign=1 if p(7,15,7)[0]>p(15,1,7)[0] else -1
            q=p(15,9,3)
            eye(EMBER,q,6.,sign)
            trunk(BRASS,(*p(18,0,5),3),(*p(11,12,10),4),(*p(3,19,17),1),hard=True)
            poly(IRON[3],p(12,15,5),p(18,13,-8),p(14,11,-14),p(6,15,0),edge=INK)
            line(BRASS[5],p(12,16,5),p(18,14,-8),p(14,11,-14))
            for j in range(3):
                x=p(16,3+j*3,-4-abs(j-1))
                line(EMBER[5],x,off(x,0,4))
        crystal(BRASS,F(18,0,-8),F(16,0,16),5.4)
    drum(BRASS,(0,-13),21,4,.34,.92,True)
    for x,r,z in F.ordered([(0,-13,15),(-5,12,15),(-3,-6,16),(-4,3,17),(5,0,16)]):
        crystal(BRASS,F(x,r,z-5),F(x-5,r*1.52,z+15-abs(r)*.33),5.5)
    for k in F.order:
        if F.c*k<-.41:continue
        a=F(-2,16*k,1)
        roundel(IRON,BRASS,a,7,9)
        talon(IRON,off(a,1,-4),F(-16,29*k,18),4,k*-2.)
    if F.s>-.44:
        diamond(EMBER,F(14,0,14),4,7)


def dome(F):
    drum(BRASS,(0,9),18,8,.35,.9,True,True)
    drum(COAL,(0,-1),24,14,.36,.83)
    for j in range(10):
        a=F.angle+tau*j/10
        if sin(a)<0.:continue
        grate((0,-4),22,6,a,.166,IRON)
    drum(BRASS,(0,-11),25,4,.34,.98,True)
    drum(COAL,(0,-17),19,9,.47,1.21)
    for j in range(7):
        a=F.angle+j*tau/7
        q=(15*cos(a),9*sin(a)-19)
        talon(BRASS,q,off(q,8*cos(a),-14+3*sin(a)),4.9,1.)
    diamond(EMBER,(0,-19),6,9)
    diamond(BRASS,(0,8),5,7)


def piston(F,large):
    w=13 if large else 10
    trunk(COAL,(0,-5,w*.8),(0,11,w),(0,24,w*.82),(1,34,8),hard=True)
    for x in [-.47*w,.47*w]:
        line(INK,(x,0),(x,31),w=6)
        line(STEAM[4],(x,2),(x,30),w=4)
        line(STEAM[6],(x-1,4),(x-1,21))
    for h in (2,25):
        drum(BRASS if h==2 else IRON,(0,h),w+1,7,.28,1.,True,h==25)
    if large:
        for j in range(2):
            scale_plate((0,8+j*10),w+1.,12,IRON)
        diamond(EMBER,(0,16),4,7)


def scale_plate(p,w,h,pal):
    x,y=p
    q=lambda u,v:(x+w*u,y+h*v)
    edge=[q(-1,-.48),q(0,-.78),q(1.,-.51),q(.86,.43),q(.0,1.),q(-.78,.41)]
    poly(pal[2],*edge,edge=INK)
    poly(pal[4],edge[0],edge[1],q(.0,.79),q(-.81,.38))
    line(pal[6],q(-.87,-.37),q(-.06,-.66),q(.39,-.52))
    line(BRASS[4],q(-.74,.34),q(.0,.89),q(.73,.41),w=3)
    line(BRASS[6],q(-.7,.26),q(.0,.80),q(.35,.58))


def gauntlet(F):
    organic(COAL,F(0,0,0),12,11,1)
    for i in range(-1,3):
        q=F(5,i*5-2,-1)
        organic(IRON,q,4,8,-2,0)
        line(BRASS[5],off(q,-3,1),off(q,2,0))
    a=F(6,7,3)
    organic(BRASS,a,5,6)
    diamond(EMBER,F(1,1,6),4,5)


def sabaton(F):
    drum(BRASS,(0,-12),14,9,.4,1.1,True)
    for x in range(-5,21,6):
        a=F(x,0,9-x*.25)
        organic(IRON,a,14.-.19*x,8.-.1*x,F.c*2.,0)
        arc(BRASS[4],a,11.-.17*x,6.1-.12*x,.0,pi)
    for r in [-8,0,8]:
        p=F(17,r,5)
        talon(BRASS,p,F(28,r*1.2,1.),3.,-F.c*2.7)


def hammer(F):
    # The handle runs through the grip. The striking face terminates at -90.
    line(INK,(0,26),(0,-86),w=12)
    line(LEATHER[3],(0,25),(0,-86),w=9)
    line(BRASS[5],(-3,24),(-3,-60),w=2)
    for j in range(-42,26,6):
        line(LEATHER[1],(-4,j+3),(4,j),w=2)
        line(LEATHER[5],(-4,j+4),(2,j+2))
    for j in [-49,-27,22]:drum(BRASS,(0,j),8,6,.3,.85,False)
    diamond(EMBER,(0,28),5,7)
    drum(BRASS,(0,-48),13,7,.34,.81,True)
    # A two-faced maul. The flat basalt sole meets the floor at the far
    # end of the handle, even while the ornamented cheek faces the camera.
    w=22.+5.*abs(F.c)
    a=-7.*F.c
    def box(x,y,r,h,depth,c):
        lo=(x-r,y-h)
        hi=(x+r,y-h)
        ol=(x-r,y+h)
        oh=(x+r,y+h)
        quad=[lo,hi,oh,ol]
        upper=[off(p,a,-depth) for p in (lo,hi)]
        edge=[lo,ol] if a<0 else [hi,oh]
        poly(c[4],lo,hi,upper[1],upper[0],edge=INK)
        line(c[6],*upper)
        poly(c[2],edge[0],edge[1],off(edge[1],a,-depth),off(edge[0],a,-depth),edge=INK)
        poly(c[3],*quad,edge=INK)
        line(c[5],off(lo,2,2),off(hi,-2,2))
        line(c[1],off(ol,2,-2),off(oh,-2,-2))
    box(0,-69,w,13,6,COAL)
    for k in (-1,1):
        x=k*(w-4)
        box(x,-69,5,16,6,BRASS)
        line(IRON[2],(x-1,-85),(x-1,-53),w=3)
        dot(EMBER[6],(x-1,-63),2,3,INK)
        dot(EMBER[6],(x-1,-76),2,3,INK)
        line(BRASS[5],(k*16,-80),(k*12,-72),(k*16,-63),w=3)
        line(EMBER[5],(k*13,-80),(k*9,-71),(k*13,-62))
    box(0,-85,w+4.,3.,5,STEAM)
    line(EMBER[3],(-w-2,-83),(w+3,-83),w=3)
    line(EMBER[6],(-w+1,-83),(w+1,-83))
    for k in range(-2,3):
        q=(9*k,-89)
        talon(IRON,q,off(q,-k*.84,-5),2.3)
    roundel(BRASS,IRON,(0,-69),12.,13.)
    diamond(EMBER,(0,-69),6.3,10.)
    diamond(BONE,(0,-69),3.,6.)


def buckler(F):
    w=16+9*abs(F.s)
    organic(COAL,(0,1),w,30,-2,0)
    for r in [1.,.8,.61]:
        arc(BRASS[3],(0,0),w*r,30*r,.0,tau,w=4)
        arc(BRASS[6],(0,0),w*r,30*r,.71*pi,1.72*pi,w=2)
    for i in range(8):
        a=F.angle+tau*i/8
        q=(cos(a)*w*.73,sin(a)*22)
        diamond(EMBER,q,3,5.)
    roundel(IRON,EMBER,(0,0),w*.52,14)
    diamond(EMBER,(0,0),6,9)


def furnace(c):
    for key,fn in {
        'engine':engine,'funnel':funnel,'furnace':blazon,'dome':dome,
        'lever':lambda f:piston(f,False),'piston':lambda f:piston(f,True),
        'mitt':gauntlet,'ironfoot':sabaton,'hammer':hammer,'sunshield':buckler
    }.items():c.slot(key,fn)
