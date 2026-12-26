"""The Hollow King's court. Star moth brooches, empty visors and broken livery."""
from math import sin,cos,pi,tau
from atelier import (
    off, mid, line, dot, arc, poly, organic, trunk, crystal, talon, diamond, eye,
    roundel, INK, BRASS, STEEL, SILVER, INDIGO, GLACIER, LEATHER, VELVET, CHALK,
    palette, VOID
)

OBSIDIAN=palette('131023 211931 30233e 423250 63506a 87728b e2b5af')
PORT=palette('240f24 3b1028 62112f 8a1840 b93953 ec655a ffc573')
AURUM=palette('31182b 5a2c39 824434 a75c3c e3924a fac575 fff7ae')
HEART=palette('381331 76143c b02049 d93860 f9526a ff919c fff1cd')
COLD=palette('12172c 1a2440 2b395e 395485 5378a2 86b0ba dcfffa')


def breastplate(F,sovereign):
    steel=OBSIDIAN if sovereign else COLD
    edge=AURUM if sovereign else STEEL
    glint=HEART if sovereign else GLACIER
    trunk(steel,(0,22,14),(0,7,18),(0,-12,28),(0,-21,23),(0,-29,13))
    # A plackart below five curved lames. The dip in the bands follows
    # the breastbone, crossing the near side in a three-quarter view.
    for j in range(5):
        h=-29+j*8
        w=16+2.55*j
        def p(a,z=0.,r=1.):
            u=a-F.angle
            return cos(a)*w*r,sin(a)*w*.36-h+z+4.*cos(u*2.)-j
        def seam(z=0.,r=1.):
            return [p(i*pi/20,z,r) for i in range(21)]
        poly(steel[2],*seam(-9,1.04),*seam(1)[::-1],edge=INK)
        for i,col in enumerate((2,2,3,3,4,4,3,4,5,4,3,3,2,2)):
            lo=i*pi/14
            hi=(i+1)*pi/14
            poly(steel[col],p(lo,-8),p(hi,-8),p(hi,-1),p(lo,-1))
        line(edge[2],*seam(-1),w=3)
        line(edge[5],*seam(-2))
        line(steel[6],*seam(-4)[8:13])
        for i in range(5):
            q=p((i+.5)*pi/5,-4.)
            dot(edge[1],q,1.4)
            dot(edge[6],off(q,-1,-1))
    # Chest pieces overlap towards the heart.
    for k in F.order:
        if k*F.c<-.57:continue
        p=lambda x,r,h:F(x,k*r,h)
        poly(steel[2],p(17,0,9),p(14,11,0),p(4,24,7),p(-12,23,21),p(1,21,29),p(14,6,24),edge=INK)
        poly(steel[4],p(17,0,10),p(14,11,3),p(8,19,10),p(14,7,21))
        trunk(edge,(*p(15,9,10),1.),(*p(6,23,20),4.),(*p(-4,25,32),.0),hard=True)
        for i in range(3):
            b=p(18,2,5-i*5)
            t=p(2,27-i*2,27.-i*11)
            q=p(11,17,14-i*8)
            trunk(edge,(*b,1),(*q,3.),(*t,.0),hard=True)
            line(edge[6],b,off(q,-1,-1))
        a=p(3,19,21)
        roundel(edge,glint,a,5,7)
    if F.s>-.36:
        c=F(19,0,5)
        z=.53+.47*max(.0,F.s)
        diamond(edge,c,13*z,20.)
        diamond(steel,c,10*z,15.)
        crystal(glint,off(c,-1,9),off(c,1,-11),6.*z)
        dot(CHALK,off(c,-2,-2))
        talon(edge,F(19,0,-13),F(18,0,-27),3.7,-1.)
    else:
        for i in range(-2,3):
            p=F(-12,i*5,12)
            talon(steel,p,F(-20,i*8,23),4,i)
    # Folded gorget catches a narrow rim of reflected light.
    for i in range(2):
        at=(0,-22.-7*i)
        w=27.-i*4
        poly(steel[1 if i else 3],(-w,at[1]-7),(0,at[1]-12),(w,at[1]-7),
             (w-2,at[1]+4),(0,at[1]+10),(-w+2,at[1]+4),edge=INK)
        arc(edge[4],at,w-1,8,.03*pi,.97*pi,w=3)
        arc(edge[6],at,w-1,8,.29*pi,.85*pi)
    if sovereign:
        q=F(15,0,22)
        roundel(AURUM,HEART,q,4,7)


