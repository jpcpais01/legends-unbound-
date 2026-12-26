"""Shoals, fan-tailed koi and the lotus steps of Bellwater.

Fish spines and fins are articulated in the water plane before each
individual sprite is projected onto the tilted surface of the pond.
"""
from pathlib import Path
from math import pi, tau, sin, cos, hypot
from PIL import Image,ImageDraw
from random import Random
from belfry import CHORD, BRONZE, badge
from scenery import col, line, dot, oval, poly, gem, morph, shift, pt, ink, mix
import scenery as s
import botany as b

ART=Path(__file__).resolve().parents[1]/'art'
GOLD=['0b1924','452838','912d2d','ef572e','ffb738','ffe497','fff1c8','fffed4']
PEARL=['10182d','263448','45546f','7094a1','98c3ce','e1efee','fff7ee','fffff8']
RED=['171727','501b34','802f48','e34248','ff7562','ffbe90','ffe8b1','ffffed']
DUSK=['0e1b32','1a294c','2e4a6c','587390','80c0cd','b8e3cc','f2f7cd','ffffff']


def swim(i,turn):
    s.start(80,48,'fry')
    t=turn*tau
    c=[GOLD,PEARL,DUSK,RED][i]
    spots=[PEARL,RED,GOLD,PEARL][i]
    def p(u,v=0):
        wave=sin(t-u*.102)
        sway=(max(0,u+8)/35.)**1.9
        return pt(49-u+(1.-abs(wave))**2*sway*4,24+v+sway*9.05*wave+sin(t-.25)*u*.064)
    # Long divided veil of the caudal fin.
    for sign in (-1,1):
        reach=26+2*sin(t-.74)
        tip=11+4*sin(t)
        A,B,C,D,E=[p(u,v*sign) for u,v in [(11,1),(17,5),(reach,tip),(21,4),(22,-.5)]]
        poly([A,B,C,D,E,p(13)],c[2])
        poly([A,B,p(reach-2,(tip-1)*sign),D,p(18,1*sign)],c[4],None)
        line([A,B,C],c[5])
        line([A,p(19,sign*4),p(23,sign*(tip-3))],c[3])
        line([p(14),D],c[6])
        poly([p(-8,sign*4),p(1,sign*5),p(4,sign*(10+sin(t+.6)*2)),p(1,sign*(13+2*sin(t))),p(-3,sign*12)],c[3])
        line([p(-6,sign*5),p(-4,sign*10),p(0,sign*13)],c[5])
        line([p(-6,sign*5),p(2,sign*10)],c[4])
        poly([p(7,sign*3),p(14,sign*7),p(13,sign*2)],c[3])
    sides=[(-19,1.3),(-17,4.),(-12,6.),(-6,7.3),(0,6.8),(7,4.7),(14,2.),(17,1.)]
    for sign in (-1,1):
        poly([p(u,v*sign) for u,v in sides]+[p(15),p(-12)],c[2],ink)
        poly([p(u,v*.83*sign) for u,v in sides]+[p(14),p(-16)],c[3 if sign>0 else 4],None)
    poly([p(u,v*.45) for u,v in sides]+[p(u,-v*.73) for u,v in sides[::-1]],c[5],None)
    spots_at=[[(-14,-2,2),(-7,1,4),(5,-1,3)],[(-12,0,4),(-4,-3,3),(4,1,2)],
              [(-12,1,3),(-7,-3,2),(4,2,2),(9,-1,2)],[(-14,-1,2),(-5,1,4),(3,-3,2),(12,0,1)]][i]
    for u,v,r in spots_at:
        oval(*p(u,v),r,spots[3],max(1,r-1))
        oval(*p(u-1,v-.6),r*.64,spots[4],r*.56)
        dot(*p(u-1,v-1),spots[5])
    for sign in (-1,1):
        line([p(-16,sign*3),p(-14,sign*5)],ink,2)
        dot(*p(-16,sign*3),c[7])
        line([p(-11,sign*6),p(-8,sign*4),p(-7,sign*3)],c[2])
        dot(*p(-9,sign*4),c[6])
        line([p(-19,sign*1),p(-21,sign*2),p(-20,sign*5)],c[5])
    for u in (-8,-1,5,7,9):line([p(u,-1),p(u+2,-1)],c[6])
    line([p(2,-2),p(7,-3),p(11,-1)],c[4])
    dot(*p(1,-2),c[7])
    return s.im


