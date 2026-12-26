"""Ferns, luminous lilies, long-armed wisteria and garden elder.
Draw the whole volume in foliage planes instead of scaling a single leaf.
"""
from math import pi, sin, cos, hypot, tau
from random import Random
import scenery as s
from scenery import curve, morph, line, poly, tube, oval, dot, shift, pt, gem, glow, mix

rng = Random()
U = rng.uniform
R = rng.randint
C = rng.choice
BARK = ['10101e','241a25','352332','483237','674038','86543f','ba8158']
OLD = ['0d0e18','171523','242030','373044','4c3a45','6a504d','8b7060']
FERN = ['101824','122226','1c352e','284735','416039','678041','98ab54','d0c077']
JADE = ['0e141e','142634','183837','1e5348','327163','519986','6bbd93','a1e2b1']
HEATHER = ['15101f','23162f','372141','563159','7c407d','b75795','f390ca','ffc4e5']
ORCHID = ['15112b','241938','332459','443583','784eb0','af73e1','d59aff','ffd2ff']
FLAME = ['221629','3f1b35','633037','a2403d','d9603d','ff8c43','ffc667','fff4a8']
NECTAR = ['171025','3a1c30','692e43','ab4445','df6750','ffa959','ffda79','fff6c1']
TIDE = ['0c1826','0d2533','193650','075373','149caa','49e7de','a7fff5','f5ffe7']
BERRY = ['141124','281625','461b30','722133','972538','c23f4c','fc7a67','fea087']


def begin(w,h,name):
    rng.seed(name)
    s.start(w,h,name)


def frond(x,y,dx,dy,w,pal=FERN,hot=0):
    """Fronds sag towards the tip, with lit upper and shadowed lower pinnae."""
    pts=[(x,y),(x+dx*.17,y+dy*.72-10),(x+dx*.74,y+dy-9),(x+dx,y+dy)]
    n=max(6,round(hypot(dx,dy)/3))
    stem=[curve(pts,i/n) for i in range(n+1)]
    line(stem,pal[0],3)
    for i,base in enumerate(stem[:-1]):
        t=i/n
        a,b=stem[i+1][0]-base[0],stem[i+1][1]-base[1]
        l=hypot(a,b) or 1
        a,b=a/l,b/l
        for sign in (-1,1):
            v=(.26+sin(.39+2.7*t)**1.85)*w*U(.84,1.15)
            tip=(base[0]+(a*.7-b*sign)*v,base[1]+(b*.75+a*sign)*v)
            p0=(base[0]-a*1.6,base[1]-b*1.6)
            shade=max(1,min(5,(4 if a*sign<0 else 3)+hot+int(t)-int(t<.27)))
            poly([p0,stem[i+1],tip],pal[shade],pal[1])
            line([stem[i+1],tip],pal[shade+1])
            if i%3==1:dot(*tip,pal[shade+2])
    line(stem,pal[4+hot])


def leaf(x,y,dx,dy,w,pal,shade):
    l=hypot(dx,dy) or 1
    nx=-w*dy/l
    ny=w*dx/l
    a=(x,y)
    b=(x+dx*.4+nx,y+dy*.4+ny)
    c=(x+dx*.74+nx*.65,y+dy*.74+ny*.65)
    t=(x+dx,y+dy)
    m=(x+dx*.51-nx*.75,y+dy*.51-ny*.75)
    q=(x+dx*.5+nx*.12,y+dy*.5+ny*.12)
    poly([a,b,c,t,m],pal[shade-1],pal[0])
    poly([a,b,c,t,q],pal[shade],None)
    line([a,q,t],pal[shade+1])
    if w>=5:
        line([b,c,t],pal[shade+1])
        line([m,morph(m,t,.73)],pal[shade-2])
        for i in (.26,.47,.66):
            line([morph(a,t,i),morph(c,b,1-i)],pal[shade+1])


def fan(x,y,scale=.65,pal=FERN):
    n=R(5,9)
    for i in range(n):
        t=U(-1.3,1.3)
        m=U(17,44)*scale
        leaf(x+R(-2,2),y,sin(t)*m,-cos(t)*m,m*U(.12,.22),pal,R(2,5))


def lily(x,y,r,pal,lean=0,shine=.32):
    for i in (0,1):
        for j in range(5):
            a=-(j-2)*.62+lean
            dr=r*(1. if i==0 else .7)*U(.88,1.1)
            k=2+i
            stem=(x,y+dr*.21)
            tip=(x+sin(a)*dr,y-cos(a)*dr*(1.3-i*.41))
            t=morph(stem,tip,.6)
            p=(t[0]-cos(a)*dr*.22,t[1]-sin(a)*dr*.23)
            q=(t[0]+cos(a)*dr*.22,t[1]+sin(a)*dr*.23)
            poly([stem,p,tip,q],pal[k],pal[0])
            poly([stem,t,tip,p],pal[k+1],None)
            line([p,tip,q],pal[k+3])
            line([stem,morph(stem,tip,.55)],pal[k+2])
    for i in range(4):
        dx=R(-3,4)*r/11
        dy=U(.3,.84)*r
        line([(x,y),(x+dx,y-dy)],pal[5])
        oval(x+dx,y-dy,.14*r,pal[7])
    if shine:glow(x,y-r*.51,r*1.23,pal[5],shine)