def helm(F,royal):
    edge=AURUM if royal else STEEL
    steel=OBSIDIAN if royal else COLD
    light=HEART if royal else GLACIER
    organic(steel,(0,-2),19,23,3.*F.c)
    for k in F.order:
        p=lambda x,r,h:F(x,k*r,h)
        if k*F.c<-.46:continue
        for i in range(3):
            talon(steel,p(-4,11,3-4*i),p(-22,19-i*2,-8-i*7),4,-k)
        poly(steel[3],p(3,15,12),p(13,13,4),p(12,9,-18),p(0,14,-11),p(-6,13,9),edge=INK)
        line(edge[5],p(9,12,8),p(14,12,1),p(13,10,-16),w=2)
        talon(edge,p(-3,16,2),p(-16,21,18),4,-k)
    if F.s>=-.52:
        mask=[F(11,13,6),F(16,0,11),F(11,-13,6),
              F(14,-10,-11),F(17,0,-17),F(14,10,-11)]
        poly(INK,*mask)
        for k in F.order:
            p=lambda x,r,h:F(x,r*k,h)
            if k*F.c<-.77:continue
            q=p(15,7,2)
            sign=1 if p(6,13,9)[0]>p(15,2,6)[0] else -1
            if royal:
                line(HEART[4],off(q,-3*sign,1),off(q,4*sign,-1),w=4)
                line(HEART[7],off(q,-3*sign,1),off(q,3*sign,-1))
                dot(HEART[7],q)
            else:eye(light,q,4.2,sign,.33)
            trunk(edge,(*p(18,0,7),3.),(*p(10,11,12),4.),
                  (*p(-2,19,17),2.6),(*p(-9,19,23),.1),hard=True)
            line(edge[7],p(18,0,11),p(9,11,15),p(3,16,16))
            if not royal:
                poly(steel[4],p(17,0,0),p(11,14,1),p(12,11,-11),p(18,0,-17),edge=INK)
                for j in range(3):
                    line(steel[1],p(17-j,2+3*j,-3),p(17-j,2+3*j,-10),w=2)
            else:
                talon(AURUM,p(9,14,4),p(12,10,-19),3.5,-k)
                line(AURUM[6],p(13,15,4),p(14,10,-16))
        if not royal:line(SILVER[6],F(18,0,9),F(19,0,0),F(19,0,-14))
    else:
        for i in range(3):
            p=F(-11,0,-8+6*i)
            arc(edge[4],p,16.,8,.21,2.95,w=2)
            arc(edge[6],p,14.,8,.41*pi,.78*pi)
    if not royal:
        for j in (-1,1):
            talon(STEEL,F(4,9*j,9),F(-17,16*j,32),5,1.)
        talon(SILVER,F(1,0,13),F(-15,0,40),4,-1.)
        crystal(GLACIER,F(13,0,8),F(5,0,24),4.)


def coronet(F):
    # A separate crown floats over an empty visor. The two tallest blades
    # sit opposite one another. The rear surface survives a full rotation.
    for i in range(2):
        r=20.+i*2
        arc(AURUM[1],(0,-i*6),r,6.,0.,tau,w=5)
        arc(AURUM[5],(0,-i*6),r,6.,0.,tau,w=3)
        arc(AURUM[7],(0,-i*6),r-1.,5.,pi*.52,pi*.96)
    blades=[(cos(a)*18,sin(a)*20,3,a,i) for i,a in enumerate(j*tau/10 for j in range(10))]
    for x,y,z,a,i in F.ordered(blades):
        h=34.-11.*(i%2)+9.*(i==0)
        q=(cos(a+F.angle)*20,sin(a+F.angle)*6.)
        tip=(cos(a+F.angle)*26,sin(a+F.angle)*9.-h)
        crystal(AURUM,q,tip,5.6 if i%2==0 else 4.1,.38)
        if sin(a+F.angle)>-.14:
            diamond(HEART if i%2==0 else VOID,mid(q,tip,.28),3.,5.)
        dot(AURUM[7],off(tip,0,-2))
    if F.s>-.41:
        p=(19*F.c,7*F.s)
        diamond(AURUM,p,7.,12.)
        diamond(HEART,p,4.,8.)


