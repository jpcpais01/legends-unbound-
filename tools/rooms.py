"""Gothic chambers and their keepers. Coordinates are relative to the 960px view."""
from math import sin, cos, tau, sqrt
from random import Random

import numpy as np
from PIL import Image, ImageDraw

INK, DARK, OAK, HONEY = "141320", "33202a", "794133", "c17c43"
GOLD, SUN, WAX = "d39948", "ffdc7f", "fff7d9"
STONE, SLATE, SILVER = "857785", "373449", "d9c6ac"
PAD = 240
WIDTH, HEIGHT = 960+2*PAD, 540
Y, X = np.ogrid[:HEIGHT, -PAD:960+PAD]


def shade(c, n=0):
    return tuple(max(0, min(255, v+n)) for v in (bytes.fromhex(c) if isinstance(c, str) else c))


def pt(x, y):
    return round(x+offset), round(y)


def box(c, x, y, w, h):
    pen.rectangle([pt(x, y), pt(x+w-1, y+h-1)], shade(c))


def fill(c, points, edge=None):
    pen.polygon([pt(*p) for p in points], shade(c), shade(edge) if edge else None)


def stroke(c, points, w=1):
    pen.line([pt(*p) for p in points], shade(c), w)


def oval(c, x, y, r, h=None, edge=None):
    h = r if h is None else h
    pen.ellipse([pt(x-r,y-h), pt(x+r,y+h)], shade(c), shade(edge) if edge else None)


def gem(c, x, y, r, h, edge=None):
    fill(c, [(x-r,y), (x,y-h), (x+r,y), (x,y+h)], edge)


def radial(x, y, r, a):
    return x+r*cos(a), y+r*sin(a)


def sunburst(x, y, r, count):
    for i in range(count):
        a = i*tau/count
        p = radial(x,y,r*(.72 if i%2 else 1),a)
        for side, c in [(-1,SUN),(1,"924632")]:
            fill(c, [(x,y),p,radial(x,y,r*.33,a+side*tau/count*.8)])
    for d, c in [(.37,INK),(.32,SUN),(.27,"883725"),(.23,GOLD),(.16,SUN)]:
        oval(c,x,y,d*r)


def trim(x,y,w,c=OAK):
    for j,k,h in [(0,INK,9),(0,GOLD,1),(1,c,5),(5,shade(c,-25),2),(7,HONEY,1)]:
        box(k,x,y+j,w,h)
    for i in range(x+4,x+w-2,9):
        gem(GOLD,i,y+3,2,2)


