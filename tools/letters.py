"""Paper for the night post. Three tiny landscapes above one family of letters.

There is only one blank leaf. The deckle, the folded envelope, the drawn
headpieces and the bird in sealing wax are separate cuts on a single sheet.
"""
from pathlib import Path
from math import sin, cos, pi, tau
from random import Random

import numpy as np
from PIL import Image, ImageDraw

ART=Path(__file__).resolve().parents[1]/'art'
GOLD='#e5b668'
EGG='#fff9c1'
VELVET='#30182d'
INK='#181228'
AMBER='#d87839'
BRASS='#8a5033'
PW,PH=596,564
W,H=516,152
X,Y=np.meshgrid(np.arange(W),np.arange(H))
R=[(55,74),(107,98),(153,105),(204,98),(245,77),(276,66),(302,74),(330,82),(354,77)]


def rgb(hexcode):
    return np.array(tuple(bytes.fromhex(hexcode.strip('#'))))


def ramp(f,heights,paint):
    return np.stack([np.interp(f,heights,c) for c in np.array(list(map(rgb,paint))).T],axis=-1)


def noise(rng,w,h,x,y):
    n=Image.fromarray(rng.normal(size=(y,x)).astype('f'))
    return np.asarray(n.resize((w,h),Image.Resampling.BICUBIC))


def rgb_image(c):
    return Image.fromarray(np.uint8(np.clip(c,0,255)))


def disk(d,x,y,w,c,h=None):
    if h is None:h=w
    d.ellipse((x-w,y-h,x+w,y+h),c)