def mantle(F,royal):
    silk=PORT if royal else INDIGO
    metal=AURUM if royal else STEEL
    w=39 if royal else 28
    h=124 if royal else 74
    # A cut velvet exterior. Small stars show through the missing silk.
    def cut(u,z):
        # The cloak swells behind the moving knee and spreads into trains.
        # Even edge-on, the front and back folds have depth.
        fold=sin(u*6.28+.9*z)+.61*sin(u*13.-2.2*z)
        swell=(12.+18.*cos(u*2.9)+3.6*fold)*sin(z*pi*.71)
        x=-17.*z-34.*z*z-swell-(15.+23.*u)*z*z
        z0=h*z*(1.-.142*z*z)-4.*cos(u*5.)*z
        width=.71+.96*z-.44*max(.0,z-.41)
        return F(x,u*w*width+z*2.3*fold,-z0)
    def length(a):return .84+.064*cos(a*14.1)+.075*sin(a*7.9)+.09*abs(a)
    for j in range(11):
        u=(j-5.)/5.
        a,b,d,e=cut(u-.23,.0),cut(u+.24,.0),cut(u+.12,.5),cut(u-.17,.56)
        k=length(u)
        f,g,l=cut(u+.09,k-.07),cut(u-.16,k-.13),cut(u,k)
        poly(silk[2],a,b,d,f,l,g,e,edge=INK)
        poly(silk[3+(j%2)],a,mid(a,b,.6),d,f,cut(u,.79*k),e)
        line(silk[5],a,cut(u-.12,.19),cut(u-.056,.4),cut(u,.75*k))
        line(silk[1],b,d,f)
        line(metal[4],cut(u-.106,k-.16),cut(u,k-.076),cut(u+.083,k-.14))
        line(metal[6],cut(u-.084,k-.17),cut(u,k-.09))
        for _ in range(7):
            p=cut(u+F.r.uniform(-.1,.1),F.r.uniform(.2,.82))
            dot(silk[F.r.choice([2,4,5,6])],p)
    if F.s<-.22 and royal:
        q=cut(.0,.44)
        z=max(.63,abs(F.s))
        for n in range(8):
            a=pi*.25*n
            delta=23 if n%2==0 else 14
            talon(AURUM,q,off(q,cos(a)*delta*z,sin(a)*delta),3.,.13)
        roundel(AURUM,HEART,q,9.*z,12.)
    for sign in (-1,1):
        a,b,d=cut(sign*.68,.03),cut(sign,.5),cut(sign,.87)
        line(INK,a,b,d,w=5)
        line(metal[4],a,b,d,w=3)
        line(metal[6],off(a,-1),off(b,-1),off(d,-1))


def splint(F,royal):
    steel=OBSIDIAN if royal else COLD
    trim=AURUM if royal else STEEL
    trunk(steel,(0,-6,9),(0,7,11),(0,21,8),(0,35,6.6),hard=True)
    for j in range(3):
        y=j*7+6
        line(INK,(-7,y-3),(-1,y+2),(7,y-1),w=5)
        line(trim[4],(-7,y-3),(-1,y+2),(7,y-1),w=3)
        line(trim[6],(-6,y-4),(-1,y+1),(4,y-1))
    line(steel[5],(-4,22),(-4,31))
    diamond(HEART if royal else GLACIER,(0,10),3.2,7.)
    arc(trim[5],(0,30),7.,4.,.0,pi,w=2)


