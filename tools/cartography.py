"""An illuminated survey of the Spire, plus the small instrument used in play.

Both views use the exact projection on the paving, including the little
transepts behind the temples. No independent, hand-guessed map positions.
"""
from math import sin, cos, pi, tau
from random import Random
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

from plan import ANCHOR, BRIDGES, COURTS, NESTS, ROOMS, TERRACES
from dressing import layout, LIGHTS, project, ART

W, H = 736, 608
CX, CY = 364, 399
S = .176
TINTS = ['76c4a4','bb82fd','ffac4f','62ddef','f27b99','6ddec7','ff9caa','8c98fe','d58cff','ffc361','7efee1']
INK, DEEP, TRIM, GOLD, IVORY = '#0b0b17','#1a1726','#916448','#e7b775','#fff3bf'
TAUPE, MINT = '#444043','#59e2ce'
Y, X = np.ogrid[:H,:W]


def here(x,y):
    return round(CX+x*S),round(CY+y*S)


def plate(r):
    # A thin layer of deep blue enamel, etched with canting celestial rings.
    sky=Image.open(ART/'sea.png').convert('RGB').resize((W,H),Image.Resampling.LANCZOS)
    aura=np.exp(-np.hypot((X-339)/435,(Y-289)/343)**2)
    base=np.array(sky,dtype=float)*(.17+.5*aura[...,None])+[6,8,18]+aura[...,None]*[2,5,8]
    base+=np.random.default_rng(855).normal(0,.61,(H,W,1))
    canvas=Image.fromarray(base.clip(0,255).astype('uint8'))
    d=ImageDraw.Draw(canvas,'RGBA')
    def at(a,radius,stretch=1.):
        return 365+radius*cos(a),323+radius*stretch*sin(a)
    for dx in range(-1300,1400,77):
        for sign in (-1,1):
            d.line([(dx,0),(dx+sign*H*2,H)],(164,145,116,14))
    for k in (195,265,280,284,376,380,420,435):
        d.ellipse((365-k,323-k,365+k,323+k),(0,0,0,0),outline=(213,173,118,22 if k%2==0 else 31))
    for i in range(180):
        a=i*tau/180
        k=15 if i%15==0 else 10 if i%5==0 else 4
        d.line((at(a,280),at(a,280-k)),(213,173,118,58))
        if i%15==0:d.line((at(a,284),at(a,377)),(213,173,118,21))
    # Three hand-mapped constellations outside the playable contour.
    for stars in [[(52,195),(74,122),(151,93),(202,145),(286,123),(304,96)],
                  [(26,553),(66,475),(38,444),(67,421),(71,375),(110,416)],
                  [(355,18),(388,68),(441,92),(411,47),(455,32),(521,51)]]:
        d.line(stars,(152,187,190,62))
        for x,y in stars:
            d.ellipse((x-2,y-2,x+2,y+2),(117,167,184,99))
            d.point((x,y),(183,234,244,211))
    for i in range(450):
        x=r.randrange(9,W-9)
        y=r.randrange(9,H-9)
        c=r.choice([(255,219,176),(182,200,244),(145,240,229)])
        d.point((x,y),c+(r.randint(69,240),))
        if i%21==0:
            s=r.randint(2,5)
            d.line((x,y-s,x,y+s),c+(111,))
            d.line((x-s+1,y,x+s-1,y),c+(111,))
            d.point((x,y),(255,253,232,241))
    return canvas.convert('RGBA')


def rose(canvas,x,y):
    d=ImageDraw.Draw(canvas)
    def p(i,r):
        return round(x+r*cos(tau*i/32)),round(y+r*sin(tau*i/32))
    for r,c in [(62,'#393035'),(55,TRIM),(53,'#56423a'),(37,'#684d42'),(33,TRIM),(22,TRIM)]:
        d.ellipse((x-r,y-r,x+r,y+r),outline=c)
    for i in range(64):
        d.line([p(i*.5,53),p(i*.5,50 if i%4 else 45)],'#895f42' if i%4 else GOLD)
    for i in range(2,32,4):
        d.polygon([p(i,54),p(i-2,11),p(i+2,11)],'#3e5453',outline=INK)
        d.polygon([p(i,52),p(i,11),p(i+2,10)],'#74978a')
    for i in range(0,32,4):
        n=47 if i%8 else 67
        d.polygon([p(i,n+5),p(i-2,15),p(i,4),p(i+2,15)],INK)
        d.polygon([p(i,n+2),p(i-2,15),p(i,6)],TRIM)
        d.polygon([p(i,n+1),p(i+2,15),p(i,6)],GOLD if i%8 else IVORY)
        d.line((p(i,n-6),p(i,4)),GOLD)
    for r,c in [(11,INK),(9,GOLD),(8,TRIM),(6,INK),(4,'#218b93'),(2,MINT)]:
        d.ellipse((x-r,y-r,x+r,y+r),c)
    d.point((x-1,y-2),IVORY)


def plan():
    groups=[]
    for group in (ROOMS,BRIDGES,TERRACES):
        out=[]
        for x,y,w,h in group:
            corners=[here(*project(u,v)) for u,v in [(x,y),(w,y),(w,h),(x,h)]]
            out.append(corners)
        groups.extend(out)
    return groups


def ground(sz=1):
    m=Image.new("L",(W*sz,H*sz))
    d=ImageDraw.Draw(m)
    for quad in plan():
        d.polygon([(x*sz,y*sz) for x,y in quad],255)
    return m


