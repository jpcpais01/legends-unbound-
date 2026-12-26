"""Gilt leather, miniature courtyards and enamel portraits for the field guide."""
import json
from math import cos, sin, tau, pi
from random import Random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance
from cartography import halo
from dressing import LIGHTS
from pigment import ART, expand

W,H=520,472
X,Y=np.meshgrid(np.arange(W),np.arange(H))
STYLES=[
    ("72ebca","101736","155668","75515a","163343"),
    ("dc92ff","201338","662e89","c56892","482350"),
    ("ffb252","2d1230","aa4143","f28f53","4e253b"),
    ("89faff","141932","295389","7cd7e4","213959"),
    ("ff758d","260e27","903254","ff9260","3e1b31"),
    ("73c8ff","0b1136","2d4d8c","9f83cf","181e45")]
INHABIT=[0,2,0,1,1,2,2,3,5,4]
NAMES=["wolf","grin","burl","drone","mask","guard_helm","dome","raptor","body","regal_helm"]
SCENES=[
    [("pillar",46,272,.72),("reactor",490,283,.65),("shroom",78,288,.89),
     ("spill",136,297,.7),("fern",59,308,.88),("mint",424,298,1.)],
    [("wisteria",18,284,1.21),("wisteria",134,218,.63),("glasshouse",448,242,.85),
     ("purple",390,267,.74),("moon",501,311,.62),("foxglove",63,289,.92)],
    [("choir",32,268,.61),("stoker",429,224,.81),("stoker",506,254,.91),
     ("candle",114,294,1.),("flint",446,295,.81)],
    [("meridian",69,245,.75),("orrery",489,264,.63),("fan",386,282,.58),
     ("lamp",112,271,.82),("lamp",41,309,1.),("mint",451,311,.8)],
    [("chapel",7,273,.79),("chapel",505,279,.83),("standard",108,274,.82),
     ("battleflag",402,258,.73),("rose",98,299,.73),("rose",439,302,.7)],
    [("mainsail",13,313,.72),("stern",512,304,.57),("cargo",62,337,.69),
     ("coral",438,335,.71),("grapnel",110,298,.55)]]
INK="#0b0819"
GOLD="#ba8251"
WARM="#f1c489"
BLUE="#26676c"
RUST="#57332e"
MINT="#70f1db"


def col(s):return np.array(list(bytes.fromhex(s)))
def rgb(arr):return Image.fromarray(np.uint8(np.clip(arr,0,255)))


def gem(d,x,y,w,c):
    for r,ink in [(w+3,INK),(w+2,GOLD),(w+1,RUST),(w,c)]:
        pts=[(x,y-r),(x+r*.7,y),(x,y+r),(x-r*.7,y)]
        d.polygon(pts,ink)
    d.polygon([(x,y-w),(x+.6,y+1),(x-.64*w,y)],WARM if c==GOLD else "#bffff7")
    d.line([(x,y+1),(x+.64*w,y),(x,y+w)],"#151d38")


def rim(d,x,y,r,ink,h=None,b=1):
    if h is None:h=r
    d.ellipse((x-r,y-h,x+r,y+h),outline=ink,width=b)


def borders(d,w,h,shades,skew=12):
    for offset,shade in shades:
        f=skew
        a,b,c,e=offset,offset,w-1-offset,h-1-offset
        p=[(a+f,b),(c-f,b),(c,b+f),(c,e-f),(c-f,e),(a+f,e),(a,e-f),(a,b+f)]
        d.line(p+p[:1],shade)