def cuff(F,royal):
    steel=OBSIDIAN if royal else COLD
    trim=AURUM if royal else STEEL
    trunk(steel,(0,-3,8),(-1,6,12),(1,19,9),(.0,33,5.6),hard=True)
    for i in (2,1,0):
        y=-3+8*i
        edge=[(-11+i,y),(-1,y-6),(10-i,y+1),(7-i,y+8),(0,y+14),(-7+i,y+8)]
        poly(steel[2],*edge,edge=INK)
        poly(steel[4],edge[0],edge[1],edge[4],edge[5])
        line(steel[6],off(edge[0],1,1),off(edge[1],-1,2),off(edge[4],-2,-4))
        line(trim[4],edge[3],edge[4],edge[5],w=3)
        line(trim[6],off(edge[4],1,-1),off(edge[5],1,-1))
    talon(trim,(-8*F.c,5),(-17*F.c,-15),4.,F.c*2.)
    diamond(HEART if royal else GLACIER,(0,3),4.1,8.)
    line(trim[4],(-7,28),(0,31),(6,29),w=3)
    line(trim[6],(-6,27),(-1,30))


def pauldrons(F,royal):
    trim=AURUM if royal else SILVER
    steel=OBSIDIAN if royal else COLD
    organic(steel,(0,0),19,16,3*F.c)
    for j in range(3):
        y=7-j*8
        x=-j*F.c*4
        poly(steel[2],(x-18,y-6),(x,y-12),(x+18,y-7),(x+17,y+2),(x,y+11),(x-16,y+1),edge=INK)
        poly(steel[4],(x-17,y-5),(x-3,y-10),(x-1,y+7),(x-16,y))
        line(steel[5],(x-14,y-4),(x-6,y-8),(x-4,y))
        line(trim[4],(x-16,y+1),(x,y+11),(x+16,y+2),w=4)
        line(trim[6],(x-16,y),(x,y+10),(x+10,y+5))
    for j in [-1,0,1]:
        k=5 if royal else 3
        base=(10*j,-9)
        tip=off(base,-14.*F.c+j*k,-18.-(j==0)*10.)
        talon(trim,base,tip,5.3,-1.)
    roundel(trim,HEART if royal else GLACIER,(-1,-3),7,9)
    for j in [-1,1]:
        dot(trim[6],(j*13,-9),1.3,1.3,INK)


def glove(F,royal):
    edge=AURUM if royal else STEEL
    organic(OBSIDIAN,(0,0),9,9)
    for i in range(-2,2):
        q=F(3,4*i+1,-2)
        dot(edge[3],q,3.,6.,INK)
        line(edge[6],off(q,-2,-3),off(q,-2,1))
    q=F(2,7,2)
    dot(edge[4],q,4,7,INK)
    dot(edge[6],off(q,-1,-3),1.4)


def greave(F,royal):
    steel=OBSIDIAN if royal else COLD
    edge=AURUM if royal else SILVER
    for j in range(4):
        q=F(j*5,0,9-1.6*j)
        organic(steel,q,11-j,9-j,1.,0)
        arc(edge[5],off(q,0,-1),10-j,7-j,.13,2.86,w=2)
        line(steel[5],off(q,-6,-2),off(q,-4,-4),off(q,1,-4))
    talon(edge,F(12,0,5),F(25,0,1),4.7,-F.c)
    diamond(edge,F(5,0,11),4.,7.)


def lappet(F,royal):
    silk=PORT if royal else INDIGO
    edge=AURUM if royal else STEEL
    poly(silk[2],(-12,0),(13,1),(15,39),(3,56),(-12,42),edge=INK)
    poly(silk[4],(-11,1),(2,0),(6,38),(2,48),(-11,41))
    line(edge[5],(-10,1),(-9,41),(3,52),(12,37),(10,2))
    line(edge[6],(-6,1),(-6,39),(3,47))
    diamond(edge,(0,26),5,12)
    diamond(HEART if royal else GLACIER,(0,26),3,9)
    line(edge[2],(-11,1),(12,1),w=7)
    line(edge[6],(-11,-1),(12,-1))
    roundel(edge,silk,(0,1),6,7)


