"""Three miniature windows for the blessings.
Native game pixels, short ramps for rock & fabric and a soft wash
beneath. All motion is added by the gallery using the same anchors.
"""
from pathlib import Path
from math import sin, cos, pi, tau
from random import Random

import numpy as np
from PIL import Image, ImageDraw

ART=Path(__file__).resolve().parents[1]/'art'
W,H=336,194
Y,X=np.mgrid[:H,:W].astype('f')
WHITE='#fffdd8'
PALE='#ffda91'
BLUE='#9eecfc'


def ramp(txt):
    return ['#'+x for x in txt.split()]


def field(seed,w,h):
    rng=np.random.default_rng(seed)
    v=rng.standard_normal([h,w]).astype('f')
    return np.asarray(Image.fromarray(v).resize((W,H),Image.Resampling.BICUBIC))


def blend(ink,p):
    return np.stack([np.interp(p,np.linspace(0,1,len(ink)),a) for a in zip(*[bytes.fromhex(c[1:]) for c in ink])],axis=-1)


def paint(rgb):
    return Image.fromarray(rgb.clip(.0,255.).astype('uint8'),'RGB')


def glaze(im,x,y,r,c,a):
    rgb=np.asarray(im).astype('f')
    if type(r) in (float,int):r=(r,r)
    q=np.exp(-(((X-x)/r[0])**2+((Y-y)/r[1])**2))
    t=np.array(tuple(bytes.fromhex(c[1:])),'f')
    return paint(rgb+(255.-rgb)*t[None,None,:]*(q*a/255.)[...,None])


def star(d,x,y,size,c):
    d.line((x-size*.8,y,x+size*.8,y),c)
    d.line((x,y-size,x,y+size),c)
    d.point((x,y),WHITE)


def heavens(i):
    palettes=[ramp("23152b 512137 ac3a3b ec6732 ffab47 ffe7a5"),
              ramp("060828 171640 1e3566 006994 43bed1 cbffed"),
              ramp("0c0a23 1e1641 482363 873f96 eb737c ffad82")]
    p=palettes[i]
    n=field(i+123,7,17)+.46*field(561+i,33,49)+.23*field(51+i,135,81)
    center=[(168,76),(172,54),(205,62)][i]
    x,y=center
    r=np.hypot(X-x,Y-y)
    u=Y/137.+.09-.29*((X-W/2)/(W/2))**2
    if i==0:
        u-=.15*np.floor(np.maximum(n-.12,.0)*3.)/3
        u+=.08*np.abs(np.sin((Y+5*field(171,9,17))*.25))*np.clip(.19+n,.0,1.)
        angle=np.arctan2(Y-y,X-x)
        u+=(.07*np.cos(31*angle)**12+.037*np.cos(18*angle)**8)*np.exp(-r/132)
    if i==1:
        u=.085+.81*Y/110.-.46*((X-x)/160.)**2+.081*n
    if i==2:
        n2=field(831,22,44)+.42*n+.25*field(732,87,198)
        u+=.29*np.exp(-((X+1.6*Y-218)/53.)**2)*(.73+.4*n2)
        u+=.034*n
    im=paint(blend(p,np.round(u*57.)/57.))
    rng=Random(471+i)
    if i!=0:
        d=ImageDraw.Draw(im)
        for k in range(510 if i==2 else 162):
            x0,y0=rng.randrange(W),rng.randrange(95)
            c=rng.choice(p[2:]+[WHITE,BLUE])
            if rng.randrange(17)==0:star(d,x0,y0,2,c)
            else:d.point((x0,y0),c)
    if i<2:
        im=glaze(im,x,y,73,[PALE,BLUE][i],.79)
        im=glaze(im,x,y,38,WHITE,.53)
        q=np.asarray(im).copy()
        if i==0:
            pen=[(r<27,WHITE),(abs(r-34.)<.56,PALE),(abs(r-39.)<.54,WHITE)]
            for mask,c in pen:q[mask]=list(bytes.fromhex(c[1:]))
        else:
            bright=(r<29.)&(np.hypot(X-x-11,Y-y+9)>27.)
            q[bright]=[226,255,255]
            q[(abs(r-34.)<.45)&(Y>y-10)]=[144,231,236]
        im=Image.fromarray(q)
    return im