def flowers():
    for name,pal,green in [('foxglove',ORCHID,JADE),('candle',FLAME,BERRY),
                            ('waterlily',TIDE,JADE),('rose',BERRY,FERN)]:
        begin(128,101,name)
        for i in range(12):
            x=R(28,94)
            y=R(80,92)
            oval(x,y,R(5,16),green[1],R(2,6),'10131c')
            fan(x,y,U(.3,.9),green)
        for x,y,size,dx in [(71,86,17,10),(40,82,11,-8),(94,83,9,13),(57,88,11,-3)]:
            h=size*U(2.6,3.54)
            tube([(x,y),(x-dx,y-h*.31),(x+dx,y-h)],(1.9,.8),green)
            for i in range(3):
                leaf(x,y-5*i,(-1)**i*size,-size*U(1,2),size*.23,green,5-i)
            lily(x+dx,y-h,size,pal,dx*.026,.41)
            for j in range(3):
                p=R(-17,11)
                dy=R(9,24)
                gem(x+p,y-h-dy,1,1.9,pal[5],None)
        for i in range(5):
            frond(59+i*3,87+R(-1,4),(-1)**i*U(16,54),U(-16,1),U(3,6),green)
        s.finish(1)
    for name,pal in [('bracken',FERN),('fern',JADE)]:
        begin(124,79,name)
        for i in range(4): fan(56+R(-9,9),72,.66,pal)
        for i in range(7):
            frond(59+R(-6,6),71+R(-6,3),(-1)**i*U(24,52),U(-51,-6),U(4,8),pal,R(-1,1))
        s.finish(1)


