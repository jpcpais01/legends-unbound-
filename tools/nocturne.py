"""Frontispiece. Paint the city of the Spire across the sea of stars.

The central 640 by 360 is the design frame. There is extra sky and
architecture on all four sides for moving the layers and wide phones.
The figure, living cloth, moving lights and the title have separate art.
"""
from pathlib import Path
from math import sin, cos, pi, tau, ceil, hypot
from random import Random
import numpy as np
from PIL import Image, ImageDraw

ART=Path(__file__).resolve().parents[1]/'art'
W,H=1088,664
LEFT,TOP=224,152
MOON=(231,124)
RADIUS=78
VANISH=(239,226)
Y,X=np.mgrid[-TOP:H-TOP,-LEFT:W-LEFT].astype('f')
NIGHT='080718'
GOLD='f8ba6e'
PALE='fff9b4'
ICE='acfff5'


def shift(p):
    return round(p[0])+LEFT,round(p[1])+TOP


def rgb(code):
    return np.array(tuple(bytes.fromhex(code)),dtype='f')


def mix(a,b,x):
    return '#'+''.join('%02x'%round(i) for i in rgb(a)*(1.-x)+rgb(b)*x)


def wash(palette,d):
    return np.stack([np.interp(d,[r for r,c in palette],channel)
                     for channel in np.stack([rgb(c) for r,c in palette]).T],axis=-1).astype('f')


def gust(r,sx,sy=None):
    if sy is None:sy=sx
    a=r.normal(0,1,(ceil(H/sy),ceil(W/sx))).astype('f')
    return np.array(Image.fromarray(a).resize((W,H),Image.Resampling.BICUBIC))


def foil(img,p,c,size,alpha,sy=1.):
    # Paste a true alpha plane. Partially transparent glows on the
    # foreground plates keep their colour against the open sky.
    x,y=shift(p)
    w=ceil(size*2.35)
    h=ceil(w*sy)
    yy,xx=np.ogrid[-h:h+1,-w:w+1]
    strength=np.exp(-((xx/size)**2+(yy/(size*sy))**2))
    tile=Image.new("RGBA",(2*w+1,2*h+1),'#'+c)
    tile.putalpha(Image.fromarray(np.uint8(255*(strength*alpha).clip(0,1))))
    img.alpha_composite(tile,(x-w,y-h))


def polar(p,t,r):
    return p[0]+cos(t)*r,p[1]+sin(t)*r


class Ink:
    def __init__(self,img=None):
        self.img=Image.new("RGBA",(W,H)) if img is None else img
        self.d=ImageDraw.Draw(self.img)

    def shape(self,c,*pts,edge=None):
        self.d.polygon([shift(p) for p in pts],'#'+c,'#'+edge if edge else None)

    def line(self,c,*pts,w=1):
        self.d.line([shift(p) for p in pts],'#'+c,w,joint="curve")

    def box(self,c,x0,y0,x1,y1):
        self.d.rectangle([shift((min(x0,x1),min(y0,y1))),shift((max(x0,x1),max(y0,y1)))],'#'+c)

    def dot(self,c,x,y):
        self.d.point(shift((x,y)),'#'+c)

    def disc(self,c,p,r,ry=None,fill=False):
        if ry is None:ry=r
        a,b=shift(p)
        self.d.ellipse((a-r,b-ry,a+r,b+ry),fill='#'+c if fill else None,outline='#'+c)

    def star(self,p,r,c=PALE,hot='ffffff'):
        x,y=p
        if r>2:
            self.shape(c,(x-r,y),(x-1,y-1),(x,y-1.6*r),(x+1,y-1),
                       (x+r,y),(x+1,y+1),(x,y+1.6*r),(x-1,y+1))
        else:
            self.line(c,(x,y-r),(x,y+r))
            self.line(c,(x-r,y),(x+r,y))
        self.dot(hot,x,y)

    def diamond(self,x,y,w,h,c,edge=None):
        self.shape(c,(x,y-h),(x+w,y),(x,y+h),(x-w,y),edge=edge)

    def shine(self,p,c,r,k,sy=1.):
        foil(self.img,p,c,r,k,sy)

    def save(self,name):
        self.img.save(ART/(name+'.png'),compress_level=8)