def ridge(d,rng,base,amp,flank,c1,c2,c3):
    previous=base
    phases=[rng.random()*tau for _ in range(4)]
    for x in range(W):
        t=abs(x-168)/168.
        u=sum(sin(x*f+p)*q for f,p,q in zip([.051,.119,.279,.747],phases,[.62,.29,.12,.068]))
        y=int(base-amp*u-flank*t*t+rng.uniform(-1.1,1.1))
        d.line((x,y,x,H),c1)
        if (previous>y)==(x>168):
            d.line((x,y,x,y+rng.randint(1,6)),c2)
            if x%3:d.point((x,y),c3)
        previous=y


def spire(d,r,x,y,w,h,top,p,sun,lantern,flag=False):
    slope=1 if x<168 else -1
    def q(a,b):
        return (round(x+a*slope),round(y-h+b))
    def path(k,*v):d.line([q(*e) for e in v],p[k])
    def face(k,*v):d.polygon([q(*e) for e in v],p[k])
    face(0,(-w,0),(w,0),(w,h),(-w,h))
    face(1,(1,0),(w,0),(w,h),(1,h))
    face(0,(-w-2,0),(-w+1,-4),(0,-top),(w-1,-4),(w+2,0))
    face(1,(0,-top),(w-1,-4),(w+2,0),(-1,0))
    path(2,(0,-top),(w-1,-5),(w+2,0))
    for k,color in [(-w+1,2),(-1,0),(w-1,2),(w,3)]:
        path(color,(k,0),(k,h-1))
    path(2,(0,-top-7),(0,-top))
    if w>=5:
        for i in [3,h*.5+3,h*.76+3]:
            for dx in range(-w+3,w-1,4):
                stop=r.uniform(2,7)
                d.line([q(dx,i),q(dx,i+stop)],lantern)
                if i<5:d.point(q(dx,i+1),WHITE)
        for z in [0,h*.5,h*.76,h-2]:
            path(0,(-w-2,z),(w+2,z))
            path(2,(-w-1,z-1),(w+1,z-1))
    d.line([q(w,1),q(w,h//3)],sun)
    if flag:
        dest=top+7
        face(2,(0,-dest),(-12,-dest-1),(-28,-dest+3),(-17,-dest+2),(-19,-dest+7),(-10,-dest+3),(0,-dest+5))
        path(3,(0,-dest),(-12,-dest-1),(-27,-dest+3))
        d.line([q(0,-top-11),q(0,-top-2)],sun)


def sunset():
    im=heavens(0)
    d=ImageDraw.Draw(im)
    r=Random(5613)
    p=ramp("ba4c3a d76539 eb9a4e ffc171")
    ridge(d,r,117,15,37,*p[:3])
    for i in range(27):
        x=r.randrange(W)
        h=r.randint(3,14)
        spire(d,r,x,121,r.randint(2,4),h,h,p,PALE,PALE)
    p=ramp("74273a 973538 c34d34 fc9b58")
    ridge(d,r,130,7,54,*p[:3])
    for x,y in [(60,99),(79,112),(233,119),(271,107),(282,99)]:
        spire(d,r,x,y,r.randint(3,7),r.randrange(7,21),r.randint(9,24),p,PALE,PALE)
    # Valley of glass, tiered walls and buttresses in silhouette.
    for y in range(110,H):
        x1=int(160-(y-110)*.53+sin(y*.42)*3+r.uniform(-4,4))
        x2=int(175+(y-110)*.45+cos(y*.32)*2+r.uniform(-3,4))
        d.line((x1,y,x2,y),r.choice([p[1],p[2],p[2],p[3]]))
        d.point((x1,y),p[0])
        if y%2==0:d.line((164+3.*sin(y*.7),y,172+r.randrange(6),y),PALE)
    for j in range(59):
        y=r.randrange(106,175)
        x=166+r.randint(-(y-103)//4,(y-103)//4)
        d.line((x,y,x+r.randint(1,10),y),r.choice([p[1],p[3],PALE]))
    ridge(d,r,155,8,45,"#491e30","#76263a","#a94039")
    p=ramp("221428 431937 8c3132 dc5636")
    for x,y,w,h,n in [(41,138,10,57,38),(91,135,7,39,24),(221,143,6,25,24),(294,137,14,54,46)]:
        spire(d,r,x,y,w,h,n,p,PALE,PALE,w>8)
    for way in [-1,1]:
        end=168+way*55
        d.polygon([(end,132),(end+way*125,106),(end+way*126,H),(end+way*3,H)],p[0])
        for k in range(8):
            x=end+way*15*k
            y=135-4*k
            d.line((x,y,x+way*14,y-4),p[3])
            d.line((x,y+2,x+way*14,y-2),p[1],2)
            for w in range(9):
                d.line((x+way*(w+3),y+9+abs(4-w),x+way*(w+3),y+18),p[2 if w<2 else 1])
            spire(d,r,x,y+4,3,7,8,p,PALE,PALE)
        x=168+way*107
        spire(d,r,x,182,14,75,43,p,PALE,"#ffab40",True)
    # Bronze vents in a furnace hall and the openings in a flying bridge.
    for sign in (-1,1):
        for k in range(7):
            x=168+sign*(64+k*9)
            y=152-k*4
            if (sign<0 and 41<x<76) or (sign>0 and 262<x<311):continue
            d.line((x-2,y,x+1,y),p[2])
            d.line((x,y-1,x,y+9),p[1],3)
            d.line((x+1,y+1,x+1,y+7),p[3])
    p=ramp("160f23 321628 7d2939 c35837")
    ridge(d,r,178,9,31,*p[:3])
    for side in (-1,1):
        c=168+side*101
        for j in range(8):
            x=c+r.randint(-34,34)
            y=r.randint(141,181)
            d.polygon([(x-7,y),(x,y-7),(x+6,y),(x+6,y+5),(x-7,y+5)],p[0])
            d.line((x,y-7,x-side*7,y),p[3])
            if j%3:d.line((x-side*2,y,x-side*2,y+2),PALE)
        x=168+side*144
        d.line((x,54,x,201),p[0],14)
        d.line((x-side*7,52,x-side*7,194),p[3])
        d.line((x,61,x-side*4,68,x-side*4,149,x+side*5,120,x+side*5,67,x,61),p[1],3)
        d.polygon([(x,53),(x-7,71),(x,149),(x+7,71)],p[2])
        for z in range(4):d.line((x-3,72+z,x,64+z,x+3,72+z),[p[3],PALE,p[2],p[1]][z])
        star(d,x,81,5,PALE)
    for x,y in [(121,71),(143,83),(198,55),(212,74),(220,52)]:
        d.line((x-4,y-2,x,y,x+4,y-3),p[1])
    im=glaze(im,168,75,(66,82),"#ff892c",.62)
    return glaze(im,168,77,32,"#ffce5f",.52)



def boughs(d,r,way,p):
    def put(x,y):return (x if way==1 else W-1-x, y)
    def drape(x,y,thick,length):
        v=sin(.721*x)*4.
        for j in range(thick*2+1):
            t=j-thick
            f=x+t+round(v)
            n=round(length*(1.-abs(t)/(thick*2+1))*r.uniform(.52,1.3))
            a=y+r.randrange(6)-9
            d.line([put(f,a),put(f,a+n)],p[r.randrange(2)])
            for dy in range(n):
                b=f+round(1.7*sin(dy*.27+.7*j+x))
                k=r.randrange(1,3) if t>=0 else r.randrange(2)
                if r.random()<.14:k=min(4,k+1)
                if r.random()<.034:k=4
                d.line([put(b,a+dy),put(b+1,a+dy)],p[k])
    def limb(x,y,u,v,radius,n):
        roots=[(x,y)]
        for j in range(1,14):
            s=j/13.
            roots.append((x+(u-x)*s+cos(.27*j)*5,y+(v-y)*s-sin(.26*j)*radius*.81+r.randint(-1,1)))
        for j in range(1,len(roots)):
            weight=round(radius*(1.-j/17.))
            q,q1=roots[j-1],roots[j]
            d.line([put(*q),put(*q1)],p[0],max(1,weight*2))
            if weight>1:
                d.line([put(q[0]+weight*.48,q[1]),put(q1[0]+weight*.48,q1[1])],p[1],max(1,weight//2))
                d.line([put(q[0]+weight*.68,q[1]),put(q1[0]+weight*.68,q1[1])],p[2])
        for t in range(n):
            sx,sy=r.choice(roots[4:])
            drape(round(sx)+r.randrange(-12,13),round(sy),r.randint(2,7),r.randrange(15,57))
    for src,end,w,n in [
        ((-25,153),(18,94),21,0),((15,95),(41,13),13,0),
        ((34,57),(93,40),4,7),((12,103),(55,68),6,4),
        ((25,43),(119,3),13,9),((-8,17),(68,11),19,11)]:
        ex,ey=end
        limb(*src,ex+r.randrange(-9,9),ey+r.randrange(-7,8),w,n)
    for i in range(-4,120,7):
        drape(i,r.randrange(2,18),r.randrange(4,10),r.randint(19,47))


def moonwell():
    im=heavens(1)
    d=ImageDraw.Draw(im)
    r=Random(513)
    ridge(d,r,132,14,43,"#1a6285","#227f93","#41afba")
    p=ramp("13385e 0b5470 438591 7acbac")
    ridge(d,r,142,8,66,*p[:3])
    for way in [-1,1]:
        ox=168+way*74
        for n in range(3):
            spire(d,r,ox+way*n*11,126,3,23+r.randrange(20),26-n*6,p,BLUE,BLUE)
    p=ramp("122042 1b4162 336484 7ba4bc b4f3fa")
    for way in [-1,1]:
        def q(x,y):return 168+way*x,y
        base=139
        for k in range(48,170):
            y=int(105.+5*sin(k*.13)+2.4*sin(k*.6)+r.randrange(-3,4))
            d.line([q(k,y),q(k,base)],p[0])
            d.point(q(k,y+2),p[3])
        # Mist breaks around old stone arches behind the cascade.
        for j in range(2):
            x=55+j*31
            for y in [114,117]:
                d.line([q(x,y),q(x+29,y)],p[2])
            for i in range(25):
                h=round(120+((i-12)/4)**2)
                d.line([q(x+2+i,h),q(x+2+i,base)],p[1])
                d.point(q(x+2+i,h),p[3])
            spire(d,r,168+way*x,132,4,36,21,p,BLUE,"#99feff")
            for x1 in range(8):
                dy=6.+3.*sin(x1*.79+j)
                x2=x+7+x1
                top=112+round(dy*.47)
                shade="#53d3ec" if x1 in [1,5] else p[r.randint(1,3)]
                d.line([q(x2,top),q(x2+1,base)],shade)
                d.point(q(x2,top),WHITE)
    d.rectangle((0,140,W,H),p[1])
    for j in range(476):
        x=r.randrange(40,297);y=r.randrange(138,H)
        c=r.choice([p[1],p[2],p[3],"#35a5ba"])
        if abs(x-155)<r.randrange(6,42):c=r.choice([BLUE,WHITE,p[4],p[2]])
        d.line((x,y,x+r.randint(1,19),y),c)
    for k in (-1,1):
        # Water from the cistern descends inside and below the arch.
        x=168+k*68
        for n in range(-6,7):
            a=120+r.randrange(4)+abs(n)//2
            c=r.choice([BLUE,p[2],p[3],p[4]])
            d.line((x+n,a,x+n*.85,140),c)
            d.line((x+n*.85,140,x+n*1.27,141),p[2])
        for j in range(27):
            x1,y1=x+r.randrange(-11,12),r.randrange(135,145)
            d.line((x1,y1,x1+r.randrange(4),y1),r.choice([BLUE,p[3],WHITE]))
    for x in [68,113,216,265]:im=glaze(im,x,136,(35,10),"#5bd9ff",.71)
    im=glaze(im,168,101,(63,105),"#58c8cf",.47)
    d=ImageDraw.Draw(im)
    # A distant moonlit return below the vanishing point.
    for j in range(3):
        x=163+j*8
        h=6+j%2*4
        d.line((x,138,x,138-h),"#6dcad2",3)
        d.line((x,138-h,x,134-h),BLUE)
        d.point((x,134-h),WHITE)
    p=ramp("050c28 101c3a 14334b 276161 288a88")
    ridge(d,r,242,14,157,*p[:3])
    for way in [1,-1]:boughs(d,r,way,p)
    for way in [1,-1]:
        for n in range(63):
            x=r.randrange(99)
            y=r.randrange(143,216)-int((1.-x/99.)*24)
            x=x if way>0 else W-1-x
            r0=r.randrange(5,14)
            d.ellipse((x-r0,y-3,x+r0,y+3),p[0],p[1])
            d.arc((x-r0,y-4,x+r0,y+3),210,327,p[3])
            if n%4:continue
            for k in range(6):
                a=k*tau/6
                d.line((x,y,x+7*cos(a),y-6+3*sin(a)),r.choice([p[3],p[4],"#3bb3af"]),2)
            d.line((x-1,y-4,x+2,y-5),WHITE)
    for x,y in [(86,154),(64,119),(264,151),(242,107),(53,131),(201,103)]:
        star(d,x,y,2,BLUE)
    for x in (93,263):
        im=glaze(im,x,151,35,"#39c99e",.38)
    return im


def comet():
    im=heavens(2)
    d=ImageDraw.Draw(im)
    r=Random(4125)
    for j in range(17):
        x,y=r.randint(0,W),r.randint(24,118)
        n=r.randint(6,41)
        if abs(x-163)<23:continue
        d.line((x,y,x+n,y-round(n*.74)),"#9f6baf")
        d.point((x,y),WHITE)
    # A comet crossing the valley. The long tail has a colder rim
    # towards the zenith, and breaks into incandescent islands of dust.
    for j in range(190):
        y=r.gauss(0,5.8)
        x=147+r.randint(0,127)
        t=83.-(x-147)*.749+y*(.26+(x-147)*.013)
        if t<0:continue
        c=r.choice(["#5a359a","#ffbdcc","#eb70fa","#aedaff","#ef83ca"])
        d.line((x,t,x-4,t+3),c)
    for l,w,c in [(124,12,"#e877eb"),(103,8,"#ffb298"),(97,5,"#ffdf95"),(77,2,WHITE)]:
        d.polygon([(143,86),(154,78-w//2),(147+l,83-int(l*.749)),(154,78+w//2)],c)
    star(d,146,84,12,PALE)
    im=glaze(im,146,84,38,"#ff9bdf",.65)
    im=glaze(im,145,86,13,WHITE,.76)
    d=ImageDraw.Draw(im)
    p=ramp("582766 793268 944c74 d66e98")
    ridge(d,r,128,18,21,*p[:3])
    p=ramp("361e54 462a6d 653284 a46ba5")
    ridge(d,r,159,27,64,*p[:3])
    def crag(x,y,w,h,near=False):
        col=ramp("120c28 1d1036 351447 5a2253 994269 c27896") if near else ramp("2b1547 412058 563373 6b3976 8a518c ab6a9c")
        for t in range(-w,w+1):
            u=t/w
            start=round(y+abs(u)*w*.15+1.6*sin(.27*t)+1.2*sin(.72*t)+r.random()*2.)
            hang=(1.-abs(u))**.61
            stop=start+round(h*hang*(.77+.22*sin(t*.4)+.09*sin(t*1.8)))
            dx=int(3*hang)
            d.line((x+t,start,x+t+dx,stop),col[1 if sin(t*1.94)+sin(t*.72)>.4 else 0])
            d.line((x+t,start,x+t,start+int(4*hang+r.random()*4)),r.choice(col[1:4]))
            d.point((x+t,start),col[4])
            if r.random()<.14:
                d.point((x+t,start-1),col[5])
                d.line((x+t,stop,x+t,stop+r.randint(1,8)),col[0])
        for i in range(w//3+1):
            t=r.randint(-w,w)
            c=x+t
            h1=y+int((1.-abs(t/w))**.45*h)+r.randint(2,14)
            d.line((c,h1,c+1,h1+r.randint(1,4)),col[1])
    for j in range(16):
        x=r.randrange(W)
        y=r.randrange(64,142)
        if abs(x-145)<43:continue
        radius=r.randrange(3,14)
        crag(x,y,radius,2*radius)
        if radius>7:spire(d,r,x,y,3,8,9,p,"#c480af","#c288ce")
    # Observatory perched on a broken viaduct, with concentric brass rings.
    p=ramp("170e31 271349 553464 a25897")
    for x,w,y,z in [(284,89,103,7),(27,64,126,3)]:
        crag(x,y,w,round(w*1.13),True)
        r0=round(w*.299)
        d.ellipse((x-r0,y-31-r0,x+r0,y-31+r0),p[1],PALE)
        d.ellipse((x-r0+3,y-31-r0+3,x+r0-3,y-31+r0-3),p[0],p[3])
        for i in range(19):
            u=tau*i/19
            d.line((x+r0*cos(u),y-31+r0*sin(u),x+(r0-3)*cos(u),y-31+(r0-3)*sin(u)),p[2])
        d.ellipse((x-10,y-31-r0,x+10,y-31+r0),None,p[2])
        d.ellipse((x-r0,y-37,x+r0,y-25),None,p[2])
        d.line((x-r0,y-21,x+r0,y-41),PALE,2)
        d.line((x-r0-6,y-19,x+r0+7,y-42),WHITE)
        star(d,x,y-31,7,PALE)
        for k in [-1,1]:
            spire(d,r,x+k*(r0+7),y+9,z,22,26,p,PALE,"#ff9974")
            spire(d,r,x+k*(r0+23),y+12,4,15,12,p,PALE,"#ffbb6e")
        for j in range(140):
            v=r.randint(-w+11,w-11)
            x1,y1=x+v,y+r.randint(9,24)
            d.line((x1,y1,x1,y1+4),r.choice([p[1],p[2],p[2],p[3],PALE]))
        for j in range(11):
            i=x+r.randrange(-w//3,w//3)
            j1=r.randint(3,23)
            d.line((i,y+j1,i-2,H),p[0],r.randint(2,6))
    p=ramp("0e0b23 1b0e33 411744")
    ridge(d,r,201,23,48,*p)
    for x,y,w in [(78,132,7),(212,140,11),(164,110,5),(232,88,7),(106,92,3),(114,123,2)]:
        crag(x,y,w,w*2)
    return glaze(im,284,72,17,"#ff9975",.65)


def bake():
    panels=Image.new("RGB",(3*W,H))
    for j,scene in enumerate([sunset,moonwell,comet]):
        im=scene()
        rgb=np.asarray(im).astype('f')
        edge=np.clip((np.abs(X-168.)-130)/38.,0.,1.)
        fade=np.clip((Y-141)/50.,0.,1.)
        shade=(1.-.55*edge**2)*(1.-fade**1.66)
        rgb=(rgb-[14,12,26])*shade[...,None]+[14,12,26]
        panels.paste(paint(rgb),(j*W,0))
    panels.save(ART/'triptych.png',compress_level=8)


if __name__=="__main__":
    bake()