def grain(x,y,w,h,c,vertical=False):
    for i in range(w*h//34):
        a,b = rng.randrange(w),rng.randrange(h)
        n = rng.randint(2,12)
        box(shade(c,rng.choice([-22,-16,17,26])), x+a,y+b,
            1 if vertical else min(w-a,n), min(h-b,n) if vertical else 1)


def pier(x,y,stone=False):
    c = STONE if stone else OAK
    box(INK,x-22,-10,45,y+10)
    for j in [-12,0,12]:
        for n,k in [(6,-45),(5,-24),(3,2),(2,30)]:
            box(shade(c,k),x+j-n,0,2*n,y)
        grain(x+j-4,0,8,y,c,True)
    for h in [y-15,y-24,53,60]:
        trim(x-23,h,47,c)
    for y0 in range(90,y-37,48):
        gem(INK,x,y0,10,20)
        gem(GOLD,x,y0,7,17)
        gem(c,x,y0,6,14)
        gem(SUN,x,y0,3,7)


def arch(x,y,r,h):
    return [(x-r,y),(x-r,y-h)]+[(x+i*r/24, y-h-r*1.52*sqrt(1-(.5+abs(i)/48)**2)/.866)
                                 for i in range(-23,24)]+[(x+r,y-h),(x+r,y)]


def lancet(x,y,r,h,stained=False):
    for dr,c in [(15,INK),(13,STONE),(11,SLATE),(8,"ab8a6e"),(6,"5a4653"),(3,INK)]:
        fill(c,arch(x,y,r+dr,h))
    top = y-h-round(r*1.52)
    mask = Image.new("L", im.size)
    ImageDraw.Draw(mask).polygon([pt(*p) for p in arch(x,y,r,h)],255)
    glass = Image.new("RGB", im.size)
    d = ImageDraw.Draw(glass)
    colors = (["4fa7c9","72f7ed","4569af","bec9fa","d96557","ffda90"] if stained
              else ["7cb1b8","badfd7","ffe9aa","fdcc84","fff8cb","fffad6"])
    for j in range((y-top)//9+3):
        for i in range(-r//12-1,r//12+2):
            u,v = x+i*12+6*(j%2),top+j*9
            d.polygon([pt(u-6,v),pt(u,v-9),pt(u+6,v),pt(u,v+9)],
                      shade(rng.choice(colors),-int((v-top)/(y-top)*46)), shade(SLATE))
    im.paste(glass,mask=mask)
    for i in range(0,r,18):
        for sign in (-1,1):
            u = x+i*sign
            v = y-h-round(r*1.52*sqrt(1-(.5+i/r*.5)**2)/.866)
            box(INK,u-2,v,5,y-v)
            box(HONEY,u-1,v+2,1,y-v-2)
    for v in range(y-32,top+30,-32):
        if v < y-h: continue
        box(INK,x-r,v,r*2,3)
        box(GOLD,x-r,v,r*2,1)
    trim(x-r-17,y,r*2+35,STONE)
    if stained and r!=61:
        sunburst(x,y-h+8,r*.8,12)
    lights.append((x,(y+top)//2,r*2.7,(52,67,86) if stained else (77,67,38)))


def rose(x,y):
    for r,c in [(92,INK),(90,SILVER),(88,STONE),(84,SLATE),(81,GOLD),(80,INK),(75,"7b3465")]:
        oval(c,x,y,r)
    for i in range(32):
        a=i*tau/32
        u,v=radial(x,y,85,a)
        oval(INK,u,v,3)
        gem(GOLD,u,v,2,3)
        if i%2: continue
        for d in [0,.5]:
            b=a+d*tau/16
            u,v=radial(x,y,64,b)
            oval(INK,u,v,11)
            oval("54c9fa" if d else GOLD,u,v,8)
            oval("2a4796" if d else "be304b",u,v,6)
            gem("fff3dc",u,v,4,6)
        for k,r,w,c in [(16,73,11,INK),(19,69,9,"68dbff"),(23,66,8,"2243a0"),(26,62,5,"59bcec"),(29,58,3,"c2ffff")]:
            points = [radial(x,y,k,a), radial(x,y,50,a+w/50),
                      radial(x,y,r,a), radial(x,y,50,a-w/50)]
            fill(c,points)
    oval(INK,x,y,32)
    oval("743654",x,y,30)
    sunburst(x,y,30,16)
    lights.append((x,y,168,(52,82,123)))


def pennant(x,kind):
    c=("8d1931","14685d","a54826","253789")[kind]
    stroke(INK,[(x-51,51),(x+51,51)],7)
    stroke(GOLD,[(x-51,50),(x+51,50)],2)
    for i in [-51,51]: gem(GOLD,x+i,51,5,8,INK)
    for u in (x-42,x+42):
        stroke(INK,[(u,-3),(u,57)],4)
        for v in range(-1,53,6): oval(GOLD,u,v,2,4,INK)


def cloth(x, kind):
    c=("8d1931","14685d","a54826","253789")[kind]
    for i in range(-38,39):
        h=152-abs(i)+int(6*cos(i*.16))
        v=round(13*cos(i*.17)+6*sin(i*.36))
        box(shade(c,v),x+i,55,1,h)
        for j in [0,5,11]: box(shade(GOLD,v*2),x+i,54+h-j,1,1)
        if abs(i) in [31,36]: box(shade(GOLD,v*2),x+i,55,1,h-12)
        if (i-1)%15<7: box(shade(c,v),x+i,49,1,9)
    for u in (-26,26):
        for v in range(63,148,15): gem(HONEY,x+u,v,2,4)
    for i in range(4): gem(GOLD,x,71+30*i,4,10)
    gem(SUN,x,118,22,32)
    gem(INK,x,118,20,29)
    sunburst(x,118,18,8)


def walls(kind):
    stone = kind==3
    box("302838",-PAD,0,WIDTH,229)
    for j in range(15):
        u = -PAD-rng.randrange(35)
        while u<960+PAD:
            w = rng.randint(24,46)
            c = shade(("86615a","584458","aea07e","5c5871")[kind],rng.randint(-13,15))
            box(c,u,j*16,w-1,15)
            box(shade(c,21),u,j*16,w-2,1)
            box(shade(c,-25),u,j*16+14,w-1,1)
            grain(u,j*16+2,w-1,11,c)
            u+=w
    # Return walls, built up in sloping courses.
    for sign in [-1,1]:
        def side(a,b):
            return 480+sign*(307+a),219+.79*a-b
        for j in range(29):
            a = 0
            while a<420:
                b = a+rng.randint(24,45)
                h = 18*j
                c = shade(SLATE if stone else "513540",rng.randint(-9,12))
                fill(c,[side(a,h),side(b,h),side(b,h+18),side(a,h+18)],INK)
                stroke(shade(c,29),[side(a,h+1),side(b,h+1)])
                a=b
        for h in [4,16,128,220,236]:
            stroke(INK,[side(0,h),side(440,h)],16)
            stroke(STONE if stone else OAK,[side(0,h),side(440,h)],11)
            stroke(GOLD,[side(0,h+4),side(440,h+4)])
        for k,c in [(17,INK),(14,STONE if stone else OAK),(8,SLATE if stone else DARK),(5,GOLD),(4,DARK)]:
            stroke(c,[(480+sign*(302-i*i/95),120-i) for i in range(150)],k)
        if not stone:
            lancet(480+sign*210,159,38,76)
        else:
            for a in [149,233]:
                lancet(480+sign*a,179,26,118,True)
        pennant(480+sign*387,kind)
        pier(480+sign*304,226,stone)
        pier(480+sign*465,349,stone)
        pier(480+sign*615,464,stone)
        if not stone:
            pier(480+sign*125,222)
    if stone:
        rose(480,74)
    trim(177,207,607,STONE if stone else OAK)
    trim(177,216,607,STONE if stone else OAK)


def floor_point(x,y):
    return 480+x*(y+96)/415,y


def floor(kind):
    box(INK,-PAD,224,WIDTH,316)
    y,j = 224,0
    wood = kind in (0,2)
    while y<540:
        z = y+round((18 if wood else 28)*(y+96)/415)
        width = 151 if wood else 62
        for i in range(-8,8):
            x = width*(i+(j%3)/3) if wood else width*i
            p = [floor_point(u,v) for u,v in [(x,y),(x+width,y),(x+width,z),(x,z)]]
            c = shade(("825041","786275","855739","798298")[kind],rng.randrange(-11,11)
                      -(37 if kind==3 and (i+j)%2 else 0))
            fill(c,p,INK)
            stroke(shade(c,21),[(p[0][0]+2,y+1),(p[1][0]-2,y+1)])
            if wood:
                for side in (-6,6):
                    a,b=floor_point(x+side+width*(side<0),y+5)
                    oval(INK,a,b,1)
            for _ in range(24):
                u,v=floor_point(x+rng.randrange(2,width-4),rng.randint(y+2,z-2))
                stroke(shade(c,rng.choice([-19,-12,18,26])),[(u,v),(u+rng.randint(1,20 if wood else 6),v)])
        y,j=z,j+1
    if kind==2:
        for i in range(1100):
            x,y=rng.randint(50,910),rng.randint(234,530)
            if abs(x-480)>205 or rng.random()<.14:
                stroke(rng.choice([HONEY,"e6bb65","b67a3a"]),[(x,y),(x+rng.randint(-9,9),y+rng.randint(-4,4))])
        return
    rug = ("822638","236159",None,"2b3e78")[kind]
    hi = shade(rug,24)
    w = 151 if kind==3 else 192
    end = 580 if kind==3 else 456
    for d,c in [(0,INK),(2,GOLD),(4,rug),(6,hi),(9,GOLD),(10,DARK),(21,GOLD),(22,INK),(25,hi),(28,rug)]:
        fill(c,[floor_point(a,b) for a,b in [(-w+d,265+d//2),(w-d,265+d//2),(w-d,end-d//2),(-w+d,end-d//2)]])
    for i in range(-w+11,w-9,15):
        for y in (273,end-8):
            gem(GOLD,*floor_point(i,y),5,2)
            gem(INK,*floor_point(i,y),2,1)
    for i in range(-w,w+1,3):
        stroke(SILVER,[floor_point(i,end+1),floor_point(i,end+rng.randrange(4,8))])
    for y in range(283,end-13,12):
        for x in (-w+15,w-15):
            gem(GOLD,*floor_point(x,y),5,6)
            gem(rug,*floor_point(x,y),3,4)
        for x in range(-w+42,w-30,18):
            gem(hi,*floor_point(x,y),6,3)
            gem(rug,*floor_point(x,y),4,2)
    for y in ([333,471] if kind==3 else [358]):
        for n,c in [(118,INK),(116,GOLD),(110,rug),(103,HONEY),(101,DARK),(80,rug),(77,GOLD),(75,rug)]:
            if kind==3: n*=.8
            oval(c,480,y,n,n*.56)
        for i in range(32):
            a=tau*i/32
            r=72 if kind==3 else 91
            gem(GOLD,480+r*cos(a),y+.56*r*sin(a),4,3)
            if i%2: continue
            r *= .75
            for sign,c in [(1,HONEY),(-1,GOLD)]:
                fill(c,[(480,y),(480+r*cos(a),y+.56*r*sin(a)),
                        (480+.34*r*cos(a+.35*sign),y+.19*r*sin(a+.35*sign))])
        oval(INK,480,y,21,11)
        oval(GOLD,480,y,18,9)
        gem(rug,480,y,15,7)


def candle(x,y,h):
    oval(INK,x,y,8,2)
    oval(GOLD,x,y-1,6,2)
    box("dba568",x-3,y-h,7,h)
    box(WAX,x-2,y-h,4,h)
    box(SUN,x+2,y-h,2,h//2)
    stroke(INK,[(x,y-h),(x,y-h-5)])
    lights.append((x,y-h,65,(85,46,3)))


def bottle(x,y,r):
    c = rng.choice(["377f73","4197ac","a2344f","ce8c40","7770bb"])
    oval(INK,x,y,r+3,2)
    box(INK,x-3,y-r*3,7,r*2)
    box(c,x-2,y-r*3,5,r*2)
    oval(shade(c,-40),x,y-r,r,r+1,INK)
    oval(c,x-1,y-r-1,r-2,r-2)
    box(SILVER,x-r+2,y-r-2,1,4)
    box(SUN,x-2,y-r*3+1,1,r)
    box(HONEY,x-3,y-r*3-3,7,4)
    box(GOLD,x-4,y-r*3,9,2)
    if r>6: gem(SUN,x,y-r+2,3,3)


def books(x,y,w):
    i=x
    while i<x+w-6:
        h=rng.randint(17,30)
        t=rng.randint(4,9)
        c=rng.choice(["3b5f5e","874436","742339","475078","9c6e4a"])
        box(INK,i,y-h,t+1,h)
        box(c,i+1,y-h+1,t-1,h-1)
        box(shade(c,33),i+1,y-h+1,1,h-1)
        for j in (3,6,h-4): box(GOLD,i+1,y-h+j,t-1,1)
        i+=t


def shelf(x,y,w,h):
    box(INK,x-6,y-h,w+12,h)
    for i in range(x,x+w,10):
        box(DARK,i,y-h,9,h)
        grain(i,y-h,9,h,DARK,True)
    for i in range(y-14,y-h+28,-45):
        if rng.randrange(3)==0:
            books(x,i,w)
        else:
            for j in range(x+10,x+w-5,19): bottle(j,i-1,rng.randint(5,9))
        trim(x-3,i,w+6)
    for j in (x-7,x+w):
        box(OAK,j,y-h,7,h)
        box(HONEY,j,y-h,2,h)
    trim(x-12,y-h,w+24)
    trim(x-10,y-7,w+20)


def table(x,y,w,h=58):
    # Cast a transparent contact shadow across tile joints.
    shadow=ImageDraw.Draw(im,"RGBA")
    shadow.ellipse([pt(x-w//2-11,y-22),pt(x+w//2+11,y+12)],(12,9,25,132))
    for u in (x-w//2+15,x+w//2-15):
        box(INK,u-9,y-h,19,h)
        for j,k,c in [(7,0,DARK),(6,0,OAK),(2,-3,HONEY)]:
            box(c,u-j+k,y-h,j*2,h)
        for v in (y-13,y-h+19): trim(u-10,v,20)
    a,b=x-w//2,x+w//2
    fill("aa6440",[(a+16,y-h-30),(b-16,y-h-30),(b,y-h),(a,y-h)],INK)
    for j in range(1,30):
        d=j//2
        stroke(shade("aa6440",-46 if j%7==0 else rng.randint(-7,16)),[(a+d+1,y-h-j),(b-d-1,y-h-j)])
    box(DARK,a+4,y-h+1,w-8,20)
    for i in range(a+14,b-10,15):
        gem(HONEY,i,y-h+12,7,6)
        gem(DARK,i,y-h+12,4,4)
        gem(GOLD,i,y-h+12,2,2)
    trim(a,y-h,w)
    box(HONEY,a+4,y-h+19,w-8,1)


def cask(x,y,r):
    oval(INK,x,y,r+7,r//3)
    for j in range(-r,r):
        a=j/r
        b=int(sqrt(1-a*a)*r*.24)
        c=shade(OAK,int((1-abs(a+.32))*81)-42)
        box(c if j%7 else DARK,x+j,y-2*r-b,1,2*r+2*b)
    for k in (3,10,2*r-10,2*r-4):
        for j,c in enumerate((INK,SLATE,SLATE,SILVER)):
            stroke(c,[(x+i,y-k+j+sqrt(1-(i/r)**2)*r*.24) for i in range(-r,r+1)])
    oval(OAK,x,y-2*r,r,r*.24,INK)
    oval(HONEY,x,y-2*r,r-3,r*.24-1,DARK)


def grain_sack(x,y,r):
    oval(INK,x,y,r+5,r*.26)
    oval("926045",x,y-r,r,r+3,INK)
    for i in range(-r+1,r):
        b=r*sqrt(1-(i/r)**2)
        c=shade("e5c27e",int(-58*abs(i/r+.45))-rng.randrange(16))
        box(c,x+i,y-r-round(b),1,round(b*2))
    oval("ac743e",x,y-r*1.72,r*.89,r*.36,INK)
    for _ in range(144):
        a=rng.random()*tau
        b=sqrt(rng.random())*r*.81
        oval(rng.choice([GOLD,SUN,"ffe3b4",HONEY]),x+cos(a)*b,y-r*1.83+sin(a)*b*.44,1)
    for j in (-3,0,2):
        stroke("a74e2e",[(x+i,y-r+j+3*sin(i/9)) for i in range(-r+1,r)])


def hearth():
    for i in range(-1,15):
        for j in range(5):
            x=376+j*47-(i%2)*23
            x0,x1=max(383,x),min(577,x+46)
            box(shade(STONE,rng.randint(-23,17)),x0,16*i,x1-x0,15)
            box(SILVER,x0,16*i,x1-x0,1)
    for r,c in [(72,SLATE),(67,SILVER),(64,"62535a"),(58,INK),(47,"100e18")]:
        fill(c,arch(480,224,r,37))
    for j in range(4):
        trim(366+j*3,245-j*6,229-j*6,STONE)
    for u in (384,575):
        for i in range(7):
            box(STONE,u-18,112+i*16,36,15)
            box(SILVER,u-18,112+i*16,10,15)
            box(SLATE,u+9,112+i*16,9,15)
            grain(u-8,112+i*16,16,15,STONE)
        trim(u-23,210,47,STONE)
    for i in range(3): trim(360+i*4,95+i*7,241-i*8,STONE)
    for u in (397,557):
        candle(u,94,23)
        candle(u+10,92,14)
    oval(INK,480,45,43)
    oval(DARK,480,45,40,None,GOLD)
    sunburst(480,45,38,16)
    oval("53111b",480,213,50,12)
    for _ in range(65):
        u=rng.randrange(438,522)
        gem(rng.choice(["e3340a","f34c0c","ff7e11"]),u,217,3,rng.randint(1,5))
    for j in range(4):
        u=rng.randint(433,470)
        stroke(INK,[(u,218+j),(u+42,209+j*4)],6)
        stroke(HONEY,[(u,216+j),(u+42,207+j*4)])
    lights.extend([(480,193,118,(117,57,0)),(480,264,156,(75,31,0))])


def wheel(x,y,r):
    for i in range(40):
        a=tau*i/40
        fill("905432",[radial(x,y,b,a+t) for t,b in [(-.041,r-2),(-.048,r+10),
                (.048,r+10),(.041,r-2)]],INK)
    for i in range(10):
        p=[(x,y),radial(x,y,r-4,tau*i/10)]
        for w,c in [(21,INK),(17,OAK),(14,HONEY),(11,OAK)]:
            stroke(c,p,w)
    for w,c in [(21,INK),(19,HONEY),(17,DARK),(12,OAK),(8,"a25c32")]:
        stroke(c,[radial(x,y,r-7,tau*i/256) for i in range(257)],w)
    for i in range(40):
        a=tau*i/40
        u,v=radial(x,y,r-7,a)
        oval(DARK,u,v,3)
        oval(SUN,u-1,v-1,1)
    for k,c in [(29,INK),(26,HONEY),(24,DARK),(21,OAK),(17,SLATE),(14,SILVER),(13,SLATE),(7,INK)]:
        oval(c,x,y,k)
    sunburst(x,y,10,8)


def greenery(x,y,wheat=False):
    for _ in range(39):
        a=rng.randint(-27,27)
        h=rng.randint(33,75)
        stroke("829145" if not wheat else GOLD,[(x,y),(x+a,y-h)])
        for j in range(5):
            u,v=x+a-j*a/h*3,y-h+j*3
            k=rng.choice([GOLD,SUN,"efae42"]) if wheat else rng.choice(["57965d","619b48","aab946","3e674a"])
            d=(-1 if j%2 else 1)*(4 if wheat else 10)
            fill(k,[(u,v),(u+d,v-5),(u+d*.75,v-1),(u,v+2)])
    oval(OAK,x,y,18,14,INK)
    oval(HONEY,x-4,y,12,12)
    trim(x-16,y-13,32)


def chapel():
    for i in range(4):
        trim(291+11*i,250-i*8,379-i*22,STONE)
    table(480,225,172,46)
    for x in (423,537):
        for j in range(-1,2):
            candle(x+10*j,171-abs(j)*3,31-abs(j)*10)
    box("73253c",451,163,58,66)
    for i in (0,3,51,54): box(GOLD,452+i,163,1,66)
    sunburst(480,198,20,12)
    for sign in (-1,1):
        for j in range(3):
            y=268+j*66
            x=480+sign*(286+j*55)
            table(x,y,129+j*33,41)
            for u in (x-49-j*16,x+49+j*16):
                box(OAK,u-6,y-78,13,71)
                trim(u-10,y-64,21)
                gem(HONEY,u,y-82,8,15,INK)
                gem(SUN,u,y-84,3,7)
            if j==0: candle(x,214,21)


def furniture(kind):
    if kind==3:
        chapel()
        return
    if kind==0:
        hearth()
        table(173,303,165)
        greenery(142,213)
        for i in range(15):
            x,y=rng.randint(172,202),rng.randint(220,233)
            oval("a92529",x,y,6,6,DARK)
            oval("f97a37",x-2,y-2,3)
            box("8baf48",x,y-8,3,2)
        candle(227,228,27)
        shelf(723,296,133,173)
        greenery(773,110)
        cask(858,307,27)
        cask(807,338,24)
        cask(94,333,28)
    elif kind==1:
        lancet(480,167,61,72,True)
        for x in (208,610):
            shelf(x,230,141,198)
            candle(x+75,31,15)
        table(480,251,242)
        books(391,185,59)
        for x in [516,538,560]: bottle(x,179,rng.randint(6,10))
        candle(475,180,28)
        shelf(112,307,108,197)
        greenery(168,98)
        table(787,314,182)
        for i in range(4): bottle(779+i*24,244,rng.randint(8,11))
        candle(738,246,41)
        candle(750,246,24)
        cask(99,352,32)
        books(79,288,42)
    else:
        for x in (322,638):
            cask(x,235,33)
            greenery(x,154,True)
        for x in (226,271,689,734):
            grain_sack(x,255,24)
        table(480,251,170,41)
        grain_sack(480,205,20)
        candle(425,196,26)
        candle(535,196,26)
        for sign in (-1,1):
            x=480+sign*315
            cask(x,314,34)
            greenery(x,232,True)
            grain_sack(x-sign*40,331,25)
            grain_sack(x+sign*23,345,27)
            cask(x+sign*73,360,29)
    for x in (-62,1022):
        shelf(x-68,405,136,250)
        cask(x-36,464,38)
        cask(x+32,491,34)
        candle(x+32,422,24)


def lighting(kind):
    # Warm direct light and cool indirect light. Compress the atmospheric
    # falloff into the palette once, leaving only moving highlights live.
    field=np.asarray(im).astype(float)
    ambient=.55+.47*np.exp(-((X-480)/327)**2-((Y-308)/170)**2)
    field*=ambient[:,:,None]
    field+=np.array([3,5,14])
    glow=np.zeros_like(field)
    for u,v,r,c in lights:
        amount=np.exp(-((Y-v)**2+(X-u)**2)/(r*r))
        glow+=amount[:,:,None]*np.array(c)
    field+=93*(1-np.exp(-glow/130))*(field/128+.48)
    for u in ([242,669] if kind!=3 else [215,335,492,685]):
        light=(76,64,33) if kind!=3 else (28,55,85)
        for j in range(6):
            a=u+rng.randint(-40,40)
            delta=X-a-(Y-68)*.59
            strength=np.exp(-(delta/rng.randint(7,25))**2-((Y-215)/170)**2)
            field+=strength[:,:,None]*np.array(light)*.165
        pool=np.exp(-((X-u-152)/146)**2-((Y-317)/54)**2)
        field+=pool[:,:,None]*np.array(light)*.53
    noise=np.random.default_rng(kind).normal(0,1.35,(HEIGHT,WIDTH,1))
    fade_x=np.clip((720-abs(X-480))/311,0,1)**1.5
    fade_y=np.clip((565-Y)/164,0,1)
    result=(field+noise)*fade_x[:,:,None]*fade_y[:,:,None]+[4,5,12]
    return Image.fromarray(np.uint8(result.clip(0,255))).quantize(224)


def interior(kind):
    global im,pen,rng,offset,lights
    rng=Random(311+kind)
    lights=[]
    offset=PAD
    im=Image.new("RGB",(WIDTH,HEIGHT))
    pen=ImageDraw.Draw(im)
    floor(kind)
    walls(kind)
    # Keep a matching foreground cutout so turning spokes pass behind
    # the counter and hanging cloth can never cover the nearer shelves.
    wall = im
    im = Image.new("RGBA",wall.size)
    pen = ImageDraw.Draw(im)
    furniture(kind)
    front = im.getchannel("A")
    wall.paste(im,mask=front)
    im = wall
    lit = lighting(kind)
    lit.save(f"art/rooms{kind}.png", optimize=True)
    mask = lit.convert("RGBA")
    mask.putalpha(front)
    for i,x in enumerate((93,867)):
        at = PAD+x
        motion.paste(mask.crop((at-52,48,at+52,220)),(i*108,kind*176))
    if kind==2:
        motion.paste(mask.crop((PAD+361,126,PAD+599,222)),(226,240))


def moving_parts():
    global im,pen,offset
    def canvas(w,h,origin=0):
        global im,pen,offset
        offset=origin
        im=Image.new("RGBA",(w,h))
        pen=ImageDraw.Draw(im)
    canvas(232,232)
    wheel(116,116,103)
    motion.paste(im,(226,0))
    for k in range(4):
        canvas(84,216)
        cloth(42,k)
        motion.paste(im.crop((0,48,84,216)),(470+88*k,0))
    # Pierced brass censer. The hanger is the pivot of all three chains.
    canvas(58,144)
    for dx in (-15,0,15):
        for j in range(20):
            x=29+dx*j/19
            oval(DARK,x,6*j+3,2,4,GOLD)
            box(SUN,x,6*j,1,2)
    for y,r,c in [(107,5,GOLD),(111,9,OAK),(116,14,HONEY),(121,17,INK),
                  (123,16,GOLD),(127,12,DARK),(130,9,HONEY),(134,5,DARK)]:
        oval(c,29,y,r,5,INK)
    for dx in (-9,-4,1,6,11): gem(SUN,29+dx,116,1,3)
    gem(GOLD,29,137,3,5,DARK)
    motion.paste(im,(475,189))
    # The shopkeeper's armillary has a moving dial and two separate hoops.
    canvas(112,112)
    sunburst(56,56,46,12)
    motion.paste(im,(552,194))
    canvas(116,116)
    for r,c in [(54,INK),(53,GOLD),(52,SUN),(51,HONEY),(50,DARK)]:
        pen.ellipse((58-r,58-r,58+r,58+r),outline=shade(c))
    for n in range(12):
        x,y=radial(58,58,52,tau*n/12)
        gem(SUN,x,y,2,3,DARK)
    motion.paste(im,(674,194))
    # A seamless hearth cycle. Color layers share the same fluctuating
    # roots, with tongues peeling off as they rise into the chimney.
    for frame in range(40):
        canvas(108,84)
        t=tau*frame/40
        for layer,c in enumerate(("b42714","ee4512","ff8a17","ffcb43","fff6b0")):
            for j in range(23):
                x=10+j*4
                wave=sin(t*3+j*.75)+.48*cos(t*5-j*1.7)
                power=(1-abs(x-54)/64)
                h=(47+16*wave)*power*(1-.16*layer)
                for k in range(max(1,round(h))):
                    v=k/max(h,1)
                    u=x+(4*sin(4*t+v*6+j*.61)+2*sin(t*7-v*4))*v
                    r=round((5-layer*.6)*(1-v)**.8)
                    box(c,u-r,80-k,1+2*r,1)
        for j in range(25):
            age=(j*.618+frame/40*(2+j%3))%1
            u=54+sin(j*3.1)*34+sin(7*age+j)*5
            v=78-67*age
            gem(("ff9542","ffdf71")[j%2],u,v,1,2)
        motion.paste(im,(224+112*(frame%6),348+88*(frame//6)))
    motion.save("art/room_motion.png",optimize=True)


def head(look,x,y,hair,skin,cloth,blink):
    shade_skin=shade(skin,-62)
    lit=shade(skin,38)
    hood=look in (3,4)
    if hood:
        fill(cloth,[(x-12,y+7),(x-7,y),(x+3,y-3),(x+11,y+2),(x+15,y+14),
                    (x+12,y+19),(x+18,y+28),(x+5,y+32),(x-7,y+24)],INK)
    if look in (0,2):
        oval(hair,x+10,y+7,6,7,INK)
        stroke(shade(hair,57),[(x+6,y+3),(x+10,y+1),(x+14,y+3)])
        stroke(GOLD,[(x+7,y+2),(x+10,y+6),(x+11,y+13)])
    oval(hair,x,y+10,9,10,INK)
    fill(skin,[(x-9,y+8),(x-6,y+5),(x+1,y+7),(x+3,y+11),(x+5,y+12),
               (x+3,y+16),(x-3,y+20),(x-7,y+20),(x-8,y+16),(x-11,y+15),(x-9,y+12)],DARK)
    fill(shade_skin,[(x-1,y+9),(x+4,y+12),(x+1,y+17),(x-4,y+19),(x-1,y+14)])
    box(lit,x-9,y+13,2,2)
    box(lit,x-6,y+13,3,1)
    box(lit,x-8,y+8,4,1)
    stroke(shade_skin,[(x-8,y+10),(x-5,y+9),(x-3,y+10)])
    box(INK,x-8,y+11,4,1)
    if not blink:
        box(INK,x-7,y+12,1,1)
        box(WAX,x-6,y+12,1,1)
    stroke("9c423e",[(x-8,y+17),(x-5,y+17)])
    oval(skin,x+2,y+13,1,2)
    if look in (1,3,5):
        fill(hair,[(x-9,y+15),(x-6,y+18),(x-1,y+16),(x,y+11),(x+1,y+18),
                   (x-4,y+22),(x-7,y+(26 if look==3 else 23)),(x-10,y+20)],DARK)
        stroke(shade(hair,39),[(x-8,y+18),(x-7,y+22)])
        stroke(DARK,[(x-7,y+17),(x-5,y+17)])
    else:
        gem(SUN,x+2,y+16,1,2)
    if hood:
        fill(cloth,[(x-13,y+9),(x-9,y),(x,y-3),(x+8,y),(x+4,y+4),
                    (x+11,y+24),(x+8,y+29),(x-3,y+6)],INK)
        stroke(SUN,[(x-12,y+8),(x-4,y+5),(x+2,y+9),(x+8,y+26)])
        stroke(shade(cloth,49),[(x-10,y+4),(x,y-2),(x+6,y)])
        stroke(shade(cloth,-35),[(x+6,y+5),(x+13,y+14),(x+11,y+18)],2)
    else:
        fill(hair,[(x-10,y+8),(x-8,y+3),(x+1,y),(x+6,y+3),(x+6,y+6),
                   (x+2,y+12),(x-3,y+6),(x-7,y+8)],DARK)
        for j in range(3):
            stroke(shade(hair,47-j*6),[(x-9+j,y+6),(x-5+j*3,y+2),(x+3+j,y+3+j)])
        if look in (1,2,5):
            c={1:"8b324a",2:"ece3cc",5:"445683"}[look]
            fill(c,[(x-10,y+6),(x-9,y),(x-5,y-2),(x+6,y-2),(x+12,y+3),
                    (x+9,y+9),(x,y+5)],INK)
            stroke(shade(c,41),[(x-8,y+3),(x-6,y),(x+4,y-1)])
            stroke(GOLD,[(x-10,y+5),(x,y+4),(x+9,y+8)],2)
            gem(SUN,x+4,y+6,2,3)


# Columns correspond to the IDs in room_art.gd. First six double as
# fallback costumes for callers that know only the trade of the visitor.
# Look, cloth, hair, complexion and prop.
COSTUMES = [
    (0,"9a253b","7c3220","e59969","apple"),   # Della
    (1,"613778","48292d","bb704b","book"),    # Bryn
    (2,"4e719a","5c3422","d68a5b","wheat"),   # Willa
    (3,"354f84","b9a79a","de9462","book"),    # Finn
    (4,"286c54","32222a","b96947","sprig"),   # Sorrel
    (5,"284671","958e8c","d48454","lamp"),    # Noll
    (0,"225694","593732","e1a571","thread"),  # Bea
    (5,"766231","883820","e29b5f","apple"),   # Orin
    (2,"942f4a","61372e","b6724f","loaf"),    # Nell
    (2,"296864","af622d","eead71","wheat"),   # Pippa
    (4,"414d8e","9f4b24","ec9e6d","thread"),  # Linn
    (0,"43694e","b9aca0","ba684a","thread"),  # Fen
    (3,"7a4835","523532","ad5c40","sprig"),   # Ivo
    (4,"536b32","7b3b22","ec986b","sprig"),   # Ada
    (1,"36636c","b66a34","ed9268","book"),    # Moss
    (1,"914530","583834","da885b","wheat"),   # Per
    (4,"9b4931","70382a","d78462","wheat"),   # Hester
    (2,"734385","b26c35","efa778","wheat"),   # Lark
    (5,"3b676a","4d3332","b66545","candle"),  # Tomas
    (4,"903456","41282a","e3a06d","sprig"),   # Rosa
    (1,"404f7f","bab0ac","b56841","lamp"),    # Clem
    (0,"285561","382b30","e79669","lamp"),    # Opal
    (3,"7a2c38","783b23","e49252","book"),    # Sol
    (4,"593378","71372a","ba6449","sprig"),   # Maris
    (0,"a56629","503a2e","d4855a","candle"),  # Arden
    (3,"554377","c7aaa3","a75938","book"),    # Abel
]


def keeper(costume,part):
    look,cloth,hair,skin,prop=costume
    long=look%2==0 or look==3
    hi,lo=shade(cloth,42),shade(cloth,-35)
    if part>=6:
        head(look,-3,8,hair,skin,cloth,part==7)
        if part>=8:
            y=26 if look in (1,3,5) else 25
            oval("50222b",-10,y,2,part-7)
            box("e68d77",-11,y+1,3,1)
        return
    if part==1:
        for w,c in [(13,INK),(11,lo),(6,cloth)]:
            stroke(c,[(-12,35),(-17,55)],w)
            oval(c,-17,55,w//2)
        return
    if part==2:
        for w,c in [(12,INK),(10,lo),(6,cloth)]:
            stroke(c,[(-17,55),(-29,60)],w)
        oval(skin,-33,60,5,4,DARK)
        stroke(shade(skin,30),[(-40,58),(-36,60),(-32,59)],2)
        stroke(skin,[(-35,58),(-34,55)],2)
        stroke(GOLD,[(-30,56),(-27,64)],2)
        return
    if part==4:
        sleeve="d1b695" if look in (0,2) else cloth
        for n,c in [(15,INK),(13,shade(sleeve,-39)),(10,sleeve),(5,shade(sleeve,26))]:
            stroke(c,[(12,36),(15,53)],n)
            for x,y in [(12,36),(15,53)]: oval(c,x,y,n//2)
        stroke(SUN,[(8,32),(12,30),(15,31)])
        return
    if part==0:
        # Boots, hose and curved lapels.
        for sign in (-1,1):
            x,y=sign*9,128+sign*2
            stroke(INK,[(sign*6,67),(x,101),(x-1,y-6)],14)
            stroke("493444",[(sign*6,67),(x,101),(x-1,y-6)],11)
            box(DARK,x-5,y-26,11,26)
            box(OAK,x-4,y-23,4,21)
            box(HONEY,x-4,y-23,1,19)
            for j in (6,20,23): box(HONEY,x-6,y-j,13,1)
            fill(DARK,[(x-5,y-8),(x-13,y-4),(x-14,y),(x+5,y),(x+4,y-6)],INK)
            stroke(HONEY,[(x-12,y-3),(x-6,y-5)])
            box(OAK,x-11,y-1,15,1)
        hem = 119 if long else 90
        w = 24 if long else 20
        fill(lo,[(-10,54),(11,54),(w,hem-1),(w-9,hem+1),(0,hem-1),(-12,hem+1),(-w,hem-1)],INK)
        for i in range(-w+1,w-1):
            c=shade(cloth,int(21*sin(.72*i)+10*sin(.33*i)-1.04*i))
            stroke(c,[(i*.4,58),(i*.66,78),(i,hem-2+sin(i*.33))])
        for n in (3,6):
            stroke(GOLD,[(i,hem-n+sin(i*.33)) for i in range(-w+2,w)])
        if look in (0,2):
            fill("e3cb9d",[(-10,59),(5,59),(7,105),(-9,109),(-19,107)],DARK)
            fill("b59882",[(-2,63),(6,104),(-1,103)])
            fill(WAX,[(-9,67),(-13,100),(-8,105)])
            stroke(cloth,[(-17,102),(-10,104),(6,101)],2)
        else:
            fill(lo,[(-6,61),(-1,61),(-3,hem+1),(-12,hem+1)],INK)
            stroke(GOLD,[(-6,62),(-11,hem)])
            for j in range(72,hem-3,10): gem(SUN,-6,j,2,3)
        return
    if part==3:
        fill(cloth,[(-13,32),(-5,28),(5,28),(15,33),
                    (10,57),(-11,57),(-16,43)],INK)
        fill(hi,[(-13,33),(-6,32),(-8,54),(-15,42)])
        fill(lo,[(11,35),(10,56),(0,56),(4,42)])
        for i in range(4): gem(GOLD,-6,39+4*i,1,1)
        box(DARK,-12,56,25,6)
        box(HONEY,-12,57,25,1)
        box(GOLD,-9,57,6,4)
        box(DARK,-8,58,4,2)
        oval(OAK,11,66,6,6,INK)
        gem(GOLD,10,65,2,2)
        box(shade(skin,-48),-6,23,9,9)
        fill(lo,[(-16,32),(-8,27),(-5,33),(7,27),
                 (17,35),(8,34),(-5,40)],INK)
        stroke(SUN,[(-13,31),(-5,37),(6,32)])
        gem(GOLD,-5,37,3,4,DARK)
        return
    y=58
    if prop=="book":
        fill("86313b",[(-21,y-20),(-4,y-23),(1,y-2),(-17,y+2)],INK)
        stroke(SUN,[(-19,y-18),(-6,y-21),(-2,y-4),(-16,y)])
        gem(GOLD,-11,y-11,4,7)
    if prop=="sprig":
        for i in range(7):
            stroke("aabc51",[(-8,y+3),(-17+i,y-7),(-22+i*3,y-12-i%3*3)])
            gem(["fad293","dda1fa","a781ee"][i%3],-22+i*3,y-12-i%3*3,2,3)
    if prop=="lamp":
        oval(INK,-13,y-12,5,7)
        box("df7832",-18,y-13,11,11)
        gem(SUN,-13,y-8,4,7)
        gem(WAX,-13,y-8,2,4)
        for u in (-19,-8): box(DARK,u,y-13,2,11)
        trim(-20,y-16,15)
        box(GOLD,-20,y-3,15,2)
    if prop=="candle":
        box("e3cb96",-15,y-16,6,16)
        box(WAX,-14,y-16,3,14)
        gem("f77522",-13,y-20,3,7)
        gem(SUN,-13,y-20,2,4)
    if prop=="thread":
        oval("28346e",-12,y-8,8,7,INK)
        for j in range(4):
            stroke("6fcaf6",[(-19,y-6-j),(-12,y-10-j),(-7,y-10-j)])
        stroke(HONEY,[(-14,y-11),(-18,y-19)])
    if prop=="loaf":
        oval(HONEY,-13,y-8,12,6,DARK)
        for i in range(-19,-8,4): stroke(SUN,[(i,y-11),(i+4,y-8)],2)
    if prop=="apple":
        oval("a91f32",-13,y-8,6,6,INK)
        oval("ff6c45",-16,y-10,2,2)
        stroke("61a34e",[(-13,y-13),(-9,y-17)],3)
    if prop=="wheat":
        for i in range(3):
            stroke(GOLD,[(-10,y),(-16+i*4,y-17)])
            for j in range(4):
                gem(SUN,-16+i*4,y-15-j*2,2,2)
    oval(skin,-10,y-2,6,4,DARK)
    stroke(shade(skin,30),[(-15,y-4),(-10,y-5),(-8,y-7)],2)
    sleeve = "d1b695" if look in (0,2) else cloth
    for n,c in [(15,INK),(13,shade(sleeve,-39)),(10,sleeve),(5,shade(sleeve,26))]:
        stroke(c,[(15,53),(-3,y)],n)
        oval(c,15,53,n//2)
    stroke(DARK,[(-5,y-6),(-2,y+6)],4)
    stroke(GOLD,[(-4,y-6),(-1,y+5)],2)



def keepers():
    global im,pen,offset
    atlas=Image.new("RGBA",(10*88,26*136))
    for slot,costume in enumerate(COSTUMES):
        for part in range(10):
            im=Image.new("RGBA",(88,136))
            pen=ImageDraw.Draw(im)
            offset=44
            keeper(costume,part)
            atlas.paste(im,(part*88,slot*136))
    atlas.save("art/rooms_people.png",optimize=True)


if __name__=="__main__":
    motion=Image.new("RGBA",(896,968))
    for kind in range(4):
        interior(kind)
    moving_parts()
    keepers()