def sword(F):
    # Right-handed claymore. A split hollow down the inner blade
    # discharges a scarlet thread only while the edge is moving.
    line(INK,(0,-33),(0,26),w=13)
    line(VELVET[3],(0,-31),(0,23),w=8)
    for j in range(7):
        y=-21+j*6
        line(INK,(-4,y+3),(5,y),w=3)
        line(AURUM[5],(-4,y+2),(4,y))
    diamond(AURUM,(0,25),7.,11.)
    diamond(HEART,(0,26),4.,7.)
    w=6.+6.2*abs(F.c)
    pts=[(-w,-25),(-w-3,-47),(-w+2,-52),(-w+1,-111),(0,-136),
         (w-1,-111),(w-2,-50),(w+3,-44),(w,-26)]
    poly(OBSIDIAN[2],*pts,edge=INK,l=2)
    poly(STEEL[4],pts[0],pts[1],pts[2],pts[3],pts[4],(0,-39))
    line(SILVER[6],(-w+3,-54),(-w+2,-110),(0,-134))
    line(HEART[5],(w-3,-44),(w-2,-111),(0,-133),w=2)
    line(HEART[7],(w-1,-78),(w-2,-107),(0,-130))
    for j in range(5):
        p=(0,-55-j*12)
        diamond(OBSIDIAN,p,4,9)
        diamond(HEART,p,2,6)
    for k in (-1,1):
        x=(11+13*abs(F.c))*k
        trunk(AURUM,(0,-26,7),(x*.55,-23,5),(x,-26,4),
              (x*1.41,-40,1.6),(x*1.26,-45,0),hard=True)
        crystal(AURUM,(x*.23,-28),(x*.82,-51),4.3)
        diamond(HEART,(x,-26),3,5.)
    roundel(AURUM,OBSIDIAN,(0,-25),10.,14.)
    diamond(HEART,(0,-24),5.,11.)
    dot(CHALK,(-1.,-27.),1.)


def spear(F):
    line(INK,(0,42),(0,-105),w=9)
    line(LEATHER[3],(0,40),(0,-95),w=6)
    line(BRASS[5],(-2,40),(-2,-95))
    for i in [-70,-61,-50,20,26,38]:
        line(SILVER[2],(-5,i),(4,i),w=5)
        line(SILVER[6],(-4,i-1),(4,i-1))
    diamond(BRASS,(0,40),5.,10.)
    for k in [-1,1]:
        talon(BRASS,(0,-71),(14*k,-89),4.8,-k*4)
    crystal(SILVER,(0,-73),(0,-126),8+abs(F.c)*3.,.28)
    crystal(GLACIER,(0,-76),(0,-112),4.,.42)
    roundel(BRASS,GLACIER,(0,-72),6.,8.)


def nimbus(F):
    for radius,w,color in [(54,6,OBSIDIAN[1]),(54,4,AURUM[4]),(55,1,AURUM[6]),
                            (49,3,OBSIDIAN[1]),(49,1,AURUM[5]),(43,1,HEART[4])]:
        for j in range(4):arc(color,(0,0),radius,radius,j*pi*.5+.057,(j+1)*pi*.5-.057,w)
    for i in range(24):
        a=i*pi/12
        p=lambda r:(r*cos(a),r*sin(a))
        if i%3==0:
            crystal(AURUM,p(44.),p(78.),6.3,.33)
            diamond(HEART,p(54.),3,5)
        else:
            line(AURUM[3],p(50.),p(63.),w=3)
            line(AURUM[7],p(52.),p(60.))
            dot(HEART[6],p(67),1.2)


