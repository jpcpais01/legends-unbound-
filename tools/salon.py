"""The last balcony in the Spire, looking out past the morning bridges.

The sun, city, stonework and crocus pots sit on four different planes.
The back of the dance floor and the foreground steps share one vanishing
point. All inlay is drawn through that projection, including the repairs.
"""
from math import hypot, sin, cos, tau, pi, ceil
from random import Random

import numpy as np
from PIL import Image,ImageDraw

from letters import ART, rgb, ramp, noise, glow, disk, point

W,H=1120,576
X,V=W//2,228
SUN=(600,188)
MID=356
IRIS='#171326'
INK='#0f0b20'
SAFFRON='#ec9d48'
BRASS='#9e5332'
LIGHT='#ffd493'
PEARL='#fff7c0'
LILAC='#89709a'
NIGHT='#281736'
HONEY='#d98559'
RUSSET='#67334a'


def blank():
    return Image.new('RGBA',(W,H))


def blend(ink,paper,u):
    return tuple(round(a+(b-a)*u) for a,b in zip(bytes.fromhex(ink[1:]),bytes.fromhex(paper[1:])))


def band(d,pts,paints):
    p=[(round(x),round(y)) for x,y in pts]
    for width,color in paints:d.line(p,color,width,joint='curve')


def jewel(d,x,y,w,h,body,inner=LIGHT,glint=PEARL):
    x,y=round(x),round(y)
    d.polygon([(x-w,y),(x,y-h),(x+w,y),(x,y+h)],body)
    if w>=3:
        d.polygon([(x-w+2,y),(x,y-h+2),(x+w-2,y),(x,y+h-2)],inner)
    if w>5:
        d.polygon([(x-w+2,y),(x,y-h+2),(x,y),(x,y+h-2)],glint)
        d.line((x,y-h+2,x+w-2,y),PEARL)
    d.point((x-1,y-1),glint)


def sky():
    # Keep a bright opening directly behind the couple. The horizon
    # falls away to the sides so light catches only the inner roofs.
    r=Random(76)
    rng=np.random.default_rng(7443)
    y,x=np.mgrid[:342,:W]
    dx=x-SUN[0]
    dy=y-SUN[1]
    theta=np.arctan2(dy,dx)
    rho=np.hypot(dx,dy)
    cloud=noise(rng,W,len(y),21,49)*.63+noise(rng,W,len(y),42,96)*.25
    q=y-18*cloud-np.abs(dx)*.091
    a=ramp(q,[0,66,100,124,145,176,210,238,274,330],
        ['#161331','#32234e','#624069','#974a6a','#d05a61','#fb8b62',
         '#ffb175','#ffcf84','#f48764','#883a67']).astype('f')
    # Wide rose-coloured cloudbanks, each with a lit upper or lower rim.
    for i in range(34):
        height=r.uniform(108,278)
        x0=r.uniform(80,W-30)
        t=(x-x0)/r.uniform(30,143)
        v=(y-height+t*r.uniform(-9.,9.))/r.uniform(2,11)
        delta=(1.-t*t-v*v+cloud*.67)
        factor=np.clip(delta*3.,0.,1.)
        li=np.clip((.19-v)*2.,.0,1.)
        tint=rgb('a54d72')+li[...,None]*rgb('576926')
        a+=(tint-a)*factor[...,None]*.38
    rays=np.maximum(0,np.cos(theta*31.1+sin(.4))*np.cos(theta*17.))**5
    flare=np.exp(-rho*rho/26016.)*.62+.4*np.exp(-rho*rho/4590.)
    a+=flare[...,None]*[96,125,51]+rays[...,None]*flare[...,None]*[29,25,11]
    back=Image.fromarray(np.uint8(a.clip(0,255)))
    d=ImageDraw.Draw(back)
    sx,sy=SUN
    for radius,c in [(36,SAFFRON),(35,PEARL),(34,'#f8ac52'),(33,'#ffec9e'),(31,'#fff2b3'),(27,'#fffcdd')]:
        disk(d,sx,sy,radius,c)
    for k in range(8):
        d.arc((sx-43,sy-43,sx+43,sy+43),45*k+3,45*(k+1)-3,'#ffd582')
        q=k*tau/8
        point(d,round(sx+43*cos(q)),round(sy+43*sin(q)),3 if k%2 else 5,('#f2ac55',PEARL))
    glow(back,sx,sy,78,'#ffc056',.173)
    for j in range(400):
        x=r.randrange(W)
        y=r.randrange(9,201)
        if hypot(x-sx,y-sy)<119 or r.random()<y/317:continue
        color=r.choice(['#fdb189','#ffc58d','#bf96a1'])
        if j%13==2:point(d,x,y,r.choice([2,4,6]),(color,PEARL))
        else:d.point((x,y),color)
    return back.convert('RGBA')


