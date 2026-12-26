"""An open gate looks back at daybreak in the high gallery.

Four planes share a vanishing point.  The near bridge stays attached to
the threshold even as a traveller moves sideways across the great stair.
"""
from random import Random

import numpy as np
from PIL import Image, ImageDraw

from alcove import OUT, evening, horizon
from cartography import halo

W, H = 296, 320
X = W//2
R = Random(23165)
V = 164
T = 275
SAFFRON, PEARL, COAL = '#ffb071', '#fffac4', '#260f25'


def blank():
    return Image.new('RGBA',(W,H))


def sky():
    # Project the sun into the circular part of the arch.
    s = evening(True)
    city = Image.new("RGBA", s.size)
    horizon(city, True)
    # Give the view 52px of travel on either side of the door.
    far = Image.new("RGBA", (574, 597))
    far.paste(s,(0,0))
    far.paste(s.crop((463,0,464,570)).resize((110,570)),(464,0))
    far.paste(far.crop((0,567,574,570)).resize((574,27)), (0,570))
    solar = far.crop((35,9,573,590)).resize((W,H), Image.Resampling.LANCZOS)
    layers = city.resize((300,363),Image.Resampling.LANCZOS)
    towers = blank()
    towers.alpha_composite(layers,(-1,-18))
    y,x = np.ogrid[:H,:W]
    # The upper vault remains cool enough to frame daylight.
    fall = np.clip((74-y)/75.,0.,1.)**1.5
    wash = np.asarray(solar.convert('RGB')).astype('f')
    wash = wash*(1-fall[...,None]) + fall[...,None]*np.array([35,12,65])
    rays = np.arctan2(y-84,x-X)
    z = np.clip(np.hypot(y-84,x-X)*.025-.27,0.,1.)
    halo_lace = np.maximum(0,np.cos(rays*25+.2))**8+np.maximum(0,np.cos(rays*34+.1))**11
    wash += (z*(1-fall)*halo_lace)[...,None]*[12,7,5]
    backdrop = Image.fromarray(np.uint8(wash.clip(0,255))).convert("RGBA")
    halo(backdrop,(X,84),PEARL,24,.35)
    return backdrop,towers