def plume(x,y,w,h,pal,shade):
    """Paint one clump in branching islands of 2-8 pixel leaf marks."""
    for i in range(4):
        for j in range(8):
            dx=U(-.66,.66)
            dy=.23*sin(dx*4)+.43-i*.24+U(-.1,.1)
            r=U(.19,.41)
            point=x+dx*w,y+dy*h
            oval(*point,r*w,pal[min(6,max(0,shade+i//2-1))],r*h)
    for j in range(round(w*h*.119)):
        t=U(0,tau)
        r=U(.12,1.)**.62
        dx=r*cos(t)
        dy=r*sin(t)*.77
        x1=x+dx*w
        y1=y+dy*h+sin(dx*4)*h*.18
        q=min(6,max(1,round(shade-.79*dx-dy*1.65+U(-.92,1.14))))
        z=R(3,7)
        slant=R(-3,3)
        poly([(x1-z,y1),(x1-1,y1-2),(x1+z,y1+slant),(x1+2,y1+3),(x1-4,y1+2)],pal[q],None)
        if R(0,2)==0:
            line([(x1-z,y1),(x1-2,y1-2),(x1+1,y1-1)],pal[min(7,q+1)])
            line([(x1+2,y1+3),(x1+5,y1+2)],pal[max(0,q-1)])


def raceme(x,y,length,pal):
    points=[(x+3*cos(i*.1)+i*.04,y+i) for i in range(0,length,3)]
    line(points,pal[1],2)
    for j,(xx,yy) in enumerate(points):
        u=j/len(points)
        w=(1.34-u)*U(2.1,5.2)
        r=R(-1,1)
        p=xx+w*r,yy
        q=min(6,round(2.7+u*1.65+U(-1,1)))
        poly([p,(xx-w,yy+2),(xx+1,yy+4),(xx+w,yy+1)],pal[q],None)
        line([p,(xx-1,yy+3)],pal[min(7,q+1)])
        if j%5==1:dot(xx-1,yy+2,pal[min(7,q+2)])


def lantern(x,y,h):
    line([(x,y),(x,y+h)],'120e20',3)
    line([(x-1,y),(x-1,y+h)],'966b49')
    y+=h
    for i in range(3):
        gem(x,y+3*i,4,3,'b58a57','171121')
    gem(x,y+18,10,16,'8f4936')
    gem(x,y+17,7,12,'ffc575',None)
    gem(x,y+17,4,10,'fff9c4',None)
    for i in (-6,0,6):
        line([(x,y+3),(x+i,y+14),(x+i,y+21),(x,y+32)],'5b2931')
    line([(x-9,y+13),(x+9,y+13)],'a36943',2)
    line([(x-9,y+22),(x+9,y+22)],'a36943',2)
    line([(x,y+29),(x+1,y+43),(x-1,y+48)],'bd4e4b',2)
    glow(x,y+17,32,'ff9c43',.65)


def bower(name,pal,buds,seed,lanterns):
    begin(612,512,name)
    rng.seed(seed)
    limbs=[
        [(248,396),(171,323),(304,281),(149,253),(99,160),(55,187)],
        [(238,389),(311,308),(184,233),(353,253),(351,107),(438,133)],
        [(235,390),(217,314),(292,226),(211,140),(256,91)],
        [(211,291),(166,301),(176,233),(101,232),(66,212)],
        [(201,290),(165,201),(223,164),(117,114),(155,71)],
        [(278,275),(337,244),(411,272),(396,198),(455,177)],
        [(229,223),(304,172),(275,153),(349,94)],
        [(217,176),(271,130),(194,134),(209,63)],
    ]
    if not lanterns:
        # The vault tree has grown around the weight of an old crescent.
        limbs=[
            [(264,401),(190,320),(393,310),(202,225),(153,180),(66,218)],
            [(272,399),(221,289),(363,288),(344,169),(423,148)],
            [(264,399),(213,329),(310,279),(140,167),(257,49)],
            [(247,285),(194,271),(228,189),(92,191),(110,121)],
            [(269,264),(185,257),(235,182),(176,150),(188,66)],
            [(299,264),(352,249),(393,237),(395,172),(455,204)],
            [(250,241),(307,196),(231,155),(348,90)],
            [(218,188),(262,142),(277,163),(297,53)],
        ]
    limbs=[[(x+59,y+66) for x,y in limb] for limb in limbs]
    tips=[]
    for arm in limbs:
        for i in (0,1,2):
            x,y=arm[-1]
            tips.append((x+R(-18,20),y+R(-16,22)))
    # Deep blue underskirt seen behind branches, especially at the edges.
    for x,y in tips:
        plume(x,y+R(9,33),R(24,53),R(19,38),pal,1)
        for i in range(3):
            raceme(x+R(-23,23),y,R(50,91),pal)
    wood=OLD if name=='wisteria' else BARK
    for i,p in enumerate(limbs):
        size=[23,21,24,10,12,10,11,8][i]
        tube(p,(size,1.25),wood)
        for j in range(7):
            ang=U(.53,.86)
            a=curve(p,ang)
            b=curve(p,ang+.084)
            side=(-1)**j
            e=(b[0]+R(14,44)*side,b[1]-R(13,40))
            tube([a,b,(e[0]+R(-11,11),e[1]+R(3,21)),e],(R(2,6),.43),wood)
            if j%2==1:plume(*e,R(14,26),R(9,19),pal,2)
            else:fan(*e,.27,JADE)
        for t in [.0,.08,.28,.53]:
            xx,yy=curve(p,t)
            sprig=12 if i<3 and t<.24 else R(15,35)
            tube([(xx-6,yy+12),(xx-9,yy),(xx+4,yy-9),(xx-2,yy-14)],(2.4,.62),wood)
            if t>.2:
                fan(xx,yy,.46,JADE if lanterns else FERN)
                s.ivy(xx-3,yy-1,sprig)
    for i in range(11):
        j=U(.7,1.3)*(-1)**i
        q = limbs[1][0][0]
        tube([(q+9*j,384),(q+j*10,437),(q+77-j*56,419),(q+99*j,484),(q+115*j,467)],
             (U(7,14),1.1),wood)
    for sign in (-1,1):
        tube([(q+sign*7,464),(q+sign*76,425),(q-sign*103,387),(q+sign*14,358),(q+sign*26,301)],(6,1),wood)
    for x,y in [(q-18,366),(q+20,379),(q-35,400),(q-10,408),(q+26,345)]:
        oval(x,y,7,wood[2],4,'110d17')
        oval(x,y-3,6,wood[4],2)
        line([(x-5,y-3),(x+1,y-4),(x+4,y-3)],wood[6])
        fan(x,y-2,.35,JADE)
        if R(0,1):s.ivy(x-5,y,R(17,45))
    # Drooping branchlets, then lit crown. Keep gaps of sky in the boughs.
    for t,(x,y) in enumerate(sorted(tips,key=lambda q:q[1],reverse=True)):
        for i in range(4):
            qx=max(9,min(602,x+R(-44,44)))
            qy=y+R(-3,26)
            raceme(qx,qy,R(41,104),buds if i<2 else pal)
        plume(x,y,R(31,51),R(23,39),pal,R(2,4))
    for x,y in tips[::2]:
        plume(x+R(-15,15),y-16,R(23,40),R(13,27),buds if R(0,2)<1 else pal,4)
        for i in range(6):
            x1,y1=x+R(-37,31),y+R(-27,5)
            if i%2==1:
                raceme(x1,y1,R(26,68),buds)
            else:
                oval(x1,y1,3,buds[4],2)
                dot(x1-1,y1-1,buds[7])
    if lanterns:
        for x,y,z in [(85,208,75),(163,153,65),(331,148,103),(412,198,70)]:
            lantern(x+59,y+66,z)
    for i in range(22):
        x=R(q-109,q+103)
        y=468-abs(q-x)*.12+R(-4,19)
        fan(x,y,U(.23,.85),JADE if i%2 else FERN)
        if i%4==0:lily(x,y-14,R(7,12),buds)
    s.finish(1.2)


if __name__=="__main__":
    flowers()
    bower("wisteria", ORCHID, HEATHER, 3451, False)
    bower("sanctuary", JADE, NECTAR, 8801, True)