def portrait(desk,skin,i):
    # The stamp is a small painting of the actual 3/4-view face, inside
    # a fitted, two-metal collet. The screen can tint the outer setting.
    book,sheet=skin
    cell=book["cels"][book["names"][NAMES[i]][0]+(7 if i==8 else 3)]
    x,y,w,h=cell[:4]
    tile=sheet.crop((x,y,x+w,y+h))
    zoom=min(53./w,57./h)
    if i==8:zoom*=1.24
    tile=tile.resize((round(w*zoom),round(h*zoom)),Image.Resampling.NEAREST)
    tile=ImageEnhance.Contrast(tile).enhance(1.11)
    tile=ImageEnhance.Brightness(tile).enhance(1.23)
    im=Image.new("RGBA",(76,76))
    d=ImageDraw.Draw(im)
    c="#"+STYLES[INHABIT[i]][0]
    for j,k in enumerate([INK,"#604639",WARM,RUST,INK,"#553a46",INK]):
        d.ellipse((3+j,3+j,73-j,73-j),k)
    d.arc((5,5,71,71),43,135,"#7f5248",2)
    d.arc((4,4,72,72),193,261,WARM)
    for k in range(32):
        u=(k+.5)*tau/32
        d.point((38+32*cos(u),38+32*sin(u)),GOLD if k%4 else WARM)
    face=Image.new("RGBA",(76,76),INK)
    halo(face,(35,37),c,26,.76)
    face.alpha_composite(tile,(39-tile.width//2,40-tile.height//2))
    crop=Image.new("L",face.size)
    ImageDraw.Draw(crop).ellipse((10,10,66,66),255)
    im.paste(face,(0,0),crop)
    rim(d,38,38,28,GOLD)
    for side in (-1,1):
        p=38+side*32
        d.line((p-1,36,p-1,40),INK,2)
        d.point((p-1,38),WARM)
    desk.alpha_composite(im,(76*i,0))


def plinth(im,k,tint):
    x,y=260,327
    d=ImageDraw.Draw(im)
    def point(u,r=1.,h=0):
        return round(x+209*r*cos(u)),round(y+89*r*sin(u)+h)
    for h in range(66,0,-1):
        b=1 if h>53 else 3 if h<=4 else 2 if h in [7,11,45,46,51] else 0
        tone=[INK,"#1b1422","#5c4142","#a87b55"][b]
        d.ellipse((51,y-89+h,469,y+89+h),tone)
    for n in range(1,36):
        u=n*pi/36
        start=point(u,1.,14)
        end=point(u,1.,42)
        d.line([start,end],RUST)
        d.line([(start[0]+1,start[1]),(end[0]+1,end[1])],"#392739")
        if n%4==2:gem(d,start[0],start[1]+13,6,"#"+tint)
    rad=np.hypot((X-x)/209,(Y-y)/89)
    t=np.arctan2((Y-y)/89,(X-x)/209)
    v=(np.maximum(.0,1.-rad)*.8+np.cos(t*18.)**7*.032)
    v+=np.maximum(0,(np.cos(t*8.)*.5+.5-rad)*.28)
    stone=col("100f23")+v[...,None]*col(tint)*.46
    stone+=np.random.default_rng(k+717).normal(0,1.85,(H,W,1))
    top=rgb(stone)
    im.paste(top,mask=Image.fromarray(np.uint8(rad<1.)*255))
    d=ImageDraw.Draw(im)
    for r,c in [(1.,GOLD),(.99,INK),(.951,RUST),(.941,WARM),(.887,GOLD),(.876,INK),(.698,RUST),(.31,GOLD),(.29,RUST)]:
        rim(d,x,y,round(209*r),c,round(89*r))
    for j in range(96):
        u=j*tau/96
        d.line([point(u,.93),point(u,.897)],GOLD if j%3 else WARM)
        if j%8==0:
            p=point(u,.913)
            gem(d,*p,4,"#"+tint)
    for j in range(16):
        u=j*tau/16
        far=.834 if j%2==0 else .712
        p=[point(u-.245,.299),point(u,far),point(u+.245,.299)]
        d.line(p,"#865b51")
        d.line([point(u,.31),point(u,far)],"#775257")
    halo(im,(x,y),"#"+tint,103,.087)


def habitat(k):
    rng=Random(601+k)
    tint,zenith,sky,rim_ink,fog=STYLES[k]
    # The constellations follow the curve of a suspended armillary.
    phase=np.clip((Y-22)/250,.0,1.)
    wave=np.array(Image.open(ART/"sea.png").convert("RGB").crop((k*41,k*50,k*41+W,k*50+H)))
    bg=np.stack([np.interp(phase,[0.,.44,.876,1.],data) for data in np.array(list(map(col,[zenith,sky,rim_ink,fog]))).T],axis=-1)
    bg+=np.clip((wave.astype(float)-6.)*.62,0.,98.)
    bg+=(np.exp(-(((X-219)/138)**2+((Y-153)/99)**2))*.67)[...,None]*col(tint)
    im=rgb(bg).convert("RGBA")
    d=ImageDraw.Draw(im)
    for r in [116,122,135,174]:
        rim(d,260,197,r,"#"+tint)
    for j in range(96):
        t=tau*j/96
        u=131 if j%6==0 else 126
        d.line([(260+u*cos(t),197+u*sin(t)),(260+123*cos(t),197+123*sin(t))],WARM)
    for j in range(255):
        x,y=rng.randint(0,W-1),rng.randint(0,241)
        d.point((x,y),rng.choice([WARM,MINT,"#fff8dd"]))
        if j%15==0:
            d.line((x,y-2,x,y+2),WARM)
            d.line((x-1,y,x+1,y),"#fff5b4")
            halo(im,(x,y),"#"+tint,6,.47)
    for n in range(2):
        city=Image.open(ART/("deep%d.png"%((k+n)%3))).convert("RGBA")
        city=city.resize((504-98*n,355-69*n),Image.Resampling.LANCZOS)
        wash=Image.new("RGBA",city.size,"#"+fog)
        paint=ImageChops.add(wash,city,scale=1.43)
        paint.putalpha(city.getchannel("A").point(lambda x:round(x*(.76-.12*n))))
        im.alpha_composite(paint,(-132+n*246,87+n*27))
    halo(im,(274,239),"#"+sky,158,.43)
    a=np.asarray(im).astype(float)
    rise=np.clip((Y-223.+36.*np.cos(X/81.))/123.,.0,1.)[...,None]
    im=rgb(a*(1.-rise)+np.array([10,8,24,255])*rise)
    for key,x,y,z in SCENES[k]:
        stamp=Image.open(ART/("decor_"+key+".png")).convert("RGBA")
        a=stamp.resize(tuple(round(d*z) for d in stamp.size),Image.Resampling.LANCZOS)
        a=ImageEnhance.Brightness(a).enhance(.719)
        im.alpha_composite(a,(x-a.width//2,y-a.height))
        for dx,dy,c,r,shine in LIGHTS.get(key,[]):
            at=x+round(z*dx),y+round(z*dy)
            halo(im,at,"#"+c,r*z*.927,shine*.57)
            halo(im,at,"#fff6bb",r*z*.149,shine*.43)
    # Oiled shadows around the subject, so the museum background
    # is consistently quieter than the creature in front of it.
    shade=np.clip(.96-((X-W/2)/354)**2-((Y-215)/416)**2,.16,.89)
    shade*=1.-.442*np.exp(-((X-270)/186.)**2-((Y-171)/101.)**2)
    im=rgb((np.array(im)[:,:,:3]+7.)*shade[...,None]+[4.,3.,9.]).convert("RGBA")
    plinth(im,k,tint)
    # Foreground silhouette framing, lit by short hanging lanterns.
    d=ImageDraw.Draw(im)
    for s in (-1,1):
        edge=0 if s==1 else W-1
        for n in range(5):
            f=edge+s*(n*7)
            h=296+n*32
            d.rectangle((min(edge,f),h,max(edge,f),H),INK)
            d.line((f,h,f,H),RUST)
            for i in [3,6,26,28,64,69]:
                d.line((f,h+i,f+s*3,h+i),GOLD)
        for beta,color in [(94,INK),(88,RUST),(86,GOLD),(83,INK),(76,RUST),(74,INK),(72,WARM),(70,GOLD)]:
            p=[(edge+s*round(j*2.6),round((beta*2.5+.25)*(1.-(j/100.)**.53)**1.68)) for j in range(101)]
            if color==INK and beta==94:d.polygon([(edge,0)]+p,INK)
            d.line(p,color)
        for j in range(15,100,14):
            px=edge+s*round(j*2.6)
            py=round(195*(1.-(j/100.)**.53)**1.68)
            gem(d,px,py,4 if j%2 else 3,GOLD)
        x,y=edge+s*44,152 if k%2 else 169
        for j in range(12,y-8,6):
            d.line((x,j,x,j+6),GOLD)
            if j%3==0:rim(d,x,j,2,WARM,3)
        gem(d,x,y,12,"#"+tint)
        halo(im,(x,y),"#"+tint,38,.22)
    # Shadow for instructions at the foot of the display.
    fade=np.clip((Y-395)/51,.0,1.)
    im=rgb(np.asarray(im)[:,:,:3]*(1.-fade[...,None])+col("0e0b1d")*fade[...,None])
    borders(ImageDraw.Draw(im),W,H,[(0,INK),(1,GOLD),(2,INK),(4,RUST),(6,GOLD)])
    return im

def atlas():
    w,h=1160,634
    # A lapis folio, bound in two shades of cordovan with a hand-ruled
    # flyleaf. Recessed ivory rules leave space for the names and tells.
    im=Image.new("RGBA",(w,h+76))
    d=ImageDraw.Draw(im)
    d.polygon([(21,1),(w-21,1),(w-1,21),(w-1,h-21),(w-21,h-1),(21,h-1),(1,h-21),(1,21)],INK)
    d.rounded_rectangle((7,6,w-8,h-8),13,"#3d202b")
    d.rounded_rectangle((13,12,w-14,h-14),12,"#160f20")
    borders(d,w,h,[(0,INK),(2,"#733d38"),(3,GOLD),(4,"#221320"),(5,WARM),
                   (7,RUST),(10,INK),(12,"#834d44"),(14,INK),(17,"#604034")],skew=18)
    for i in range(34,w-33,6):
        for y in [9,h-10]:d.line((i,y,i+2,y),"#995b44")
    for j in range(39,h-37,6):
        for x in [9,w-10]:d.line((x,j,x,j+2),"#995b44")
    for sx,x in [(1,0),(-1,w-1)]:
        for sy,y in [(1,0),(-1,h-1)]:
            for delta,c in ((7,INK),(8,GOLD),(9,WARM),(10,RUST),(12,GOLD),(13,INK),(14,"#7f5248")):
                d.line([(x+sx*delta,y+58*sy),(x+sx*delta,y+(36-delta)*sy),
                        (x+sx*(36-delta),y+sy*delta),(x+sx*58,y+sy*delta)],c)
            gem(d,x+sx*19,y+sy*19,7,BLUE)
    for y,c in enumerate(["#432635","#7c4c3a",GOLD,INK,"#63333c","#472835",INK],511):
        d.line((27,y,w-28,y),c)
    d.rounded_rectangle((592,28,1128,499),10,"#110e23",outline=RUST)
    d.rounded_rectangle((595,31,1125,496),9,"#100e1e",outline="#754937")
    for x,c in [(557,"#332032"),(559,RUST),(560,GOLD),(562,INK),
                (567,"#472333"),(569,"#4f2a35"),(574,"#241525"),
                (581,"#291528"),(585,"#955242"),(586,GOLD),(588,INK)]:
        d.line((x,21,x,507),c)
    for y in (58,187,344,473):
        for j in [0,5,10]:
            for o,ink in enumerate([INK,"#58403a",WARM,GOLD,RUST]):
                d.line((553,y+j+o-7,593,y+j+o-7),ink)
                if o==2:d.line((562,y+j+o-7,575,y+j+o-7),"#ffffc2")
    # Bronze memorial dial with an eight-point compass rose embossed in
    # the paper, its outer ring disappearing under the sheet of glass.
    x,y=860,263
    for r in (130,149,152,181,185,196,217):
        rim(d,x,y,r,"#241a2e" if r%2==0 else "#20172a")
    def point(r,t):return round(x+r*cos(t)),round(y+r*sin(t))
    for j in range(144):
        t=tau*j/144
        d.line([point(183,t),point(195 if j%9 else 211,t)],"#21172c")
        if j%9==0:
            s=173 if j%18 else 211
            d.line([point(48,t-.30),point(s,t),point(48,t+.30)],"#24192c")
            d.line([point(42,t),point(s,t)],"#20172b")
    for i in range(10):
        pos=72+i*86
        rim(d,pos,565,40,"#664039")
        rim(d,pos,565,38,INK)
        d.arc((pos-40,525,pos+40,605),41,109,"#956745",1)
    for y in [51,151,391,477]:
        for x,s in [(614,1),(1106,-1)]:
            d.line((x+3*s,y,x+87*s,y),RUST)
            d.line((x+13*s,y-2,x+64*s,y-2),"#4c2b33")
            gem(d,x,y,4,GOLD)
            gem(d,x+23*s,y,3,BLUE)
    desk=Image.new("RGBA",(760,76))
    sheets={}
    for stem in ["oryn","beasts"]:
        sheets[stem]=json.loads((ART/(stem+".json")).read_text()),Image.fromarray(expand(Image.open(ART/(stem+".png"))))
    for i in range(10):portrait(desk,sheets["oryn" if i==8 else "beasts"],i)
    im.alpha_composite(desk,(0,h))
    im.save(ART/"field.png",optimize=True)


def build():
    atlas()
    pages=Image.new("RGB",(W*3,H*2))
    for k in range(6):pages.paste(habitat(k),(k%3*W,k//3*H))
    pages.save(ART/"habitats.png",optimize=True)


if __name__=="__main__":build()
