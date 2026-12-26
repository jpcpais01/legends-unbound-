"""Five vows of the lost courts, anchored where the attack meets the paving."""
from math import cos, sin, tau, pi
from atelier import (
    Cabinet, line, dot, arc, poly, trunk, diamond, crystal, roundel, organic,
    off, mid, band, talon, BARK, SEA, LEAF, VIOLET, PLUM, FEATHER, GLACIER,
    BRASS, CHALK, INDIGO, ASH, INK, RUBY
)
from regent import AURUM, OBSIDIAN, HEART
from aerie import feather
from grove import cluster
from rose import tracery


def thorn(f):
    i=f.slot
    bend=(-1)**i
    reach=43+16*sin(i*2.7+.3)
    p=(2*bend,-reach*.23)
    q=(12*bend,-reach*.44)
    r=(10*bend,-reach*.78)
    v=(-5*bend,-reach)
    trunk(BARK,(-7*bend,3,11),(*p,13),(*q,10),(*r,6),(*v,.1),grain=True)
    talon(BARK,off(p,3),off(q,16,-12),4,7)
    talon(BARK,off(p,-3),off(q,-16,-12),4,-7)
    crystal(VIOLET,p,off(q,-11*bend,-13),4.4)
    if i%2==0:
        cluster(f,p,7)
    else:
        crystal(VIOLET,off(p,-8),off(p,-17,-18),5)
        for k in range(3):
            a=off(p,7+k*2,4-k)
            b=off(a,13+k*6,-15+8*k)
            c=band(a,b)
            poly(LEAF[3],a,c(.31,-6),b,c(.56,5),edge=INK)
            line(LEAF[6],a,c(.55,-3),b)
    line(PLUM[5],off(p,-3),off(q,-4),off(r,-3),v)


def loom(f):
    # A stained-glass peacock needle, drawn point-first. The rays
    # trailing its eye can separate it from the ordinary red volleys.
    for side in (-1,1):
        for i in [2,1,0]:
            x=-21-9*i
            h=side*(21-i*4)
            poly(PLUM[2],(-12,0),(x,side*4),(x-22,h),(x-28,h-2*side),
                 (x-18,h-8*side),(-53,0),edge=INK)
            line(VIOLET[4+i],(-12,0),(x+3,side*4),(x-22,h))
            dot(VIOLET[6],(x-22,h),1.25)
    for k in [-1,1]:
        poly(VIOLET[3],(0,0),(-31,-7*k),(-67,0),edge=INK)
        line(VIOLET[5],(-50,0),(-31,-5*k),(0,0),w=2)
    line(CHALK,(0,0),(-41,0))
    roundel(AURUM,HEART,(-36,0),11,10)
    diamond(VIOLET,(-35,0),7,8)
    dot(CHALK,(-34,-3),1.5)