def walls():
    im=blank()
    d=ImageDraw.Draw(im)
    def tower(x,base,h,w,n,main=False):
        y=base-h
        col=['#6c2a43','#8d3f51','#a85350','#d3805e','#f7a16d'] if main else ['#4c1a34','#72213b','#973444','#b55749','#dd8866']
        shade='#9c3e42' if main else '#472037'
        d.rectangle((x-w,y,x+w,base+72),col[0])
        for a,b in [(-w,col[4]),(-w+1,col[2]),(-w+3,col[1]),(0,shade),(w-2,col[1]),(w,col[3])]:
            d.line((x+a,y,x+a,base+61),b)
        d.polygon([(x-w-2,y),(x-w+2,y-6),(x,y-n),(x+w-1,y-6),(x+w+2,y)],col[0])
        d.line([(x-w-2,y),(x-w+2,y-6),(x,y-n),(x-1,y)],SAFFRON)
        d.line((x,y-n,x,y-n-8),col[3])
        d.point((x,y-n-9),PEARL)
        if w>5:
            d.line((x+1,y-n+5,x+w-2,y-1),col[2])
        for i in [0,2,h//2,h//2+2,h-1]:
            d.line((x-w-1,y+i,x+w+1,y+i),col[1] if i%2 else col[3])
        for i in range(-w+2,w,3):
            off=4+R.randint(0,3)
            d.line((x+i,y+off,x+i,y+off+min(h//3,8)),SAFFRON)
            d.point((x+i,y+off+1),PEARL)
            if h>25:
                d.line((x+i,y+h//2+5,x+i,y+h//2+10),col[4])
        for i in range(3):
            y1=base+1+R.randint(14,32)
            x1=x-w+2*i
            d.line((x1,base,x1,y1),col[i])
    for s in (-1,1):
        for i in range(9):
            x=X+s*(34+i*9)
            base=193+int(i*1.6)+R.randrange(18)
            tower(x,base,R.randint(13,42),R.randint(3,8),R.randint(9,24))
        x=X+96*s
        tower(x,208,78,8,31)
        tower(x-11*s,218,58,4,22)
        tower(x+16*s,219,83,9,36)
        for t in (58,92):
            d.line((X+39*s,176,X+t*s,158), '#a85151',3)
            d.line((X+39*s,174,X+t*s,157),SAFFRON)
    d.polygon([(X-35,183),(X-20,154),(X,133),(X+20,154),(X+35,183),(X,255)],'#91344b')
    for s in (-1,1):
        tower(X+19*s,184,30,7,16,True)
        tower(X+12*s,173,33,5,21,True)
        tower(X+30*s,188,28,4,16,True)
        for i in [8,17,26]:
            x=X+i*s
            d.line((x,169,x,184),'#db8062',3)
            d.line((x-1,168,x-1,184),PEARL)
    tower(X,172,40,7,29,True)
    d.polygon([(X-6,184),(X-6,163),(X,157),(X+6,163),(X+6,184)],'#682038',outline=SAFFRON)
    d.polygon([(X-4,184),(X-4,166),(X,160),(X+4,166),(X+4,184)],PEARL)
    halo(im,(X,106),PEARL,25,.75)
    halo(im,(X,177),'#ffb84c',20,.68)
    halo(im,(X,176),PEARL,11,.7)
    return im


def causeway():
    im=blank()
    d=ImageDraw.Draw(im)
    def proj(dx,y):
        return X+round(dx*(y-V)/(T-V)),y
    # Distant viaduct descends into a foreground stair, with a matching
    # carpet and two tapering gilt ropes fixed to the door at the foot.
    ys=[177,179,181,183,186,189,193,198,204,211,219,229,241,256,275,302,324]
    for j in range(len(ys)-1):
        p,q=ys[j:j+2]
        wid=max(1,(q-p)//3)
        for a,b,pal in [(-120,120,['#a2605b','#904c54','#814552']),(-66,66,['#9d283e','#841932','#78152e'])]:
            d.polygon([proj(a,p),proj(b,p),proj(b,q),proj(a,q)],pal[(j+1)%3])
            d.line((proj(a,q-wid),proj(b,q-wid)),SAFFRON)
            if wid>1:
                d.line((proj(a,q-wid+2),proj(b,q-wid+2)),'#401632',wid-1)
                d.line((proj(a,q),proj(b,q)),'#3f1022')
        if j>6:
            for s in (-1,1):
                a=(61 if j%2 else 49)*s
                b=a-5*s
                mid=(p+q-wid)//2
                d.polygon([proj(a,p),proj(b,mid),proj(a,q-wid),proj(a+5*s,mid)],'#f99555')
                d.point(proj(a,mid),PEARL)
                d.line((proj(91*s,p),proj(91*s,q-wid)),'#682942')
    for s in (-1,1):
        for w,c in [(107,COAL),(104,'#ce6944'),(101,PEARL),(66,COAL),(65,'#ef915a'),(61,'#bf7138'),(60,'#ffb55f')]:
            d.line((proj(s*w,177),proj(s*w,323)),c,2 if w==107 else 1)
        for a,b,c in [(113,126,'#3b1a2e'),(108,115,'#692535'),(125,132,'#693340')]:
            d.polygon([proj(s*a,180),proj(s*b,180),proj(s*b,300),proj(s*a,300)],c)
        for i in [180,185,192,201,213,229,251,282]:
            x,y=proj(119*s,i)
            h=round((i-V)*.69)
            w=max(1,round(h*.113))
            d.polygon([(x-w,y),(x-w,y-h),(x,y-h-2*w),(x+w,y-h),(x+w,y)],'#451a2f')
            for pos,ink in [(-s*w,'#dc8148'),(-s*(w-1),'#915234'),(s*w,COAL)]:
                d.line((x+pos,y-h,x+pos,y-1),ink)
            for k in (0,-2,-4):
                d.line((x-w-1,y-h-k,x+w+1,y-h-k),SAFFRON if k==0 else '#54251f')
            if h>9:
                d.polygon([(x-w+1,y-h-1),(x,y-h-3*w-1),(x+w-1,y-h-1)],'#ffbf59')
                d.line((x,y-h-3*w-1,x,y-h-1),PEARL)
                halo(im,(x,y-h-2*w),SAFFRON,max(3,w*3),.55)
        for offset,c in [(0,'#2d1226'),(2,'#aa6549'),(3,PEARL),(6,'#56222a')]:
            d.line((proj(120*s,178)[0],178-round((178-V)*.58)+offset,proj(120*s,T+10)[0],T+10-round((T+10-V)*.58)+offset),c,2)
    halo(im,(X,181),PEARL,12,.73)
    return im


if __name__=='__main__':
    dst=Image.new("RGBA",(W*4,H))
    for j,canvas in enumerate([*sky(),walls(),causeway()]):
        dst.paste(canvas,(W*j,0))
    dst.save(OUT/"threshold.png")