def silhouette(d,x,y,w,h,paint,shade,edge,r):
    roof=r.uniform(.41,.72)
    x,y=round(x),min(round(y),329)
    p=y-round(h*roof)
    w=round(w)
    def path(*pts):return [(x+round(t*w),y+round(u)) for t,u in pts]
    d.rectangle((x-w,y,x+w,335),paint)
    d.polygon(path((-1.37,1),(-.84,-h*.082),(-.3,-h*.327),(0,-h*roof),(.31,-h*.33),(.96,-h*.062),(1.38,1)),paint)
    d.line((x,p-8,x,p+2),paint)
    d.line((x-2,p-4,x+2,p-4),shade)
    d.line(path((.0,-h*roof),(.31,-h*.33),(.96,-h*.062),(1.38,1),(1.,1)),edge)
    d.line((x+1,y+1,x+1,331),shade,max(1,w))
    d.line((x-w-2,y+2,x+w+2,y+2),shade,2)
    if w>6:
        if w>=10:
            for k in (-1,1):
                d.polygon([(x+k*w,y+21),(x+k*(w+6),y+27),(x+k*(w+7),331),(x+k*w,331)],shade)
                d.line((x+k*(w+2),y+15,x+k*(w+2),y+113),edge)
                d.line((x+k*(w-1),y-13,x+k*(w-1),y+54),paint,3)
                d.line((x+k*(w-1),y-17,x+k*(w-1),y-8),shade)
            d.line((x-3,p+13,x+3,p+13),edge)
            disk(d,x,y+34,w//2,paint)
            disk(d,x,y+34,w//2-1,edge)
            disk(d,x,y+34,w//2-2,shade)
            disk(d,x,y+34,2,edge)
            d.line((x,y+34-w//2,x,y+34+w//2),shade)
            d.line((x-w//2,y+34,x+w//2,y+34),shade)
            for k in range(-w+4,w-2,4):d.line((x+k,y+51,x+k,y+75),edge)
        d.line((x-w,y+7,x+w,y+7),edge)
        d.line((x-w-1,y,x+w+1,y),edge)
        for i in [-.67,.0,.67]:
            xx=round(x+w*i)
            d.line((xx, y+13,xx, y+22),edge,2)
            d.point((xx,y+12),LIGHT)
        for i in range(r.randint(1,3)):
            sy=y+31+i*13
            d.line((x-w,sy-4,x+w,sy-4),shade)
            d.line((x-w,sy-3,x+w,sy-3),edge)
            for k in range(x-w+2,x+w,4):
                if r.random()>.53:d.line((k,sy,k,sy+4),edge)
        if r.random()>.73:
            k=r.choice([-1,1])
            d.polygon([(x,p-6),(x+18*k,p-2),(x,p-2)],paint)


def bridge(d,x,y,n,w,h,step,c,lit):
    def p(i,v):return round(x+w*i),round(y+v+step*i)
    d.line((p(0,0),p(n,0)),c,8)
    d.line((p(0,-5),p(n,-5)),lit,1)
    d.line((p(0,-8),p(n,-8)),c,1)
    for i in range(n):
        for j in range(6):d.line((p(i+j/6,-8),p(i+j/6,-4)),c)
        d.polygon([p(i,.0),p(i+1,0)]+[p(i+.5-.43*cos(t*pi/16),h*(1.07-sin(t*pi/16))) for t in range(16,-1,-1)],c)
        d.polygon([p(i-.095,0),p(i+.095,0),p(i+.032,155),p(i-.035,155)],c)
        d.line((p(i,0),p(i,79)),lit)
        d.line((p(i,-6),p(i,-16)),c,2)
        u,v=p(i,-17)
        point(d,u,v,3,(lit,PEARL))


def city():
    r=Random(2320)
    out=blank()
    for j,inks in enumerate([('#c77365','#e0906e','#ffb76a'),
                            ('#994b65','#b15b5e','#f69869'),
                            ('#6a3959','#7b3b58','#f59261'),
                            ('#452744','#58314b','#ba685a')]):
        layer=blank()
        d=ImageDraw.Draw(layer)
        for _ in range([83,53,26,9][j]):
            x=r.randrange(61,W-63)
            rise=sin(x*.024+j*2.)*17.
            y=r.uniform(247,297)+rise+6*j
            w=r.uniform(2,8)+j*1.6
            if abs(x-X)<61 and j>=2:y+=18
            if j==3 and abs(x-X)<265:continue
            silhouette(d,x,y,w,w*r.uniform(2,6),*inks,r)
        if j==1:
            bridge(d,303,217,9,47,38,7.3,inks[0],inks[2])
            bridge(d,516,276,6,44,31,-7.,inks[0],inks[2])
        if j==2:
            bridge(d,281,220,7,40,43,11,inks[0],inks[2])
            bridge(d,603,280,6,51,43,-14.,inks[0],inks[2])
            for x,v,w,h in [(418,215,16,112),(383,234,11,69),(365,264,7,48),(399,227,6,88),
                            (435,248,8,103),(454,243,9,47),(741,206,11,109),(702,252,11,68),
                            (758,228,7,76),(720,232,7,103),(685,232,7,59)]:
                silhouette(d,x,v,w,h,*inks,r)
        if j==3:
            bridge(d,693,262,9,37,42,-8.7,inks[0],inks[2])
            for k in [-1,1]:
                for u,v,w in [(271,201,16),(222,168 if k<0 else 215,23),(293,257,8),(326,191,26)]:
                    silhouette(d,X+k*u,v,w,w*4,*inks,r)
        out.alpha_composite(layer)
    y,x=np.ogrid[:H,:W]
    rim=np.exp(-((x-SUN[0])/159.)**2-((y-SUN[1])/112.)**2)
    distant=np.clip((y-195.)/161.,0,1)
    pix=np.asarray(out).copy()
    wash=np.clip(.59*rim+.58*distant,.0,.86)*(pix[:,:,3]>.0)
    pix[:,:,:3]=np.uint8(pix[:,:,:3]*(1-wash[...,None])+rgb('ffbe75')*wash[...,None])
    return Image.fromarray(pix)


def pave(d,r):
    # A gentle fan of lines with a common rear vanishing point. Each
    # stone has a raised warm edge, a groove and softer evening side.
    colors=[
        ('#261933','#714557','#bc6c58','#633753'),
        ('#302036','#5c3853','#ae5b56','#643852'),
        ('#342032','#7f4450','#d37551','#723952'),
        ('#241530','#603344','#a25b48','#5c3246')]
    def to_screen(x,y):
        return X+round(x*(y-135)/219.),round(y)
    top=280.
    d.rectangle((0,round(top),W,H),INK)
    dx=53
    for j in range(10):
        h=12.*1.26**j
        for k in range(-23,23):
            x=(k+(j%2)*.5)*dx
            corners=[to_screen(x,top),to_screen(x+dx,top),to_screen(x+dx,top+h),to_screen(x,top+h)]
            pal=r.choice(colors)
            d.polygon(corners,pal[1],pal[0])
            d.line([to_screen(x+1,top+1),to_screen(x+dx-1,top+1)],pal[2])
            d.line([to_screen(x+1,top+2),to_screen(x+1,top+h-1)],pal[3])
            d.line([to_screen(x+1,top+h-2),to_screen(x+dx-2,top+h-2)],pal[3])
            for i in range(5):
                tx,ty=r.uniform(x+1,x+dx-7),top+h*r.uniform(.19,.81)
                d.line([to_screen(tx,ty),to_screen(tx+min(5.,r.expovariate(.41)),ty)],pal[3])
        top+=h


def parquet(d):
    # Inlaid midnight-blue compass under the steps of the waltz.
    def p(i,r,k=0,b=0.):
        a=i*tau/32+b
        return (X+round(r*cos(a)),MID+round(r*.299*sin(a)+k))
    def ring(r,c,l=0,k=0):
        rect=(X-r,MID-round(.299*r)+k,X+r,MID+round(.299*r)+k)
        if l:d.ellipse(rect,outline=c,width=l)
        else:d.ellipse(rect,c)
    for k,c in [(5,IRIS),(4,'#432438'),(2,'#75443c'),(1,BRASS),(0,INK)]:ring(192,c,0,k)
    for r,c in [(190,BRASS),(189,SAFFRON),(187,INK),(185,'#46283b')]:ring(r,c)
    for i in range(32):
        col=['#4b273f','#642f3e','#724043','#773c43'][i%4]
        d.polygon([p(i,185),p(i+1,185),p(i+1,160),p(i,160)],col,INK)
        d.line((p(i,184),p(i+1,184)),HONEY)
        a,b=p(i+.5,172)
        ink=['#bf6d46','#ad5940','#d89157','#bd7945'][i%4]
        d.polygon([p(i+.1,172),p(i+.5,180),p(i+.9,172),p(i+.5,164)],ink)
        d.line((p(i+.1,172),p(i+.5,180)),LIGHT)
        if i%2==0:
            jewel(d,a,b,4,3,RUSSET,'#52b9ba')
        else:d.line((p(i+.24,172),p(i+.76,172)),BRASS)
    for r,c in [(161,BRASS),(159,INK),(157,SAFFRON),(154,'#33213f'),
                (143,'#664458'),(142,'#30223e'),(131,'#45283f')]:
        ring(r,c)
    for i in range(32):
        d.line([p(i,0),p(i,142)],'#32192b')
        for side in (-1,1):
            d.line([p(i,151),p(i+side*.37,146)],'#c77559')
        if i%2==0:
            d.line([p(i+.17,134),p(i,136),p(i-.17,134)],SAFFRON)
    for i in range(8):
        pts=[p(t/10-1.6+i*4,61.+62.*cos(t/32*pi-pi/2)) for t in range(33)]
        d.line(pts,'#8e5c4d',2)
        d.line(pts,SAFFRON)
    for i in range(0,32,2):
        peak=144 if i%4==0 else 89
        tip=p(i,peak)
        l=p(i-1,48)
        r=p(i+1,48)
        d.polygon([p(i,23),l,tip,r],'#a55c4a',INK)
        d.polygon([p(i,29),r,tip],'#66354c')
        d.line((l,tip,r),HONEY)
        d.line((p(i,42),tip),'#d99861')
        if i%4==0:
            d.line([p(i-.62,52),p(i,113),p(i+.62,52)],BRASS,2)
            d.line([p(i-.62,52),p(i,112),p(i+.62,52)],LIGHT)
        d.line((p(i,118),p(i,128)),PEARL)
    for r,c in [(56,'#9b5b40'),(50,'#231834'),(46,'#823b48'),(43,'#c47948'),(39,'#543149')]:ring(r,c)
    for i in range(12):d.line((p(i*32/12.,0),p(i*32/12.,36)),LIGHT if i%3==0 else SAFFRON)
    ring(13,'#5d273e')
    ring(8,'#94ceb2')


def boundary(d,r):
    for y,h,shade in [(265,8,IRIS),(271,8,NIGHT),(279,7,'#4e2e41'),(285,6,'#934b46'),(291,3,IRIS)]:
        d.rectangle((0,y,W,y+h-1),shade)
        d.line((0,y,W,y),BRASS)
    d.line((0,285,W,285),LIGHT)
    d.line((0,292,W,292),BRASS)
    # Under the rail lie two bands of leaded quatrefoils.
    for k in range(-25,26):
        cx=X+36*k
        for i in (-1,1):
            dx=cx+i*4
            d.ellipse((dx-4,274,dx+4,282),IRIS,BRASS)
            d.line((cx+i*8,278,cx+i*13,274),RUSSET,2)
            d.line((cx+i*8,278,cx+i*13,274),SAFFRON)
        jewel(d,cx,278,3,5,BRASS,LIGHT)
        if k%4==0:
            for w,y,c,h in [(10,263,IRIS,22),(8,261,BRASS,24),(7,264,NIGHT,19),
                            (11,258,IRIS,5),(12,259,HONEY,1),(8,255,SAFFRON,4)]:
                d.rectangle((cx-w,y,cx+w,y+h),c)
            jewel(d,cx,272,4,7,BRASS,'#85bfbc')
            d.line((cx-8,261,cx+8,261),LIGHT)
        else:
            d.line((cx+14,268,cx+14,286),IRIS,2)
            d.line((cx+16,267,cx+16,286),HONEY)
    for y,color in [(264,IRIS),(265,BRASS),(266,LIGHT),(267,SAFFRON),(268,IRIS),(270,'#7c3d32')]:
        d.line((0,y,W,y),color)


def dais():
    r=Random(519)
    im=blank()
    d=ImageDraw.Draw(im)
    pave(d,r)
    parquet(d)
    boundary(d,r)
    for j in range(465):
        x=r.randrange(30,W-30)
        y=r.randrange(295,484)
        if abs(x-X)<180 and y>300 and y<415 and r.random()<.93:continue
        color=r.choice(['#f49b5c','#d97565','#b74564','#dd583f','#ae454b','#c8734e'])
        dx=r.choice([-1,1])*r.choice([1,1,1,2])
        d.line((x,y+1,x+dx,y+1),RUSSET,2)
        d.line((x,y,x+dx,y-1),color)
        if r.random()<.31:d.point((x,y-1),LIGHT)
    water=np.asarray(im).copy()
    y,x=np.ogrid[:H,:W]
    # The window makes one long reflection, broken by the inlay.
    ang=np.arctan2(y-194,x-SUN[0])
    beam=.35*np.cos(ang*37.)**6+.65
    span=x-SUN[0]+(y-228)*.371
    taper=np.exp(-(span/146.)**2)
    reflect=np.exp(-((span+np.sin(y*.57)*7)/35.)**2)*.62
    grad=np.clip(1.-(y-268.)*.0047,.0,1.)
    lit=np.array(water[:,:,:3],dtype=float)
    lit+=((taper*beam+reflect)*grad)[...,None]*[174,125,48]
    lit*=np.clip(1.-.00285*np.abs(x-X)+.136,.48,1.)[...,None]
    lit*=np.clip(1.-(y-410.)*.009,.31,1.)[...,None]
    lit+=(1.-grad[...,None])*[14,6,20]
    water[:,:,:3]=np.uint8(lit.clip(0,255))*np.uint8(water[:,:,3:]!=0)
    return Image.fromarray(water)


# The warm lip of each carved band faces the dance floor.
EDGE='#c98151'
STEEL='#57425a'
STONE='#34273d'
PORT='#6b253d'
GILT='#bc7650'
VERDIGRIS='#4ccfc9'


def rose(d,x,y,rad):
    for w,c in [(4,INK),(3,GILT),(2,PORT),(0,INK)]:disk(d,x,y,rad+w,c)
    for k in range(10):
        a=k*tau/10.-pi*.5
        def p(t,i):return x+round(rad*t*cos(a+i)),y+round(rad*t*sin(a+i))
        d.polygon([p(.19,0),p(.74,.246),p(.97,.0),p(.74,-.246)],
                  ['#275575','#284474'][k%2],outline='#854c50')
        d.polygon([p(.31,0),p(.72,.124),p(.9,.0),p(.72,-.124)],'#4097a2')
        d.line((p(.85,0),p(.73,-.074)),PEARL)
        d.line((p(.25,0),p(.64,0)),VERDIGRIS)
        d.point(p(.68,.30),SAFFRON)
    disk(d,x,y,rad//3,PORT)
    disk(d,x,y,rad//3-1,SAFFRON)
    disk(d,x,y,rad//4,PEARL)
    point(d,x,y,6,(LIGHT,'#ffffff'))


def shaft(d,x,y,w,z,s):
    # A stone shaft set into an octagonal brass shoe and a leaded
    # capital. The step beneath it is deeper on the gallery side.
    def p(i,v):return round(x+s*i*w),round(y+v)
    def box(a,b,c,e,color,stroke=None):
        d.polygon([p(a,b),p(c,b),p(c,e),p(a,e)],color,stroke)
    def stripe(m,h,c,l=1):d.line((p(-m,h),p(m,h)),c,l)
    def pill(t,v,h):
        for k,r,color in [(.0,1.31,INK),(.14,1.18,BRASS),(.28,1.32,EDGE),
                          (.39,1.27,RUSSET),(.63,1.16,STEEL),(.79,1.13,STONE),(.92,1.26,INK)]:
            stripe(r*t,v+h*k,color,ceil(.19*h))
        d.line((p(-1.23*t,v+round(h*.23)),p(-.36*t,v+round(h*.23))),LIGHT,1)
    box(-1.,z,1.,-5.,INK)
    for u,v,paint in [(-.98,-.84,BRASS),(-.83,-.75,EDGE),(-.74,-.52,STEEL),
                      (-.5,.52,STONE),(.53,.73,RUSSET),(.75,.91,STONE)]:
        box(u,z,v,-15.,paint)
    for pin in (-.68,-.46,.57):
        d.line((p(pin,z),p(pin,-11)),INK,2)
        d.line((p(pin-.07,z),p(pin-.07,-11)),GILT)
    for k in (-1,1):
        a=.33*k
        d.line([p(a*.29,z+12),p(a,z+21),p(a,-27),p(.0,-17)],INK,2)
        d.line([p(a*.29,z+12),p(a,z+21),p(a,-27),p(.0,-17)],GILT)
    jewel(d,*p(0,z*.64),round(w*.3),27,INK,'#226166',VERDIGRIS)
    for k in range(3):jewel(d,*p(0,z*.64+21+k*9),2,3,SAFFRON)
    pill(1.,z-2,13)
    for i in range(-2,3):
        jewel(d,*p(i*.43,z+7),4,10,INK,BRASS,LIGHT)
    pill(1.,-33,14)
    box(-1.13,-20,1.13,-7,STONE,INK)
    for k in range(-3,4):
        jewel(d,*p(k*.31,-14),max(2,round(w*.115)),5,BRASS,SAFFRON)
    pill(1.13,-8,10)
    stripe(1.49,2,INK,3)
    rose(d,*p(0,z+24),round(w*.71))


def arches(im):
    d=ImageDraw.Draw(im)
    for sign in (-1,1):
        def p(x,y):return X+sign*round(x),round(y)
        # Repeated lancets in the side aisles.
        for start,end in [(253,419),(419,585)]:
            center=(start+end)*.5
            edge=[]
            for j in range(81):
                t=(j-40.)/40.
                edge.append(p(center+(end-center)*t,64+111*(1.-max(0.,1-t*t)**.54)+55*abs(t)))
            d.polygon(edge+[p(end,0),p(start,0)],IRIS)
            band(d,edge,[(31,INK),(26,STONE),(16,STEEL),(13,INK),(11,BRASS),(8,STONE),(6,INK),(3,EDGE)])
            for j in [16,25,40,55,64]:jewel(d,*edge[j],3,6,INK,LIGHT)
            x,y=p(end,330)
            shaft(d,x,y,24,-155,sign)
        # Two nested ribs meet at the central keystone, framing the sun.
        def curve(u,e=0):
            return 253.*(1.-(1.-u)**1.39)+e*1.03,76.+59*u+97*u*u*u-e*.66
        outer=[p(*curve(k/118.)) for k in range(119)]
        d.polygon(outer+[p(254,0),p(0,0)],IRIS)
        for k,c,w in [(-7,INK,8),(-7,EDGE,3),(-4,RUSSET,4),(-2,BRASS,2),(.0,INK,4),
                      (5,STEEL,6),(10,INK,3),(13,GILT,1),(24,INK,7),(27,BRASS,3),
                      (32,INK,9),(38,STEEL,8),(41,SAFFRON,1),(49,INK,5),(53,EDGE,1)]:
            d.line([p(*curve(j/113.,k)) for j in range(114)],c,w)
        for j in range(14):
            u=.048+.07*j
            tip=p(*curve(u,19))
            x,y=tip
            d.line([p(*curve(u,.0)),p(*curve(u,11))],INK,3)
            d.line([p(*curve(u-.008,.0)),p(*curve(u-.008,11))],GILT)
            if j%2==0:
                jewel(d,x,y,5,7,BRASS,VERDIGRIS,LIGHT)
            else:
                disk(d,x,y,4,INK)
                disk(d,x,y,2,EDGE)
                d.point((x-1,y-1),PEARL)
        for q in range(7):
            x,y=curve(.24+.09*q,-10)
            def f(a,b):return p(x+a,y+b)
            if q>=3:
                d.polygon([f(-20,-14),f(-7,8),f(16,23),f(5,-9)],INK)
                d.line([f(-20,-14),f(-7,8),f(16,23)],EDGE)
                d.line([f(-17,-13),f(-7,5),f(14,21)],BRASS,2)
                jewel(d,*f(-8,0),3,5,SAFFRON,VERDIGRIS)
        shaft(d,*p(253,329),22,-137,sign)
    rose(d,X,68,31)
    jewel(d,X,108,5,9,INK,VERDIGRIS)


def vine(d,p,q,b,r,bloom=1.):
    def f(t):
        k=1.-t
        return (round(k*k*p[0]+2*t*k*q[0]+t*t*b[0]),round(k*k*p[1]+2*t*k*q[1]+t*t*b[1]))
    span=int((hypot(b[0]-p[0],b[1]-p[1])+hypot(q[0]-p[0],q[1]-p[1]))/4)
    line=[f(i/span) for i in range(span+1)]
    band(d,line,[(5,INK),(3,'#215047'),(1,'#ae8052')])
    foliage=['#1b2433','#18393e','#2f5853','#57926c','#c89f6d']
    flower=['#35122c','#701e42','#b53045','#ef5844','#ff9762','#ffdc91','#fff5ba']
    for j in range(span*2):
        t=r.random()
        x,y=f(t)
        x+=r.randrange(-5,5)
        y+=r.randrange(-4,6)
        tilt=r.random()*tau
        length=r.randrange(8,15)
        a,bx=length*cos(tilt),length*sin(tilt)
        def g(u,v):return round(x+a*u-bx*v),round(y+bx*u+a*v)
        c=r.randrange(1,4)
        d.polygon([g(.0,0),g(.36,.25),g(.62,.27),g(1.,0),g(.55,-.26)],foliage[c-1],INK)
        d.line([g(.07,0),g(.52,.15),g(.98,0)],foliage[c])
        d.line([g(.34,.0),g(.83,.0)],foliage[c+1])
        if r.random()<.213*bloom:
            size=r.uniform(2,6)
            x+=r.randint(-6,6)
            y+=r.randint(-6,6)
            disk(d,x,y,round(size)+1,flower[0])
            for v in range(3):
                radius=size*(1.-.24*v)
                for k in range(5):
                    a=tau*k/5+v*.84
                    u=x+round(.6*radius*cos(a))
                    h=y+round(.5*radius*sin(a))
                    disk(d,u,h,radius*.53,flower[v+1],radius*.38)
                    d.line((u-1,h-1,u+1,h-1),flower[v+3])
            d.point((x-1,y),LIGHT)
        if r.random()<.32:
            u,v=g(.94,0)
            disk(d,u,v,r.choice([1,1,2]),'#9f5072')
            d.line((u,v,u+1,v+2),r.choice(['#f49d94','#ffc79e','#e48c9a']))
            d.point((u,v),PEARL)


def aisle():
    im=blank()
    arches(im)
    r=Random(4647)
    d=ImageDraw.Draw(im)
    for sign in (-1,1):
        def p(i,y):return X+sign*i,y
        vine(d,p(254,240),p(291,127),p(234,104),r,.72)
        vine(d,p(237,196),p(221,168),p(158,114),r,.64)
        vine(d,p(283,325),p(214,294),p(248,229),r)
        vine(d,p(318,305),p(272,264),p(170,284),r,.92)
        vine(d,p(448,319),p(385,221),p(307,298),r,.76)
        vine(d,p(244,276),p(140,292),p(91,271),r,.66)
        vine(d,p(402,163),p(395,121),p(369,75),r)
    return im


def runner(d,s,r):
    # The musicians enter here. A blue velvet cascade shares the
    # sky dye of Lio's ribbon, with individually couched gold threads.
    def p(i,v):return X+s*round(i),round(v)
    def edge(y):
        t=y/376
        return 251+129.*sin(t*1.83)-14.*sin(t*5.31),186-136*sin(t*2.15)
    for y in range(377):
        x,w=edge(y)
        d.line((p(x-5,y),p(589,y)),IRIS)
        for k in range(round(w)+1):
            t=k/w
            f=(t*5.68+.107*sin(t*3.1+y*.013))*tau
            brightness=.47+.34*sin(f)+.2*sin(2*f-.92)
            value=.61+.37*sin(y/178.+t)+.018*r.random()
            light=(1.-.73*t)*brightness*value
            d.point(p(x+k,y),(round(18+62*light),round(15+59*light),round(41+101*light)))
    for n,c in [(-6,INK),(-5,SAFFRON),(-4,LIGHT),(-3,BRASS),(-2,INK),(5,GILT),(7,SAFFRON),(8,RUSSET),(12,BRASS)]:
        d.line([p(edge(y)[0]+n,y) for y in range(377)],c)
    for y in range(21,376,13):
        x,w=edge(y)
        jewel(d,*p(x+1,y),3,5,BRASS,LIGHT)
        if y%3==0:
            jewel(d,*p(x+w*.6,y),5,7,BRASS,SAFFRON)
            d.line([p(x+w*.6,y+6),p(x+w*.61,y+16)],GILT)
    for u in (-8,-1,6):
        pts=[p(edge(y)[0]+i*83/49,y) for i in range(49) for y in [295-i+u]]
        band(d,pts,[(9,INK),(6,BRASS),(4,EDGE),(2,SAFFRON),(1,LIGHT)])
    for i in range(3):
        x=365+i*17
        y=316+i*7
        d.line((p(x,292),p(x,y+21)),INK,5)
        d.line((p(x,292),p(x,y+21)),GILT,3)
        jewel(d,*p(x,y),6,11,BRASS,VERDIGRIS)
        d.polygon([p(x,y+6),p(x-8,y+39),p(x+8,y+39)],BRASS,INK)
        d.line((p(x,y+6),p(x-6,y+38)),SAFFRON,2)


def candles(d,x,y,side,r):
    for j in range(6):
        xx=x+side*[31,9,-12,21,0,-27][j]
        yy=y+[2,-25,-7,11,13,6][j]
        rad=r.choice([5,6,7])
        top=yy-r.randint(17,34)
        for t,z,c in [(4,9,INK),(3,7,BRASS),(1,5,SAFFRON),(0,4,GILT)]:
            disk(d,xx,yy+t,rad+z,c,4)
        for u,c in [(2,INK),(1,BRASS),(0,'#e19562')]:
            d.rectangle((xx-rad-u,top,xx+rad+u,yy),c)
        d.rectangle((xx-rad+1,top+1,xx,yy),LIGHT)
        d.line((xx,top+1,xx,yy),PEARL)
        disk(d,xx,top,rad,PEARL,2)
        d.line((xx,top-5,xx,top),INK)
        disk(d,xx,top-8,3,SAFFRON,6)
        d.polygon([(xx-2,top-6),(xx+1,top-19),(xx+3,top-8),(xx,top-4)],PEARL)
        if j==1:
            for i in list(range(3))+[5]:
                h=r.randint(5,16)
                d.line((xx+i-1,top,xx+i-1,top+h),'#ffdf9a',2)
                d.point((xx+i-2,top+h),PEARL)


def parterre():
    im=blank()
    d=ImageDraw.Draw(im)
    r=Random(601577)
    for s in (-1,1):
        def p(i,v):return X+round(i)*s,round(v)
        runner(d,s,r)
        pts=[(524,322),(346,346),(267,388),(171,428),(64,457),(32,469),(0,479)]
        for dy,c in [(0,INK),(2,STEEL),(6,GILT),(7,LIGHT),(8,BRASS),(11,STONE),(15,INK),(19,RUSSET),(20,BRASS),(21,INK)]:
            d.polygon([p(i,y+dy) for i,y in pts]+[p(0,H),p(555,H)],c)
        for i in range(19):
            u=i*24
            y=486-u*.253-max(0.,u-151)*.141
            d.line((p(u,y+15),p(u,y+97)),IRIS,16)
            d.line((p(u-6,y+18),p(u-6,y+98)),STONE,3)
            jewel(d,*p(u,y+22),7,8,IRIS,GILT)
        for n in range(4):
            vine(d,p(153+n*99,447-n*27),p(228+n*92,460-n*22),p(287+n*89,381-n*34),r,.91)
        vine(d,p(153,458),p(111,427),p(44,481),r,.64)
        vine(d,p(214,397),p(289,401),p(340,345),r,.67)
        for offset in (0,1):
            x,y=p(305 if offset else 176,403 if offset else 451)
            for h,w,c in [(-5,44,INK),(-2,42,RUSSET),(1,43,EDGE),(3,44,BRASS),(7,39,INK),(9,34,STEEL)]:
                disk(d,x,y+h,w,c,11)
            candles(d,x,y-6,s,r)
        for j in range(3):
            vine(d,p(150+j*105,465-j*39),p(212+j*91,462-j*35),p(272+j*92,419-j*42),r,.69)
    return im


def grade(im,light):
    c=np.asarray(im).copy()
    y,x=np.ogrid[:H,:W]
    fog=np.exp(-((x-SUN[0])/280.)**2-((y-195.)/153.)**2)
    a=np.float32(c[:,:,:3])
    a+=light*fog[...,None]*np.array([120.,61.,29.])
    if light>.0:
        u=np.roll(c[:,:,3],2,axis=0)
        rim=(u==0)*np.exp(-((x-X)/300.)**2)
        a+=rim[...,None]*[52.,35.,23.]
    for side in (-1,1):
        for dx,dy in [(305,368),(176,416)]:
            bulb=np.exp(-((x-X-side*dx)/62.)**2-((y-dy)/49.)**2)
            a+=bulb[...,None]*[115.,46.,12.]
    c[:,:,:3]=np.uint8(a.clip(0.,255.))*np.uint8(c[:,:,3:]!=0)
    return Image.fromarray(c)


def terrace():
    out=dais()
    wall=grade(aisle(),.54)
    # A contact shadow beneath each pillar, mouldings and head of a stair.
    d=ImageDraw.Draw(out)
    for s in (-1,1):
        x=X+s*253
        path=[(x-s*27,326),(x+s*33,321),(x+s*133,387),(x+s*50,391)]
        d.polygon(path,'#2a1929')
        d.ellipse((x-48,324,x+46,337),IRIS)
    out.alpha_composite(wall)
    return out


def foreground():return grade(parterre(),.0)


def paint(folder=ART):
    album=Image.new('RGBA',(W,1776))
    # Vertical gutters leave room to pan without revealing the next layer.
    for layer,y,bounds in [(sky(),0,(0,0,W,342)),(city(),344,(0,65,W,340)),
                           (terrace(),622,(0,0,W,H)),(foreground(),1200,(0,0,W,H))]:
        album.paste(layer.crop(bounds),(0,y))
    album.save(folder/'salon.png',compress_level=8)


if __name__=='__main__':paint()