def background():
    # The darkest value sits behind the lettering. The sunrise lives
    # along the narrow gap between the parapet and the crown of the city.
    rand=np.random.default_rng(7633)
    r=Random(1701)
    mx,my=MOON
    rho=np.hypot(X-mx,Y-my)
    a=np.arctan2(Y-my,X-mx)
    broad=gust(rand,67)
    medium=gust(rand,27,17)
    stars=gust(rand,18,8)
    fine=gust(rand,4,3)
    strand=gust(rand,35,3)*.65+gust(rand,24,1)*.19
    n=broad+medium*.53+stars*.39+fine*.19
    fog=np.clip((1.5+n)*.41,0,1)
    height=Y+.08*(X-180.)+7.*medium+3.*fine
    light=np.exp(-((X-204)/169)**2)
    soft=np.exp(-((height-215+24*np.cos(.013*X))/185)**2)
    base=wash([(-56,'06061a'),(93,'131342'),(181,'26296c'),(231,'6f3a89'),
               (279,'383470'),(360,'141637'),(550,'040923')],height)
    field=wash([(-70,'040518'),(77,'0a0a23'),(210,'11103a'),(362,'0a0b21')],Y)
    base=field+(base-field)*np.clip(light+.06+.025*broad,0.,1.)[...,None]
    base+=((.86+n*.29)*soft*light)[...,None]*rgb('2a1c30')
    # A thin band of magenta nebula with a cooler upper shore.
    lane=(Y+X*.584-188.+n*9.+18.*np.cos(X/85))
    base+=((.51+fog)*np.exp(-(lane/25)**2)*soft)[...,None]*rgb('4e1840')
    base+=((.51+fog)*np.exp(-((lane+26)/35)**2)*soft)[...,None]*rgb('102751')
    base+=((.23+.46*fog)*np.exp(-((Y-.28*X+32+n*19)/76)**2))[...,None]*rgb('171449')
    base+=((.26+.26*fog)*np.exp(-((Y+.55*X-479+n*17)/81)**2))[...,None]*rgb('2b1254')
    # A weathered pearl sky behind the spires.
    gap=np.exp(-((height-212)/82)**2-((X-215)/146)**2)
    base+=(gap*(.75+fog*.35))[...,None]*rgb('b66a40')
    rays=(.36*np.maximum(0,np.cos(a*42))**6+.56*np.maximum(0,np.cos(a*31.))**14+
          .76*np.maximum(0,np.sin(11*a+.5))**14)
    base+=((1.+.42*n+.7*rays)*np.exp(-((rho-71)/59)**2))[...,None]*rgb('134773')
    base+=np.exp(-((rho-76)/16)**2)[...,None]*rgb('449199')
    # The lunar face isn't an opaque cut-out. Its shadow is violet at
    # the north pole and its terminator is rimmed in a pale green fire.
    lunary=(Y-my)/RADIUS
    moon=wash([(-1.3,'204689'),(-.84,'1b2356'),(-.33,'322465'),
               (.31,'6563a0'),(.82,'ebb5b5'),(1.05,'f5ddad')],lunary+.051*n)
    moon+=(n*.74+strand*.71)[...,None]*rgb('080a11')
    crescent=(1.-np.cos(a+2.49))*.5
    rim=np.exp(-abs(rho-RADIUS)/(1.46+12*crescent**3))
    moon+=rim[...,None]*rgb('77e4f1')
    base=np.where((rho<RADIUS)[...,None],moon,base)
    base+=(np.exp(-((rho-RADIUS)/1.44)**2))[...,None]*rgb('affff1')
    base+=rand.normal(0,.82,(H,W,1))
    # Coarsen the cloud planes into neighbouring clusters. The breaks
    # are lit on the upper edge towards the moon.
    clouds=gust(rand,67,13)*.85+gust(rand,20,6)*.65+gust(rand,6,3)*.23
    for i,(y,k) in enumerate([(145,.5),(181,.7),(212,.75),(284,.66),(336,.64)]):
        depth=Y+7*np.sin(X/36.+i)+2.4*strand
        air=np.exp(-((depth-y)/31)**2)*np.maximum(0,1.-(X-231)**2/61000)
        ridge=np.clip((clouds-(depth-y)*-.014)*6.-3.2-i*.23,0,1)*air
        opacity=k*ridge
        shade=wash([(0,'292254'),(1,'30285b'),(2,'623b78'),(4,'171337')],np.full_like(Y,i))
        lit=np.clip(ridge-np.roll(ridge,2,axis=0),.0,1.)
        base=base*(1.-opacity[...,None])+shade*opacity[...,None]
        base+=lit[...,None]*rgb('4d3159')
    out=Ink(Image.fromarray(np.uint8(np.clip(base,0,255))).convert("RGBA"))
    for j in range(3300):
        x=r.randrange(-LEFT,W-LEFT)
        y=r.randrange(-TOP,H-TOP)
        if hypot(x-mx,y-my)<RADIUS+2 and r.random()<.915:continue
        if y>220 and r.random()<.62:continue
        c=r.choice(['7ec3ff','fa89ca','ffd097','fff9c9','8d8eff'])
        k=r.random()
        if k>.991:
            out.shine((x,y),c,5,.54)
            out.star((x,y),r.randrange(2,5),c)
        else:
            p=shift((x,y))
            ink=out.img.getpixel(p)
            t=.27+.73*k**3.
            out.d.point(p,tuple(np.uint8((np.array(ink[:3])*(1.-t)+rgb(c)*t).clip(0,255)))+(255,))
    for k in (0,1):
        for j in range(96):
            if k and j%4:continue
            t=j*tau/96
            r0=RADIUS+11+10*k
            p=polar(MOON,t,r0)
            q=polar(MOON,t,r0+(1.6 if j%4 else 4.5))
            out.line('9cc8f4' if j%4 else 'ffcd9f',p,q)
            if j%12==0:
                x,y=polar(MOON,t,RADIUS+18)
                out.diamond(x,y,2,4,'593664','ffdfa3')
    out.disc('a3d8fa',MOON,RADIUS+9)
    out.disc('fbdda7',MOON,RADIUS+18)
    out.disc('ecfffe',MOON,RADIUS)
    for j in [1,3,7,9]:
        p=polar(MOON,tau*j/10,RADIUS+9)
        out.shine(p,'61f6ff',12,.66)
        out.star(p,4,'fff8be')
    return out