def aegis(F):
    # A shallow bowl of smoked glass in a silver frame. Project both lips,
    # including the recessed back and the leather stirrup on the arm side.
    def p(a,h=0,g=1.):
        x,z=cos(a),sin(a)
        fluke=1.+.139*abs(z)**7+.073*abs(x)**9
        return F(h+z*2*g,35*x*g*fluke,37*z*g*fluke)

    def lip(depth=0,r=1.):
        return [p(i*pi/20,depth,r) for i in range(40)]

    side=1 if F.s>-.015 else -1
    inner=lip(-side*4.)
    outer=lip(side*4.)
    poly(COLD[1],*inner,edge=INK,l=2)
    for j in sorted(range(40),key=lambda j:F.c*cos((j+.5)*pi/20.)):
        k=(j+1)%40
        sun=sin((j+.5)*pi/20.)
        mat=BRASS if (j+1)%5<2 else STEEL
        poly(mat[3+round(1.7*sun)],inner[j],inner[k],outer[k],outer[j])
        line(INK,inner[j],inner[k])
        if j%5==0:line(mat[6],outer[j],inner[j])
    poly(COLD[2],*outer,edge=INK,l=2)
    cone=F(12.*side)
    field=lip(side*5.,.85)
    for j in range(40):
        k=(j+1)%40
        sun=sin((j+.5)*pi/20.)
        light=round(1.3*sun+.34*cos(F.angle+j*pi/20))
        edge=STEEL if j%10 not in [0,9] else BRASS
        poly(edge[4+light],outer[j],outer[k],field[k],field[j])
        poly((GLACIER if side>0 else COLD)[2+int(side>0)+light//2],
             field[j],field[k],cone)
    line(INK,*field,field[0],w=2)
    line(INK,*outer,outer[0])
    crescent=lip(side*5.,.95)
    line(SILVER[7],*crescent[2:17])
    if side<0:
        ring=lip(-6.,.63)
        line(LEATHER[3],*ring,ring[0],w=3)
        for k in (-1,1):
            a=F(-7.,k*13.,22.)
            b=F(-7.,k*13.,-18.)
            trunk(LEATHER,(*a,4),(*F(-14.,k*12.,0.),4),(*b,4),hard=True)
            for q in (a,b):
                dot(BRASS[2],q,2)
                dot(BRASS[6],off(q,0,-1))
        return
    # The Order's four-pointed lodestar is visible intact until it
    # shatters. Draw its facets in angular order for the steep views.
    for j in range(8):
        a=j*pi/4
        line(GLACIER[1],cone,p(a,6.,.81),w=3)
        line(GLACIER[5],cone,p(a,6.,.8))
    traced=lip(6.5,.67)
    line(COLD[1],*traced,traced[0],w=3)
    line(STEEL[5],*traced,traced[0])
    for j in range(4):
        a=j*pi/2
        tip=p(a,7.,.94)
        q=p(a,8.,.67)
        for k in (-1,1):
            shoulder=p(a+k*.38,10.,.57)
            base=p(a+k*.74,14.,.28)
            poly((BRASS if k==1 else SILVER)[4+j%2],tip,shoulder,base,cone,edge=COLD[1])
            line(SILVER[6 if k==1 else 4],tip,shoulder,base)
            poly(GLACIER[4 if k==1 else 6],cone,q,p(a+k*.57,13.,.32))
        dot(BRASS[6],p(a+pi/4,7.,.94),1.6)
        dot(CHALK,p(a,7.,.98))
        q=p(a+pi/4,8.,.61)
        diamond(BRASS,q,1.+2.*abs(F.s),4.)
        dot(SILVER[7],off(q,0,-1.))
        for d in (-1,1):
            line(COLD[1],p(a,9.,.79),p(a+d*.27,13.,.37),p(a+d*.6,14.,.29))
            line(GLACIER[7 if d<0 else 4],p(a,9.,.64),p(a+d*.21,14.,.37))
            line(STEEL[2],p(a+d*.25,6.,.94),p(a+d*.25,6.,.86))
    boss=F(15.)
    roundel(BRASS,INDIGO,boss,4.2+6.6*abs(F.s),12.)
    diamond(GLACIER,F(17.),2+4.*abs(F.s),10.)
    line(CHALK,F(17.,0,8),F(18.,0,2))
    dot(CHALK,F(17.,-2,4),1.4)



def regent(c):
    for high in (True,False):
        prefix='regal_' if high else 'guard_'
        for name,fn in {
            'chest':breastplate,'helm':helm,'cape':mantle,'leg':splint,'cuff':cuff,
            'pauldron':pauldrons,'hand':glove,'foot':greave,'tabard':lappet
        }.items():c.slot(prefix+name,lambda f:fn(f,high),1 if name=='tabard' else 16)
    c.slot('sword',sword)
    c.slot('spear',spear)
    c.slot('aegis',aegis)
    c.slot('crown',coronet)
    c.slot('halo',nimbus,1)