def falcon(f):
    # A memory of the Keeper's hunt. The inner and outer primaries
    # respond to the beat with different phases, as do the tail feathers.
    t=f.slot*tau/12
    c,s=f.c,f.s
    for i in [-2,2,-1,1,0]:
        a=f(-11,3*i,-1.)
        b=f(-66+5*abs(i),9*i*(1.+.21*sin(t)),sin(t+.42)*5-6)
        feather(GLACIER if abs(i)!=1 else FEATHER,a,b,5.6,3*i,True)
    # Overlapping bronze-edged coverts. The four pale stripes converge
    # at the tail root when the rider banks away from the viewer.
    trunk(SEA,(*f(-29,0,0),4),(*f(-16,0,4),11),(*f(0,0,5),16),(*f(11,0,7),10))
    for j in (-1,1):
        for k in range(5):
            p=f(5-k*5,j*8,14.-k*.78)
            q=f(-5-k*5,j*(6.-.4*k),6.)
            feather(FEATHER if k%2 else GLACIER,p,q,4.1,j*2.7,k==1)
    for k in reversed(range(5)):
        diamond(INDIGO if k!=2 else AURUM,f(3-k*6,0,17-k),5,7)
    for side in f.order:
        angle=.28+1.*sin(t)
        joint=f(1,side*34*cos(angle),25.*sin(angle)+7)
        base=f(8,side*9,8)
        fold=.31+.923*sin(t-.76)
        left=side*34*cos(angle)
        outline=[]
        for i in reversed(range(9)):
            x=16-6.2*i
            length=47.-i*1.14
            if i>=6:length-=(i-5)*7
            bend=fold+.064*i*sin(t-.76-i*.29)
            outer=f(x-11-7*cos(t-.69+i*.126),left+side*length*cos(bend),
                    11.+25.*sin(angle)+length*sin(bend))
            inner=mid(base,joint,.96-.08*i)
            feather(FEATHER if i in (0,1,6) else GLACIER,inner,outer,6.+i*.16,3*side,True)
            outline.append(outer)
        trunk(SEA,(*base,9),(*joint,7),(*outline[-1],1))
        line(GLACIER[7],off(base,0,-4),off(joint,0,-4),outline[-1])
        for i in range(8):
            start=mid(joint,base,i*.115)
            tip=mid(start,outline[-1-i],.42+.04*sin(t))
            feather(FEATHER if i<2 else INDIGO,start,tip,4.5,2.*side,i==5)
        for i in range(5):
            start=mid(joint,base,i*.188)
            line(BRASS[5],start,mid(start,outline[-1-i],.185))
        for k in range(5):
            p=mid(joint,base,k/5)
            diamond(GLACIER,p,4,6)
    neck=f(10,0,12.)
    horn=f(28,0,9.)
    def bill():
        poly(BRASS[5],f(12,-5,9.),f(24,0,17.),horn,f(25,1,4.),f(19,5,12.),edge=INK)
        line(CHALK,f(16,0,18),f(25,0,16),horn)
        line(INK,f(19,0,8),f(24,0,9),f(25,0,6))
    if f.s<0:bill()
    organic(INDIGO,neck,12.,11.)
    if f.s>=0:bill()
    for i in (-1,1):
        feather(GLACIER,f(18,i*4,24),f(1,11*i,27),3.7,1.3*i,True)
        feather(FEATHER,f(10,i*5,18),f(-7,10*i,14),4.,3.*i)
    for i in f.sides():
        a=f(17,6*i,16)
        talon(GLACIER,a,f(7,15*i,22),4.,3.*i)
        dot(INDIGO[0],a,3.8,2.8)
        dot(GLACIER[6],a,2.5,1.6)
        dot(CHALK,a,1.,1.)
    diamond(AURUM,f(12,0,22),4,5)


def verdict(f):
    # Mass at the tip, a three-spoked crown and an empty rose in the
    # guard. The hand of the King and the falling blade share a palette.
    n=f.slot
    hot=(HEART,RUBY,AURUM)[n]
    iron=(OBSIDIAN,OBSIDIAN,ASH)[n]
    width=(15,12,10)[n]
    for side in (-1,1):
        x=side*width
        poly(iron[3],(0,0),(x,-41),(x,-92),(.5*x,-102),(x,-119),(0,-117),edge=INK,l=2)
        poly(iron[5 if side<0 else 2],(0,-5),(.72*x,-45),(.72*x,-88),(0,-81))
        poly(hot[3],(0,-12),(.39*x,-48),(.27*x,-93),(0,-82))
        line(hot[6],(0,-3),(x,-41),(x,-92),(.5*x,-102),(x,-119),w=2)
        line(hot[7],(0,-7),(.48*x,-56),(.22*x,-77))
        for y in range(5):
            spread=13.+(y-2.)**2*.56
            k=side*spread
            v=-36-y*11
            poly(iron[2],(x*.49,v-12),(k,v-17),(k*.8,v-1),(x*.38,v+4),edge=INK)
            line(AURUM[6],(k*.87,v-12),(x*.81,v-5),(x*.46,v+2))
        line(AURUM[4],(x*.72,-33),(x*.94,-94),w=2)
        a=(36*side,-125)
        talon(AURUM,(side*4,-108),a,8,7.*side)
        talon(AURUM,(side*5,-113),(25*side,-96),7,-3.*side)
        talon(iron,(side*12,-108),(side*27,-83),5,-3.*side)
        diamond(hot,a,3,5)
        dot(CHALK,off(a,0,-3))
        trunk(iron,(25*side,-100,4),(30*side,-118,5),(21*side,-125,3),(18*side,-135,0))
        line(AURUM[6],(25*side,-105),(28*side,-116),(20*side,-126))
        line(AURUM[4],(14*side,-106),(23*side,-130),(17*side,-144))
        diamond(hot,(17*side,-144),4,7)
        talon(AURUM,(side*8,-90),(side*20,-69),4.,6.*side)
    trunk(iron,(1,-109,6),(0,-142,4),(0,-148,6))
    for j in range(3):
        diamond(hot,(0,-45-14*j),4.,7.)
        line(AURUM[6],(-5,-130-j*4),(4,-129-j*4))
    for r in [16,11,7]:
        arc(AURUM[3],(0,-112),r,r,0,tau,4)
        arc(AURUM[6],(0,-112),r,r,0,tau,1)
    roundel(AURUM,hot,(0,-112),8,12)
    diamond(AURUM,(0,-149),7,13)
    diamond(hot,(0,-149),4,9)


