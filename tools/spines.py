"""Bursts that grow out of the courts, set about a ground pivot at (80,152)."""
import math
from PIL import Image,ImageDraw
import atelier as s
from atelier import (
    off, line, dot, poly, organic, trunk, crystal, talon,
    diamond, roundel, band, INK, BARK, VIOLET, PLUM, SEA, INDIGO,
    GLACIER, STEEL, SILVER, FEATHER, RUBY
)
from regent import AURUM, OBSIDIAN, HEART
from grove import cluster,bud


def roots(f,i):
    # The swell opens into a hook. The quartz at the breaks shares the
    # colour of the corruption spreading across the branches of the bearer.
    for sign in (-1,1):
        a,b,c,d,e=[(x*sign,y) for x,y in [(15,0),(31,-21),(39,-48-i*5),(35,-61),(20,-84)]]
        trunk(BARK,(*a,13),(*b,12),(*c,8),(*d,5),(*e,0),grain=True)
        for k,pos in enumerate((b,c,d)):
            talon(BARK,off(pos,-2*sign,6),off(pos,(24-5*k)*sign,-22),6.,sign*3)
            if k<2:crystal(VIOLET,pos,off(pos,(13+5*k)*sign,-21),4.4)
        cluster(f,b,8)
    x=17*(i-1)
    w=13-9*i
    trunk(BARK,(-5,5,21),(w*.6,-22,19),(-14.,-41,14),(x,-63,12),(w,-82,11),
          (2,-102,8),(x,-126,5),(-15,-143,.4),grain=True)
    for k in range(4):
        y=-30-k*23
        z=(-10,x,w,2)[k]
        d=(-1)**k
        pos=(z,y)
        talon(BARK,pos,off(pos,d*26,-31+k),8.,2.)
        crystal(VIOLET,pos,off(pos,d*13,-32),4.1)
        if k%2==0:
            cluster(f,pos,9,True)
            bud(off(pos,-3,-5),4.)
    for sign in (-1,1):
        trunk(BARK,(0,3,7),(sign*23,-6,9),(sign*43,1,6),(sign*59,-9,2),
              (sign*64,-14,0),grain=True)


def orchid(f,i):
    x=-(i-1)*11
    # Coiled stems brace a lancet of amethyst and three peacock petals.
    for sign in (-1,1):
        q=[(sign*14,0),(sign*29,-20),(sign*44,-48),(sign*51,-53),(sign*47,-74),(sign*34,-84)]
        trunk(PLUM,*[(*p,11.-j*2.15) for j,p in enumerate(q)],hard=True)
        line(VIOLET[5],*q[1:4],w=2)
        talon(PLUM,q[3],off(q[3],16*sign,-24),4.,3.*sign)
        talon(PLUM,q[1],off(q[1],31*sign,-15),7.,4.*sign)
    for n in [-1,1,0]:
        base=(n*12,-8)
        cusp=(n*(28+i*5)+x,-140+abs(n)*36+8*math.sin(n+i))
        rib=band(base,cusp)
        p0,p1,p2,p3=rib(.18,-15),rib(.6,-16),rib(.77,-13),rib(.92,-2)
        p4,p5,p6=rib(.68,15),rib(.35,17),rib(.12,12)
        poly(PLUM[2],base,p0,p1,p2,cusp,p4,p5,p6,edge=INK,l=2)
        poly(VIOLET[4],p0,p1,p2,p3,rib(.31,4))
        line(VIOLET[6],p0,p2,cusp,w=2)
        line(VIOLET[5],cusp,p4,p5)
        for k in range(3):
            a=.21+.19*k
            line(PLUM[1],rib(a,-13),rib(a+.09,2),rib(a+.04,12))
            line(PLUM[5],rib(a,-11),rib(a+.076,2),rib(a+.04,11))
        crystal(VIOLET,base,cusp,7.7)
        roundel(PLUM,GLACIER,rib(.62,-1),8,12)
    organic(PLUM,(2,-21),27,21)
    for n in (-2,-1,0,1,2):
        talon(VIOLET,(n*9,-3),(n*17,-48+n*4),9.,n*1.6)
    bud((0,-15),6.4)


def quill(f,i):
    # Broken teal fletching. Tips point away from the rising wing.
    for j in [-2,2,-1,1,0]:
        a=(10*j,0)
        b=(j*31+8*(i-1),-136+29*abs(j)+7*math.sin(i*3+j))
        rib=band(a,b)
        poly(INDIGO[2],a,rib(.35,-14),rib(.6,-15),b,rib(.76,7),rib(.4,12),edge=INK)
        for sign in [-1,1]:
            for k in range(7):
                t=.05+.112*k
                v=4.+8.76*math.sin(3*t)
                points=[rib(t,0),rib(t+.1,0),rib(t+.23,v*sign*.81),rib(t+.11,sign*v)]
                tone=SEA if sign==1 else FEATHER
                poly(tone[2+k//2],*points,edge=INDIGO[1])
                line(tone[6],points[0],points[2])
        crystal(GLACIER,a,b,4.,.55)
    for n in (-2,-1,0,1,2):
        diamond(SEA,(n*15,-14-3*abs(n)),8,13)
        dot(SILVER[7],(n*15-2,-19-3*abs(n)),1.3)


def decree(f,i):
    for j in [-1,1,0]:
        h=137 if j==0 else 89+11*math.sin(i+j*3)
        a=(11*j,0)
        b=(j*57+(i-1)*10,-h)
        rib=band(a,b)
        # Obsidian lancet edged with burning script.
        poly(OBSIDIAN[2],a,rib(.18,-16),rib(.37,-19),rib(.46,-12),rib(.78,-11),
             b,rib(.78,11),rib(.46,12),rib(.37,19),rib(.18,16),edge=INK,l=2)
        poly(STEEL[3],a,rib(.18,-16),rib(.38,-16),rib(.46,-11),rib(.78,-9),b,rib(.46,-3))
        line(SILVER[5],rib(.31,-14),rib(.45,-10),rib(.78,-10),b)
        line(HEART[4],a,rib(.5,0),b,w=4)
        line(HEART[6],rib(.5,0),b)
        for side in (-1,1):
            talon(AURUM,rib(.22,0),rib(.51,side*21),6.4,6.*side)
            line(HEART[5],rib(.43,9*side),rib(.75,8*side),b)
        roundel(AURUM,HEART,rib(.33,0),7,12)
        for n in range(3):
            diamond(HEART,rib(.54+.089*n,0),3.,5.)
    for k in [-2,-1,0,1,2]:
        if k==0:continue
        crystal(RUBY,(k*8,0),(k*28,-46+abs(k)*9),6.)


def paint(sprites):
    for room,fn in [(0,roots),(1,orchid),(3,quill),(4,decree)]:
        for i in range(3):
            im=Image.new("RGBA",(448,432))
            s.pen=ImageDraw.Draw(im)
            frame=s.Frame(0,seed=790+room*22+i)
            fn(frame,i)
            cx,cy=s.ANCHOR
            x,y,r,b=im.getbbox()
            assert cx-80<=x<r<=cx+80 and cy-152<=y<b<=cy+16,(fn.__name__,i,x,y,r,b)
            sprites["spine%d_%d"%(room,i)]=im.crop((cx-80,cy-152,cx+80,cy+16))