def nenuphar(i):
    b.begin(80,64,'pad'+str(i))
    pal=b.JADE if i in (0,1,3) else b.FERN
    R=Random(i+404)
    def disc(x,y,w):
        def p(t,r):
            return pt(x+cos(t)*r*w,y+sin(t)*w*.49*r)
        a=R.random()*tau
        path=[p(a,0)]+[p(a+j/44.*(tau-.32),1.) for j in range(45)]
        c=R.randrange(2,5)
        poly([(u,v+2) for u,v in path],pal[1],ink)
        poly(path,pal[c])
        for k in range(7):
            t=a+.79*k
            if k%2==1:poly([p(t,0),p(t,.88),p(t+.45,.76)],shift(pal[c],8),None)
            line([p(t,0),p(t+.06,.84)],pal[c+1])
        for u,v in path[1:]:
            if v<y-3:dot(u,v,pal[c+1])
        oval(x-1,y,1,pal[c+2],1)
        if i in (0,2):dot(x+4,y-2,b.TIDE[6])
    disc(53,31,16)
    disc(22,39,12)
    disc(38,42,18)
    if i in [0,2,3]:
        colr=[b.HEATHER,b.FERN,b.NECTAR,b.TIDE][i]
        x,y=39,36
        for j in range(18):
            r=10 if j<9 else 7
            t=j*tau/9.
            h=R.randrange(8,14) if j>=9 else R.randrange(1,7)
            if sin(t)<0:h+=3
            a=pt(x+cos(t)*r*1.35,y+.5*r*sin(t)-h)
            p=(x+cos(t)*r*.75,y+.5*r*sin(t)-h*.52)
            poly([(x,y),(p[0]+3,p[1]+1),a,(p[0]-3,p[1])],colr[4+j%2],colr[1])
            line([p,a],colr[6])
        oval(x,y-5,3,colr[6],2)
        dot(x+1,y-6,colr[7])
    return s.im


def step(i):
    s.start(172,88,'stone')
    x,y=86,42
    pal=CHORD[i]
    def point(r,t):return pt(x+cos(t)*r,y+sin(t)*r*.48)
    for r,k,slope in [(72,0,5),(71,1,4),(71,2,1),(70,0,0),(68,5,0),(66,2,0),(63,4,0),(61,2,0),(54,3,0),(51,1,0)]:
        oval(x,y+slope,r,BRONZE[k],r*.48)
    for j in range(21):
        a,b=j*tau/21,(j+1)*tau/21
        poly([point(r,t) for r,t in [(61,a),(61,b),(51,b),(51,a)]],pal[2+j%2])
        line([point(59,a),point(59,b)],pal[5])
        if j%3==0:gem(*point(56,(a+b)*.5),4,2,pal[6],None)
    for r,c in [(50,BRONZE[4]),(48,pal[0]),(46,pal[2]),(44,pal[1])]:
        oval(x,y,r,c,r*.48)
    for side in (-1,1):
        for k in (-1,1):
            line([(x+20*side,y+k*12),(x+34*side,y+k*6),(x+32*side,y+k*2)],BRONZE[4])
            gem(x+30*side,y,4,3,pal[5],None)
        gem(x+39*side,y,3,2,BRONZE[5],None)
    badge(i,x,y,18,pal,False)
    return s.im


def save():
    count=20
    atlas=Image.new("RGBA",(count*80,48*4+88))
    for k in range(4):
        for j in range(count):
            img=swim(k,j/count)
            atlas.alpha_composite(img,(j*80,k*48))
        atlas.alpha_composite(nenuphar(k),(k*80,192))
    for i in range(3):
        atlas.alpha_composite(step(i),(320+i*172,192))
        # A separate round seal with a transparent surround. A crop from
        # the inlay would also pick up its foreshortened stone backing.
        s.start(48,48,'score')
        badge(i,24,24,18,CHORD[i])
        for r in (-1,1):
            gem(24+20*r,24,1,2,CHORD[i][6],None)
        atlas.alpha_composite(s.im,(860+48*i,192))
    atlas.save(ART/'carp.png',optimize=True)


if __name__=="__main__":
    save()