def bramble(f):
    v=f.slot
    k=(-1)**v
    # The joint just beyond half-length twists around the next shoot.
    knots=[(0,0,4),(12,k*4,7),(28,k*(1.-v%3),8),(46,-k*4,6),(62,-k*2,4)]
    trunk(BARK,*knots,grain=True)
    for x,y,_ in knots[1:-1]:
        talon(PLUM,(x,y),(x+8,y+k*12.),3.8,4*k)
        k=-k
    line(PLUM[5],(0,0),(12,k*4),(28,0),(46,-k*4),(62,0))
    line(PLUM[6],(19,k),(23,k),(31,1))
    for j in range(5):
        dot(VIOLET[j+2],(8+j*9,-3+5*sin(v*1.82+j*3)),1)


def fissure(f):
    # A progressively torn piece of paving. As the blade vanishes the
    # cracks seal from outside in, leaving one last incandescent notch.
    from random import Random
    r=Random(9678)
    ember=RUBY if f.slot==0 else PLUM
    dot(INK,(0,0),17,10)
    for j in range(13):
        t=tau*j/13.+r.random()*.24
        c,s=cos(t),sin(t)
        def p(x,y):
            return (x*c-y*s,(x*s+y*c)*.695)
        points=[(0,0)]
        bend=1 if j%2 else -1
        for i in range(4):
            points.append(p((i+1)*r.uniform(11,14),bend*r.uniform(2,7)))
            bend*=-1
        line(INK,*points,w=4)
        line(ember[4],*points[:-1],w=2)
        line(ember[6],*points[:3])
        line(INK,*points[-2:-1],p(42,-bend*16))
        a=p(r.uniform(14,24),6)
        b=p(r.uniform(19,31),12)
        d=p(9,8)
        poly(ASH[2],d,a,b,edge=INK)
        line(ASH[5],a,b)
        line(ember[5],a,d,w=2)
    dot(ember[3],(0,0),12,7)
    line(ember[5],(-12,0),(1,3),(15,0),w=3)
    line(ember[7],(-7,1),(3,2),(11,0))



def main():
    c=Cabinet()
    c.slot('thorn',thorn,6)
    c.slot('needle',loom,1)
    c.slot('sword',verdict,3)
    c.slot('root',bramble,4)
    c.slot('wound',fissure,2)
    for angle in range(16):
        def draw(f):
            f.angle=angle*tau/16
            f.c,f.s=cos(f.angle),sin(f.angle)
            f.near=1 if f.c>0 else -1
            f.order=(-f.near,f.near)
            falcon(f)
        c.slot('kite%d'%angle,draw,12)
    tracery(c)
    c.publish('omens',1616)


if __name__=="__main__":main()