def armature(q,cx,y,w,high,shade,edge,lit,windows,r,spires=True):
    # A distant lantern or turreting over a bottomless tower.
    top=y-high
    peak=top-round(w*r.uniform(1.7,3.8))
    q.box(shade,cx-w,top,cx+w,y+104)
    for i in [0,w//2,w-1]:
        q.line(edge,(cx+i,top),(cx+i,y+60))
    if spires:
        q.shape(shade,(cx-w-1,top),(cx-2,peak+6),(cx,peak),
                (cx+1,peak+7),(cx+w+2,top))
        q.line(edge,(cx-w,top),(cx,peak),(cx,peak-6))
        if w>4:
            q.shape(edge,(cx,peak+8),(cx+2,top-3),(cx+w,top-1))
            q.line(lit,(cx+1,peak+3),(cx+w,top))
            q.line(shade,(cx,peak+2),(cx,top-1))
        if w>3:
            q.dot(lit,cx,peak-7)
            if r.random()<.54:
                q.shape(edge,(cx,peak-5),(cx-9,peak-2),(cx-4,peak-2),(cx-7,peak+1),(cx,peak-1))
    for j in [0,2,high//3,high//3+2,high//3+4]:
        q.box(edge if j%2 else shade,cx-w-1,top+j,cx+w+1,top+j)
    n=r.randrange(1,3)
    for i in range(-w+2,w,3):
        for j in range(n):
            if r.random()<.22:continue
            base=top+4+j*max(8,high//3)
            q.line(r.choice(windows),(cx+i,base),(cx+i,base+high*.071+1))
    q.line(lit,(cx-w,top),(cx-w,top+high/3))
    q.dot(lit,cx+1,top+2)


def crossing(q,left,right,num,w,inks,railed=True):
    # Perspective spans. The piers continue in and out of the mist.
    ink,main,edge,rim,fire=inks
    x0,y0=left
    x1,y1=right
    span=(x1-x0)/num
    arch=min(2.36*w,abs(span)*.73)
    def p(i,v):return x0+(x1-x0)*i,y0+(y1-y0)*i+v
    for i in range(num):
        x=i/num
        y=x+1./num
        top=w*.65
        q.shape(ink,p(x,0),p(y,0),p(y,top+arch),p(y-.11/num,top+arch*.38),
                p(y-.29/num,top+arch*.11),p(y-.5/num,top),p(x+.29/num,top+arch*.11),
                p(x+.11/num,top+arch*.38),p(x,top+arch))
        q.line(main,p(x,.94*top+arch),p(x+.135/num,top+arch*.39),
               p(x+.31/num,top+arch*.13),p(x+.5/num,top))
        q.line(edge,p(x-.04/num,top),p(x-.04/num,arch+top))
        q.line(ink,p(x-.02/num,top),p(x-.02/num,arch+top+1))
        if i%3==0:
            s=p(x,arch+top)
            q.line(ink,s,(s[0],s[1]+w*1.9))
            if railed:q.dot(fire,round(s[0]),round(s[1]+w*1.9))
    q.line(ink,p(0,0),p(1,0),w=2)
    q.line(main,p(0,2),p(1,2))
    q.line(rim,p(0,0),p(1,0))
    if not railed:return
    q.line(edge,p(0,-3),p(1,-3))
    for j in range(num*5+1):
        u=j/(num*5)
        q.line(ink,p(u,-4),p(u,1))
        if j%5==0:
            q.line(ink,p(u,1),p(u,-w))
            q.dot(fire,*p(u,-w))


def evaporate(q,top,height,falloff,lateral=True):
    color=np.array(q.img)
    d=np.clip((Y-top)/height,.0,1.)
    alpha=np.clip((1.-d**1.6)**falloff,.0,1.)
    if lateral:
        far=np.exp(-((X-242)/215)**2-((Y-239)/117)**2)
        rgb1=color[:,:,:3].astype('f')
        color[:,:,:3]=np.uint8((rgb1+far[...,None]*rgb('3e1535')).clip(0,255))
        alpha*=.74+.26*np.exp(-((X-192)/167)**2)
    color[:,:,3]=np.uint8(alpha*color[:,:,3])
    return Ink(Image.fromarray(color))


def city():
    plate=Ink()
    rand=Random(170115)
    palettes=[
        ('47316b','684076','9f5d96',['bb7894','fdb89c','955684']),
        ('2c2056','392965','81618a',['faac85','d07490','97609d','6e5bb6']),
        ('131835','292046','604071',['ffa076','ca476b','624881','ffcb78']),
    ]
    for j,(shade,edge,lit,lamps) in enumerate(palettes):
        q=Ink()
        count=150-35*j
        for i in range(count):
            x=rand.randrange(-LEFT,W-LEFT)
            y=264+21*j+rand.randrange(-11,18)
            w=rand.randrange(2,7+2*j)
            h=rand.randrange(22,52+8*j)
            if rand.random()<.13:h+=rand.randrange(19,63)
            armature(q,x,y,w,h,shade,edge,lit,lamps,rand,rand.random()>.19)
        opts=(shade,edge,edge,lit,lamps[0])
        if j==0:
            crossing(q,(-70,143),(168,222),12,7,opts,False)
            crossing(q,(330,192),(678,248),18,8,opts,False)
        elif j==1:
            crossing(q,(-50,166),(162,231),9,7,opts)
            crossing(q,(343,228),(503,183),7,8,opts)
            armature(q,55,267,11,101,shade,edge,lit,lamps,rand)
            armature(q,504,261,8,98,shade,edge,lit,lamps,rand)
        else:
            crossing(q,(289,306),(496,213),6,11,opts)
            crossing(q,(511,228),(724,138),7,14,opts)
            armature(q,496,298,11,89,shade,edge,lit,lamps,rand)
            armature(q,638,317,15,164,shade,edge,lit,lamps,rand)
            armature(q,668,305,15,135,shade,edge,lit,lamps,rand)
            armature(q,618,283,8,79,shade,edge,lit,lamps,rand)
        q=evaporate(q,171+22*j,103+17*j,1.56)
        plate.img.alpha_composite(q.img)
    r=Random(915)
    for i in range(52):
        x=r.randrange(-128,777)
        y=r.randrange(274,435)
        plate.shine((x,y),r.choice(['80349b','1c559c','5d3c90']),
                    r.randrange(19,72),r.uniform(.13,.41),r.uniform(.08,.27))
    return plate


# The high cathedral faces east. The broken rose and crown remain aloft.
DARK='100e27'
ROCK='201936'
BRICK='392548'
PINK='bb5a75'
TRIM='975473'
AUBURN='e5856d'
LIGHT='ffe691'
CYAN='77e9ff'


def gallery(q,x,y,z,w,variant=0,hot=False):
    # An acute belfry and its recessed, candlelit lancets.
    floor=y+z
    rim='ef9665' if hot else '865781'
    color=GOLD if hot else ('dd6686' if variant%2 else 'b96dba')
    q.box(DARK,x-w,y,x+w,floor)
    q.box(ROCK,x-w+1,y,x+w//3,floor)
    q.line(BRICK,(x-w*.77,y),(x-w*.77,floor),w=2)
    q.line(TRIM,(x-w,y),(x-w,floor))
    q.line(BRICK,(x+w-1,y),(x+w-1,floor))
    tip=(x,y-w*(2.1+(variant%3)*.65))
    q.shape(DARK,(x-w-1,y+2),(x-w*.42,y-w*.98),tip,
            (x+w*.37,y-w),(x+w+2,y+2))
    q.shape(BRICK,(x-w+2,y-1),tip,(x,y-.5*w))
    q.line(rim,(x-w-1,y+1),(x-w*.42,y-w),tip)
    q.line(TRIM,(x-w*.5,y-2),tip,(x+w-2,y))
    q.line(DARK,tip,(x,tip[1]-9))
    q.line(rim,(x,tip[1]+1),(x,tip[1]-5))
    q.diamond(x,tip[1]-6,1,2,DARK)
    q.dot(color,x,tip[1]-9)
    for inset in [1,4,5]:
        q.line(TRIM if inset==4 else DARK,(x-w-1,y+inset),(x,y+inset+1),(x+w+1,y+inset))
    for i in range(-w+2,w,3):
        q.line(BRICK,(x+i,y+6),(x+i,floor))
        q.line(DARK,(x+i,y+7),(x+i,floor),w=2)
        u=(x+variant*3+i*21)%11
        high=y+8+(u%2)
        low=int(y+min(w*1.11+5+u*.36,z-5))
        if u>0 or hot:
            q.line(color if u>2 else TRIM,(x+i,high),(x+i,low))
            if u>7:q.dot(PINK,x+i,low-1)
            if variant and low-high>5:q.dot(ROCK,x+i,high+3)
            if variant==1:q.line(TRIM,(x+i-1,high+4),(x+i,high-1))
            if hot:q.dot(LIGHT,x+i,high)
            elif u>7:q.dot(AUBURN,x+i,high+1)
        if z>31 and (i+variant)%2:
            q.line(rim,(x+i,y+25),(x+i,y+31))
    for k in range(19,z-2,17):
        q.box(DARK,x-w-1,y+k,x+w+1,y+k+2)
        q.line(BRICK,(x-w-1,y+k),(x+w+1,y+k))
        q.line(rim,(x-w-1,y+k),(x-2,y+k))
    if w>=6:
        # Brass ribs and hanging toothstones break the roof's pitch.
        for j in [-1,1]:
            q.line(BRICK,(x+w*j,y+6),(x+w*j,floor-1))
            q.line(ROCK,(x+(w+1)*j,y+13),(x+(w+1)*j,y+w))
            q.box(DARK,x+(w-1)*j,y-1,x+(w+1)*j,y-3)
            q.line(rim,(x+w*j,y-2),(x+w*j,y-(7+variant*3)))
            q.dot(color,x+w*j,y-(9+variant*3))
            if hot or j<0:q.dot(LIGHT,x+w*j,y)
            if hot:q.line(rim,(x+w*j,y+8),(x+w*j,y+19))
        q.line(DARK,(x-w,y+1),(x+w,y+1))
        q.line(TRIM,(x-3,y-1),(x,y-8),(x+3,y-1))
        q.diamond(x,y-2,1,3,color)
    if hot:q.shine((x,y+11),'ff7351',w*1.95,.47)
    return tip


def vault(q,x,y,w,h):
    q.shape(ROCK,(x-w,y+h),(x-w*.93,y),(x,y-h*.33),(x+w*.93,y),(x+w,y+h))
    q.line(TRIM,(x-w*.82,y),(x,y-h*.33),(x+w*.82,y))
    for i in range(-w+2,w,5):
        h1=h*.73-.3*abs(i)
        q.line(BRICK,(x+i-1,y+2),(x+i-1,y+h))
        q.line(DARK,(x+i,y+2),(x+i,y+h1),w=3)
        q.line(PINK,(x+i,y+3),(x+i,y+h1-1))
        q.line(GOLD,(x+i,y+4),(x+i,y+6))
    for i in [-2,1]:
        q.line(BRICK,(x-w-2,y+h+i),(x+w+2,y+h+i))
    q.line(TRIM,(x-w-2,y+h),(x+w+2,y+h))


def lantern(q,x,y,r):
    for v,c in [(r+4,ROCK),(r+2,TRIM),(r+1,DARK),(r,AUBURN),(r-1,'722953')]:
        q.disc(c,(x,y),v,fill=True)
    for i in range(12):
        t=i*tau/12
        q.shape('ff6b5d' if i%2 else 'e14961',(x,y),
                polar((x,y),t-.14,.51*r),polar((x,y),t,.92*r),
                polar((x,y),t+.14,.51*r))
        q.line(LIGHT,(x,y),polar((x,y),t,.75*r))
        q.dot(GOLD,*polar((x,y),t,.94*r))
    q.disc(PALE,(x,y),round(.43*r))
    q.star((x,y),round(.42*r),'ffffba')
    q.shine((x,y),'ff6053',r*1.7,.6)
    q.shine((x,y),'ffe787',r*.56,.86)


def assembly():
    q=Ink()
    r=Random(3663)
    cols=(DARK,ROCK,BRICK,TRIM,GOLD)
    x=MOON[0]
    # The central stair climbs through a pair of pierced flying bridges.
    crossing(q,(115,265),(220,229),4,10,cols)
    crossing(q,(257,228),(389,265),5,12,cols)
    crossing(q,(281,175),(398,225),5,7,cols)
    crossing(q,(-46,126),(188,202),8,10,cols)
    crossing(q,(63,208),(209,204),6,5,cols)
    for sign in [-1,1]:
        k=x+87*sign
        armature(q,k,280,6,79,ROCK,BRICK,TRIM,[PINK,AUBURN],r)
        armature(q,k+7*sign,296,7,87,ROCK,BRICK,TRIM,[PINK,AUBURN],r)
        gallery(q,k,193,101,5,1,True)
        gallery(q,k-15*sign,225,95,6,0)
        q.box(DARK,k-8,238,k+9,291)
        for i in range(4):
            q.box(ROCK,k-7+4*i,223,k-5+4*i,290)
        for i in range(4):
            xx=x+sign*(65-12*i)
            hh=[190,174,157,138][i]
            gallery(q,xx,hh+10,100,i+4,i)
            gallery(q,xx+9*sign,hh-5,98,4,i)
    # Flying buttresses, rising to the oriel.
    for sign in (-1,1):
        for i in range(4):
            offset=11+9*i
            y0=136+i*17
            q.line(DARK,(x+6*sign,y0),(x+offset*sign,y0+22),(x+(offset+20)*sign,y0+26),w=4)
            q.line(AUBURN,(x+5*sign,y0-2),(x+offset*sign,y0+20),(x+(offset+21)*sign,y0+24))
        for i in [1,0]:
            gallery(q,x+sign*(32+i*21),167+29*i,66,9-i*2,i+1,True)
            gallery(q,x+sign*(24+i*24),182+22*i,79,5,i)
        gallery(q,x+18*sign,133,109,5,2)
        gallery(q,x+12*sign,136,68,4,1)
    gallery(q,x,115,93,9,2,True)
    vault(q,x,162,28,90)
    for j in [-1,1]:
        gallery(q,x+21*j,159,118,6,2,True)
        gallery(q,x+38*j,205,123,7,0)
        gallery(q,x+53*j,216,95,5,0)
    # Layered nave. A golden staircase continues down into the fog.
    q.shape(ROCK,(x-23,264),(x-23,189),(x,143),(x+23,189),(x+23,264))
    for j in [-1,1]:
        q.line(AUBURN,(x+j*22,192),(x,144),(x+j*17,190))
        q.line(DARK,(x+j*16,190),(x,155),(x+j*9,185))
        q.box(DARK,x+j*12,183,x+j*19,290)
        q.line(TRIM,(x+j*16,193),(x+j*16,244))
        q.line(AUBURN,(x+j*14,209),(x+j*14,232))
        q.line(BRICK,(x+j*18,197),(x+j*18,267),w=2)
    lantern(q,x,175,10)
    # A clock with one hand has stopped just above the rose.
    q.disc(BRICK,(x,138),9,fill=True)
    q.disc(TRIM,(x,138),8)
    q.disc(PINK,(x,138),6)
    q.line(CYAN,(x,134),(x,138),(x+3,140))
    q.dot(ICE,x,138)
    q.shine((x,138),'00daff',7,.41)
    for sign in (-1,1):
        for i in [31,58]:
            a=x+sign*i
            h=161. if i==31 else 190.
            q.line(DARK,(a+3*sign,h),(a+3*sign,h+30))
            for j in range(3):
                y=h+19+j*7
                q.diamond(a+3*sign,y,2,4,ROCK,TRIM)
                q.dot(AUBURN,a+3*sign,y)
        for j in range(4):
            q.line(BRICK,(x+sign*16,213+j*7),(x+sign*16,216+j*7))
        q.line(AUBURN,(x+sign*4,111),(x+sign*2,101),(x,84))
        q.line(DARK,(x+sign*18,123),(x+sign*18,106))
        q.dot(LIGHT,x+sign*18,105)
    q.shine((x,82),CYAN,8,.53)
    q.star((x,82),3,PALE)
    for w,c in [(12,DARK),(10,TRIM),(9,ROCK),(6,PINK),(5,AUBURN),(3,LIGHT)]:
        q.shape(c,(x-w,230),(x-w,203),(x,203-w*1.68),(x+w,203),(x+w,230))
    for u in (-1,1):
        q.line(TRIM,(x+u*12,231),(x+u*9,301))
        q.line(DARK,(x+u*13,229),(x+u*13,310))
        q.line(TRIM,(x+u*17,240),(x+u*11,262))
        q.star((x+u*11,214),2)
    q.shine((x,216),'ff8842',17,.82)
    q.shine((x,222),'ffe592',6,.98)
    for i in range(37):
        y=229+2*i+max(0,i-18)
        w=7+i*.42
        xx=x-17*(i/37)**2
        q.box(DARK,xx-w,y,xx+w,y+3)
        q.line(BRICK if i%3 else TRIM,(xx-w,y),(xx+w,y))
        q.line(AUBURN if i<9 else PINK,(xx-w*.5,y),(xx+w*.5,y))
        for j in (-1,1):
            v=xx+j*w
            q.line(TRIM,(v,y),(v,y-3))
            if i%4==0:
                q.line(ROCK,(v,y),(v,y-7))
                q.dot(LIGHT,v,y-8)
                q.shine((v,y-8),'ff5c51',3,.61)
    q.shine((x-7,289),'453488',49,.74,.36)
    for i in range(36):
        xx=x+r.choice([-1,1])*r.randrange(18,76)
        yy=r.randrange(227,264)
        q.line(r.choice([DARK,ROCK]),(xx,yy),(xx+r.randrange(-6,7),yy+r.randrange(21,62)),w=r.randrange(1,4))
    # Foreground towers hold the cables over the lower bridge.
    for a,h,w in [(57,136,8),(74,173,10),(33,211,12),(392,187,9),
                  (365,230,8),(402,211,6),(420,240,7),(625,180,13),
                  (610,214,11),(677,123,13),(698,170,7)]:
        gallery(q,a,h,132,w,r.randrange(3),a in (57,625))
    for i in range(30):
        x=r.randint(0,651)
        if 125<x<314:continue
        y=r.randint(241,317)
        gallery(q,x,y,r.randrange(41,81),r.randint(3,8),r.randrange(3))
    fog=evaporate(q,186,142,2.38,False)
    for x,y,z,c in [(101,239,130,'af3986'),(228,254,68,'ca5586'),
                    (252,275,116,'4b3b91'),(311,231,96,'5543b6')]:
        fog.shine((x,y),c,z,.44,.27)
    return fog


def compose(planes):
    stack=planes[0].img.copy()
    for plane in planes[1:]:stack.alpha_composite(plane.img)
    return stack.crop((LEFT,TOP,LEFT+640,TOP+360))


def main():
    sky=background()
    sky.save("night")
    distant=city()
    distant.save("skyline")
    spire=assembly()
    spire.save("palace")


if __name__=="__main__":main()