def wash(img,c,mask,gain=1.):
    if gain!=1.:mask=mask.point(lambda n:round(n*gain))
    img.paste(c,mask=mask)


def halo(img,p,c,size,alpha):
    l,t=p
    r=int(size*2.7)
    a=np.arange(-r,r+1)
    g=alpha*np.exp(-(a[None,:]**2+a[:,None]**2)/size**2)
    mask=Image.fromarray(np.uint8(255*g.clip(0,1.)))
    img.paste(c,(l-r,t-r,l+r+1,t+r+1),mask)


def render():
    r=Random(601)
    out=plate(r)
    mask=ground()
    ml=mask.filter(ImageFilter.MaxFilter(5))
    haze=ml.filter(ImageFilter.GaussianBlur(10))
    wash(out,'#02040e',haze,.98)
    gold=mask.filter(ImageFilter.MaxFilter(9))
    wash(out,'#967044',ImageChops.subtract(gold,ml),.54)
    dim=mask.filter(ImageFilter.MaxFilter(13))
    wash(out,'#191826',ImageChops.subtract(dim,gold),.64)
    # Engrave the vaults under the playing surface. The outline meets
    # actual land where a bridge joins an island, with no internal seams.
    scene=Image.open(ART/'paving.png').convert('RGBA')
    small=scene.resize(tuple(round(i*S) for i in scene.size),Image.Resampling.LANCZOS)
    layer=Image.new('RGBA',(W,H))
    xy=here(-ANCHOR[0],-ANCHOR[1])
    layer.alpha_composite(small,xy)
    arr=np.array(layer.convert('RGB'),dtype=np.float32)
    light=np.dot(arr,[.23,.59,.18])[...,None]
    wall=light*[.36,.355,.49]+[5,9,20]+arr*.22
    under=Image.fromarray(np.uint8(wall.clip(0,255)))
    under.putalpha(layer.getchannel('A'))
    out.alpha_composite(under)
    wash(out,INK,ml)
    # Tint the inlay for each dominion, preserving the course of the paving.
    material=np.zeros_like(arr)
    accent=np.zeros_like(arr)
    for (u,v,z),color in zip(COURTS+NESTS,TINTS):
        x,y=here(*project(u,v))
        blob=np.exp(-((X-x)/(1.65*S*z))**2-((Y-y)/(.95*S*z))**2)
        tint=np.array(list(bytes.fromhex(color)))[None,None,:]
        material+=blob[...,None]*tint
        accent+=blob[...,None]*(tint-[50,50,50])
    val=np.clip((light-77)/113,-.28,1.)
    ink=[30,34,41]+arr*.54+val*[30,21,9]+material*.23
    ink=np.clip(ink+[12,5,0],0,255)
    deck=Image.fromarray(ink.astype('uint8')).filter(ImageFilter.UnsharpMask(1,111,3))
    out.paste(deck,mask=mask)
    wash(out,'#e1c892',ImageChops.subtract(mask,mask.filter(ImageFilter.MinFilter(3))),.82)
    # Show each building at relief scale. Emissive flecks recall its actual
    # lanterns, mushrooms and rose windows without hiding the bridge rails.
    for room,dx,dy,key,z,flip in sorted(layout(),key=lambda row:row[2]):
        x,y=here(dx,dy)
        a=Image.open(ART/('decor_'+key+'.png')).convert('RGBA')
        if flip:a=a.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        b=a.resize([max(2,round(q*S*z)) for q in a.size],Image.Resampling.LANCZOS)
        w,h=b.size
        stamp=ImageEnhance.Contrast(b).enhance(1.09)
        stamp=ImageEnhance.Color(stamp).enhance(.86)
        stamp=ImageEnhance.Brightness(stamp).enhance(1.32)
        out.paste(INK,(x-w//2-1,y-h-1,x-w//2+w+2,y+2),stamp.getchannel('A').resize((w+3,h+3)))
        out.alpha_composite(stamp,(x-w//2,y-h))
        for u,v,c,radius,gain in LIGHTS.get(key,[]):
            addr=here(dx+u*z*(-1 if flip else 1),dy+v*z)
            halo(out,addr,'#'+c,radius*S*.38,gain*.45)
            halo(out,addr,'#fff2bb',1.8,gain*.68)
    # Leave room for the four compass points and the southern label.
    compass=Image.new("RGBA",(160,160))
    rose(compass,80,80)
    out.alpha_composite(compass.resize((114,114), Image.Resampling.LANCZOS),(651-57,525-57))
    out.convert('RGB').save(ART/'chart.png')
    # A separate, higher-contrast engraving at 1/4 scale for in-play use.
    mini=plate(Random(904))
    wash(mini,'#0a0a18',Image.new('L',(W,H),131))
    wash(mini,'#060611',mask.filter(ImageFilter.MaxFilter(19)))
    wash(mini,'#9b7955',mask.filter(ImageFilter.MaxFilter(7)))
    pavement=[41,45,56]+accent*.29+val*[32,25,17]
    mini.paste(Image.fromarray(np.uint8(np.clip(pavement,0,255))),mask=mask)
    wash(mini,'#101722',ImageChops.subtract(mask,mask.filter(ImageFilter.MinFilter(13))),.43)
    mini=mini.convert('RGB').resize((W//4,H//4),Image.Resampling.LANCZOS)
    mini.save(ART/'minimap.png')


if __name__=='__main__':
    render()