def point(d,x,y,n,pal):
    d.line((x-n//2,y,x+n//2,y),pal[0])
    d.line((x,y-n,x,y+n),pal[0])
    d.line((x-1,y,x+1,y),pal[1])
    d.line((x,y-2,x,y+2),pal[1])


def glow(im,x,y,s,c,strength):
    x,y=round(x),round(y)
    w=round(s*2.7)
    a,b,e,f=max(0,x-w),max(0,y-w),min(im.width,x+w+1),min(im.height,y+w+1)
    if e<=a or f<=b:return
    q,t=np.meshgrid(np.arange(a,e),np.arange(b,f))
    light=np.exp(-((q-x)**2+(t-y)**2)/s**2)*strength
    block=np.array(im.crop((a,b,e,f)))[:,:,:3]+rgb(c)*light[...,None]
    im.paste(rgb_image(block),(a,b))


def pulp(w,h,fold):
    rng=np.random.default_rng(35862)
    x,y=np.meshgrid(np.arange(w),np.arange(h))
    u=np.minimum(x,w-x)+noise(rng,w,h,7,141)*2.
    v=np.minimum(y,h-y)+noise(rng,w,h,106,7)*1.3
    grain=noise(rng,w,h,12,16)*2.+noise(rng,w,h,28,32)*1.8
    grain+=noise(rng,w,h,129,130)*.72+noise(rng,w,h,219,16)*.51
    d=np.minimum(u,v)
    shade=49*np.exp(-d/11)+18*np.exp(-d/44)
    shade+=8*((x-w*.44)/w)**2+15*y/h
    raw=236+grain-shade
    for px,py,wide,thick in [(46,h-5,33,1.3),(48,h-4,38,.85),(w+8,137,68,1.2),(w-14,h-22,60,2)]:
        m=np.hypot(x-px,y-py)+grain*.7
        raw-=10*np.exp(-((m-wide)/thick)**2)+4.*(m<wide)
    if fold:
        for j in [182,426]:
            line=j+grain*.14+x*.002
            dist=y-line
            raw+=np.sign(dist)*np.exp(-abs(dist)/8)*6.1
            raw+=np.sign(dist)*np.exp(-abs(dist)/1.4)*12.1
    paper=ramp(raw,[78,141,177,200,222,239,248],['5e3230','9c5636','bf824b','dba364','ecc181','f8d69c','ffe3b2'])
    img=rgb_image(paper)
    d=ImageDraw.Draw(img,'RGBA')
    r=Random(13979)
    for _ in range(w*h//96):
        i,j=r.randrange(w),r.randrange(h)
        ink=r.choice([(119,68,55,26),(255,236,174,42),(177,115,75,31)])
        d.line((i,j,i+r.randrange(-2,3),j+r.randrange(-2,3)),ink)
    return img


def bird(d,x,y,s,l,m,b):
    # The folded bird from the opening swallow, stamped in low relief.
    def pts(q):return [(round(x+s*i),round(y+s*j)) for i,j in q]
    def poly(ink,*p):d.polygon(pts(p),ink)
    poly(l,(-30,-12),(-8,-6),(-3,1),(-7,1),(-22,-1))
    poly(b,(-7,4),(-16,1),(-26,-6),(-7,-3))
    poly(m,(-9,6),(-33,0),(-19,8),(-28,12),(-10,12),(-3,10))
    poly(l,(21,-5),(31,-4),(22,-1),(15,6),(-8,12),(-5,0),(7,-5),(16,-9))
    poly(m,(10,-4),(21,-6),(26,-4),(16,-3),(10,4),(-3,5))
    poly(b,(-2,7),(9,3),(20,-1),(13,6),(-8,12))
    poly(l,(6,3),(-7,-19),(-19,-24),(-8,-4),(-2,8))
    poly(m,(6,3),(-5,-15),(-4,-2),(-2,7))
    poly(b,(0,4),(-4,1),(-13,-12),(-7,4))
    d.line(pts([(-6,13),(-4,19),(0,15),(3,19),(9,13),(3,11)]),l)
    d.point(pts([(16,-5)])[0],b)


def seal(k):
    colors=[['4f0e2d','79122e','ba212e','f75235','ff9962'],['2b1931','402550','644388','b572ba','ffd2ba'],['16173d','203657','226a75','48b8ac','d1ffb7']][k]
    cols=['#'+v for v in colors]
    r=Random(320+k)
    wax=Image.new('RGBA',(120,130))
    d=ImageDraw.Draw(wax)
    a,b=59,57
    # Foliate ribbons with two cuts at the ends.
    for sign in (-1,1):
        for j,col in enumerate((INK,cols[1],cols[2],cols[1],GOLD,cols[2])):
            p=(13+j)*sign
            q=(37-j)*sign
            d.polygon([(a+sign*7,b+5),(a+p,b+68-j*2),(a+24*sign,b+57-j*2),
                       (a+q,b+62-j*2),(a+sign*19,b+5)],col)
    shape=[r.uniform(-1.5,1.5) for i in range(20)]
    def edge(angle,radius):
        n=radius+1.6*sin(angle*4)+sin(angle*7)+shape[round(angle*20/tau)%20]
        return a+round(n*cos(angle)),b+round(n*sin(angle))
    for j,c in [(4,INK),(3,cols[0]),(0,cols[1]),(-2,cols[2]),(-4,cols[3]),(-5,cols[2])]:
        d.polygon([(i,t+max(j,0)) for i,t in [edge(n*tau/110,43+j*.55) for n in range(110)]],c)
    for z,col in ((38,cols[1]),(37,cols[0]),(35,cols[4]),(34,cols[3]),(32,cols[2]),(29,cols[1]),(28,cols[2])):
        disk(d,a,b,z,col)
    for k in range(30):
        ang=tau*k/30.
        x,y=a+31*cos(ang),b+31*sin(ang)
        d.point((x,y+1),cols[0])
        d.point((x,y),cols[4])
    d.arc((a-35,b-35,a+35,b+35),198,255,'#fff6b4',2)
    d.arc((a-40,b-40,a+40,b+40),91,172,cols[1],3)
    bird(d,a,b+3,.803,cols[0],cols[1],cols[0])
    bird(d,a,b+1,.803,'#fff2a1','#efb951','#ac552c')
    return wax


def paper():
    paper=pulp(PW,PH,True)
    d=ImageDraw.Draw(paper,'RGBA')
    for s,c in ((8,(254,231,173,140)),(13,(109,55,40,130)),(16,(128,65,41,95)),(20,(125,67,48,93))):
        x,y,e,f=s,s,PW-s-1,PH-s-1
        g=11+round(s*.38)
        d.line([(x+g,y),(e-g,y),(e,y+g),(e,f-g),(e-g,f),(x+g,f),(x,f-g),(x,y+g),(x+g,y)],c)
    # Quill marks and the dry impression below the signature.
    for x,s in [(19,1),(PW-20,-1)]:
        for y,t in [(20,1),(PH-20,-1)]:
            for n in range(4):
                z=6+6*n
                tag=(121,52,32,158)
                a,b=(x+s*z,y+t*z)
                d.polygon([(a-s*2,b-t*3),(a-s*8,b-t),(a,b+t*4),(a+s*8,b+t*6)],tag)
                d.polygon([(a-s*2,b-t*3),(a-s,b-t*8),(a+s*4,b),(a+s*6,b+t*8)],tag)
                d.line([(a-s*z,b-t*z),(a,b)],(255,215,145,164))
    r=Random(2201)
    for side in (-1,1):
        for j in range(62):
            x=PW//2+j*4*side
            y=211+round(sin(j*.3)*2)
            d.line((x,y,x+side*4,y),(107,41,27,105))
            if j%8==4:disk(d,x,y,2,(83,42,36,142),1)
    disk(d,PW//2,211,4,(109,53,34,206))
    # Cut the sheet on a shallow, asymmetric ragged edge.
    edges=np.ones((PH,PW),dtype=np.uint8)*255
    for x in range(PW):
        j=round(.5+.73*cos(x*.21)+.4*sin(x*1.14)+r.random())
        edges[:max(0,j),x]=0
        edges[PH-max(0,j+round(sin(x*.076))):,x]=0
    for y in range(PH):
        j=round(.5+.58*cos(y*.24)+.36*sin(y*.88)+r.random())
        edges[y,:max(0,j)]=0
        edges[y,PW-max(0,j+round(sin(y*.053))):]=0
    paper.putalpha(Image.fromarray(edges))
    return paper


def packet():
    w,h=514,268
    im=pulp(w,h,False)
    y,x=np.ogrid[:h,:w]
    q=abs(x-w*.5)
    v=(1.-q/(w*.5))
    lower=h-157*v
    upper=153*v+14.
    delta=y-lower
    cross=y-upper
    shade=1.-.16*np.exp(-abs(delta-4)/8.)*(cross>0)
    shade+=(delta>0)*.05
    shade-=(delta<0)*.13
    shade-=(cross>0)*.32*np.exp(-abs(cross-5)/10)
    shade=np.where(cross<0,1.02+.061*np.exp(-abs(cross+3)/6),shade)
    im=rgb_image(np.asarray(im)*shade[...,None])
    d=ImageDraw.Draw(im,'RGBA')
    for j,col in [(2,'#73342f'),(0,'#a66836'),(-2,'#ffe9a8'),(-5,'#b57644'),(-6,'#7a3a37'),(-9,'#ffecb7'),(-10,'#7a3a37')]:
        d.line([(0,j+14),(254,167+j),(260,167+j),(513,j+14)],col)
    for i in range(62):
        o=6+i*8
        k=9+153*(1-abs(o-257)/257.)
        if i%5==1:disk(d,o,k,1,'#794830')
        d.point((o,k),'#ffedb9')
    for y in (8,10,h-10,h-8):
        d.line((12,y,w-12,y),(126,54,33,132))
    for j in (20,494):
        for z,c in [(3,'#7a3a37'),(1,'#f3d37e')]:disk(d,j,10,z,c)
    return im


def sky(k):
    rng=np.random.default_rng(714+k)
    r=Random(468+k)
    cloudy=noise(rng,W,H,16,30)+.5*noise(rng,W,H,44,74)+.17*noise(rng,W,H,115,118)
    mist=Y+cloudy*3.1+X*.02+6.*np.sin(X/42.)
    shades=[['111537','153961','266c7a','de8857','fcb65a'],['1c1646','543784','d96f89','ffaf84','edaf90'],['25132a','4d1c48','a0394b','ea6648','ffbd73']][k]
    art=ramp(mist,[0,37,74,108,148],shades)
    x,y,rad=[(148,35,19),(342,46,26),(263,68,36)][k]
    dist=np.hypot(X-x,Y-y)
    glow_color=rgb(['6ae0fc','ffbfd6','ffab58'][k])
    art+=np.exp(-(dist/(rad*1.87))**2)[...,None]*glow_color*.48
    art+=np.maximum(0,(cloudy-.18)*.9)[...,None]*rgb('120b0c')
    art=np.where((dist<=rad)[...,None],rgb('fff3be')+np.round(cloudy*4)[...,None],art)
    im=rgb_image(art)
    d=ImageDraw.Draw(im)
    for j in range(86):
        a,b=r.randrange(W),r.randrange(86)
        if j%12==1:point(d,a,b,4,('#d89c86',EGG))
        else:d.point((a,b),r.choice([EGG,'#aeeae3','#986479']))
    for rr in (rad+4,rad+8):
        d.arc((x-rr,y-rr,x+rr,y+rr),66,275,'#fff1c1')
        d.arc((x-rr,y-rr,x+rr,y+rr),-39,45,'#fbab8a')
    # Two bands of belfries behind the water.
    for ix,c in enumerate([['#414167','#583968','#752548'][k],['#192c49','#35204e','#491638'][k]]):
        start=-2
        while start<W:
            w=r.randrange(9,24)
            y=r.randrange(57,95)+ix*18+round(10*sin(start*.064)+7*cos(start*.027))
            h=r.randrange(4,26)
            if r.random()<.14:h+=18
            d.rectangle((start,y,start+w,H),c)
            m=start+w//2
            d.polygon([(start-1,y),(m,y-h),(start+w+1,y)],c)
            if h>29:d.line((m,y-h-10,m,y-h),c)
            if ix:
                for i in range(3):
                    a=start+r.randrange(2,w-1)
                    b=y+5*r.randrange(0,7)
                    d.line((a,b,a,b+3),r.choice(['#d37156','#ffb768','#faad60','#b6645c']))
            start+=w-1
    return im

def chapel(im,x,y):
    # Octagonal drum, lancet tracery and four freestanding needles.
    d=ImageDraw.Draw(im)
    d.rectangle((x-36,y-58,x+36,H),INK)
    for dx,r,h in [(0,23,101),(-28,11,82),(28,11,82),(-45,7,47),(45,7,47)]:
        a,b=x+dx,y-h
        d.rectangle((a-r,b+30,a+r,y),'#23162c')
        d.rectangle((a,b+29,a+r-2,y),'#422037')
        d.line((a-r+1,b+22,a-r+1,y),'#c7744c')
        d.polygon([(a-r-3,b+31),(a,b),(a+r+3,b+31)],INK)
        d.polygon([(a-r,b+29),(a,b+3),(a+2,b+29)],'#614155')
        d.line((a-r-1,b+29,a,b+1),GOLD)
        d.line((a,b+2,a,b-5),'#523449')
        point(d,a,b-6,3,(GOLD,EGG))
        for off in range(-r+1,r,6):
            d.line((a+off,b+31,a+off*.4,b+15),'#271520')
        for s,col in enumerate((INK,AMBER,'#663045',GOLD,INK)):
            d.line((a-r-3,b+31+s,a+r+3,b+31+s),col)
        for ix in range(-r+4,r-1,5):
            if dx==0 and abs(ix)<12:continue
            u=a+ix
            d.line((u,b+43,u,y-5),'#1a1025',4)
            d.line((u,b+45,u,y-8),'#f9833e',2)
            d.line((u,b+44,u,y-18),EGG)
            for e in range(b+56,y-6,6):d.point((u,e),BRASS)
    x0,y0=x,y-49
    for i,c in [(17,INK),(16,AMBER),(15,INK),(13,GOLD),(12,'#713658'),(10,'#ff9941')]:disk(d,x0,y0,i,c)
    for j in range(12):
        t=tau*j/12.
        d.line((x0,y0,x0+cos(t)*12,y0+sin(t)*12),'#542134')
        disk(d,x0+cos(t+.24)*8,y0+sin(t+.24)*8,1,EGG)
    disk(d,x0,y0,5,EGG)
    d.polygon([(x-11,y),(x-11,y-22),(x,y-33),(x+11,y-22),(x+11,y)],INK)
    d.polygon([(x-8,y),(x-8,y-22),(x,y-30),(x+8,y-22),(x+8,y)],'#e38641')
    d.polygon([(x-5,y),(x-5,y-21),(x,y-27),(x+5,y-21),(x+5,y)],EGG)
    glow(im,x0,y0,36,'#ff7b32',.41)
    glow(im,x,y-6,22,'#ffb04b',.71)


def lamp_walk():
    im=sky(0)
    d=ImageDraw.Draw(im)
    chapel(im,413,116)
    d.polygon([(355,114),(385,112),(446,106),(516,87),(516,152),(338,152)],INK)
    for j in range(6):
        w=19+6*j
        d.line((413-w,116+j*3,413+w,116+j*3),'#925047')
    # The long walk to the chapel. Warm light catches the stones of a
    # curved stair. The repeating chain has nine working lamps, as drawn.
    r=Random(76)
    road=[(0,116),(89,132),(148,142),(207,135),(249,113),(276,101),(323,116),(372,107)]
    floor=lambda x:round(np.interp(x,*zip(*road)))
    for i in range(384):
        y=floor(i)
        d.line((i,y-3,i,H),INK)
        d.point((i,y-4),EGG if i%7 else INK)
        d.line((i,y-2,i,y),'#8f5d47')
        for j in range(y+4,H,5):
            d.line((i,j,i,j+2),r.choice(['#523950','#342543','#20152d']))
    for i in range(0,379,11):
        y=floor(i)
        d.line((i,y-6,i,y-25),INK,4)
        d.line((i-2,y-22,i-2,y-5),'#88413d')
        d.line((i,y-25,i+11,floor(i+11)-25),'#161027',3)
        d.line((i,y-26,i+11,floor(i+11)-26),AMBER)
    for j,(x,y) in enumerate(R):
        h=floor(x)
        for offset,col in ((-2,INK),(-1,'#c07044'),(0,INK),(1,INK),(2,'#633141')):
            d.line((x+offset,y+4,x+offset,h),col)
        for ry in [10,13,h-y-6,h-y-3]:
            d.rectangle((x-4,y+ry,x+4,y+ry+2),INK)
            d.line((x-3,y+ry,x+1,y+ry),GOLD)
        d.polygon([(x-9,y-7),(x-6,y+9),(x+6,y+9),(x+9,y-7),(x,y-15)],INK)
        d.polygon([(x-6,y-5),(x-4,y+6),(x+4,y+6),(x+6,y-5)],'#ee6027')
        d.rectangle((x-3,y-4,x+3,y+4),EGG)
        d.line((x,y-3,x,y+3),'#ffffff',3)
        d.line((x-8,y-6,x+8,y-6),AMBER)
        d.line((x-6,y-8,x,y-14),GOLD)
        d.point((x,y-17),GOLD)
        glow(im,x,y,23,'#ff9b2b',.73)
        glow(im,x,y,8,'#ffda56',.59)
        glow(im,x,h,12,'#ff6926',.54)
    # Finn's green-hatted mother, sitting at the foot of the first lamp.
    x,y=80,130
    d.line([(x-10,y),(x-6,y-37),(x+5,y-33),(x+12,y-2),(x-10,y)],INK,5)
    d.polygon([(x-9,y-2),(x-6,y-35),(x+4,y-34),(x+10,y-4)],'#a63543')
    d.polygon([(x-8,y-3),(x-6,y-31),(x+2,y-28),(x+3,y-21)],'#fa622a')
    d.line((x-10,y-3,x+11,y-3),GOLD)
    disk(d,x,y-40,9,INK,10)
    disk(d,x+2,y-39,7,'#ffc177',8)
    d.line((x+6,y-41,x+6,y-39),INK,2)
    d.line((x+4,y-36,x+6,y-36),'#c14b38')
    for j in range(5):disk(d,x-7+2*sin(2*j),y-44+4*j,3,AMBER)
    for ofs,col in [(1,INK),(0,'#2ca27c')]:
        d.polygon([(x-20-ofs,y-44+ofs),(x-11-ofs,y-50),(x-8,y-56-ofs),(x+7,y-56-ofs),
                   (x+10+ofs,y-49),(x+17+ofs,y-45),(x+3,y-42+ofs)],col)
    d.line([(x-18,y-45),(x-10,y-46),(x+12,y-45)],'#6cf8a8')
    d.line((x-11,y-49,x+9,y-49),GOLD,2)
    d.line([(x-12,y-50),(x-17,y-59),(x-26,y-60)],'#b9feb0',2)
    d.line([(x+3,y-30),(x+13,y-23),(x+21,y-38)],INK,5)
    d.line([(x+3,y-30),(x+13,y-23),(x+21,y-38)],'#f48941',2)
    disk(d,x+21,y-38,3,'#ffab62')
    return im


def clovers(im,origin,size,tint,r):
    d=ImageDraw.Draw(im)
    x,y=origin
    center=round(size*.19)
    for layer in (1.,.69,.41):
        ring=size*layer
        for k in range(5):
            t=tau*k/5.+layer*2.7
            z=lambda v,w=0:(x+v*cos(t)-w*sin(t),y+v*sin(t)+w*cos(t))
            q=[z(0),z(ring*.64,-ring*.57),z(ring*.91,-ring*.41),z(ring*.81,-.4),
               z(ring,ring*.31),z(ring*.97,ring*.47),z(ring*.62,ring*.58)]
            d.polygon(q,tint[r.choice([1,1,2])],tint[0] if layer>.8 else tint[1])
            d.line(q[2:-1],tint[3],1)
            if layer>.6:d.line([z(ring*.35),z(ring*.69,-ring*.12)],tint[1])
    for k in range(center*2):
        sx,sy=x+r.uniform(-center,center)*.77,y+r.uniform(-center,center)*.77
        d.line((x,y,sx,sy),AMBER)
        if k%2:d.point((sx,sy),EGG)


def flowers(im,seed):
    r=Random(seed+7514)
    d=ImageDraw.Draw(im)
    palettes=[
        ['#0e122d','#233644','#21575b','#56a889'],
        ['#36112b','#9e2d4d','#d74146','#ff9171'],
        ['#200e2a','#412147','#67316a','#c36588'],
        ['#421728','#bc4128','#ee743b','#ffd387']]
    # Pressed leaves, lit from above, frame the image without a hard seam.
    for sign in (-1,1):
        for j in range(58):
            x=int(W*(sign==1)-sign*r.uniform(-5,37 if seed==0 else 89))
            y=H-r.randint(2,28 if seed==0 else 46)+round(12*sin(j*.8))
            t=r.uniform(-2.87,-.25)
            z=r.uniform(12.,38.)
            if seed==0 and sign<0: z*=.74
            spec=palettes[0]
            if j%6==0:spec=palettes[2]
            p=lambda u,v=0:(x+z*(u*cos(t)-v*sin(t)),y+z*(u*sin(t)+v*cos(t)))
            d.polygon([p(0),p(.54,.18),p(1),p(.42,-.22)],spec[1],spec[0])
            d.line([p(.96),p(.41,-.16),p(.23,-.14)],spec[2],2)
            d.line([p(.96),p(.35)],spec[3])
        for i in range(8):
            angle=tau*i*.4235
            z=r.randint(5,14)
            x=W*(sign==1)-sign*round(6+abs((22 if seed==0 else 56)*sin(angle))+(i%3)*(8 if seed==0 else 13))
            y=H-round(21*abs(cos(angle))+2+14*i/7.)
            clovers(im,(x,y),z,palettes[1+(seed+i%2)%3],r)


def ribbon():
    im=sky(1)
    d=ImageDraw.Draw(im)
    r=Random(348)
    # Two trees of wisteria. The strands of silk loop between them.
    for sign in (-1,1):
        for j in range(5):
            h=r.randint(18,34)
            l=r.randint(97,163)
            at=lambda z,b:(W*(sign==1)-sign*z,b)
            root=[at(1,63+j*7),at(42,32+j*4),at(l*.61,h*.4),at(l,-3)]
            d.line(root,INK,12-j)
            d.line(root,'#512447',4)
            d.line(root,'#963d5e',1)
        for i in range(54):
            x=int(W*(sign==1)-sign*r.randrange(3,154))
            y=r.randint(1,23)+round(12*cos(x*.031))
            count=r.randint(3,18)
            d.line((x,0,x+3,y+count*3),'#231738')
            for n in range(count):
                u=round(x+cos(n*.59)*2+r.uniform(-3,3))
                v=y+n*3
                if v>=H:break
                k=1+int(n*3/count)
                cols=['#180c3c','#441753','#8e3f88','#cc68b2','#ffbee0']
                disk(d,u,v,3,cols[k-1],4)
                disk(d,u+1,v,2,cols[k],3)
                if i%2:d.line((u+2,v,u+2,v+2),cols[k+1])
    # A long blue ribbon, varying in width with each turn.
    def path(t):
        return 2+t*510+48*sin(4*pi*t),83+29*sin(t*4*pi+.36)+12*sin(10*pi*t)
    for j in range(572):
        t=j/572.
        x,y=path(t)
        x1,y1=path(t+.002)
        w=7.+4.*cos(t*6*pi+.2)
        a=3.1*sin(t*6*pi+.88)
        hue=['#130f3d','#23265b','#204994','#288cec','#24c6e8','#99f7eb','#ffffff']
        k=max(1,min(4,round(2.4+1.5*cos(6*pi*t+.3))))
        for u,v,c in [(-1.06,1.06,0),(-.98,.97,k),(-.96,-.82,5),(.79,.92,1),(-.6,.1,k+1),(-.45,-.35,k+2)]:
            p=lambda px,py,s:(px+a*s,py+w*s)
            d.polygon([p(x,y,u),p(x1,y1,u),p(x1,y1,v),p(x,y,v)],hue[c])
    # A spray of pale flowers against the blue.
    bunch=[]
    for i in range(25):
        t=i*2.399
        radius=6+i**.5*9.
        cx=250+radius*cos(t)
        cy=67+.6*radius*sin(t)
        d.line((253,113,cx,cy),'#204d58',3)
        bunch.append((cx,cy,r.randint(10,18)))
    for cx,cy,radius in reversed(bunch):
        clovers(im,(cx,cy),radius,['#8b3a5a','#de7393','#ffa286','#fff2bc'],r)
    for x,s in [(253,-1),(255,1)]:
        d.polygon([(x,98),(x+18*s,113),(x+25*s,134),(x+8*s,129),(x+13*s,121)],'#16144e')
        d.polygon([(x,98),(x+16*s,112),(x+23*s,131),(x+12*s,127),(x+15*s,121)],'#2680cb')
        d.line([(x,98),(x+16*s,112),(x+23*s,131)],'#56f7fc')
        d.polygon([(x,102),(x+s*24,94),(x+s*33,106),(x+s*27,116)],'#16144e')
        d.polygon([(x,102),(x+s*23,96),(x+s*30,106),(x+s*27,113)],'#5bf0e9')
        d.polygon([(x,102),(x+s*23,100),(x+s*27,109)],'#307fcc')
    disk(d,254,104,7,'#162652')
    disk(d,254,104,6,'#278abd')
    disk(d,252,102,3,EGG)
    for n in range(2):
        x,y=179+n*28,49-n*21
        bird(d,x+1,y+2,.54-.13*n,'#702152','#a53d63','#712652')
        bird(d,x,y,.54-.13*n,'#ffebc1','#ff9665','#e57179')
    glow(im,227,63,60,'#ff844f',.21)
    return im

def pipes():
    im=sky(2)
    d=ImageDraw.Draw(im)
    r=Random(9708)
    # The great organ builds up from the two sets of turned choir pipes.
    for sign in (-1,1):
        for j in range(13):
            x=258+sign*(87+10*j)
            y=76-round(42*(j/12)**1.37+26*cos(j*.42))
            for z,c in enumerate(('#1a1025','#522539','#97523a','#c36c48','#fba247','#ffde87','#ffb051','#d87236','#8d392f','#3b1832')):
                d.line((x+z-5,y,x+z-5,135),c)
            d.line((x-5,y-1,x+4,y-1),'#ffe386')
            d.ellipse((x-4,y-3,x+4,y+1),INK,GOLD)
            for k in [y+5,y+9,91,93]:
                if k>y+2:
                    d.line((x-5,k,x+4,k),BRASS)
                    d.line((x-3,k-1,x+2,k-1),EGG)
            d.rectangle((x-3,99,x+2,106),INK)
            d.line((x-3,106,x+2,106),'#ffd798')
        x=258+sign*211
        d.rectangle((x-13,1,x+13,137),INK)
        d.line((x,0,x,122),'#7a2731',19)
        d.line((x+4,0,x+4,122),'#c66939',5)
        for k in range(11):
            a=13+k*9
            d.line((x-12,a+3,x+12,a-2),INK,6)
            d.line((x-12,a+2,x+12,a-3),GOLD)
            d.line((x-12,a+3,x+12,a-2),'#a84922')
    # One ivory manual recedes into the red lacquer.
    d.polygon([(96,100),(420,100),(482,H),(34,H)],'#6a1e2d',INK)
    for y in (105,116):
        d.line((94,y,422,y),INK,2)
        d.line((95,y+2,421,y+2),GOLD)
    for j in range(39):
        x1,x2=258+(j-19.5)*8,258+(j-19.5)*10
        d.polygon([(x1,120),(x1+8,120),(x2+10,147),(x2,147)],r.choice(['#fdd98a','#ffe8a6','#fff9c1']),INK)
        d.line((x2+1,148,x2+9,148),AMBER)
    for j in range(38):
        if j%7 in (2,6):continue
        x1,x2=258+(j-18.5)*8,258+(j-18.5)*9.21
        d.polygon([(x1-2,120),(x1+3,120),(x2+4,137),(x2-3,137)],INK)
        d.line((x1,120,x2-1,132),'#432042',2)
        d.line((x2-3,133,x2+2,133),'#703c46')
    # Two dancers are silhouetted in the rose of the chapel.
    for n in (1,-1):
        cx=258+17*n
        if n>0:
            d.polygon([(cx-3,70),(cx-8,86),(cx-21,102),(cx-7,101),(cx,105),(cx+8,102),(cx+28,103),(cx+12,89),(cx+4,70)],INK)
            for b in range(4):
                d.line([(cx,80),(cx+3+b*2,93),(cx+7+b*4,102)],'#a33a4a')
            d.line([(cx+3,68),(cx+18,75),(cx+19,83)],INK,4)
            d.line((cx+8,101,cx+3,114),INK,4)
            d.line((cx+3,114,cx-3,114),INK,3)
            d.line((cx+6,57,cx+13,61,cx+13,66,cx+21,69),INK,4)
            d.line([(cx+7,58),(cx+14,63),(cx+8,70),(cx+20,73),(cx+37,69)],'#6adfed',2)
            disk(d,cx+6,53,3,'#9b3530')
            disk(d,cx+6,53,2,'#fec380')
        else:
            d.polygon([(cx-6,64),(cx+5,64),(cx+6,83),(cx-19,97),(cx-7,77)],INK)
            d.line([(cx-3,80),(cx-3,96),(cx-15,110),(cx-10,114)],INK,5)
            d.line([(cx+1,83),(cx+10,96),(cx+15,113),(cx+23,114)],INK,5)
            d.line([(cx-6,68),(cx-15,78),(cx-6,86)],INK,4)
            d.line([(cx-6,67),(cx-12,76)],GOLD)
        disk(d,cx,58,7,INK,8)
        d.rectangle((cx-3,61,cx+3,71),INK)
        d.line([(cx-3*n,68),(cx-11*n,64),(258,48)],INK,5)
        d.line([(cx-4*n,66),(cx-12*n,61),(258,47)],'#bd6551')
    point(d,258,41,6,('#ff941d',EGG))
    glow(im,258,46,16,'#ffb34e',.42)
    glow(im,237,113,26,'#d54116',.27)
    glow(im,284,113,20,'#d9452e',.23)
    return im


def frame(im,k):
    flowers(im,k)
    d=ImageDraw.Draw(im)
    for j,c in [(0,'#572131'),(1,'#ffd891'),(2,'#a55b39'),(3,'#351a23'),(6,'#ac754e')]:
        h,w=H-1-j,W-1-j
        t=14 if j<3 else 11
        d.line([(j+t,j),(w-t,j),(w,j+t),(w,h-t),(w-t,h),(j+t,h),(j,h-t),(j,j+t),(j+t,j)],c)
    d=ImageDraw.Draw(im,'RGBA')
    for s in (-1,1):
        for t in (1,-1):
            a,b=(W-1)*(s<0),(H-1)*(t<0)
            for j in range(4):
                x,y=a+(j+2)*s*5,b+(4-j)*5*t
                d.line((x,y,x+9*s,y-9*t),GOLD)
                disk(d,x,y,2,VELVET)
                d.point((x,y),EGG)
            d.polygon([(a,b),(a+15*s,b),(a,b+15*t)],'#8d4833')
            point(d,a+s*6,b+t*6,4,(GOLD,EGG))
    return im


def signature(person):
    # Three unconnected hands. Finn presses hard on a blunt pencil.
    # Lio turns the pen inside both loops. Perrin signs in one stroke.
    strokes=[
        [[(13,52),(17,24),(20,13),(42,11)],[(16,31),(27,29),(37,29)],
         [(44,26),(43,38),(46,50),(49,47)],[(45,15),(47,16)],
         [(56,28),(55,50),(57,37),(67,27),(72,28),(74,33),(72,49),(76,51)],
         [(82,34),(84,51),(84,37),(92,28),(100,31),(100,46),(106,48)],
         [(114,47),(111,40),(116,37),(123,39),(127,33),(134,36),
          (135,41),(130,47),(125,54),(114,47)]],
        [[(10,32),(10,22),(31,16),(55,16),(64,13),(55,6),(44,12),(37,26),
          (26,43),(16,47),(10,42),(22,35),(42,43),(75,56),(105,58),(141,48),(164,31)],
         [(43,34),(67,26),(58,39),(62,46),(83,32)],
         [(68,17),(72,14)],
         [(92,29),(84,29),(74,39),(77,47),(90,45),(102,35),(96,26),
          (84,30),(91,36),(112,32),(127,22)]],
        [[(14,32),(9,20),(26,9),(64,5),(75,13),(63,27),(43,31),(31,28),(30,24),(43,21)],
         [(47,4),(40,22),(20,52),(19,45),(40,38),(62,32),(69,26),(64,24),
          (51,34),(52,41),(62,45),(73,34),(80,23),(76,42),(84,27),(93,24),(92,31),
          (99,25),(94,42),(101,28),(111,24),(111,29),(119,24),(115,38),(121,42),
          (131,23),(126,41),(136,22),(143,26),(142,38),(149,39),(163,29)],
         [(120,14),(122,11)],[(9,55),(49,48),(94,47),(132,53),(154,52),(176,47)]]]
    out=Image.new('RGBA',(186*3,64*3))
    d=ImageDraw.Draw(out)
    ink=['#334360','#94283a','#48243a'][person]
    for line in strokes[person]:
        points=[line[0]]+list(line)+[line[-1]]
        prev=None
        for n in range(1,len(points)-2):
            for j in range(20):
                f=j/20.
                a,b,c,e=(np.array(q) for q in points[n-1:n+3])
                if person:
                    v=b+.5*f*(c-a+f*(2*a-5*b+4*c-e+f*(e-a+3*(b-c))))
                else:v=b+f*(c-b)
                x,y=v*3.
                if prev is not None:
                    dy=y-prev[1]
                    w=round(4.6+2.7*sin(dy*.65))
                    if person==0:w=round(7.+sin(x*.18)+sin(y*.19))
                    d.line([prev,(x,y)],ink,max(2,w))
                prev=(x,y)
        d.line([prev,(3*line[-1][0],3*line[-1][1])],ink,4)
        if len(line)<=2:disk(d,line[-1][0]*3,line[-1][1]*3,5,ink)
    return out.resize((186,64),Image.Resampling.LANCZOS)


def lantern(k):
    # The upper ring carries silk panels. Leave the tassel free below.
    im=Image.new('RGBA',(68,88))
    d=ImageDraw.Draw(im)
    palette=[['#512039','#b02b30','#fe6541','#ffbc48'],
             ['#281f45','#872752','#db4373','#ffad62'],
             ['#28172d','#81402c','#f26927','#ffd656']][k]
    for j in [17,33,49]:
        d.line((j,54,33,70),VELVET,2)
        d.line((j,54,33,70),GOLD)
    x=33
    d.line((x,65,x,80),INK,3)
    d.line((x,66,x,80),GOLD)
    for i in [68,73]:
        disk(d,x,i,3,VELVET)
        disk(d,x,i,2,GOLD)
        d.point((x-1,i-1),EGG)
    d.polygon([(x-2,76),(x+1,76),(x+5,84),(x-3,84)],palette[0])
    d.line((x,77,x,83),palette[2],2)
    for j,c in enumerate(palette):
        v=j*2
        q=[(x-18+v,6),(x+17-v,6),(x+24-v,16),(x+20-v,46),
           (x+12-v,56),(x-12+v,56),(x-20+v,46),(x-24+v,16)]
        d.polygon(q,c)
    for y,r in [(6,18),(9,19),(45,20),(53,15),(56,12)]:
        d.line((x-r,y,x+r,y),palette[0],3)
        d.line((x-r,y,x+r,y),GOLD)
    d.polygon([(x-12,11),(x+12,11),(x+7,44),(x-7,44)],'#ffef9f',BRASS)
    for y in range(12,44,4):d.line((x-21,y,x+22,y),palette[2])
    for s in (-1,1):
        d.line([(x+s*17,8),(x+s*22,16),(x+s*18,45),(x+s*11,55)],VELVET,2)
        d.line([(x+s*17,8),(x+s*22,16),(x+s*18,45),(x+s*11,55)],GOLD)
    d.polygon([(x,13),(x+8,26),(x,40),(x-8,26)],palette[0])
    d.polygon([(x,17),(x+6,26),(x,35),(x-6,26)],palette[2])
    point(d,x,26,6,(GOLD,EGG))
    d.rectangle((x-9,58,x+9,60),palette[0])
    d.line((x-7,59,x+7,59),EGG)
    return im



def build():
    # Keep one page of full-resolution ink. The dusty rose of the copper,
    # soft ochre shadows and deep writing blue share one book palette.
    atlas=Image.new('RGBA',(PW,PH+H*3+268+134+64))
    lamps=Image.new("RGBA",(204,88))
    atlas.paste(paper(),(0,0))
    for k,f in enumerate([lamp_walk,ribbon,pipes]):
        atlas.paste(frame(f(),k),(0,PH+k*H))
        atlas.paste(seal(k),(120*k,PH+3*H+268))
        atlas.paste(signature(k),(186*k,1422))
        lamps.paste(lantern(k),(68*k,0))
    atlas.paste(packet(),(0,PH+H*3))
    # Canvas text stays separate from the letterhead at every DPI.
    atlas.save(ART/'letters.png',compress_level=8)
    lamps.save(ART/'votives.png',compress_level=8)


if __name__=='__main__':build()
